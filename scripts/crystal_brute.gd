extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/crystal_brute.json"))
var active=false
var attempted=false
var foe=null
var phase="idle"
var hint=""
var broken=false
var owner=-1
var lured=false
var hit=false
var start=Vector2.ZERO
var end=Vector2.ZERO
var width=0.0
var left=0.0
var duration=0.0
var progress=0.0

func begin(enabled:bool):
	if foe!=null: foe.hp=0
	foe=null
	active=enabled
	attempted=false
	broken=false
	owner=-1
	hit=false
	lured=false
	width=0.0
	start=Vector2.ZERO
	end=Vector2.ZERO
	_enter("idle",0.0,"")

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func tick(g,_dt):
	if not active or not g.cave.active: return
	if attempted:
		if phase=="guard" and g.cave.phase in ["idle","rest","stun"]:
			hint="晶甲兽正面减伤 · 绕到青弧后攻击"
		return
	var event=g.cave.rules.events[int(rules.event_index)]
	if g.elapsed<event[0]: return
	attempted=true
	if g.enemies.size()>=g.MOB_LIMIT: return
	# Derive the midpoint from the same source used by the cave's warning.
	var bat=g.CENTER+Vector2(event[1],event[2])
	start=g.cave.pillar.lerp(bat,rules.lane_fraction)
	end=start
	var state=g.encounter_rng.state
	foe=g.spawn(0,start)
	g.encounter_rng.state=state
	foe.crystal=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=rules.speed
	foe.dir=start.direction_to(g.cave.pillar)
	width=foe.r+g.PLAYER_RADIUS
	_enter("guard",rules.guard,"引声撞柱 · 回声能碎晶甲")
	g.fx("ring",start,g.GOLD,0.28,width)
	g.play_fx("raise")

func anchored(e) -> bool:
	return phase=="guard" and not broken and is_same(e,foe)

func _intact(e) -> bool:
	return active and not broken and foe!=null and is_same(e,foe) and e.hp>0

func _break_armor(g,mask,message):
	broken=true
	owner=mask if mask>=0 else g.current()
	foe.weak=maxf(foe.weak,rules.stun)
	foe.push=Vector2.ZERO
	lured=false
	foe.lured=false
	_enter("stun",rules.stun,"晶甲已碎 · 趁易伤追击")
	g.fx("pulse",foe.p,g.MINT,0.27,62)
	# Leave room for the pincer and ice-shatter feedback on the target.
	var at=foe.p+Vector2.DOWN*(136 if foe.p.y<190 else -38)
	g.fx("note",at,g.GOLD,0.69,0,Vector2.ZERO,0,0,message)
	g.burst(foe.p,g.MINT,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.05)

func intercept(g,e,amount,mask,origin=null) -> float:
	# Only a weapon hit has a facing. Burning and other indirect damage
	# cannot open the shell by looking up the hunter's current position.
	if amount<=0 or origin==null or not _intact(e): return amount
	if e.p.direction_to(origin).dot(e.dir)<rules.front_dot:
		_break_armor(g,mask,"背击碎甲")
		return amount
	if e.hurt<=0:
		g.fx("ring",e.p+e.dir*e.r,g.GOLD,0.13,13)
	return amount*rules.front_multiplier

func echo(g,e,mask) -> bool:
	if not _intact(e): return false
	_break_armor(g,mask,"回声碎甲")
	return true

func dash(g,from_point,to_point) -> bool:
	if not _intact(foe): return false
	# Cross the armour's diameter from front to back, using the actual
	# bounded step. Starting behind it or merely grazing the flank won't do.
	var before=(from_point-foe.p).dot(foe.dir)
	var after=(to_point-foe.p).dot(foe.dir)
	if before<0 or after>=0: return false
	var crossing=from_point.lerp(to_point,before/(before-after))
	if crossing.distance_squared_to(foe.p)>foe.r*foe.r: return false
	_break_armor(g,g.current(),"穿身碎甲")
	return true

func defeat(_g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	lured=false
	_enter("idle",0.0,"")

func _rest(e):
	lured=false
	e.lured=false
	_enter("rest",rules.rest,"" if broken else "收势露背 · 绕后普攻碎甲")

func interrupt(g,e,color) -> bool:
	if not is_same(e,foe): return false
	if phase=="lock" or phase=="rush":
		_rest(e)
		g.fx("interrupt",e.p,color,0.34)
	return true

func _lock(g,e):
	start=e.p
	hit=false
	var reach=rules.reach
	for axis in 2:
		if absf(e.dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if e.dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-start[axis])/e.dir[axis])
	end=start+e.dir*maxf(0,reach)
	_enter("lock",rules.lock,"扑击锁定 · 侧移" if broken else "扑击锁定 · 冲刺穿身碎甲")
	g.play_fx("warning")

func enemy(g,e,dt,lure):
	if not is_same(e,foe) or e.hp<=0: return
	if phase!="stun" and (e.ice>0 or e.get("bound_until",0)>g.elapsed): return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration if duration>0 else 1.0
	match phase:
		"guard","stun","rest":
			if phase=="guard":
				e.p=start
				e.push=Vector2.ZERO
			if left<=0.000001:
				_enter("chase",rules.chase,"" if broken else "正面减伤 · 绕后普攻或冲刺穿身")
		"chase":
			lured=lure!=null
			e.lured=lured
			var target=lure if lured else g.hero
			if not target.is_equal_approx(e.p): e.dir=e.p.direction_to(target)
			var distance=e.p.distance_to(target)
			var speed=e.speed*(0.72 if e.frost>0 else 1.0)
			e.p+=e.dir*minf(maxf(0,distance-width),speed*dt)
			if left<=0.000001 or (distance<=rules.lock_range and duration-left>=rules.chase_min):
				_lock(g,e)
		"lock":
			e.p=start
			e.push=Vector2.ZERO
			if left<=0.000001:
				_enter("rush",rules.rush,"晶甲兽扑击 · 避开冲撞路线")
				g.play_fx("dash")
		"rush":
			var old=e.p
			e.p=start.lerp(end,progress)
			e.push=Vector2.ZERO
			var foot=old if old==e.p else Geometry2D.get_closest_point_to_segment(g.hero,old,e.p)
			if not hit and foot.distance_squared_to(g.hero)<=width*width:
				hit=true
				if g.dash<=0 and g.invul<=0: g.hurt(rules.source,-e.dir)
			if left<=0.000001:
				g.fx("ring",e.p,g.GOLD,0.15,width)
				_rest(e)
