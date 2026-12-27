extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/moon_maw.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var members=[]
var source=Vector2.ZERO
var p=Vector2.ZERO
var rays:Array[Vector2]=[]
var eaten=0
var notice=""
var notice_left=0.0
var lured=false
var hint=""

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _report(message):
	notice=message
	notice_left=rules.notice

func _detach(i):
	var e=members[i]
	members.remove_at(i)
	e.erase("maw_food")
	e.erase("maw_start")
	e.erase("maw_end")
	e.erase("maw_slot")
	return e

func release(g,e) -> bool:
	for i in members.size():
		if not is_same(e,members[i]): continue
		_detach(i)
		if e.hp>0: e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+rules.release)
		return true
	return false

func _retire():
	while not members.is_empty(): _detach(members.size()-1)
	if foe!=null:
		foe.erase("maw_beast")
		if foe.hp>0: foe.hp=0
		foe=null
	rays.clear()
	lured=false
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	p=Vector2.ZERO
	eaten=0
	notice=""
	notice_left=0.0

func defeat(g,e):
	if e==null or e.hp>0: return
	if is_same(e,foe):
		var interrupted=phase=="draw" and left>0
		var aiming=phase=="lock"
		while not members.is_empty(): release(g,members.back())
		_retire()
		if interrupted: _report("吞月兽倒下 · 吞食中断")
		elif aiming: _report("吞月兽倒下 · 喷吐中断")
		else: _report("吞月兽倒下")
		g.fx("interrupt",source,g.MINT,0.27)
		g.play_fx("crack")
	elif e.has("maw_food"): release(g,e)

func _pick(g,slot):
	var best=null
	var distance=rules.search*rules.search
	for e in g.enemies:
		if e.hp<=0 or e.k!=0 or e.has("maw_food") or e.has("maw_beast"): continue
		if e.has("breed") or e.has("hare") or e.has("knot") or e.has("standard") or g.fixed_caster(e): continue
		var d=slot.distance_squared_to(e.p)
		if d>distance or (d==distance and best!=null): continue
		best=e
		distance=d
	return best

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	p=bait.p if lured else g.hero
	foe.lured=lured
	if p!=source: foe.dir=source.direction_to(p)

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var side=1 if right else -1
	var room=g.FIELD.grow(-rules.radius)
	source=(g.hero+Vector2.RIGHT*side*rules.distance).clamp(room.position,room.end)
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	foe.maw_beast=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.dir=Vector2.LEFT*side
	var pattern=rules.formations[index-1]
	var ends=rules.mouth if index==1 else rules.fan
	var spread=0.0
	for xy in pattern: spread=maxf(spread,absf(xy[1]))
	var y=clampf(source.y,room.position.y+spread,room.end.y-spread)
	for i in pattern.size():
		var slot=Vector2(g.hero.x+side*pattern[i][0],y+pattern[i][1])
		var e=_pick(g,slot)
		if e==null:
			if g.enemies.size()>=g.MOB_LIMIT: continue
			e=g.spawn(0,slot)
		e.maw_food=true
		e.maw_start=e.p
		e.maw_slot=slot
		e.maw_end=g.bound(source+Vector2(side*ends[i][0],ends[i][1]))
		e.push=Vector2.ZERO
		members.append(e)
		g.fx("ring",e.p,g.GOLD,0.19,e.r+10)
	g.encounter_rng.state=state
	eaten=0
	_enter("draw",rules.draw,"击杀或救下追兵 · 减少喷吐")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.27,foe.r+18)
	g.play_fx("raise")

func _meal(g):
	# Detach before callbacks: feast may release this body, and backlash
	# may kill the beast. Swallowed enemies never enter the kill pipeline.
	while not members.is_empty():
		var e=_detach(0)
		if e.hp<=0: continue
		if g.feast.consume(g,e):
			e.hp=0
			eaten+=1
			g.fx("ember",e.p,g.GOLD,0.18,0,source)
	g.feast.after_meal(g)
	if foe==null: return
	if foe.hp<=0:
		defeat(g,foe)
		return
	if eaten==0:
		foe.weak=maxf(foe.weak,rules.recover)
		_enter("recover",rules.recover,"扑空 · 吞月兽易伤")
		g.fx("interrupt",source,g.MINT,0.25)
		g.play_fx("crack")
		return
	var count=int(rules.counts[eaten])
	for i in count:
		rays.append(foe.dir.rotated((i-(count-1)*0.5)*rules.spread)*rules.speed)
	_enter("lock",rules.lock,"喷吐锁定 · 避开红线")
	g.play_fx("warning")

func _draw_food(g):
	_aim(g)
	# Nearby pursuers ease onto the announced formation before the last
	# approach. Preserve their original HP, ailments and recovery timers.
	var align=clampf((duration-left)/rules.align,0.0,1.0)
	for i in range(members.size()-1,-1,-1):
		var e=members[i]
		if e.hp<=0:
			_detach(i)
			continue
		var line=e.maw_start.lerp(e.maw_slot,align)
		e.p=line.lerp(e.maw_end,progress)
		e.push=Vector2.ZERO
	if left<=0: _meal(g)

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_spawn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"draw": _draw_food(g)
		"lock":
			if left>0: return
			for velocity in rays:
				g.projectile(source,velocity)
				g.shots.back().maw_spit=true
			g.fx("ring",source,g.RED,0.24,foe.r+18)
			g.play_fx("boom")
			_enter("recover",rules.recover,"吞月兽收势")
		"recover":
			if left<=0: _retire()
