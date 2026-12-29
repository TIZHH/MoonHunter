extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_director.json"))
const EPS=0.000001
var next_panther=INF
var next_elite=INF
var _layout=preload("res://scripts/hunt_waves.gd").new()
var _rng=RandomNumberGenerator.new()
var _alive=[0,0,0,0]
var _minute=0
var _batch=0
var _cursor=0
var _due=INF
var _anchor=Vector2.ZERO

func _profile(i):
	return rules.minutes[clampi(i,0,rules.minutes.size()-1)]

func health_scale(g) -> float:
	var elapsed=g.elapsed/rules.minute
	var i=floori(elapsed)
	var before=rules.opening_health if i==0 else _profile(i-1).health
	return lerpf(before,_profile(i).health,elapsed-i)

func _speed(g):
	return rules.opening_speed+rules.speed_growth*clampf(g.elapsed/g.night.rules.duration,0.0,1.0)

func _final(g):
	return g.night.rules.duration-rules.final_minutes*rules.minute

func _final_group(g):
	if next_elite<_final(g) or next_elite==INF: return -1
	var local=next_elite-floori(next_elite/rules.minute)*rules.minute
	return floori((next_elite-_final(g))/rules.minute)*rules.final_offsets.size()+rules.final_offsets.find(local)

func king_lead(g):
	if not g.night.active or next_elite-g.elapsed>rules.king.lead: return false
	return next_elite>=g.elapsed and _final_group(g)==rules.king.group

func _next_elite(g,now):
	var base=maxf(0.0,floorf(now/rules.minute)*rules.minute)
	while base<g.night.rules.duration:
		if base<_final(g):
			if base+rules.elite_offset>=now: return base+rules.elite_offset
		else:
			for offset in rules.final_offsets:
				if base+offset>=now: return base+offset
		base+=rules.minute
	return INF

func _pack_at(row,batch):
	var r=rules.pincer
	var index=batch-int(r.first)
	if _minute==r.minute and index>=0 and index<r.offsets.size():
		return _minute*rules.minute+r.offsets[index]
	return (_minute+(batch+rules.rhythm[batch%rules.rhythm.size()])/row.packs)*rules.minute

# Use the trial's own director and RNG. Only the scheduled spawn sees the
# debut time. Nothing advances the real hunt or runs the night save loop.
func practice_pack(g,id,reaver_from_left=false):
	var intro=rules[id+"_intro"]
	var now=g.elapsed
	_minute=int(intro.minute)
	g.elapsed=_pack_at(_profile(_minute),int(intro.batch))
	g.night.active=true
	resume(g)
	pack(g,reaver_from_left)
	g.night.active=false
	g.elapsed=now
	g.next_spawn=INF
	next_panther=INF
	next_elite=INF

# Replay the same four slots and their rolled stats on both passes. Only
# the preferred flank changes. Near a wall the normal clearance tests win.
func practice_reaver(g,second:bool):
	var first=g.enemies.size()
	practice_pack(g,"reaver",second)
	for i in range(first,g.enemies.size()):
		var e=g.enemies[i]
		if e.get("species","")=="reaver":
			e.practice_cast=false
			return e
	return null

func _schedule(g):
	var row=_profile(_minute)
	if _batch>=row.packs:
		_minute+=1
		_batch=0
		_cursor=0
		row=_profile(_minute)
	_due=_pack_at(row,_batch)
	if _due>=g.night.rules.duration: _due=INF
	g.next_spawn=_due

func _advance(g):
	var row=_profile(_minute)
	_cursor+=int(row.counts[_batch%row.counts.size()])
	_batch+=1
	_schedule(g)

func begin(g):
	for e in g.enemies:
		e.hp*=health_scale(g)
		e.maxhp=e.hp
		e.speed*=_speed(g)
	resume(g)

func _seek_pack(g):
	_anchor=Vector2.ZERO
	_minute=floori(g.elapsed/rules.minute)
	_batch=0
	_cursor=0
	_schedule(g)
	while _due<g.elapsed-EPS: _advance(g)

func _next_panther(g,now):
	var skipped=maxi(0,ceili((now-rules.panther_first)/rules.panther_interval))
	var at=rules.panther_first+skipped*rules.panther_interval
	return at if at<g.night.rules.duration else INF

func resume(g):
	g.night.creatures.reset()
	g.night.snare.reset()
	g.night.web.reset()
	# All three schedules use the absolute night clock. Restoring a minute
	# does not roll enemies or consume random values from earlier minutes.
	_seek_pack(g)
	next_elite=_next_elite(g,g.elapsed-EPS)
	next_panther=_next_panther(g,g.elapsed-EPS)

func _seed(g,id:int):
	# A skipped pack or a blocked spawn must not shift the next formation.
	_rng.seed=g.hunt_seed*1000003+id
	g.encounter_rng.state=_rng.state

func _panther(g):
	var glade=g.glade
	if not glade.active or g.enemies.size()>=g.MOB_LIMIT: return
	if glade.foe!=null:
		if glade.phase!="chase" and glade.foe.hp>0: return
		# A survivor keeps chasing at its current health. Only the next
		# ambusher is allowed to own the grass interception and claw preview.
		glade.foe.retired_panther=true
		glade.foe.erase("panther")
		glade.foe=null
	var id=roundi((next_panther-rules.panther_first)/rules.panther_interval)
	var state=g.encounter_rng.state
	_seed(g,30000+id)
	glade.index=id+1
	glade._spawn(g,1 if id%2==0 else -1)
	g.encounter_rng.state=state
	var e=glade.foe
	e.hp*=lerpf(1.0,health_scale(g),rules.panther_growth)
	e.maxhp=e.hp

# Leave enough room for the first hammer to be led away from the back line.
# Keep the seeded side when there is space, then try the opposite half.
func _guard_site(g,room,side):
	var r=rules.escort
	var axis=Vector2.RIGHT if side%2==0 else Vector2.LEFT
	for flip in 2:
		for angle in r.angles:
			var p=g.hero+axis.rotated(deg_to_rad(angle))*r.depth
			if room.has_point(p) and _layout._free(g,p,3): return p
		axis=-axis
	return null

# Keep a sidestep clear. Recheck when the escort actually enters:
# the hunter may have moved between the elite and the scheduled pack.
func _shell_exit(g,room):
	var r=rules.hammer_shell
	var toward=-1 if g.hero.y>=g.CENTER.y else 1
	for side in [toward,-toward]:
		var escape=g.hero+Vector2.DOWN*side*r.exit
		if not room.has_point(escape): continue
		var clear=true
		for e in g.enemies:
			if e.hp<=0: continue
			var foot=Geometry2D.get_closest_point_to_segment(e.p,g.hero,escape)
			if foot.distance_squared_to(e.p)<(e.r+r.clearance)**2:
				clear=false
				break
		if clear: return side
	return 0

func _hammer_site(g,room,side):
	var r=rules.hammer_shell
	if not _can_introduce(g,"beetle") or _shell_exit(g,room)==0: return null
	var axis=Vector2.RIGHT if side%2==0 else Vector2.LEFT
	for flip in 2:
		var point=g.hero+axis*r.depth
		var front=g.hero+axis*r.front
		if room.has_point(point) and _layout._free(g,point,3) and _layout._free(g,front,0): return point
		axis=-axis
	return null

func _beetle_site(g,room,guard):
	var r=rules.hammer_shell
	if not _can_introduce(g,"beetle") or g.hero.distance_to(guard.p)<r.front+_layout.rules.spacing: return null
	var point=g.hero.move_toward(guard.p,r.front)
	if not room.has_point(point) or not _layout._free(g,point,0): return null
	var side=_shell_exit(g,room)
	return {"point":point,"exit":side} if side!=0 else null

func _clear_lane(g,room,p,kind):
	# Keep reinforcements arriving during the charge behind the two sides
	# instead of directly above/below the hunter's sidestep. Retain the
	# original legal placement if neither edge can fit another body.
	var space=g.night.clash.rules.flank_distance
	if p.distance_squared_to(g.hero)>=space**2: return p
	var lane=(p.y-room.get_center().y)/(room.size.y*0.5)
	var side=0 if p.x>g.hero.x else 2
	var other=_side_site(g,room,side,lane,kind,space)
	return other if other!=null else p

func _side_site(g,room,side,lane,kind,space):
	for i in 2:
		var other=_layout._site(g,room,side,lane,0,[0,0,0],kind)
		if other!=null and other.distance_squared_to(g.hero)>=space**2 and _layout._free(g,other,kind):
			return other
		side=2-side
	return null

func _elite(g):
	var minute=floori(next_elite/rules.minute)
	var group=[rules.elite_order[minute%rules.elite_order.size()]]
	var id=_final_group(g)
	if id>=0: group=rules.final_groups[id]
	var last=id==rules.final_groups.size()-1
	var alive=0
	for e in g.enemies:
		if e.hp>0 and e.has("night_elite"): alive+=1
	var count=mini(group.size(),mini(int(rules.elite_limit)-alive,g.MOB_LIMIT-g.enemies.size()))
	if count<=0: return
	# The king only needs one slot. If entry fails, keep the seeded pair.
	if id==rules.king.group and g.night.king.enter_hunt(g): return
	var state=g.encounter_rng.state
	_seed(g,40000+int(next_elite))
	var side=_rng.randi_range(0,3)
	var room=g.FIELD.grow(-32)
	var pair=[]
	if last and count>=2 and group[0]==1 and group[1]==3:
		pair=g.night.clash.sites(g,_layout,room,side)
	var charger=null
	for i in count:
		var kind=int(group[i])
		var lane=_rng.randf_range(-0.7,0.7)
		var row=_layout.rules.formations.cross[i]
		var volley=kind==3 and float(minute) in rules.escort.minutes
		var p=_guard_site(g,room,side) if volley else null
		var lead=kind==3 and minute==rules.hammer_shell.minute and not volley
		if lead: p=_hammer_site(g,room,side)
		lead=lead and p!=null
		if i<pair.size(): p=pair[i]
		if p==null: p=_layout._site(g,room,side,lane,0.0,row,kind)
		if p==null: p=_layout._site(g,room,side,lane,0.0,row,0)
		if p==null: continue
		if i>=2 and not pair.is_empty(): p=_clear_lane(g,room,p,kind)
		var e=g.spawn(kind,p)
		e.night_elite=true
		e.hp=rules.elite_hp[kind]*health_scale(g)
		e.maxhp=e.hp
		e.r=roundi(e.r*rules.elite_size)
		e.speed*=rules.elite_speed*_speed(g)
		if kind==3:
			if volley: e.volley_guard=true
			if lead: e.shell_due=true
			e.slam=Vector2.ZERO
			e.escort_due=true
			e.hammer_hint=g.elapsed+rules.hammer.hint
		if not pair.is_empty():
			if i==0: charger=e
			if i==1: g.night.clash.begin(g,charger,e)
		g.fx("ring",p,g.GOLD,0.45,e.r+18)
	g.encounter_rng.state=state
	g.play_fx("raise")

func tick(g,dt):
	if not g.night.active or g.elapsed>=g.night.rules.duration: return
	var previous=g.elapsed-minf(dt,g.glade.rules.flank)-EPS
	if next_panther<previous: next_panther=_next_panther(g,previous)
	if next_elite<previous: next_elite=_next_elite(g,previous)
	if g.elapsed+EPS>=next_panther:
		_panther(g)
		next_panther=_next_panther(g,next_panther+1.0)
	if g.elapsed+EPS>=next_elite:
		_elite(g)
		next_elite=_next_elite(g,next_elite+EPS)

# Only the next scheduled pack can supply escorts. A cancelled hammer
# leaves that pack on its ordinary schedule.
func _escort(g):
	for e in g.enemies:
		if e.hp>0 and e.get("escort_due",false):
			e.erase("escort_due")
			if e.pattern==0 and e.windup<=0: return e
	return null

func _flank_site(g,room,guard,index):
	var r=rules.hammer
	var axis=g.hero.direction_to(guard.p)
	var side=axis.orthogonal()
	if guard.has("shell_exit"):
		if side.y*guard.shell_exit>0: side=-side
	elif side.dot(g.CENTER-guard.p)<0: side=-side
	var depth=maxf(r.approach,g.hero.distance_to(guard.p)-r.lead)
	var p=g.hero+axis*depth+side*r.flank_offsets[index]
	p=p.clamp(room.position,room.end)
	if p.distance_squared_to(g.hero)<_layout.rules.safe**2 or not _layout._free(g,p,0): return null
	return p

func _support_site(g,room,guard,offsets):
	var axis=g.hero.direction_to(guard.p)
	var side=axis.orthogonal()
	if side.dot(g.CENTER-guard.p)<0: side=-side
	for offset in offsets:
		var p=(g.hero+axis*rules.escort.depth+side*offset).clamp(room.position,room.end)
		if p.distance_squared_to(g.hero)<_layout.rules.safe**2: continue
		if _layout._free(g,p,0): return p
	return null

func _can_introduce(g,id):
	var total=0
	for e in g.enemies:
		if e.hp<=0 or not e.has("species"): continue
		if e.species==id: return false
		total+=1
	return total<g.night.creatures.rules.limit

# Enter behind the farther patch. Try the other end if the lane is full.
func _mouse_site(g,room):
	if not g.glade.active: return null
	var patches=g.glade.patches
	var far=0 if g.hero.distance_squared_to(patches[0])>=g.hero.distance_squared_to(patches[1]) else 1
	for i in [far,1-far]:
		var axis=patches[1-i].direction_to(patches[i])
		for gap in g.night.creatures.by_id.mouse.approach:
			var p=patches[i]+axis*gap
			if not room.has_point(p) or p.distance_squared_to(g.hero)<_layout.rules.safe**2: continue
			if _layout._free(g,p,0): return p
	return null

# At the centre, a straight line through both plants would light the
# wrong one first. Offset the line within the hunter's real hit circle.
func _ember_site(g,room):
	if not g.glade.active or g.live_decoy()!=null or g.grass_wire.left>0: return {}
	if g.glade.phase in ["flank","track","lock","rush"]: return {}
	var r=rules.ember_intro
	var patches=g.glade.patches
	var radius=g.glade.rules.radius
	var near=0 if g.hero.distance_squared_to(patches[0])<=g.hero.distance_squared_to(patches[1]) else 1
	for i in [near,1-near]:
		if g.grass_fire[i]>0 or g.grass.rest[i]>0: continue
		var plant=patches[i]
		var gap=g.hero.distance_to(plant)
		if gap<=radius+g.SHOT_HIT_RADIUS or gap>rules.spider_intro.walk: continue
		for angle in r.angles:
			var axis=g.hero.direction_to(plant).rotated(deg_to_rad(angle))
			var offset=axis.orthogonal()*signf(angle)*r.aim_offset
			var aim=g.hero+offset
			var end=aim+axis*axis.dot(plant-aim)
			if offset.length()>=g.SHOT_HIT_RADIUS or end.distance_to(plant)>=radius: continue
			for depth in r.depths:
				var p=aim-axis*depth
				if depth<_layout.rules.safe or not room.has_point(p) or not _layout._free(g,p,2): continue
				var other=patches[1-i]
				if Geometry2D.get_closest_point_to_segment(other,p,end).distance_to(other)<=radius: continue
				return {"point":p,"axis":axis}
	return {}

# Prefer a lit plant within walking distance. Keep the nearer one as
# fallback if existing enemies block the approach to the fire.
func _spider_sites(g,room):
	if not g.glade.active: return {}
	var patches=g.glade.patches
	var index=0 if g.hero.distance_squared_to(patches[0])<=g.hero.distance_squared_to(patches[1]) else 1
	if g.grass_fire[index]<=0 and g.grass_fire[1-index]>0:
		var lit=_spider_at(g,room,1-index)
		if not lit.is_empty(): return lit
	return _spider_at(g,room,index)

func _spider_at(g,room,index):
	var r=rules.spider_intro
	var plant=g.glade.patches[index]
	if g.hero.distance_to(plant)>r.walk: return {}
	var side=1 if index==0 else -1
	var runner=g.hero-Vector2.RIGHT*(side*r.runner)
	if r.runner<_layout.rules.safe or not room.has_point(runner) or not _layout._free(g,runner,0): return {}
	for offset in r.offsets:
		var p=plant+Vector2(offset[0],offset[1])*side
		if not room.has_point(p) or p.distance_to(g.hero)<_layout.rules.safe: continue
		if p.distance_to(runner)<_layout.rules.spacing or not _layout._free(g,p,0): continue
		return {"patch":index,"points":[p,runner]}
	return {}

# A short lead lets the spider land first. The two runners then converge
# on the hunter's old position as the hunter retreats down the lane.
func _web_sites(g,room):
	var r=rules.web_intro
	var spider=g.night.creatures.by_id.spider
	if not g.glade.active or g.glade.phase in ["flank","track","lock","rush"]: return []
	if next_panther-g.elapsed<=spider.delay+spider.windup+spider.duration: return []
	if not _can_introduce(g,"spider") or g.live_decoy()!=null: return []
	if 2*r.spread<_layout.rules.spacing: return []
	var patches=g.glade.patches
	var wire=g.grass_wire
	if wire.left>0 and g.hero.distance_to(Geometry2D.get_closest_point_to_segment(g.hero,patches[0],patches[1]))<=wire.rules.width: return []
	for i in patches.size():
		var radius=g.glade.rules.frost_radius if g.grass.frost[i]>0 else g.glade.rules.radius
		if g.hero.distance_to(patches[i])<=radius: return []
	for side in [1,-1]:
		var exit_point=g.hero-Vector2.RIGHT*side*r.exit
		if not room.has_point(exit_point): continue
		var clear=true
		for e in g.enemies:
			if e.hp<=0: continue
			var near=Geometry2D.get_closest_point_to_segment(e.p,g.hero,exit_point)
			# A free path now can be blocked by the time the cue appears.
			# Allow for approaching bodies throughout the warning and leap.
			var closing=e.speed*(spider.delay+spider.windup+spider.duration) if e.k!=2 and (e.p.x-g.hero.x)*side<0 else 0.0
			if e.p.distance_squared_to(near)<(r.clearance+e.r+closing)**2:
				clear=false
				break
		if not clear: continue
		for lane in r.lanes:
			var front=Vector2(side*lane[0],lane[2])
			if front.length()<_layout.rules.safe or front.length()>spider.reach or lane[1]-lane[0]<_layout.rules.spacing: continue
			var rear=g.hero+Vector2(side*lane[1],lane[2])
			var points=[g.hero+front,rear+Vector2.UP*r.spread,rear+Vector2.DOWN*r.spread]
			clear=true
			for p in points:
				if not room.has_point(p) or not _layout._free(g,p,0):
					clear=false
					break
			if clear: return points
	return []

# Give the first healer a wounded companion and leave the middle of
# their link open. The third runner follows from behind or to one side.
func _lantern_sites(g,room):
	var r=rules.lantern_intro
	var gap=2*r.spread
	if gap>g.night.creatures.by_id.lantern.reach or gap<_layout.rules.spacing: return {}
	if r.depth**2+r.spread**2<_layout.rules.safe**2 or r.runner<_layout.rules.safe: return {}
	var directions=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]
	for index in directions.size():
		var axis=directions[index]
		var center=g.hero+axis*r.depth
		var side=axis.orthogonal()
		var points=[center+side*r.spread,center-side*r.spread]
		var clear=true
		for p in points:
			if not room.has_point(p) or not _layout._free(g,p,0):
				clear=false
				break
		if not clear: continue
		for e in g.enemies:
			if e.hp<=0 or (e.p-g.hero).dot(axis)<=0: continue
			var near=Geometry2D.get_closest_point_to_segment(e.p,g.hero,center)
			if e.p.distance_squared_to(near)<(r.clearance+e.r)**2:
				clear=false
				break
		if not clear: continue
		for direction in [-axis,side,-side]:
			var p=(g.hero+direction*r.runner).clamp(room.position,room.end)
			if p.distance_squared_to(g.hero)<_layout.rules.safe**2 or not _layout._free(g,p,0): continue
			points.append(p)
			return {"points":points,"hint":r.hints[index]}
	return {}

# Keep the arrow clear up to the intended interaction. The healer's
# beam can have cover behind it; the fox needs the full flight path.
func _archer_sites(g,room,r,fox):
	if not g.glade.active or g.glade.phase in ["flank","track","lock","rush"]: return []
	if not room.grow(-r.wall).has_point(g.hero): return []
	if fox:
		if minf(r.rear-r.front,r.archer-r.rear)<_layout.rules.spacing: return []
	else:
		if not _can_introduce(g,"lantern"): return []
		if r.spread*2>g.night.creatures.by_id.lantern.reach or r.archer-r.depth<_layout.rules.spacing: return []
	for signum in [1,-1]:
		for angle in r.angles:
			var axis=Vector2.RIGHT.rotated(deg_to_rad(angle))*signum
			var center=g.hero if fox else g.hero+axis*r.depth
			var side=axis.orthogonal()
			var archer=g.hero+axis*r.archer
			var points=[g.hero+axis*r.front,g.hero+axis*r.rear,archer] if fox else [center+side*r.spread,center-side*r.spread,archer]
			var clear=true
			for p in points:
				if not room.has_point(p) or p.distance_squared_to(g.hero)<_layout.rules.safe**2 or not _layout._free(g,p,0):
					clear=false
					break
			if not clear: continue
			for patch in g.glade.patches:
				var near=Geometry2D.get_closest_point_to_segment(patch,center,archer)
				if patch.distance_squared_to(near)<=g.glade.rules.radius**2:
					clear=false
					break
			if not clear: continue
			for offset in [side,-side]:
				var exit_point=g.hero+offset*r.exit
				if not room.has_point(exit_point): continue
				var open=true
				for e in g.enemies:
					if e.hp<=0: continue
					var near=Geometry2D.get_closest_point_to_segment(e.p,g.hero,exit_point)
					if e.p.distance_squared_to(near)<(r.clearance+e.r)**2:
						open=false
						break
				if open: return points
	return []

func _room_for_pair(g,first,second):
	var creatures=g.night.creatures
	var slots=int(creatures.rules.limit)
	var a=int(creatures.by_id[first].cap)
	var b=int(creatures.by_id[second].cap)
	for e in g.enemies:
		if e.hp<=0 or not e.has("species"): continue
		slots-=1
		if e.species==first: a-=1
		if e.species==second: b-=1
	return slots>=2 and a>=(2 if first==second else 1) and b>=1

# The first rush is horizontal. Leave a walkable sidestep, then aim the
# diagonal rush across that exit. Never squeeze in just half the formation.
func _double_charge_sites(g,room):
	var r=rules.double_charge
	if not room.grow(-r.wall).has_point(g.hero): return []
	if g.glade.phase in ["flank","track","lock","rush"]: return []
	for vertical in [1,-1]:
		var exit_point=g.hero+Vector2.UP*vertical*r.exit
		if not room.has_point(exit_point): continue
		var clear=true
		for e in g.enemies:
			if e.hp<=0: continue
			var near=Geometry2D.get_closest_point_to_segment(e.p,g.hero,exit_point)
			if e.p.distance_squared_to(near)<(r.clearance+e.r)**2:
				clear=false
				break
		if not clear: continue
		for side in [1,-1]:
			var points=[]
			for offset in r.offsets:
				var p=g.hero+Vector2(side*offset[0],vertical*offset[1])
				if not room.has_point(p) or p.distance_squared_to(g.hero)<_layout.rules.safe**2: break
				if not _layout._free(g,p,0): break
				points.append(p)
			if points.size()==3: return points
	return []

# Keep the second volley horizontal so a vertical sidestep still works.
# Near a wall the opener can use a diagonal, even from the inside corner.
func _moth_sites(g,room):
	var r=rules.moth_pair
	if not _room_for_pair(g,"moth","moth"): return []
	var y=clampf(g.hero.y,room.position.y,room.end.y-1)
	for side in [1,-1]:
		var second=null
		for depth in r.depths:
			var p=Vector2(g.hero.x+side*depth,y)
			if depth<_layout.rules.safe or not room.has_point(p): continue
			if _layout._free(g,p,0):
				second=p
				break
		if second==null: continue
		for offset in r.offsets:
			for dy in [1,-1]:
				var first=Vector2(g.hero.x-side*offset[0],y+dy*offset[1])
				if not room.has_point(first) or first.distance_squared_to(g.hero)<_layout.rules.safe**2: continue
				if first.distance_squared_to(second)<_layout.rules.spacing**2: continue
				if _layout._free(g,first,0): return [first,second]
	return []

# Aim across the hunter, leaving both sides of the line open. Never
# squeeze either spawn against a wall or spend just half the pair.
func _bat_sites(g,room):
	var r=rules.bat_pair
	if not _room_for_pair(g,"bat","beetle"): return []
	if minf(r.bat_depth,r.beetle_depth)<_layout.rules.safe: return []
	for side in [1,-1]:
		for angle in r.angles:
			var axis=Vector2.RIGHT.rotated(deg_to_rad(angle))*side
			var shield=g.hero+axis*r.beetle_depth
			var bat=g.hero-axis*r.bat_depth
			if not room.has_point(shield) or not room.has_point(bat): continue
			if _layout._free(g,shield,0) and _layout._free(g,bat,0): return [shield,bat]
	return []

# The faster bomb catches up with the shield just as its fuse starts.
# Place all three or leave the original formation intact.
func _shell_sites(g,room,side,lane):
	var r=rules.shell_pair
	if not _room_for_pair(g,"beetle","bomb"): return []
	if minf(r.beetle_depth,r.bomb_depth)<_layout.rules.safe: return []
	var column=(g.hero.x-room.get_center().x)/(room.size.x*0.5)
	for edge in [side,2-side]:
		var axis=Vector2.RIGHT if edge==0 else Vector2.LEFT
		var beetle=g.hero+axis*r.beetle_depth
		if not room.has_point(beetle) or not _layout._free(g,beetle,0): continue
		for angle in r.angles:
			var bomb=g.hero+axis.rotated(deg_to_rad(angle))*r.bomb_depth
			if not room.has_point(bomb) or not _layout._free(g,bomb,0): continue
			# Use an adjacent edge for the runner if the hunter hugs a wall.
			for entry in [2-edge,1,3]:
				var runner=_layout._site(g,room,entry,lane if entry%2==0 else column,0,[0,0,0],0)
				if runner==null or not _layout._free(g,runner,0): continue
				var gap=runner-g.hero
				if axis.dot(gap)<=0 or absf(gap.x)<absf(gap.y): return [beetle,bomb,runner]
	return []

# The bat flies beside one runner. The bomb overtakes two runners as
# its fuse starts. The reaver and the oracle throw from behind three.
# Keep the vertical exit clear, shifting the rank together near a wall.
func _guarded_sites(g,room,r,count,prefer_left=false):
	var gap=r.spread if count==4 else 2*r.spread
	if r.lead<_layout.rules.safe or r.depth-r.lead<_layout.rules.spacing or gap<_layout.rules.spacing: return {}
	var y=clampf(g.hero.y,room.position.y+r.spread,room.end.y-r.spread-1)
	# Prefer the less crowded half so the previous pack cannot hide the cast.
	var pressure=0
	for foe in g.enemies:
		if g.night.hammer.ordinary_runner(foe): pressure+=signi(roundi(foe.p.x-g.hero.x))
	var preferred=-1 if prefer_left or pressure>0 else 1
	for side in [preferred,-preferred]:
		var rear=Vector2(g.hero.x+side*r.depth,y)
		var front=Vector2(g.hero.x+side*r.lead,y)
		var points=[rear,front+Vector2.UP*r.spread]
		if count>=3: points.append(front+Vector2.DOWN*r.spread)
		if count==4: points.append(front)
		var clear=true
		for p in points:
			if not room.has_point(p) or not _layout._free(g,p,0):
				clear=false
				break
		if clear: return {"points":points}
	return {}

func _recruit_archer(g,guard):
	var axis=g.hero.direction_to(guard.p)
	var best=rules.escort.reuse**2
	var candidate=null
	for e in g.enemies:
		if e.k!=2 or e.hp<=0 or e.windup>0 or e.charge>0: continue
		if e.has("night_elite") or e.has("volley_guard") or (e.p-g.hero).dot(axis)<=0: continue
		var d=e.p.distance_squared_to(guard.p)
		if d>best: continue
		best=d
		candidate=e
	if candidate!=null: g.night.crossfire.assign(g,candidate,guard)

# Hold each rank's origin between its two batches. Recheck the live hunter
# position so moving towards a formation never spawns a body on the player.
func _rank_site(g,room,index,slot):
	var r=rules.pincer
	var axis=0 if index<2 else 1
	var across=1-axis
	var signum=1 if _anchor[axis]<=g.CENTER[axis] else -1
	var p=_anchor
	p[axis]=clampf(_anchor[axis]+signum*r.depth[axis],room.position[axis],room.end[axis])
	var margin=r.spacing*2
	var middle=clampf(_anchor[across],room.position[across]+margin,room.end[across]-margin)
	var line=middle+r.spacing*r.rows[index][slot]
	for shift in _layout.rules.alternates:
		p[across]=clampf(line+shift,room.position[across],room.end[across])
		if p.distance_squared_to(g.hero)>=_layout.rules.safe**2 and _layout._free(g,p,0): return p
	return null

func pincer_active(g) -> bool:
	var r=rules.pincer
	var t=g.elapsed+EPS-r.minute*rules.minute
	return t>=r.offsets[0] and t<r.rest

func pincer_hint(g):
	var r=rules.pincer
	var t=g.elapsed-r.minute*rules.minute
	if t<r.offsets[0]-r.intro or t>=r.resume: return ""
	if t<r.offsets[2]: return "追兵排成一线 · 绕到队尾，沿着一排打"
	if t<r.offsets[4]: return "侧面也来追兵了 · 从两队之间穿出去"
	if t>=r.rest: return "增援暂歇 · 留意残敌，趁机捡蓝晶"
	return ""

func pack(g,reaver_from_left=false):
	if not g.night.active or g.elapsed>=g.night.rules.duration: return
	if g.elapsed-_due>rules.minute/_profile(_minute).packs:
		_seek_pack(g)
	if g.elapsed+EPS<_due: return
	var row=_profile(_minute)
	var escort=_escort(g)
	var flank_index=0
	var pattern=_layout.rules.rounds[int(row.pattern)]
	var count=mini(int(row.counts[_batch%row.counts.size()]),g.MOB_LIMIT-int(rules.reserved)-g.enemies.size())
	# Advance skipped packs on the same clock. No catch-up burst or extra
	# specialists after the king leaves, even on an early kill.
	var king=g.night.king.active
	if count<=0 or king_lead(g) or (king and _batch%int(rules.king.stride)!=0):
		_advance(g)
		return
	if king:
		count=1
		escort=null
	var state=g.encounter_rng.state
	_seed(g,_minute*1000+_batch)
	# The pack just before the final elite can arrive at the sidestep
	# during the rush. Route that pack to the flanks as well.
	var last=g.night.rules.duration-rules.minute+rules.final_offsets.back()
	var flank=g.night.clash.active() or (_due<last and last-_due<=g.night.clash.rules.flank_lead)
	var room=g.FIELD.grow(-_layout.rules.inset)
	var formation=_layout.rules.formations[pattern.formation]
	var side=int(pattern.sides[_batch%pattern.sides.size()])
	var lane=pattern.lanes[_batch%pattern.lanes.size()]
	var jitter=_rng.randf_range(-_layout.rules.jitter,_layout.rules.jitter)
	# Centre the opening pair on the hunter's row. Keep the same two
	# slots, edge search, spawn clearance and seeded enemy rolls.
	if _minute==0 and _batch==0:
		lane=0.0
		jitter=g.hero.y-room.get_center().y
	var scale=health_scale(g)
	var speed=_speed(g)
	_alive.fill(0)
	for e in g.enemies:
		if e.hp>0 and e.k>0 and e.k<g.BOSS: _alive[e.k]+=1
	var previous=_pack_at(row,_batch-1) if _batch>0 else _minute*rules.minute
	var r=rules.pincer
	var index=_batch-int(r.first)
	var rank=_minute==r.minute and index>=0 and index<r.rows.size()
	if rank and (index%2==0 or _anchor==Vector2.ZERO): _anchor=g.hero
	var species="" if king or escort!=null or rank else g.night.creatures.choose(g,_minute,_batch,previous,_due)
	var mouse_site=null
	if species=="mouse":
		mouse_site=_mouse_site(g,room)
		if mouse_site==null: species=""
	var debut={}
	if species=="bat" and count==2 and previous<g.night.creatures.by_id.bat.start:
		debut=_guarded_sites(g,room,rules.bat_intro,count)
	elif species=="spider" and count==2 and previous<g.night.creatures.by_id.spider.start:
		debut=_spider_sites(g,room)
	elif species=="lantern" and count==3 and previous<g.night.creatures.by_id.lantern.start:
		debut=_lantern_sites(g,room)
	elif species=="bomb" and count==3 and previous<g.night.creatures.by_id.bomb.start:
		debut=_guarded_sites(g,room,rules.bomb_intro,count)
	elif species=="reaver" and count==4 and previous<g.night.creatures.by_id.reaver.start:
		debut=_guarded_sites(g,room,rules.reaver_intro,count,reaver_from_left)
	elif species=="mantis" and count==3 and previous<g.night.creatures.by_id.mantis.start:
		debut=_guarded_sites(g,room,rules.mantis_intro,count)
	elif species=="oracle" and count==4 and previous<g.night.creatures.by_id.oracle.start:
		debut=_guarded_sites(g,room,rules.oracle_intro,count)
	var wings=rules.moth_pair
	var web=rules.web_intro
	var web_sites=[]
	var pair=rules.bat_pair
	var duo=rules.double_charge
	var arrow=rules.arrow_cut
	var lane_rule=rules.fox_lane
	var fox_lane=_minute==lane_rule.minute and _batch==lane_rule.batch
	var arrow_sites=[]
	var duo_sites=[]
	var bat_sites=[]
	var wing_sites=[]
	var opener=null
	var plain_flank=false
	var ember={}
	if escort==null and not king:
		if _minute==web.minute and _batch==web.batch:
			species=""
			if count==3: web_sites=_web_sites(g,room)
		if count==3 and species.is_empty() and _alive[2]<pattern.caps[1]:
			if fox_lane: arrow_sites=_archer_sites(g,room,lane_rule,true)
			elif _minute==arrow.minute and _batch==arrow.batch: arrow_sites=_archer_sites(g,room,arrow,false)
		if _minute==duo.minute and _batch==duo.batch and count==3 and species.is_empty() and _alive[1]==0 and pattern.caps[0]>=2:
			duo_sites=_double_charge_sites(g,room)
		if _minute==rules.ember_intro.minute and _batch==rules.ember_intro.batch and count==2 and species.is_empty() and _alive[2]<pattern.caps[1]:
			ember=_ember_site(g,room)
		if _minute==pair.minute and _batch==pair.batch and count==2:
			bat_sites=_bat_sites(g,room)
		if _minute==wings.minute and _batch==wings.batch and count==2:
			wing_sites=_moth_sites(g,room)
		# Adjacent packs retain their bodies and timing. Approach from
		# the flanks without aiming an extra charge or arrow at the gap.
		for intro in [duo,arrow,web,wings,pair,rules.hammer_shell,rules.bomb_intro,rules.reaver_intro,rules.mantis_intro,rules.oracle_intro]:
			if _minute!=intro.minute or _batch==intro.batch or absi(_batch-int(intro.batch))>intro.clear_batches: continue
			plain_flank=true
			flank=true
			species=""
			break
	var shell=rules.shell_pair
	var sites=[]
	if _minute==shell.minute and escort==null:
		if _batch==shell.batch and count==3:
			sites=_shell_sites(g,room,side,lane)
		# Move the adjacent specialists into this pack without changing the
		# body count, the next spawn time or the future formation cursor.
		if absi(_batch-int(shell.batch))<=shell.clear_batches: species=""
	# Spend at most two slots and leave a runner in front. A blocked site
	# or a full class falls back to the same ordinary runner, never a retry.
	var volley=escort!=null and escort.get("volley_guard",false)
	var beetle=_beetle_site(g,room,escort) if escort!=null and escort.get("shell_due",false) else null
	var archer=volley and count>=2 and _alive[2]<pattern.caps[1]
	if volley and not archer: _recruit_archer(g,escort)
	var armored=false
	for i in count:
		var kind=0 if plain_flank else int(pattern.kinds[(_cursor+i)%pattern.kinds.size()])
		# Move batch 20's charge to join batch 23's own charge. Keep
		# the donor's two bodies and all subsequent pattern cursors.
		if kind==1 and _minute==duo.minute and _batch==duo.donor: kind=0
		# This minute has just one archer slot. Keep batch 12's body
		# but leave that slot free for the archer already in batch 15.
		if kind==2 and _minute==arrow.minute and _batch==arrow.reserve_archer: kind=0
		if kind==2 and _minute==lane_rule.minute and _batch==lane_rule.reserve_archer: kind=0
		# Move the previous pack's archer here instead of adding a fourth
		# shooter or letting three survivors crowd out the lesson.
		if kind==2 and _minute==rules.ember_intro.minute and _batch+1==rules.ember_intro.batch: kind=0
		if (kind==3 and armored) or (kind>0 and _alive[kind]>=pattern.caps[kind-1]): kind=0
		var point=null
		if beetle!=null:
			kind=0
			if i==0: point=beetle.point
		elif not web_sites.is_empty():
			kind=0
			point=web_sites[i]
		elif not arrow_sites.is_empty():
			kind=2 if i==2 else 0
			point=arrow_sites[i]
		elif not duo_sites.is_empty():
			kind=1 if i<2 else 0
			point=duo_sites[i]
		elif i==0 and not ember.is_empty():
			kind=2
			point=ember.point
		elif i==0 and mouse_site!=null:
			kind=0
			point=mouse_site
		elif not bat_sites.is_empty():
			kind=0
			point=bat_sites[i]
		elif not wing_sites.is_empty():
			kind=0
			point=wing_sites[i]
		elif not debut.is_empty():
			kind=0
			point=debut.points[i]
		elif not sites.is_empty():
			kind=0
			point=sites[i]
		elif king:
			kind=0
			var edge=2*(floori(float(_batch)/rules.king.stride)%2)
			point=_side_site(g,room,edge,lane,kind,rules.king.flank_distance)
			if point==null: continue
		elif rank:
			kind=0
			point=_rank_site(g,room,index,i)
		elif volley:
			kind=0
			if i==0 and archer:
				point=_support_site(g,room,escort,rules.escort.archer)
				if point!=null: kind=2
				else: _recruit_archer(g,escort)
			elif i==1 and count>=3 and _can_introduce(g,"lantern"):
				point=_support_site(g,room,escort,rules.escort.lantern)
				if point!=null and point.distance_to(escort.p)<=g.night.creatures.by_id.lantern.reach:
					species="lantern"
				else: point=null
		if point==null and kind==0 and escort!=null and flank_index<rules.hammer.flank_offsets.size():
			point=_flank_site(g,room,escort,flank_index)
			flank_index+=1
		if point==null: point=_layout._site(g,room,side,lane,jitter,formation[i],kind)
		if point==null and kind!=0:
			kind=0
			point=_layout._site(g,room,side,lane,jitter,formation[i],kind)
		if point==null: continue
		if flank: point=_clear_lane(g,room,point,kind)
		var e=g.spawn(kind,point)
		if volley and kind==2: g.night.crossfire.assign(g,e,escort)
		e.hp*=scale*(r.health if rank else 1.0)
		e.maxhp=e.hp
		e.speed*=speed
		if rank:
			e.rank_until=g.elapsed+r.mark
			e.wing=index>=2
		if beetle!=null and i==0:
			g.night.creatures.assign(g,e,"beetle",scale*rules.hammer_shell.health,speed)
			e.hammer_beetle=true
			escort.hammer_hint=g.elapsed+rules.hammer.hint
			escort.shell_guard=true
			escort.shell_exit=beetle.exit
			escort.cd=rules.hammer_shell.delay
		elif not web_sites.is_empty():
			e.web_intro=true
			if i==0:
				g.night.creatures.assign(g,e,"spider",scale*web.health,speed)
				var jump=g.night.creatures.by_id.spider
				e.web_lesson=g.elapsed+e.cd+jump.windup+jump.duration
				g.night.creatures.hint="等红圈亮起 · 再退开"
				g.night.creatures.until=g.elapsed+e.cd
		elif fox_lane and not arrow_sites.is_empty():
			e.fox_lane=true
			if kind==2:
				var bait=g.live_decoy()
				var target=bait.p if bait!=null else g.hero
				g.start_warning(e,e.p.direction_to(target),bait!=null,target)
		elif not arrow_sites.is_empty():
			if i==0:
				g.night.creatures.assign(g,e,"lantern",scale*arrow.health,speed)
				e.arrow_lamp=true
				e.heal_duration=arrow.duration
			elif i==1:
				e.arrow_patient=true
				e.maxhp*=arrow.patient_health
				e.hp=e.maxhp*arrow.remaining
				e.bound_until=g.elapsed+g.night.creatures.by_id.lantern.delay+arrow.duration+arrow.recovery
			else:
				e.arrow_archer=true
				e.cd=arrow.aim_delay
		elif not duo_sites.is_empty() and i<2:
			e.duo_order=i+1
			e.duo_at=g.elapsed+(duo.delay if i==1 else 0.0)
			if i==0:
				var bait=g.live_decoy()
				var target=bait.p if bait!=null else g.hero
				g.start_warning(e,e.p.direction_to(target),bait!=null,target)
		elif i==0 and not ember.is_empty():
			e.ember_intro=true
			e.hp*=rules.ember_intro.health
			e.maxhp=e.hp
			g.start_warning(e,ember.axis)
			e.windup=rules.ember_intro.windup
		elif not bat_sites.is_empty():
			var id="beetle" if i==0 else "bat"
			g.night.creatures.assign(g,e,id,scale*pair[id+"_health"],speed)
			e.bat_pair=true
			if i==0: e.brace_by=g.elapsed+pair.max_approach
			else: e.pair_turn=pair.turn
		elif not wing_sites.is_empty():
			g.night.creatures.assign(g,e,"moth",scale*wings.health,speed)
			e.cd=0.0
			if i==0: opener=e
			else: g.night.creatures.wings.begin(g,opener,e)
		elif not debut.is_empty() and species=="lantern":
			var intro=rules.lantern_intro
			if i==0:
				g.night.creatures.assign(g,e,"lantern",scale*intro.health,speed)
				e.lantern_intro=true
				e.cd=intro.delay
				g.night.creatures.hint=debut.hint
				g.night.creatures.until=g.elapsed+intro.delay
			elif i==1:
				# Leave a clear path through the first half of the cast.
				# Both targets remain vulnerable the whole time.
				e.lantern_patient=true
				e.maxhp*=intro.patient_health
				e.hp=e.maxhp*intro.remaining
				e.bound_until=g.elapsed+intro.patient_rest
		elif not debut.is_empty() and species in ["bat","bomb","reaver","mantis","oracle"]:
			if i==0:
				var health=scale*rules[species+"_intro"].get("health",1.0)
				g.night.creatures.assign(g,e,species,health,speed)
				e[species+"_intro"]=true
		elif not sites.is_empty() and i<2:
			g.night.creatures.assign(g,e,"beetle" if i==0 else "bomb",scale*shell.beetle_health if i==0 else scale,speed)
			e.shell_pair=true
		elif not species.is_empty() and kind==0:
			var health=scale if debut.is_empty() else scale*rules.spider_intro.health
			g.night.creatures.assign(g,e,species,health,speed)
			if not debut.is_empty():
				e.spider_intro=true
				e.intro_patch=debut.patch
				e.cd=rules.spider_intro.delay
				g.night.creatures.hint=rules.spider_intro.hints[debut.patch]
				g.night.creatures.until=g.elapsed+e.cd
			species=""
		_alive[kind]+=1
		if kind==3: armored=true
	if not bat_sites.is_empty():
		g.night.creatures.hint=pair.hint
		g.night.creatures.until=g.elapsed+g.night.creatures.rules.hint_seconds
	elif not sites.is_empty():
		g.night.creatures.hint=shell.hint
		g.night.creatures.until=g.elapsed+g.night.creatures.rules.hint_seconds
	g.encounter_rng.state=state
	_advance(g)
