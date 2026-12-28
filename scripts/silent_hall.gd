extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/silent_hall.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var p=Vector2.ZERO
var start=Vector2.ZERO
var noise=Vector2.ZERO
var method="脚步"
var goal=Vector2.ZERO
var dir=Vector2.RIGHT
var steps=0.0
var skill=false
var wall=false
var trapped=false
var hit=false
var hits=0
var _hero=Vector2.ZERO

func _enter(state):
	phase=state
	duration=0.0 if state=="idle" else rules[state]
	left=duration
	progress=0.0

func _retire():
	if foe!=null:
		foe.erase("blind_hound")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle")

func _reset():
	steps=0.0
	method="脚步"
	skill=false
	trapped=false
	wall=false
	hit=false
	hits=0

func begin(enabled:bool):
	_retire()
	_reset()
	active=enabled
	index=0
	p=Vector2.ZERO
	start=Vector2.ZERO
	goal=Vector2.ZERO
	noise=Vector2.ZERO
	dir=Vector2.RIGHT
	_hero=Vector2.ZERO

# Clip the ray instead of clamping both axes independently. A diagonal
# lunge must still pass through the noise marker before hitting the wall.
func project(g,point:Vector2) -> Vector2:
	var room=g.FIELD.grow(-rules.radius)
	var axis=start.direction_to(point) if point!=start else start.direction_to(g.CENTER)
	var reach=start.distance_to(point)+rules.overshoot
	for i in 2:
		if absf(axis[i])<0.000001: continue
		var edge=room.end[i] if axis[i]>0 else room.position[i]
		reach=minf(reach,(edge-start[i])/axis[i])
	return (start+axis*reach).clamp(room.position,room.end)

func _aim(g,point:Vector2):
	noise=point
	goal=project(g,point)
	dir=start.direction_to(goal)
	foe.dir=dir
	wall=not g.FIELD.grow(-rules.radius-0.01).has_point(goal)
	g.fx("ring",point,g.GOLD,0.24,22)

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	_reset()
	var room=g.FIELD.grow(-rules.radius-rules.margin)
	var axis=(index-1)%2
	var side=g.hero[axis]-room.get_center()[axis]
	start=g.hero.clamp(room.position,room.end)
	start[axis]=room.end[axis] if side<0 or (side==0 and index<=2) else room.position[axis]
	p=start
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.blind_hound=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.radius)
	_enter("listen")
	_aim(g,g.hero)
	g.play_fx("raise")
	g.howl.begin(g)

func defeat(_g,e):
	if foe!=null and is_same(e,foe) and e.hp<=0: _retire()

func lure(g,point:Vector2,label:String) -> bool:
	if phase!="listen" or foe==null or foe.hp<=0: return false
	skill=true
	method=label
	_aim(g,g.bound(point))
	return true

func _listen(g,at:Vector2):
	if skill: return
	steps+=_hero.distance_to(at)
	if steps<rules.stride: return
	# Preserve the unused distance, even when a dash crosses two strides.
	steps=fmod(steps,rules.stride)
	_aim(g,at+at.direction_to(_hero)*steps)

func _touch(g,old:Vector2,at:Vector2):
	if hit: return
	var a=_hero-old
	var b=at-p
	var near=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	if near.length_squared()>(rules.radius+g.PLAYER_RADIUS)**2: return
	hit=true
	if g.dash<=0 and g.invul<=0:
		hits=1
		g.hurt(rules.source,-near)

func _pounce(g,at:Vector2):
	var old=p
	var next=goal if left<=0 else start.lerp(goal,progress)
	var trap=g.howl.trap(g,old,next)
	if trap!=null:
		trapped=true
		wall=false
		goal=trap
		p=trap
		_enter("stun")
	else:
		p=next
		_touch(g,old,at)
	foe.p=p
	g.howl.sweep(g,old,p)
	if foe==null: return
	if not trapped:
		if left>0: return
		_enter("stun" if wall else "rest")
	if phase=="stun":
		g.fx("ring",p,g.MINT,0.25,rules.radius+18)
		g.burst(p,g.GOLD,6)
		g.play_fx("thud")
	g.howl.land(g)

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _retire()
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_spawn(g)
		_hero=g.hero
		return
	foe.push=Vector2.ZERO
	foe.p=p
	while dt>0.000001 and phase!="idle":
		var span=minf(dt,left)
		var at=_hero.lerp(g.hero,span/dt)
		left-=span
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		match phase:
			"listen":
				_listen(g,at)
				if left<=0:
					_enter("lock")
					g.howl.lock(g)
					g.play_fx("warning")
			"lock":
				if left<=0:
					_enter("pounce")
					g.play_fx("dash")
			"pounce": _pounce(g,at)
			"stun","rest":
				if left<=0: _retire()
		_hero=at
		dt-=span
