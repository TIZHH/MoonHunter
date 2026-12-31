extends RefCounted

# Solo opening enemies use runner slots. Every timer belongs to the actual
# body, so a death or restart cannot transfer a charge or armor to its peers.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_swarm.json"))

func setup(g,e,role:String,at=-1.0):
	var r=rules[role]
	e.open_role=role
	e.hp=lerpf(r.health[0],r.health[1],clampf((g.elapsed if at<0 else at)/rules.growth,0.0,1.0))
	e.maxhp=e.hp
	e.r=int(r.radius)
	e.speed=r.speed
	e.dir=e.p.direction_to(g.hero)
	e.cd=r.get("delay",0.0)
	e.windup=0.0
	e.windup_total=r.get("windup",0.0)
	e.charge=0.0
	e.sprint_end=e.p
	e.struck=false
	e.rest=0.0
	e.plates=int(r.get("plates",0))
	e.crack=0.0
	e.next_plate=-INF

func absorb(g,e,amount,direct,_origin) -> float:
	if e.plates<=0 or amount<=0 or e.hp<=0: return amount
	var r=rules.ward
	# Multiple barrels and pellets arriving together remove one plate.
	# A heavy direct hit removes two. Splash damage cannot trigger a break.
	if direct and g.elapsed>=e.next_plate:
		e.next_plate=g.elapsed+r.merge
		e.plates=maxi(0,e.plates-(2 if amount>=r.heavy else 1))
		e.crack=r.crack_flash
		if e.plates==0:
			e.windup=0.0
			e.charge=0.0
			e.rest=r.break_time
			# The shared damage function applies weakness once, including
			# to the shot which broke the last plate.
			e.weak=maxf(e.weak,e.rest)
			g.fx("ring",e.p,g.MINT,0.25,e.r+16)
			g.play_fx("crack")
			return amount
		g.play_fx("click")
	return amount*r.factor

func _can_lock(g,e,r) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if g.night.director.next_panther-g.elapsed<=r.windup+(r.reach+r.overshoot)/r.sprint: return false
	# Stagger telegraphs in a group instead of making three enemies fire
	# along identical lanes or across a hammer's exit at the same instant.
	for other in g.enemies:
		if other.hp<=0 or is_same(other,e): continue
		if other.windup>0 or other.charge>0: return false
	return true

func _windup(g,e,r,distance):
	e.windup=r.windup
	e.push=Vector2.ZERO
	e.struck=false
	# Clip along the locked ray, not along a second vector towards a wall.
	var reach=distance+r.overshoot
	for i in 2:
		if is_zero_approx(e.dir[i]): continue
		var edge=g.FIELD.end[i] if e.dir[i]>0 else g.FIELD.position[i]
		reach=minf(reach,(edge-e.p[i])/e.dir[i])
	e.sprint_end=e.p+e.dir*reach
	g.play_fx("warning")

func _sprint(g,e,r,dt):
	var from=e.p
	e.p=e.p.move_toward(e.sprint_end,r.sprint*dt)
	e.charge=e.p.distance_to(e.sprint_end)
	if not e.struck and g.elapsed>=e.get("contact_after",0.0):
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,from,e.p)
		if foot.distance_squared_to(g.hero)<(e.r+g.PLAYER_RADIUS)**2:
			e.struck=true
			g.hurt(r.impact,-e.dir)
	if e.charge<=0:
		e.rest=r.recovery
		e.cd=r.cooldown
		if not e.struck: e.weak=maxf(e.weak,e.rest)

func tick(g,e,dt):
	var r=rules[e.open_role]
	e.hurt=maxf(0,e.hurt-dt)
	e.weak=maxf(0,e.weak-dt)
	e.crack=maxf(0,e.crack-dt)
	if e.windup>0 or e.charge>0:
		e.push=Vector2.ZERO
		if e.windup>0:
			e.windup=maxf(0,e.windup-dt)
			if e.windup<=0:
				e.charge=e.p.distance_to(e.sprint_end)
				g.play_fx("dash")
		else: _sprint(g,e,r,dt)
		return
	if e.push.length_squared()>0.1:
		var shift=e.push*minf(1,dt*24)
		e.p=g.bound(e.p+shift)
		e.push-=shift
	if e.has("surge") and g.night.director.surge.scatter_step(g,e,dt): return
	if e.rest>0:
		e.rest=maxf(0,e.rest-dt)
		return
	if e.get("bound_until",0)>g.elapsed: return
	e.cd=maxf(0,e.cd-dt)
	var distance=e.p.distance_to(g.hero)
	e.dir=e.p.direction_to(g.hero)
	var can_sprint=e.open_role=="rage" or e.plates>0
	if can_sprint and e.cd<=0 and distance<=r.reach and distance>e.r+g.PLAYER_RADIUS:
		if _can_lock(g,e,r):
			_windup(g,e,r,distance)
			return
	var speed=e.speed
	if g.elapsed<g.night.web.until: speed=g.night.web.slow(g,e,speed)
	e.p=e.p.move_toward(g.hero,speed*dt)
	if e.p.distance_to(g.hero)<e.r+g.PLAYER_RADIUS:
		if g.elapsed>=e.get("contact_after",0.0):
			g.hurt(r.get("contact","触碰敌人"),-e.dir)
		e.p=g.bound(e.p-e.dir*14)
