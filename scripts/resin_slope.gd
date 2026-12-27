extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/resin_slope.json"))
var active=false
var index=0
var phase="idle"
var a=Vector2.ZERO
var b=Vector2.ZERO
var p=Vector2.ZERO
var dir=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var hits=0
var hint=""
var _previous=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func _clear():
	_enter("idle",0.0,"")
	a=Vector2.ZERO
	b=Vector2.ZERO
	p=Vector2.ZERO
	dir=Vector2.ZERO

func begin(enabled:bool):
	active=enabled
	index=0
	hits=0
	_previous=Vector2.ZERO
	_clear()

func _warn(g):
	var room=g.FIELD.grow(-rules.inset)
	var mark=g.hero.clamp(room.position,room.end)
	var dx=rules.run if index%2 else -rules.run
	var dy=-rules.rise if index<=2 else rules.rise
	if mark.x+dx<room.position.x or mark.x+dx>room.end.x: dx=-dx
	if mark.y+dy<room.position.y or mark.y+dy>room.end.y: dy=-dy
	# Keep a full approach, clipping only the far end along the same line.
	# Independent endpoint clamps would skew the lane away from the mark.
	var offset=Vector2(dx,dy)
	a=mark+offset
	var scale=1.0
	for axis in 2:
		var edge=room.position[axis] if offset[axis]>0 else room.end[axis]
		scale=minf(scale,(mark[axis]-edge)/offset[axis])
	b=(mark-offset*scale).clamp(room.position,room.end)
	dir=a.direction_to(b)
	p=a
	hits=0
	_enter("warn",rules.warn,"甲虫将沿斜线冲撞 · 提前侧移")
	var state=g.encounter_rng.state
	for escort in rules.escorts:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=a+dir*escort.along+dir.orthogonal()*escort.across
		var mob=g.spawn(int(escort.kind),at.clamp(room.position,room.end))
		if escort.has("delay"): mob.cd=escort.delay
	g.encounter_rng.state=state
	g.fx("ring",a,g.GOLD,0.28,rules.radius+12)
	g.play_fx("raise")

func slow(g) -> float:
	if g.dash>0 or phase not in ["pour","settle"]: return 1.0
	var q=a if a==p else Geometry2D.get_closest_point_to_segment(g.hero,a,p)
	return rules.slow if q.distance_to(g.hero)<=rules.width+0.0001 else 1.0

func turn(g) -> bool:
	if phase not in ["pour","settle"]: return false
	if a.distance_to(p)<rules.min_length:
		p=a+dir*(rules.min_length+0.0001)
	var deadline=rules.events[index] if index<rules.events.size() else rules.camp
	var life=clampf(deadline-g.elapsed-1.0/60.0,rules.min_life,rules.turned)
	_enter("turned",life,"松脂已转化")
	g.fx("ring",p,g.MINT,0.25,rules.radius+12)
	g.burst(p,g.GOLD,7)
	g.play_fx("crack")
	return true

func _pour(g,previous):
	# Sweep in the player's frame, including a dash crossing in one step.
	var start=p-previous
	p=b if left<=0 else a.lerp(b,progress)
	if hits==0 and g.dash<=0 and g.invul<=0:
		var end=p-g.hero
		var foot=start if start==end else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,start,end)
		if foot.length()<=rules.radius+g.PLAYER_RADIUS+0.0001:
			hits=1
			g.hurt(rules.source,-dir)
	if left<=0:
		# Leave a usable counter window before the next warning or camp.
		var deadline=rules.events[index] if index<rules.events.size() else rules.camp
		var stay=clampf(deadline-g.elapsed-rules.min_life,0.0,rules.settle)
		if stay<=0:
			_clear()
			return
		_enter("settle",stay,"手瞄松脂或用 E 转化小径")
		g.fx("ring",p,g.GOLD,0.22,rules.radius)

func tick(g,dt):
	if not active: return
	var previous=_previous
	_previous=g.hero
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"warn":
			if left<=0:
				_enter("pour",rules.pour,"手瞄甲虫或松脂路 · 避开冲撞")
				g.play_fx("dash")
		"pour": _pour(g,previous)
		"settle","turned":
			if left<=0: _clear()
