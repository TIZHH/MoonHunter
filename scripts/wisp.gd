extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/wisp.json"))
var active=false
var attempted=false
var foe=null
var phase="idle"
var patch_index=-1
var home=Vector2.ZERO
var p=Vector2.ZERO
var end=Vector2.ZERO
var dir=Vector2.RIGHT
var duration=0.0
var left=0.0
var progress=0.0
var hint=""
var carrying=false
var captured=false
var pulled=false
var escaped=false
var owner=-1
var travel=0.0
var pending_shot=false
var fired=false

func begin(_g,enabled:bool):
	if foe!=null: foe.hp=0
	foe=null
	active=enabled
	attempted=false
	patch_index=-1
	home=Vector2.ZERO
	p=Vector2.ZERO
	end=Vector2.ZERO
	dir=Vector2.RIGHT
	carrying=false
	captured=false
	pulled=false
	escaped=false
	owner=-1
	travel=0.0
	pending_shot=false
	fired=false
	_enter("idle",0.0,"")

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _spawn(g):
	attempted=true
	if g.enemies.size()>=g.MOB_LIMIT: return
	# Both patches remain available for the next pounce. Prefer a lit patch,
	# with the right-hand one winning a tie without consuming a random draw.
	patch_index=0
	var best=-1
	for i in g.glade.patches.size():
		var priority=2*int(g.grass.left[i]>0)+int(g.grass.frost[i]>0)
		if priority>best:
			patch_index=i
			best=priority
	home=g.glade.patches[patch_index]
	p=home
	var exit_point=rules.exits[patch_index]
	end=g.bound(Vector2(exit_point[0],exit_point[1]))
	dir=home.direction_to(end)
	var state=g.encounter_rng.state
	foe=g.spawn(0,p)
	g.encounter_rng.state=state
	foe.wisp=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=0
	foe.dir=dir
	_enter("gather",rules.gather,"草灵采光")
	g.fx("ring",home,g.GOLD,0.26,g.glade.rules.radius)
	g.play_fx("raise")

func _in_wind(origin,radius) -> bool:
	return carrying and foe!=null and foe.hp>0 and foe.p.distance_squared_to(origin)<=radius*radius

func can_pull(g) -> bool:
	return g.card_cd<=0 and g.next_card()==g.WIND and _in_wind(g.hero,g.WIND_REACH)

func pull(g,_center,origin,radius,mask) -> bool:
	# The wind's origin defines coverage. A manual aim offset must not move
	# the landing point, and a lingering pulse remembers the casting mask.
	if not _in_wind(origin,radius): return false
	var e=foe
	pulled=true
	carrying=false
	g.fx("bolt",e.p,g.MINT,0.22,1,home)
	g.fx("ember",e.p,g.GOLD,0.2,0,home)
	e.p=home
	p=home
	g.damage(e,e.hp,false,mask)
	return true

func _fire(g):
	# An incoming bolt can already be iterating its hit buffer. Defer only
	# that nested bolt until the next step, preserving its position and owner.
	if not pending_shot or not g.post_shot.selected.is_empty(): return
	pending_shot=false
	fired=true
	g.post_shot.fire(g,p,owner)

func defeat(g,e,mask):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	# Retire the target before either area effect can cause another death.
	foe=null
	captured=true
	carrying=false
	owner=mask if mask>=0 else g.current()
	p=e.p
	var shot=g.post_shot.rules[owner]
	var result="聚风追回" if pulled else "截获萤光"
	_enter("caught",rules.feedback,"%s · %s「%s」  %s"%[result,g.MASKS[owner],shot.name,shot.tip])
	g.fx("ring",p,g.MINT,0.24,36)
	g.burst(p,g.GOLD,7)
	g.impact_time=maxf(g.impact_time,0.04)
	pending_shot=true
	_fire(g)
	g.grass.trigger(g,e,patch_index)

func _escape(g):
	# Expiry gives no kill, loot, mark explosion or fire consumption.
	foe.hp=0
	foe=null
	carrying=false
	escaped=true
	g.fx("ring",p,g.MINT,0.16,23)
	_enter("escaped",rules.feedback,"草灵逃走")

func tick(g,dt):
	if not active: return
	if pending_shot: _fire(g)
	if not attempted:
		if g.elapsed+0.000001<rules.arrival: return
		if g.elapsed>=rules.arrival+rules.gather:
			attempted=true
			return
		_spawn(g)
	if phase=="idle": return
	if foe==null:
		left=maxf(0.0,left-dt)
		progress=1.0-left/duration
		if left<=0.000001 or g.elapsed>=rules.cleanup: _enter("idle",0.0,"")
		return
	if g.elapsed+0.000001>=rules.departure:
		_escape(g)
		if g.elapsed>=rules.cleanup: _enter("idle",0.0,"")
		return
	var flight_start=rules.arrival+rules.gather
	if phase=="gather" and g.elapsed+0.000001>=flight_start:
		carrying=true
		_enter("flee",rules.departure-flight_start,"草灵携光")
		g.fx("ring",p,g.GOLD,0.23,28)
		g.play_fx("pluck")
	left=maxf(0.0,(flight_start if phase=="gather" else rules.departure)-g.elapsed)
	progress=clampf(1.0-left/duration,0,1)
	if not carrying: return
	# Ease out of the patch so the initial pull window is useful on foot.
	# Control can buy time on the path but cannot delay the hare encounter.
	if foe.ice<=0 and foe.get("bound_until",0)<=g.elapsed:
		travel=minf(progress,travel+dt*(0.72 if foe.frost>0 else 1.0)/duration)
		p=home.lerp(end,travel*travel*(2.0-travel))
		foe.p=p

func enemy(_g,e,_dt) -> bool:
	if not is_same(e,foe): return false
	e.push=Vector2.ZERO
	e.p=p
	e.dir=dir
	return true
