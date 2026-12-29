extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
const HUNTER=-2
const BAIT=-1
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_fire_guard.json"))
var fired_at=-INF
var hits=0
var _walls=[]
var _incoming=[]
var _targets=[]

func reset():
	fired_at=-INF
	hits=0

# Only redirect the basic wall itself. Aim, normal fire and the targets of
# upgraded skills remain independent of the incoming moth pellets.
func facing(g,original):
	var best=INF
	var dir=original
	for b in g.shots:
		if not b.has("moth_shot") or b.t<=0: continue
		var t=Contact.circle(b.p,b.p+b.v*b.t,g.hero,g.SHOT_HIT_RADIUS)
		if t>0 and t*b.t<best:
			dir=-b.v.normalized()
			best=t*b.t
	if best<INF: return dir
	var e=g.night.creatures.wings.second
	if e!=null and e.windup>0:
		var r=g.night.creatures.by_id.moth
		for side in [-1,1]:
			var ray=e.dir.rotated(side*r.angle)
			if Contact.circle(e.p,e.p+ray*r.preview,g.hero,g.SHOT_HIT_RADIUS)>0: return -ray
	return original

func _burst(g,point,angle):
	fired_at=g.elapsed
	g.night.recap.record(g,"feather_guard")
	g.fx("feather_burst",point,g.FLAME,0.38,rules.radius,Vector2.ZERO,angle)
	g.play_fx("boom")
	if not g.subtle: g.impact_time=maxf(g.impact_time,rules.stop)
	# Keep the nearest four by centre, preserving spawn order on ties.
	for e in g.enemies:
		if e.hp<=0 or e.has("hare"): continue
		var d=e.p.distance_squared_to(point)
		if d>(rules.radius+e.r)**2: continue
		var slot=_targets.size()
		while slot>0 and _targets[slot-1].p.distance_squared_to(point)>d: slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)
	hits=0
	for e in _targets:
		if e.hp<=0: continue
		hits+=1
		g.damage(e,rules.damage*g.power,false,g.WOLF,point)
		if e.hp>0: g.ignite(e,0,g.WOLF,false)
	_targets.clear()

func preview(g,b):
	if not g.night.active or b.t<=0 or not b.has("moth_shot"): return null
	return _trace(g,INF,g.live_decoy(),b)

func resolve(g,dt,bait):
	_trace(g,dt,bait,null)

# Trace competing contacts in time order, including the round caps. The
# preview spends only local slots. Reusing the same simulation avoids two
# markers on a single wall, even for two shots arriving in the same frame.
func _trace(g,horizon,bait,query):
	for z in g.zones:
		if z.t>0 and z.get("feather_guard",false): _walls.append(z)
	if _walls.is_empty(): return null
	for b in g.shots:
		if b.t>0 and b.mask==-1 and b.has("moth_shot"): _incoming.append(b)
	var room=0 if bait==null else g.decoy.capacity-bait.caught
	var prediction=null
	while not _incoming.is_empty():
		var at=INF
		var index=-1
		var target=HUNTER
		for i in _incoming.size():
			var b=_incoming[i]
			var span=minf(b.t,horizon)
			var end=b.p+b.v*span
			var t=Contact.circle(b.p,end,g.hero,g.SHOT_HIT_RADIUS)
			if t>=0 and t*span<at:
				at=t*span
				index=i
				target=HUNTER
			if room>0:
				t=Contact.circle(b.p,end,bait.p,g.decoy.catch_radius)
				if t>=0 and t*span<bait.t and t*span<=at:
					at=t*span
					index=i
					target=BAIT
			for j in _walls.size():
				var z=_walls[j]
				t=Contact.capsule(b.p,end,z.p,z.axis,g.crossing.wall_half_width)
				if t>=0 and t*span<z.t and t*span<at:
					at=t*span
					index=i
					target=j
		if index<0: break
		var shot=_incoming[index]
		_incoming.remove_at(index)
		var point=shot.p+shot.v*at
		var wall=null
		if target>=0:
			wall=_walls[target]
			_walls.remove_at(target)
		elif target==BAIT: room-=1
		if query!=null:
			if is_same(shot,query):
				if wall!=null: prediction=point
				break
			continue
		# Spend both resources before any kill callback or later parry.
		shot.t=0
		g.shots.erase(shot)
		if wall!=null:
			wall.feather_guard=false
			_burst(g,point,shot.v.angle())
		elif target==BAIT:
			g.catch_decoy(bait,point)
		else:
			g.hurt(shot.night_source,-shot.v)
	_incoming.clear()
	_walls.clear()
	return prediction
