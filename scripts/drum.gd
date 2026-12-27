extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/drum.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var source=Vector2.ZERO
var target=Vector2.ZERO
var foe=null
var members=[]
var owner=-1
var counters=0
var hits=0
var lured=false
var hint=""
var notice=""
var notice_left=0.0
var _previous=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _report(message):
	notice=message
	notice_left=rules.notice

func _release(until_time):
	for e in members:
		e.erase("drum_runner")
		e.erase("start")
		e.erase("end")
		e.erase("stopped")
		e.lured=false
		if e.hp>0 and until_time>0:
			e.bound_until=maxf(e.get("bound_until",0.0),until_time)
	members.clear()
	lured=false

func _retire():
	if foe!=null:
		foe.erase("drummer")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_release(0.0)
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	target=Vector2.ZERO
	owner=-1
	counters=0
	hits=0
	notice=""
	notice_left=0.0
	_previous=Vector2.ZERO

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	for e in members:
		if e.hp<=0: continue
		e.lured=lured
		e.dir=e.start.direction_to(target)
		if e.dir==Vector2.ZERO: e.dir=source.direction_to(target)
		# Extend along the announced ray. Clamping X and Y independently
		# would rotate a charge at the wall and miss the locked position.
		var reach=rules.overrun
		for axis in 2:
			if is_zero_approx(e.dir[axis]): continue
			var edge=g.FIELD.end[axis] if e.dir[axis]>0 else g.FIELD.position[axis]
			reach=minf(reach,(edge-target[axis])/e.dir[axis])
		e.end=target+e.dir*maxf(0,reach)

func _spawn(g):
	var count=mini(int(rules.limit),g.MOB_LIMIT-g.enemies.size()-1)
	if count<1: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var side=Vector2.RIGHT if right else Vector2.LEFT
	var room=g.FIELD.grow(-rules.radius)
	source=(g.hero+side*rules.distance).clamp(room.position,room.end)
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	foe.drummer=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.dir=-side
	var center=g.hero+side*rules.runner_distance
	var span=(count-1)*rules.spacing*0.5
	center.y=clampf(center.y,g.FIELD.position.y+span+rules.runner_radius,g.FIELD.end.y-span-rules.runner_radius)
	for i in count:
		var e=g.spawn(0,center+Vector2.DOWN*(i*rules.spacing-span))
		e.drum_runner=true
		e.r=int(rules.runner_radius)
		e.hp=rules.runner_hp
		e.maxhp=e.hp
		e.start=e.p
		e.stopped=false
		members.append(e)
	g.encounter_rng.state=state
	owner=-1
	hits=0
	_enter("raise",rules.raise,"按住左键打中战鼓手 · 夺拍反击")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.28,foe.r+14)
	g.play_fx("raise")

func _waiting() -> bool:
	return phase=="raise" or phase=="lock"

func defeat(g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	foe=null
	if not _waiting() or owner>=0: return
	_release(g.elapsed+rules.recovery)
	_retire()
	_report("战鼓手倒下 · 冲锋中断")
	g.fx("interrupt",source,g.MINT,0.27)
	g.play_fx("crack")

func has_runners():
	for e in members:
		if e.hp>0: return true
	return false

func steal(g,partner:int) -> bool:
	if not _waiting() or owner>=0 or foe==null or foe.hp<=0 or partner not in g.pair or not has_runners(): return false
	owner=partner
	counters+=1
	hint=g.MASKS[owner]+"夺拍 · 按 E 提前落槌"
	g.fx("ring",source,g.MINT,0.26,foe.r+24)
	g.burst(source,g.MINT,6)
	g.play_fx("ready")
	return true

func cast(g) -> bool:
	if owner<0 or not _waiting(): return false
	# Commit before the reserve can kill the drummer. Keep the announced
	# paths intact for the entire beat, then return survivors to normal AI.
	_enter("flash",rules.flash,"")
	_report(g.MASKS[owner]+"落槌 · 冲锋中断")
	g.drum_beat.fire(g,self)
	_release(g.elapsed+rules.recovery)
	return true

func _stopped(g,e) -> bool:
	return e.ice>0 or e.get("bound_until",0.0)>g.elapsed

# A runner frozen past the downbeat will stay in place. A short freeze
# which thaws before the lock expires must not hide a live charge.
func will_stop(g,e):
	if phase=="rush": return e.stopped or _stopped(g,e)
	var delay=left+(rules.lock if phase=="raise" else 0.0)
	return e.ice>delay or e.get("bound_until",0.0)>g.elapsed+delay

func _rush(g,previous):
	for e in members:
		if e.hp<=0 or e.stopped: continue
		if _stopped(g,e):
			e.stopped=true
			continue
		var old=e.p
		e.p=e.start.lerp(e.end,progress)
		if hits>0 or g.invul>0 or g.dash>0: continue
		# Sweep in hunter-relative space, including a moving hunter and a
		# whole charge completed within a single simulation step.
		var a=old-previous
		var b=e.p-g.hero
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if foot.length_squared()<=(e.r+g.PLAYER_RADIUS)**2:
			hits=1
			g.hurt(rules.source,-e.dir)
	if left<=0:
		_release(g.elapsed+rules.recovery)
		_enter("flash",rules.flash,"")

func tick(g,dt):
	if not active: return
	var previous=_previous
	_previous=g.hero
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
	if _waiting() and not has_runners():
		_release(0.0)
		_enter("flash",rules.flash,"")
		_report("冲锋队已清空")
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"raise":
			_aim(g)
			if left<=0:
				_enter("lock",rules.lock,hint if owner>=0 else "红线锁定 · 横移或手瞄夺拍")
				if owner<0: g.play_fx("warning")
		"lock":
			if left>0 or cast(g): return
			_enter("rush",rules.rush,"避开冲锋")
			for e in members: e.stopped=_stopped(g,e)
			g.fx("ring",source,g.RED,0.24,52)
			g.play_fx("thud")
		"rush": _rush(g,previous)
		"flash":
			if left<=0: _retire()
