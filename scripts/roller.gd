extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/roller.json"))
var active=false
var phase="idle"
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var origin=Vector2.ZERO
var wall=Vector2.ZERO
var p=Vector2.ZERO
var target=Vector2.ZERO
var dir=Vector2.ZERO
var lured=false
var hits=0
var hint=""
var _previous=Vector2.ZERO

func arena(g) -> Rect2:
	# The visible rim bounds the outside of the boulder. Both the opening
	# charge and every bank use this same inset rectangle for its centre.
	return g.FIELD.grow(-rules.inset-rules.radius)

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func begin(enabled:bool):
	active=enabled
	_enter("idle",0.0,"")
	index=0
	origin=Vector2.ZERO
	wall=Vector2.ZERO
	p=Vector2.ZERO
	target=Vector2.ZERO
	dir=Vector2.ZERO
	lured=false
	hits=0
	_previous=Vector2.ZERO

func begin_echo(g,turn):
	begin(true)
	index=turn%rules.directions.size()
	_start(g)
	return rules.track+rules.lock+rules.charge+rules.stun

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	var room=arena(g)
	# Leave enough rock face on each side for an unambiguous first bounce.
	# Only the transverse coordinate follows the mark.
	var axis=1 if dir.y!=0 else 0
	var across=1-axis
	origin[across]=clampf(target[across],room.position[across]+rules.corner,room.end[across]-rules.corner)
	origin[axis]=room.position[axis] if dir[axis]>0 else room.end[axis]
	wall=origin+dir*room.size[axis]
	p=origin
	hint="假身引走滚石 · 等红线锁定" if lured else "滚石追踪 · 锁定后侧移"

func _start(g):
	var heading=rules.directions[index]
	index+=1
	dir=Vector2(heading[0],heading[1])
	hits=0
	_enter("track",rules.track,"")
	_aim(g)
	g.fx("ring",origin,g.GOLD,0.25,rules.radius+14)
	g.play_fx("raise")

func _charge(g,previous):
	# Relative sweep tests both moving centres, not just the end of a fast
	# crossing. The opposite wall becomes a safe aiming point on impact.
	var old=p
	p=wall if left<=0 else origin.lerp(wall,progress)
	if hits==0 and g.dash<=0 and g.invul<=0:
		var a=old-previous
		var b=p-g.hero
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if foot.length_squared()<=(rules.radius+g.PLAYER_RADIUS)**2:
			hits=1
			g.hurt(rules.source,-dir)
	if left>0: return
	_enter("stun",rules.stun,"撞壁眩晕 · 指向敌群反击")
	g.fx("ring",p,g.MINT,0.28,rules.radius+16)
	g.burst(p,g.GOLD,9)
	g.play_fx("thud")

func tick(g,dt):
	if not active: return
	if phase=="return":
		g.bank.tick(g,dt)
		return
	var previous=_previous
	_previous=g.hero
	if phase=="idle":
		# A late bank may finish past the next due time. Never replace it
		# while moving or consume the following encounter prematurely.
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]: _start(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"track":
			_aim(g)
			if left<=0:
				_enter("lock",rules.lock,"红道锁定 · 侧移避让")
				g.fx("ring",origin,g.RED,0.21,rules.radius+10)
				g.play_fx("warning")
		"lock":
			if left<=0:
				_enter("charge",rules.charge,"避开直冲")
				g.play_fx("dash")
		"charge": _charge(g,previous)
		"stun":
			if left<=0:
				g.burst(p,g.MINT,5)
				lured=false
				_enter("idle",0.0,"")
