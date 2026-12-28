extends RefCounted

static var rules=_load_rules()
const WIDE=0
const FOCUSED=4
var counters=0
var pending=0
var last_form=-1
var last_sub=-1
var last_hits=0
var slots=[]
var _instant={}

static func _load_rules():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/wolf_links.json"))
	data.wide[0].half_angle=data.wide[0].arc*0.5
	return data

func _new_slot():
	var sites:Array[Vector2]=[]
	sites.resize(int(rules.threshold))
	return {"index":-1,"left":0.0,"sub":-1,"axis":Vector2.ZERO,"power":0.0,
		"serial":0,"sites":sites,"direct":[],"seen":[]}

func _init():
	_instant=_new_slot()
	for i in int(rules.slots): slots.append(_new_slot())

func _recycle(s):
	s.index=-1
	s.left=0.0
	s.sub=-1
	s.axis=Vector2.ZERO
	s.power=0.0
	s.serial=0
	s.sites.fill(Vector2.ZERO)
	s.direct.clear()
	s.seen.clear()

func reset():
	counters=0
	pending=0
	last_form=-1
	last_sub=-1
	last_hits=0
	_recycle(_instant)
	for s in slots: _recycle(s)

func form_for(g) -> int:
	if not g.free_build.active: return -1
	var picks=g.growth.owned[g.WOLF]
	if FOCUSED in picks: return FOCUSED
	return WIDE if WIDE in picks else -1

func rule(sub:int,form:int) -> Dictionary:
	if sub<0 or sub>=rules.wide.size(): return {}
	if form==WIDE: return rules.wide[sub]
	if form==FOCUSED: return rules.focused[sub]
	return {}

func _contains(list,e) -> bool:
	for other in list:
		if is_same(e,other): return true
	return false

func _hit(g,s,e,r):
	# Reserve the whole sequence's slot before frost, deaths or fuse callbacks.
	s.seen.append(e)
	if s.serial==counters: last_hits=s.seen.size()
	if s.sub==g.CROW: g.chill(e,int(r.layers),s.sub,false)
	g.damage(e,r.damage*s.power,false,s.sub)
	g.burst(e.p,g.HUES[s.sub],4)

func _edge(g,start,dir,reach):
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var wall=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(wall-start[axis])/dir[axis])
	return start+dir*maxf(0.0,reach)

func _sweep(g,s,p,r,focused,origin):
	var hue=g.HUES[s.sub]
	var a=p
	var b=p
	if s.sub==g.FOX:
		if focused:
			var side=s.axis.orthogonal()
			a=_edge(g,p,side,r.reach)
			b=_edge(g,p,-side,r.reach)
		else:
			var back=p.direction_to(origin) if p!=origin else -s.axis
			b=_edge(g,origin,back,r.reach)
		g.fx("sever",a,hue,0.22,r.width,b)
		g.fx("cut",p,g.GOLD,0.17,19,Vector2.ZERO,(b-a).angle())
		g.play_fx("slash")
	else:
		if focused: g.fx("frost_ring",p,hue,0.24,r.radius)
		else: g.fx("fan",p,hue,0.24,r.reach,Vector2.ZERO,s.axis.angle(),r.arc)
		if g.glade.active and g.free_build.active:
			g.grass.slash(g,p,s.axis,r.radius if focused else r.reach,TAU if focused else r.arc,g.CROW)
		g.play_fx("frost")
	# Process the closest bodies to this impact first. Re-scan at most four
	# times across all three sites without retaining a second candidate list.
	while s.seen.size()<rules.limit:
		var victim=null
		var best=INF
		for e in g.enemies:
			if e.hp<=0 or _contains(s.seen,e): continue
			var delta=e.p-p
			var distance=delta.length_squared()
			if distance>=best: continue
			if s.sub==g.FOX:
				var foot=a if a==b else Geometry2D.get_closest_point_to_segment(e.p,a,b)
				var width=r.width+e.r
				if foot.distance_squared_to(e.p)>width*width: continue
			elif focused:
				if distance>(r.radius+e.r)*(r.radius+e.r): continue
			elif distance>r.reach*r.reach or delta.dot(s.axis)<sqrt(distance)*cos(r.half_angle):
				continue
			best=distance
			victim=e
		if victim==null: break
		_hit(g,s,victim,r)

func _lightning(g,s,p,r,source_hot=false):
	var hue=g.HUES[g.STAG]
	g.fx("ring",p,hue,0.2,30)
	g.play_fx("zap")
	var start=p
	for i in int(r.jumps):
		if s.seen.size()>=rules.limit: break
		var victim=null
		var best=INF
		var burning=false
		for e in g.enemies:
			if e.hp<=0 or _contains(s.direct,e) or _contains(s.seen,e): continue
			var distance=start.distance_squared_to(e.p)
			if distance>r.reach*r.reach: continue
			var hot=e.burn>0
			if burning and not hot: continue
			if hot==burning and distance>=best: continue
			victim=e
			best=distance
			burning=hot
		if victim==null:
			if i==0: g.fx("bolt",start+Vector2.UP*65,hue,0.19,1,start)
			break
		g.fx("bolt",start,hue,0.2,1,victim.p)
		g.night.reactions.conduct(g,start,victim,source_hot)
		source_hot=victim.burn>0
		start=victim.p
		_hit(g,s,victim,r)

func _step(g,s,index):
	var p=s.sites[index]
	var r=rule(s.sub,FOCUSED)
	g.fx("wolf_step",p,g.HUES[s.sub],0.28,index+1)
	if s.sub==g.STAG: _lightning(g,s,p,r,s.direct[index].burn>0)
	else: _sweep(g,s,p,r,true,p)

func _free_slot():
	for s in slots:
		if s.index<0: return s
	return null

func contact(g,volley,e,count) -> bool:
	if not g.free_build.active or volley.get("linked",false) or e==null: return false
	var form=int(volley.get("form",-1))
	var sub=int(volley.get("sub",-1))
	var r=rule(sub,form)
	if r.is_empty(): return false
	var threshold=int(rules.threshold)
	var s=_instant
	if form==WIDE:
		if count!=threshold: return false
		# Dictionary equality is structural. Require the very same victim.
		var matching=0
		for hit in volley.hits:
			if is_same(hit,e): matching+=1
		if matching!=threshold: return false
		volley.sites.append(e.p)
	else:
		if count!=1 or volley.hits.size()!=volley.sites.size()+1: return false
		for i in volley.sites.size():
			if is_same(volley.hits[i],e): return false
		volley.sites.append(e.p)
		if volley.sites.size()!=threshold: return false
		s=_free_slot()
		if s==null: return false
	volley.linked=true
	counters+=1
	last_form=form
	last_sub=sub
	last_hits=0
	s.serial=counters
	s.sub=sub
	s.axis=volley.axis.normalized() if volley.axis!=Vector2.ZERO else Vector2.RIGHT
	s.power=g.power
	if form==WIDE:
		if sub==g.STAG:
			s.direct.append(e)
			_lightning(g,s,e.p,r,e.burn>0)
		else: _sweep(g,s,e.p,r,false,volley.origin)
		_recycle(s)
	else:
		# Snapshot sites, not enemy positions. Only lightning needs to retain
		# direct victim identities during the two short delayed steps.
		for i in threshold: s.sites[i]=volley.sites[i]
		if sub==g.STAG: s.direct.assign(volley.hits)
		s.index=threshold-2
		s.left=rules.interval
		pending+=1
		_step(g,s,threshold-1)
	return true

func tick(g,dt):
	if pending==0 or dt<=0: return
	for s in slots:
		if s.index<0: continue
		s.left-=dt
		while s.left<=0.000001:
			_step(g,s,s.index)
			s.index-=1
			if s.index<0:
				_recycle(s)
				pending-=1
				break
			s.left+=rules.interval
