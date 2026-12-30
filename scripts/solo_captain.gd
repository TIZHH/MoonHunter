extends RefCounted

# Each turn is anchored to the ground when the red circle appears. Even a
# hunter who has kited to the opposite edge gets the full warning to leave it.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_captain.json"))
const EPS=0.00001
const FIELDS=["hp","p","dir","cap_state","cap_left","cap_span","cap_from","cap_target","cap_flash"]

func setup(g,e):
	e.open_role="captain"
	e.night_elite=true
	e.r=int(rules.body)
	e.hp=rules.hp
	e.maxhp=e.hp
	e.p=g.bound(e.p)
	e.dir=e.p.direction_to(g.hero) if e.p!=g.hero else Vector2.RIGHT
	e.cap_from=e.p
	e.cap_target=e.p
	e.cap_radius=rules.hammer.radius
	e.cap_angle=deg_to_rad(rules.shield.degrees)
	e.cap_warning=rules.hammer.warning+rules.hammer.leap
	e.cap_flash=0.0
	# The shared gold guard's single opening slam does not apply here.
	e.pattern=1
	_march(e)

func _enter(e,state,span):
	e.cap_state=state
	e.cap_span=span
	e.cap_left=span
	e.windup=0.0

func _march(e):
	var row=rules.pursuit if e.hp<=rules.pursuit.fraction*e.maxhp else rules.march
	e.speed=row.speed
	_enter(e,"march",row.time)

func absorb(g,e,amount,direct,origin) -> float:
	if e.cap_state=="open": return amount*rules.open.damage
	if not direct: return amount
	# Physical arrows and shells carry their own incoming direction. A
	# returning moon arrow can strike the back of a forward-facing shield.
	var facing=e.dir.dot(e.p.direction_to(g.hero if origin==null else origin))
	var edge=cos(e.cap_angle)
	if facing<=-edge: return amount*rules.shield.back
	if facing<edge: return amount
	if e.hurt<=0:
		g.fx("ring",e.p+e.dir*e.r,g.GOLD,0.12,10)
	return amount*rules.shield.front

func _lock(g,e):
	e.cap_from=e.p
	e.cap_target=g.hero
	_enter(e,"warn",rules.hammer.warning)
	e.windup=e.cap_warning
	g.play_fx("raise")

func _strike(g,e):
	var point=e.cap_target
	e.p=point
	_enter(e,"open",rules.open.time)
	e.cap_flash=rules.hammer.flash
	g.play_fx("thud")
	g.burst(point,g.GOLD,12)
	if not g.subtle: g.impact_time=maxf(g.impact_time,rules.hammer.impact)
	if point.distance_squared_to(g.hero)<=e.cap_radius**2:
		g.hurt("首领重锤",point-g.hero)
	# Only the pursuing foot soldiers are vulnerable to friendly fire.
	# Leave specialists, other elites and the hunter's reward targets alone.
	for other in g.enemies:
		if other.hp<=0 or other.k!=0 or other.has("species") or other.get("night_elite",false): continue
		if other.has("panther") or other.has("retired_panther"): continue
		if other.get("open_role","") not in ["","runner","pup","rage"]: continue
		if point.distance_squared_to(other.p)>e.cap_radius**2: continue
		g.damage(other,rules.hammer.runner_damage,false)
		if other.hp>0:
			var outward=point.direction_to(other.p) if point!=other.p else e.dir
			other.push=outward*rules.hammer.runner_push

func tick(g,e,dt):
	if e.hp<=0: return
	if g.elapsed>=rules.leave_at:
		# Never use the death path here: retreat pays neither XP nor a star.
		e.hp=0
		e.windup=0.0
		g.burst(e.p,g.PALE,8)
		return
	e.hurt=maxf(0,e.hurt-dt)
	e.push=Vector2.ZERO
	e.cap_flash=maxf(0,e.cap_flash-dt)
	e.cap_left=maxf(0,e.cap_left-dt)
	match e.cap_state:
		"march":
			var to=g.hero-e.p
			if not to.is_zero_approx():
				e.dir=Vector2.from_angle(rotate_toward(e.dir.angle(),to.angle(),rules.shield.turn*dt))
			e.p=g.bound(e.p+e.dir*minf(e.speed*dt,to.length()))
			if e.cap_span-e.cap_left>=rules.march.contact_grace and e.p.distance_squared_to(g.hero)<(e.r+g.PLAYER_RADIUS)**2:
				g.hurt("触碰敌人",e.p-g.hero)
			if e.cap_left<=EPS: _lock(g,e)
		"warn":
			e.windup=e.cap_left+rules.hammer.leap
			if e.cap_left<=EPS:
				_enter(e,"leap",rules.hammer.leap)
				e.windup=e.cap_left
		"leap":
			e.windup=e.cap_left
			e.p=e.cap_from.lerp(e.cap_target,1-e.cap_left/e.cap_span)
			if e.cap_left<=EPS: _strike(g,e)
		"open":
			# No contact damage while the guard is down. The shotgun can
			# approach without taking an invisible hit after a clean dodge.
			if e.cap_left<=EPS: _march(e)

func snapshot(g,e) -> Dictionary:
	if e==null or e.hp<=0 or e.get("open_role","")!="captain": return {}
	var d={}
	for key in FIELDS: d[key]=e[key]
	# Body separation can nudge a guard slightly through the field edge.
	d.p=g.bound(d.p)
	return d

func _number(value,minimum,maximum):
	return (value is float or value is int) and is_finite(value) and value>=minimum and value<=maximum

func valid(g,d) -> bool:
	if not d is Dictionary: return false
	if d.is_empty(): return true
	if not d.has_all(FIELDS) or d.size()!=FIELDS.size(): return false
	if not _number(d.hp,0,rules.hp) or d.hp==0: return false
	for key in ["p","cap_from","cap_target"]:
		if not d[key] is Vector2 or not d[key].is_finite() or d[key]!=g.bound(d[key]): return false
	if not d.dir is Vector2 or not d.dir.is_finite() or not d.dir.is_normalized(): return false
	if not _number(d.cap_flash,0,rules.hammer.flash): return false
	if not _number(d.cap_span,EPS,rules.leave_at) or not _number(d.cap_left,0,d.cap_span): return false
	match d.cap_state:
		"march": return d.cap_span in [rules.march.time,rules.pursuit.time]
		"warn": return d.cap_span==rules.hammer.warning
		"leap": return d.cap_span==rules.hammer.leap
		"open": return d.cap_span==rules.open.time
	return false

func restore(g,d):
	if not valid(g,d) or d.is_empty() or g.elapsed>=rules.leave_at: return null
	var state=g.encounter_rng.state
	var e=g.spawn(3,d.p)
	g.encounter_rng.state=state
	setup(g,e)
	for key in FIELDS: e[key]=d[key]
	if e.cap_state=="march":
		e.speed=rules.pursuit.speed if e.cap_span==rules.pursuit.time else rules.march.speed
	elif e.cap_state=="warn":
		e.windup=e.cap_left+rules.hammer.leap
	elif e.cap_state=="leap":
		e.windup=e.cap_left
	return e
