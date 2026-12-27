extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/moon_shoal.json"))
var active=false
var index=0
var phase="idle"
var duration=0.0
var left=0.0
var progress=0.0
var target=Vector2.ZERO
var lured=false
var hits=0
var notice=""
var notice_left=0.0
var hint=""
var fish=[]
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

func _clear_fish():
	for f in fish: f.hidden=false
	fish.clear()

func begin(enabled:bool):
	_clear_fish()
	active=enabled
	index=0
	target=Vector2.ZERO
	lured=false
	hits=0
	notice=""
	notice_left=0.0
	_previous=Vector2.ZERO
	_enter("idle",0.0,"")

func _aim(g,dt):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	for i in fish.size():
		var f=fish[i]
		if not f.hidden: continue
		var distance=f.p.distance_to(target)
		if distance>rules.approach:
			f.p=f.p.move_toward(target,minf(dt*rules.speed,distance-rules.approach))
		if f.p!=target: f.dir=f.p.direction_to(target)
		f.from=f.p
		# Clipping the extension rather than the endpoint keeps even a
		# diagonal leap in line with its advertised target near a wall.
		var length=rules.overrun+i*rules.spacing
		for axis in 2:
			if is_zero_approx(f.dir[axis]): continue
			var edge=g.FIELD.end[axis] if f.dir[axis]>0 else g.FIELD.position[axis]
			length=minf(length,(edge-target[axis])/f.dir[axis])
		f.to=g.bound(target+f.dir*maxf(0.0,length))
	hint="假身引扑 · 手瞄波纹可挑出潜鳍兽" if lured else "左键打水纹 · 挑出潜鳍兽"

func _spawn(g):
	_clear_fish()
	hits=0
	var count=g.MOB_LIMIT-g.enemies.size()
	if count<=0: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var pattern=rules.formations[index-1]
	# Shift a fan vertically as one unit at the bank. The opening line
	# stays horizontal for the same piercing shot on either side.
	var spread=0.0
	for offset in pattern: spread=maxf(spread,absf(offset[1]))
	var y=clampf(g.hero.y,g.FIELD.position.y+spread,g.FIELD.end.y-spread)
	for offset in pattern:
		if fish.size()>=count: break
		var dx=offset[0] if right else -offset[0]
		var at=Vector2(g.hero.x+dx,y+offset[1])
		if at.x<g.FIELD.position.x or at.x>g.FIELD.end.x: at.x=g.hero.x-dx
		fish.append({"p":at,"from":at,"to":g.hero,"dir":at.direction_to(g.hero),"hidden":true})
		g.fx("ring",at,g.GOLD,0.29,rules.radius+7)
	_enter("stalk",rules.stalk,"")
	_aim(g,0.0)
	g.play_fx("raise")

func _surface(g,f,early):
	# Only a surfaced beast becomes a real enemy. Preserve the encounter
	# RNG for normal waves, whether a shot catches one, two or no ripples.
	f.hidden=false
	if g.enemies.size()>=g.MOB_LIMIT: return null
	var state=g.encounter_rng.state
	var e=g.spawn(0,f.p)
	g.encounter_rng.state=state
	e.finfish=true
	e.r=int(rules.body_radius)
	e.dir=f.dir
	e.hp=rules.hp
	e.maxhp=rules.hp
	e.bound_until=g.elapsed+(rules.stun if early else rules.recovery)
	if early: e.weak=rules.weak
	g.fx("ring",e.p,g.MINT if early else g.WHITE,0.24,rules.radius+6)
	return e

func reveal(g,f,owner:int):
	if phase not in ["stalk","lock"] or owner<0 or owner>=g.HUES.size(): return null
	if f==null or not f.hidden or g.enemies.size()>=g.MOB_LIMIT: return null
	var found=false
	for candidate in fish:
		if is_same(candidate,f):
			found=true
			break
	if not found: return null
	var e=_surface(g,f,true)
	g.burst(e.p,g.HUES[owner],6)
	g.fx("interrupt",e.p,g.MINT,0.24)
	g.play_fx("pluck")
	# A piercing shot may still be traversing this array on the last hit.
	# Keep its inactive records intact until the next scheduled wave.
	for other in fish:
		if other.hidden: return e
	lured=false
	_enter("idle",0.0,"")
	_report("全部挑出 · 趁易伤追击")
	return e

func _leap(g,previous):
	for f in fish:
		if not f.hidden: continue
		var old=f.p
		f.p=f.to if left<=0 else f.from.lerp(f.to,progress)
		if hits==0 and g.invul<=0 and g.dash<=0:
			var a=old-previous
			var b=f.p-g.hero
			var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
			if foot.length_squared()<=rules.width*rules.width:
				hits=1
				g.hurt(rules.source,-f.dir)
		if left<=0: _surface(g,f,false)
	if left<=0:
		lured=false
		_enter("idle",0.0,"")

func tick(g,dt):
	if not active: return
	var previous=_previous
	_previous=g.hero
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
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
		"stalk":
			_aim(g,step)
			if left<=0:
				_enter("lock",rules.lock,"红线锁定 · 横移或挑出波纹")
				g.play_fx("warning")
		"lock":
			if left<=0:
				_enter("leap",rules.leap,"侧移或冲刺躲开跃扑")
				g.play_fx("dash")
		"leap": _leap(g,previous)
