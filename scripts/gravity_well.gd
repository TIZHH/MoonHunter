extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/gravity_well.json"))
var active=false
var phase="idle"
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var source=Vector2.ZERO
var p=Vector2.ZERO
var members=[]
var lured=false
var hits=0
var hint=""
var notice=""
var notice_left=0.0
var _picked=[]

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _report(message):
	notice=message
	notice_left=rules.notice

func _remove(i):
	var e=members[i]
	members.remove_at(i)
	e.erase("orbiting")
	e.erase("well_slot")
	return e

func _prune():
	for i in range(members.size()-1,-1,-1):
		if members[i].hp<=0 and not members[i].has("star_core"): _remove(i)

func _close(until_time):
	while not members.is_empty():
		var e=_remove(members.size()-1)
		if e.hp>0 and until_time>0:
			e.bound_until=maxf(e.get("bound_until",0.0),until_time)
	if foe!=null:
		foe.erase("astrologer")
		if foe.hp>0: foe.hp=0
		foe=null
	_picked.clear()
	lured=false
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_close(0.0)
	active=enabled
	index=0
	source=Vector2.ZERO
	p=Vector2.ZERO
	hits=0
	notice=""
	notice_left=0.0

func defeat(g,e):
	if e==null or e.hp>0: return
	if is_same(e,foe):
		_close(g.elapsed+rules.recovery)
		_report("引星师倒下 · 引星井消散")
		g.fx("interrupt",source,g.MINT,0.25)
		g.play_fx("crack")
	elif e.has("orbiting"):
		# The dead actor leaves the enemy list normally. Keep its existing
		# slot as a single-use star, including any frost and fire it carried.
		e.erase("orbiting")
		e.star_core=true
		if e.get("growth_ice_at",-1)==g.elapsed: e.ice=maxf(e.ice,0.01)
		g.fx("ring",e.p,g.MINT,0.26,22)

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	p=bait.p if lured else g.hero
	foe.lured=lured
	foe.dir=source.direction_to(p)
	hint="假身引井 · 引追兵入圈" if lured else "引追兵入井 · 红圈锁定后离开"

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var room=g.FIELD.grow(-rules.caster_radius)
	source=(g.hero+Vector2.RIGHT*(rules.distance if right else -rules.distance)).clamp(room.position,room.end)
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	foe.astrologer=true
	foe.r=int(rules.caster_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	# At the boundary use other spokes of the same ring, never clamped
	# spawns on top of the hunter. Ordinary pursuers keep their own stats.
	var count=0
	room=g.FIELD.grow(-g.Book.balance.enemies[0].radius)
	for angle in rules.angles:
		if count>=rules.escort_count or g.enemies.size()>=g.MOB_LIMIT: break
		var at=g.hero+Vector2.from_angle(deg_to_rad(angle))*rules.escort_distance
		if not room.has_point(at): continue
		var e=g.spawn(0,at)
		e.bound_until=g.elapsed+rules.escort_delay
		g.fx("ring",at,g.GOLD,0.21,e.r+9)
		count+=1
	g.encounter_rng.state=state
	hits=0
	_enter("track",rules.track,"")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.28,foe.r+16)
	g.play_fx("raise")

func _eligible(g,e):
	if e.hp<=0 or e.k>=g.BOSS or e.has("orbiting") or e.has("well_fired") or e.get("slung",-1)==index: return false
	if e.has("astrologer") or e.has("breed") or e.has("knot") or e.has("hare") or e.has("warded"): return false
	if e.has("standard") or e.has("salvo") or e.has("slam") or g.fixed_caster(e): return false
	return p.distance_squared_to(e.p)<=rules.radius*rules.radius

func capture(g) -> int:
	if phase not in ["pull","open"] or foe==null or foe.hp<=0: return 0
	_prune()
	var available=g.sling.remaining(self)-members.size()
	if available<=0: return 0
	# Reserve slots in order of distance to the well. One small scratch
	# array is reused throughout the pull, even when the arena is full.
	_picked.clear()
	for e in g.enemies:
		if not _eligible(g,e): continue
		var distance=p.distance_squared_to(e.p)
		var slot=_picked.size()
		while slot>0 and distance<p.distance_squared_to(_picked[slot-1].p): slot-=1
		if slot>=available: continue
		if _picked.size()>=available: _picked.pop_back()
		_picked.insert(slot,e)
	var used=0
	for e in members: used|=1<<e.well_slot
	for e in _picked:
		var slot=0
		while (used&(1<<slot))!=0: slot+=1
		used|=1<<slot
		if e.windup>0 or e.charge>0: g.interrupt_attack(e,g.MINT)
		e.well_slot=slot
		e.orbiting=true
		e.push=Vector2.ZERO
		var old=e.p
		e.p=g.bound(p+Vector2.from_angle(PI/4+TAU*slot/rules.capacity)*rules.orbit)
		members.append(e)
		g.fx("sever",old,g.MINT,0.22,6,e.p)
	var added=_picked.size()
	_picked.clear()
	if added>0: g.play_fx("pluck")
	return added

func pop_member():
	_prune()
	if members.is_empty(): return null
	return _remove(0)

func _open(g):
	_enter("open",rules.open,"井心已稳 · 手瞄井心反击")
	if g.hero.distance_squared_to(p)<=rules.core*rules.core and g.dash<=0 and g.invul<=0:
		hits=1
		g.hurt(rules.source,p-g.hero)
	g.fx("pulse",p,g.MINT,0.27,rules.core)
	g.burst(p,g.MINT,8)
	g.play_fx("thud")

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	var step=minf(left,dt)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"track":
			_aim(g)
			if left<=0:
				_enter("lock",rules.lock,"井心锁定 · 走出红圈")
				g.play_fx("warning")
		"lock":
			if left<=0:
				_enter("pull",rules.pull,"离开红心 · 追兵会被吸住")
				capture(g)
				g.fx("pull",p,g.MINT,0.28,rules.radius,p)
		"pull":
			if g.dash<=0 and p.distance_squared_to(g.hero)<=rules.radius*rules.radius:
				g.hero=g.bound(g.hero.move_toward(p,rules.speed*step))
			capture(g)
			if left<=0: _open(g)
		"open":
			_prune()
			if left<=0:
				if g.sling.flights.is_empty(): _close(g.elapsed+rules.recovery)
				else: phase="resolve"
		"resolve":
			if g.sling.flights.is_empty(): _close(g.elapsed+rules.recovery)
