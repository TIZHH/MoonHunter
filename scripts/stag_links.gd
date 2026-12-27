extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/stag_links.json"))
const WIDE=0
const FOCUSED=4
const BASIC_SHOT=["p","v","mask","t"]
const CUES=["frost","slash","ember"]
var counters=0
var last_hits=0
var last_blocks=0
var total_blocks=0
var last_sub=-1
var last_form=-1
var last_relay=false
var last_end=Vector2.ZERO
var last_points:Array[Vector2]=[]

var _recording=false
var _origin=Vector2.ZERO
var _relayed=false
var _form=-1
var _sub=-1
var _direct_limit=0
var _direct=[]
var _sites:Array[Vector2]=[]
var _seen=[]

func _clear():
	_recording=false
	_direct.clear()
	_sites.clear()
	_seen.clear()

func reset():
	_clear()
	counters=0
	last_hits=0
	last_blocks=0
	total_blocks=0
	last_sub=-1
	last_form=-1
	last_relay=false
	last_end=Vector2.ZERO
	last_points.clear()

func form_for(g) -> int:
	if not g.free_build.active: return -1
	var picks=g.growth.owned[g.STAG]
	if FOCUSED in picks: return FOCUSED
	return WIDE if WIDE in picks else -1

func rule(sub:int,form:int) -> Dictionary:
	if sub<0 or sub>=rules.wide.size(): return {}
	if form==WIDE: return rules.wide[sub]
	if form==FOCUSED: return rules.focused[sub]
	return {}

func start(g,origin,relayed:bool):
	_clear()
	_form=form_for(g)
	if _form<0 or g.current()!=g.STAG: return
	_sub=g.pair[1-g.hand]
	_direct_limit=int(rules.wide_count if _form==WIDE else g.growth.card(g.STAG,FOCUSED).profile.count)
	_origin=origin
	_relayed=relayed
	_recording=true

func _contains(list,e) -> bool:
	for old in list:
		if is_same(old,e): return true
	return false

func contact(e):
	if not _recording or e==null or e.hp<=0 or _contains(_direct,e): return
	if _direct.size()>=_direct_limit: return
	_direct.append(e)
	_sites.append(e.p)

# Match Armory.beam_path: the first direct target fixes the infinite axis.
# A fifth body on that line cannot be reached by a bend or its final splash.
func _axis(origin,first):
	return origin.direction_to(first) if first!=origin else Vector2.RIGHT

func _outside(e,direct,origin,axis,width) -> bool:
	if e.hp<=0 or _contains(direct,e): return false
	return absf((e.p-origin).cross(axis))>width+e.r

func _low(e,r) -> bool:
	return e.hp<=e.maxhp*r.threshold

func _choose(g,sub,p,direct,origin,axis,width):
	var r=rule(sub,FOCUSED)
	var best=INF
	var priority=false
	var picked=null
	for e in g.enemies:
		if not _outside(e,direct,origin,axis,width): continue
		var distance=p.distance_squared_to(e.p)
		if distance>rules.reach*rules.reach: continue
		var low=sub==g.FOX and _low(e,r)
		if priority and not low: continue
		if low==priority and distance>=best: continue
		best=distance
		priority=low
		picked=e
	return picked

func preview_target(g,sub,p,direct:Array,origin):
	if direct.is_empty(): return null
	var width=g.growth.card(g.STAG,FOCUSED).profile.width
	return _choose(g,sub,p,direct,origin,_axis(origin,direct[0].p),width)

func _distance(point,a,b):
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(point,a,b)
	return point.distance_squared_to(foot)

func _edge_distance(point):
	var closest=INF
	for i in last_points.size():
		closest=minf(closest,_distance(point,last_points[i],last_points[(i+1)%last_points.size()]))
	return closest

func _strike(g,e,r,splash=false):
	_seen.append(e)
	last_hits+=1
	var damage=r.damage
	if splash:
		damage=r.extra
	elif last_sub==g.CROW:
		g.chill(e,int(r.layers),last_sub,false)
	elif last_sub==g.FOX:
		if last_form==FOCUSED and _low(e,r): damage*=r.multiplier
		g.fx("cut",e.p,g.HUES[last_sub],0.16,20)
	elif e.burn>0:
		damage+=r.get("bonus",0.0)
	else:
		g.ignite(e,0,last_sub,false)
		e.burn=r.burn
	g.damage(e,damage*g.power,false,last_sub)
	g.burst(e.p,g.HUES[last_sub],3)

func _intercept(g,r):
	# A plain combat.projectile has precisely these four fields. Even new
	# special rounds must keep their own interactions and rewards.
	var i=0
	while i<g.shots.size() and last_blocks<r.blocks:
		var b=g.shots[i]
		if b.size()!=BASIC_SHOT.size() or not b.has_all(BASIC_SHOT) or b.mask!=-1 or b.t<=0:
			i+=1
			continue
		if _edge_distance(b.p)>rules.width*rules.width:
			i+=1
			continue
		b.t=0
		g.shots.remove_at(i)
		g.parries+=1
		last_blocks+=1
		total_blocks+=1
		g.fx("cut",b.p,g.GOLD,0.2,24)
	if last_blocks>0:
		g.fx("note",_origin+Vector2.DOWN*(140 if _origin.y<500 else -8),g.GOLD,0.48,0,Vector2.ZERO,0,0,"截弹 × "+str(last_blocks))
		g.play_fx("parry")

func _triangle(g,r):
	# Segments also describe a collinear formation or two coincident nodes.
	# Use a single closest-edge test per body, not three separate attacks.
	while last_hits<rules.limit:
		var best=INF
		var victim=null
		for e in g.enemies:
			if e.hp<=0 or _contains(_seen,e): continue
			var distance=_edge_distance(e.p)
			var reach=rules.width+e.r
			if distance>reach*reach or distance>=best: continue
			best=distance
			victim=e
		if victim==null: break
		_strike(g,victim,r)
	if last_sub==g.FOX: _intercept(g,r)

func _bend(g,r,target,axis,width):
	# Reserve the endpoint, then cover the beam and finally the fire circle.
	# All three share the same target budget and direct-hit exclusions.
	_strike(g,target,r)
	var fire=last_sub==g.WOLF
	if fire:
		g.fx("pulse",last_end,g.FLAME,0.25,r.radius)
		g.burst(last_end,g.FLAME,7)
	for pass_index in (2 if fire else 1):
		var splash=pass_index==1
		while last_hits<rules.limit:
			var best=INF
			var victim=null
			for e in g.enemies:
				if not _outside(e,_direct,_origin,axis,width) or _contains(_seen,e): continue
				var distance=e.p.distance_squared_to(last_end) if splash else _distance(e.p,last_points[0],last_end)
				var reach=(r.radius if splash else rules.width)+e.r
				if distance>reach*reach or distance>=best: continue
				best=distance
				victim=e
			if victim==null: break
			_strike(g,victim,r,splash)

func _show(g):
	var hue=g.HUES[last_sub]
	for i in last_points.size():
		var p=last_points[i]
		g.fx("stag_node",p,hue,0.30,last_sub)
		if last_form==FOCUSED and i>0: continue
		var dest=last_points[(i+1)%last_points.size()]
		if p==dest: continue
		g.fx("bolt",p,hue,0.21,1,dest)
		if not g.subtle:
			var style="sever" if last_sub==g.FOX else ("fireline" if last_sub==g.WOLF else "beam")
			g.fx(style,p,hue,0.23,rules.width,dest)
	g.play_fx(CUES[last_sub])

func finish(g) -> bool:
	if not _recording: return false
	_recording=false
	var required=rules.wide_count if _form==WIDE else (rules.relay_count if _relayed else rules.focused_count)
	if _direct.size()<required:
		_clear()
		return false
	var target=null
	var axis=Vector2.ZERO
	var width=0.0
	if _form==FOCUSED:
		var far=_sites[0]
		for p in _sites:
			if _origin.distance_squared_to(p)>_origin.distance_squared_to(far): far=p
		axis=_axis(_origin,_sites[0])
		width=g.growth.card(g.STAG,FOCUSED).profile.width
		target=_choose(g,_sub,far,_direct,_origin,axis,width)
		if target==null:
			_clear()
			return false
		last_points.clear()
		last_points.append(far)
		last_points.append(target.p)
	else:
		last_points.clear()
		for i in int(rules.wide_count): last_points.append(_sites[i])
	counters+=1
	last_form=_form
	last_sub=_sub
	last_relay=_relayed
	last_end=last_points.back()
	last_hits=0
	last_blocks=0
	var r=rule(last_sub,last_form)
	_show(g)
	if last_form==WIDE: _triangle(g,r)
	else: _bend(g,r,target,axis,width)
	_clear()
	return true
