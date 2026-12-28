extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/fox_links.json"))
const WIDE=0
const FOCUSED=4
var armed=false
var left=0.0
var points:Array[Vector2]=[]
var sub=-1
var form=-1
var counters=0
var charges=0
var last_hits=0
var last_points:Array[Vector2]=[]
var last_end=Vector2.ZERO
var last_form=-1
var last_sub=-1

var _collecting=false
var _origin=Vector2.ZERO
var _axis=Vector2.RIGHT
var _edge=0.0
var _front=Vector2.ZERO
var _back=Vector2.ZERO
var _front_distance=-1.0
var _back_distance=-1.0
var _targets=[]
var _sources:Array[Vector2]=[]
var _scores:Array[float]=[]

func _clear_targets():
	_targets.clear()
	_sources.clear()
	_scores.clear()

func _disarm():
	armed=false
	left=0.0
	points.clear()

func reset():
	_disarm()
	_clear_targets()
	_collecting=false
	_front_distance=-1.0
	_back_distance=-1.0
	sub=-1
	form=-1
	counters=0
	charges=0
	last_hits=0
	last_points.clear()
	last_end=Vector2.ZERO
	last_form=-1
	last_sub=-1

func form_for(g) -> int:
	if not g.free_build.active: return -1
	var picks=g.growth.owned[g.FOX]
	if FOCUSED in picks: return FOCUSED
	return WIDE if WIDE in picks else -1

func rule(partner:int,shape:int) -> Dictionary:
	if partner<0 or partner>=rules.wide.size(): return {}
	if shape==WIDE: return rules.wide[partner]
	if shape==FOCUSED: return rules.focused[partner]
	return {}

func tick(_g,dt):
	if not armed: return
	left-=dt
	if left<=0.000001: _disarm()

func start(g,p,dir,reach) -> bool:
	_collecting=false
	if not g.free_build.active or g.current()!=g.FOX: return false
	# Spend before the real cut. A manual miss can release the blades,
	# but this same swing must never set up another return.
	if armed:
		_release(g,p)
		return true
	form=form_for(g)
	sub=g.pair[1-g.hand]
	if rule(sub,form).is_empty(): return false
	_collecting=true
	_origin=p
	_axis=dir.normalized() if dir!=Vector2.ZERO else Vector2.RIGHT
	_edge=reach*g.BLADE_EDGE
	_front_distance=-1.0
	_back_distance=-1.0
	return false

func contact(_g,e):
	if not _collecting or e.hp<=0: return
	# Record the position before slash damage, including on a lethal hit.
	var delta=e.p-_origin
	var distance=delta.length()
	if form==FOCUSED:
		if distance>_edge and distance>_front_distance:
			_front=e.p
			_front_distance=distance
		return
	var depth=delta.dot(_axis)
	if depth>=rules.projection and distance>_front_distance:
		_front=e.p
		_front_distance=distance
	elif depth<=-rules.projection and distance>_back_distance:
		_back=e.p
		_back_distance=distance

func finish(g) -> bool:
	if not _collecting: return false
	_collecting=false
	if _front_distance<0 or (form==WIDE and _back_distance<0): return false
	if form==WIDE:
		points.append(_front)
		points.append(_back)
	else:
		var extension=_origin.direction_to(_front)*rules.offset
		points.append(g.bound(_front+extension))
	armed=true
	left=rules.duration
	charges+=1
	for point in points: g.fx("ring",point,g.HUES[sub],0.2,rules.width)
	g.play_fx("pluck")
	return true

func aligned(g) -> bool:
	var guard=g.guard
	if not armed or g.current()!=g.FOX or guard.phase!="lock" or guard.foe==null: return false
	if g.attack_cd>=minf(guard.left,left): return false
	# Check the same four slots and seam tie-break used by the real return.
	_collect(g,points,g.hero)
	var behind=false
	for i in _targets.size():
		if is_same(_targets[i],guard.foe):
			behind=(_sources[i]-guard.source).dot(guard.dir)<=-guard.rules.back_depth+0.0001
			break
	_clear_targets()
	return behind

func _collect(g,anchors,dest):
	# A body at the seam belongs to the nearer blade, never both.
	# Select by distance from the blade's start so the first frost hit
	# and the first lightning relay agree with the preview.
	_clear_targets()
	for e in g.enemies:
		if e.hp<=0: continue
		var best=INF
		var from_point=Vector2.ZERO
		var reach=rules.width+e.r
		for point in anchors:
			var foot=point if point==dest else Geometry2D.get_closest_point_to_segment(e.p,point,dest)
			if foot.distance_squared_to(e.p)>reach*reach: continue
			var distance=point.distance_squared_to(e.p)
			if distance<best:
				best=distance
				from_point=point
		if best==INF: continue
		var slot=_targets.size()
		while slot>0 and best<_scores[slot-1]: slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit:
			_targets.pop_back()
			_sources.pop_back()
			_scores.pop_back()
		_targets.insert(slot,e)
		_sources.insert(slot,from_point)
		_scores.insert(slot,best)

func _used(e) -> bool:
	for old in _targets:
		if is_same(e,old): return true
	return false

func _nearby(g,p,reach,include_radius):
	var chosen=null
	var best=INF
	for e in g.enemies:
		if e.hp<=0 or _used(e): continue
		var distance=e.p.distance_squared_to(p)
		var radius=reach+e.r if include_radius else reach
		if distance>=best or distance>radius*radius: continue
		chosen=e
		best=distance
	return chosen

func _extra(g,e,r):
	_targets.append(e)
	last_hits+=1
	# The explosion and arcs are indirect. They have no blade origin and
	# cannot claim a second shield break from behind.
	g.damage(e,r.extra*g.power,false,last_sub)
	g.burst(e.p,g.HUES[last_sub],4)

func _blast(g,r):
	g.fx("pulse",last_end,g.FLAME,0.24,r.radius)
	g.fx("ring",last_end,g.GOLD,0.2,r.radius)
	g.burst(last_end,g.FLAME,6)
	while last_hits<rules.limit:
		var e=_nearby(g,last_end,r.radius,true)
		if e==null: break
		_extra(g,e,r)

func _arc(g,r,first):
	if last_form==FOCUSED and first==null: return
	var source=first
	var hot=false
	var count=last_points.size() if last_form==WIDE else int(r.jumps)
	for i in count:
		if last_hits>=rules.limit: break
		if last_form==WIDE: source=last_points[i]
		if i==0 or last_form==WIDE:
			hot=false
			for victim in _targets:
				if victim.burn>0 and victim.p.distance_to(source)<victim.r+rules.width:
					hot=true
					break
		var e=_nearby(g,source,r.reach,false)
		if e==null:
			if last_form==FOCUSED: break
			continue
		g.fx("bolt",source,g.HUES[g.STAG],0.24,1,e.p)
		g.night.reactions.conduct(g,source,e,hot)
		hot=e.burn>0
		source=e.p
		_extra(g,e,r)

func _release(g,p):
	last_points.assign(points)
	last_end=p
	last_form=form
	last_sub=sub
	last_hits=0
	counters+=1
	_disarm()
	var r=rule(last_sub,last_form)
	var hue=g.HUES[last_sub]
	for point in last_points:
		# The returning segment, never the outbound swing, severs the second sweep.
		if g.twin.active: g.twin.cut(g,point,last_end,rules.width)
		g.fx("sever",point,hue,0.24,rules.width,last_end)
		g.fx("cut",point,g.GOLD,0.17,17,Vector2.ZERO,(last_end-point).angle())
		g.burst(point,hue,4)
	_collect(g,last_points,last_end)
	var first=null
	for i in _targets.size():
		var e=_targets[i]
		if e.hp<=0: continue
		if first==null: first=e.p
		last_hits+=1
		if last_sub==g.CROW and (last_form==WIDE or last_hits==1):
			g.chill(e,int(r.layers),last_sub,false)
		g.damage(e,r.damage*g.power,false,last_sub,_sources[i])
		if last_sub==g.WOLF and last_form==WIDE and e.hp>0 and e.burn<=0:
			g.ignite(e,0,last_sub,false)
			e.burn=r.burn
		g.burst(e.p,hue,3)
	if last_sub==g.WOLF and last_form==FOCUSED: _blast(g,r)
	elif last_sub==g.STAG: _arc(g,r,first)
	_clear_targets()
	if last_hits>0: g.impact_time=maxf(g.impact_time,0.035)
	g.play_fx("zap" if last_sub==g.STAG else ("ember" if last_sub==g.WOLF else "frost"))
