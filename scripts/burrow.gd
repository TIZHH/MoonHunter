extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/burrow.json"))
var active=false
var attempted=false
var foe=null
var p=Vector2.ZERO
var dir=Vector2.RIGHT
var radius:float=rules.radius
var phase="idle"
var hint=""
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var aligned=false
var dragged=false
var forced=false
var sealed=false
var owner=-1
var tracking_time=0.0

func begin(enabled:bool):
	if foe!=null: foe.hp=0
	foe=null
	active=enabled
	attempted=false
	p=Vector2.ZERO
	dir=Vector2.RIGHT
	lured=false
	aligned=false
	dragged=false
	forced=false
	sealed=false
	owner=-1
	tracking_time=0.0
	_enter("idle",0.0,"")

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func _target(g):
	var bait=g.live_decoy()
	lured=bait!=null
	return bait.p if lured else g.hero

func _start(g):
	attempted=true
	var target=_target(g)
	var side=1 if target.x<=g.CENTER.x else -1
	p=g.bound(target+Vector2(side*rules.start_distance,0))
	dir=p.direction_to(target)
	_enter("track",g.star.rules.track,"")
	_track(g,0.0)
	g.fx("ring",p,g.GOLD,0.22,29)

func _same_star(g):
	return g.star.index==int(rules.event_index)+1

func _track(g,dt):
	var target=_target(g)
	if not p.is_equal_approx(target): dir=p.direction_to(target)
	p=p.move_toward(target,rules.track_speed*dt)
	tracking_time+=dt
	var following=_same_star(g) and g.star.phase=="track"
	var locked=_same_star(g) and g.star.phase=="lock"
	# A frozen caster can delay the ambush briefly. A dead or absent one
	# never prevents the ridge from telegraphing its own eruption.
	var usual=g.star.rules.track
	var deadline=usual+rules.extra_wait
	if following: duration=clampf(tracking_time+g.star.left,usual,deadline)
	else: duration=usual
	left=maxf(0.0,duration-tracking_time)
	progress=1.0-left/duration
	if locked or left<=0.000001:
		_enter("lock",g.star.rules.lock+rules.after_star,"")
		_alignment(g)
		g.fx("ring",p,g.GOLD,0.2,31)
		if not locked: g.play_fx("warning")
		return
	aligned=following and p.distance_squared_to(g.star.p)<=g.star.radius*g.star.radius
	if not following: hint="沙脊追踪 · 停住后离开"
	elif lured: hint="假身引沙 · 让落星砸中沙脊"
	elif aligned: hint="沙脊已入圈 · 变红后离开"
	else: hint="等沙脊进星圈 · 变红后离开"

func star_first(g):
	return phase=="lock" and g.star.phase=="lock" and g.star.left<=left+0.000001

func seal(g):
	if phase!="lock" or aligned or sealed: return
	sealed=true
	_alignment(g)
	g.fx("ring",p,g.HUES[g.CROW],0.25,radius)
	g.play_fx("crack")

func _alignment(g):
	aligned=star_first(g) and p.distance_squared_to(g.star.p)<=g.star.radius*g.star.radius
	if aligned: hint="沙脊已入圈 · 离开红圈"
	elif sealed: hint="裂地已冰封 · 离开红圈" if g.star.phase=="lock" else "裂地已冰封 · 破土无伤"
	elif g.star.phase=="lock": hint="沙脊停住 · 避开红圈和紫圈"
	else: hint="即将破土 · 离开紫圈"

func drag(g,landing) -> bool:
	if not active or not star_first(g) or dragged: return false
	var old=p
	p=g.bound(landing)
	if old!=p: dir=old.direction_to(p)
	dragged=true
	_alignment(g)
	g.fx("bolt",old,g.MINT,0.19,1,p)
	g.fx("ring",p,g.MINT,0.23,33)
	g.fx("note",p+Vector2.UP*30,g.MINT,0.56,0,Vector2.ZERO,0,0,"聚风卷沙")
	return true

func strike(g,center,reach,mask) -> bool:
	if not active or phase!="lock" or p.distance_squared_to(center)>reach*reach: return false
	return _surface(g,true,mask)

func _surface(g,by_star,mask) -> bool:
	if g.enemies.size()>=g.MOB_LIMIT:
		aligned=false
		_enter("idle",0.0,"")
		g.fx("ring",p,g.GOLD,0.16,24)
		return false
	# No underground enemy or target exists before this point. A guaranteed
	# star hit uses its own damage, outside the six normal impact slots.
	var state=g.encounter_rng.state
	foe=g.spawn(0,p)
	g.encounter_rng.state=state
	foe.burrow=true
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.r=int(rules.enemy_radius)
	foe.dir=dir
	foe.speed=rules.speed
	forced=by_star
	aligned=false
	lured=false
	if by_star:
		owner=mask if mask>=0 else g.current()
		_enter("stun",rules.stun,"落星震出沙潜兽 · 趁易伤追击")
		g.fx("pulse",p,g.MINT,0.27,52)
		g.fx("note",p+Vector2.UP*58,g.MINT,0.68,0,Vector2.ZERO,0,0,"震出沙潜兽")
		g.burst(p,g.MINT,8)
		g.play_fx("crack")
		g.impact_time=maxf(g.impact_time,0.05)
		g.damage(foe,rules.damage,false,owner)
		if foe!=null and foe.hp>0: foe.weak=maxf(foe.weak,rules.stun)
	else:
		_enter("rest",rules.rest,"破土收势 · 趁机反击")
		if sealed:
			g.chill(foe,3)
			g.fx("pulse",p,g.HUES[g.CROW],0.25,radius)
			hint="冰封破土 · 趁机反击"
			return true
		g.fx("pulse",p,g.GOLD,0.25,radius)
		g.burst(p,g.GOLD,8)
		g.play_fx("thud")
		if g.dash<=0 and g.invul<=0 and p.distance_squared_to(g.hero)<=radius*radius:
			g.hurt(rules.source,p-g.hero)
	return true

func tick(g,dt):
	if not active or not g.star.active: return
	if not attempted:
		if g.elapsed>=g.star.rules.events[int(rules.event_index)][0]: _start(g)
		return
	if phase=="track":
		_track(g,dt)
	elif phase=="lock":
		left=maxf(0.0,left-dt)
		_alignment(g)
		progress=1.0-left/duration
		if left<=0.000001: _surface(g,false,-1)
	elif foe!=null:
		p=foe.p
		if foe.hp<=0: defeat(g,foe)

func enemy(g,e,dt) -> bool:
	if not is_same(e,foe) or e.hp<=0: return false
	p=e.p
	if phase=="chase":
		var target=_target(g)
		if not p.is_equal_approx(target): dir=p.direction_to(target)
		e.dir=dir
		return false
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left<=0.000001: _enter("chase",0.0,"")
	return true

func defeat(_g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	lured=false
	_enter("idle",0.0,"")
