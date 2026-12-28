extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/crow_links.json"))
const WIDE=0
const FOCUSED=4
var counters=0
var last_sub=-1
var last_form=-1
var last_a=Vector2.ZERO
var last_b=Vector2.ZERO
var last_dir=Vector2.ZERO
var lines=[]
var pending=0
var _targets=[]
var _scores=[]

func _init():
	for i in int(rules.slots):
		lines.append({"a":Vector2.ZERO,"b":Vector2.ZERO,"left":0.0,"power":0.0})

func reset():
	counters=0
	last_sub=-1
	last_form=-1
	last_a=Vector2.ZERO
	last_b=Vector2.ZERO
	last_dir=Vector2.ZERO
	_targets.clear()
	_scores.clear()
	pending=0
	for line in lines:
		line.a=Vector2.ZERO
		line.b=Vector2.ZERO
		line.left=0.0
		line.power=0.0

func form_for(g) -> int:
	if not g.free_build.active: return -1
	var picks=g.growth.owned[g.CROW]
	if FOCUSED in picks: return FOCUSED
	return WIDE if WIDE in picks else -1

func rule(sub:int,form:int) -> Dictionary:
	if sub<=0 or sub>=rules.wide.size(): return {}
	if form==WIDE: return rules.wide[sub]
	if form==FOCUSED: return rules.focused[sub]
	return {}

# One bounded list for either a capsule or a pair of overlapping disks.
# Select by distance to the shape, keeping spawn order on exact ties.
func _area(g,a,b,r,sub,power):
	_targets.clear()
	_scores.clear()
	var twins=r.has("radius")
	var width=r.radius if twins else r.width
	for e in g.enemies:
		if e.hp<=0: continue
		var score=e.p.distance_squared_to(a)
		if twins:
			score=minf(score,e.p.distance_squared_to(b))
		elif a!=b:
			var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
			score=e.p.distance_squared_to(foot)
		if score>(width+e.r)*(width+e.r): continue
		var slot=_targets.size()
		while slot>0 and score<_scores[slot-1]: slot-=1
		if slot>=r.limit: continue
		if _targets.size()>=r.limit:
			_targets.pop_back()
			_scores.pop_back()
		_targets.insert(slot,e)
		_scores.insert(slot,score)
	var can_light=r.has("burn")
	for e in _targets:
		if e.hp<=0: continue
		g.damage(e,r.damage*power,false,sub)
		if can_light and e.hp>0 and e.burn<=0:
			can_light=false
			g.ignite(e,0,sub,false)
			e.burn=r.burn
		g.burst(e.p,g.HUES[sub],3)
	_targets.clear()
	_scores.clear()

func _cut(g,r):
	var a=last_a
	var b=last_b
	if last_form==FOCUSED:
		var side=last_dir.orthogonal()*r.reach
		a=g.bound(last_b-side)
		b=g.bound(last_b+side)
	g.fx("sever",a,g.HUES[g.FOX],0.24,r.width,b)
	g.fx("cut",a.lerp(b,0.5),g.GOLD,0.18,23,Vector2.ZERO,(b-a).angle())
	_area(g,a,b,r,g.FOX,g.power)
	g.play_fx("slash")

func _blast(g,p,r):
	g.fx("pulse",p,g.FLAME,0.25,r.radius)
	g.fx("ring",p,g.GOLD,0.18,r.radius*0.7)
	g.burst(p,g.FLAME,5)

func _fire(g,r):
	if last_form==WIDE:
		_blast(g,last_a,r)
		_blast(g,last_b,r)
		_area(g,last_a,last_b,r,g.WOLF,g.power)
		g.play_fx("ember")
		return
	for line in lines:
		if line.left>0: continue
		line.a=last_a
		line.b=last_b
		line.left=r.delay
		line.power=g.power
		pending+=1
		g.fx("fireline",line.a,g.FLAME,r.delay,r.width,line.b)
		g.play_fx("pluck")
		return

func _contains(list,e) -> bool:
	for other in list:
		if is_same(other,e): return true
	return false

func _spark_target(g,start,axis,r,direct):
	var chosen=null
	var best=INF
	for e in g.enemies:
		if e.hp<=0 or _contains(direct,e) or _contains(_targets,e): continue
		var delta=e.p-start
		var distance=delta.length_squared()
		if distance>=best or distance>r.reach*r.reach: continue
		var forward=delta.dot(axis)
		if forward<0 or (last_form==FOCUSED and forward==0): continue
		chosen=e
		best=distance
	return chosen

func _lightning(g,r,direct):
	_targets.clear()
	var start=last_b
	var hot=direct.back().burn>0
	var axis=last_dir
	var outward=last_b.direction_to(last_a)
	if outward==Vector2.ZERO: outward=axis.orthogonal()
	for i in int(r.limit):
		if last_form==WIDE:
			start=last_a if i==0 else last_b
			hot=(direct.front() if i==0 else direct.back()).burn>0
			axis=outward if i==0 else -outward
		var e=_spark_target(g,start,axis,r,direct)
		var tip=e.p if e!=null else g.bound(start+axis*r.reach)
		g.fx("bolt",start,g.HUES[g.STAG],0.23,1,tip)
		if e==null:
			if last_form==FOCUSED: break
			continue
		_targets.append(e)
		g.night.reactions.conduct(g,start,e,hot)
		hot=e.burn>0
		g.damage(e,r.damage*g.power,false,g.STAG)
		g.burst(tip,g.HUES[g.STAG],4)
		start=tip
	_targets.clear()
	g.play_fx("zap")

# The host already filtered echoes and appended the direct victim to hits.
# Save a position, not a live target: even a lethal first arrow sets the line.
func contact(g,volley,lane:int,victim,dir:Vector2) -> bool:
	if not g.free_build.active or volley.get("linked",false) or victim==null: return false
	var form=int(volley.get("form",-1))
	var sub=int(volley.get("sub",-1))
	var r=rule(sub,form)
	if r.is_empty() or volley.hits.is_empty(): return false
	if volley.hits.size()==1:
		volley.link_a=victim.p
		volley.link_lane=lane
		return false
	if not volley.has("link_a") or is_same(volley.hits[0],victim): return false
	if form==WIDE and lane==volley.link_lane: return false
	if form==FOCUSED:
		if lane!=volley.link_lane or volley.hits.size()!=2: return false
		if sub==g.WOLF and pending>=lines.size(): return false
	# Claim this volley before damage can cause deaths, ice bursts or marks.
	volley.linked=true
	counters+=1
	last_sub=sub
	last_form=form
	last_a=volley.link_a
	last_b=victim.p
	last_dir=dir.normalized()
	if last_dir==Vector2.ZERO: last_dir=volley.origin.direction_to(last_b)
	if last_dir==Vector2.ZERO: last_dir=Vector2.RIGHT
	match sub:
		g.FOX: _cut(g,r)
		g.WOLF: _fire(g,r)
		g.STAG: _lightning(g,r,volley.hits)
	return true

func tick(g,dt):
	if pending==0 or dt<=0: return
	var r=rule(g.WOLF,FOCUSED)
	for line in lines:
		if line.left<=0: continue
		line.left-=dt
		if line.left>0.000001: continue
		line.left=0.0
		pending-=1
		g.fx("beam",line.a,g.FLAME,0.21,r.width,line.b)
		g.fx("ring",line.a,g.GOLD,0.2,r.width)
		g.fx("ring",line.b,g.GOLD,0.2,r.width)
		_area(g,line.a,line.b,r,g.WOLF,line.power)
		g.play_fx("ember")
