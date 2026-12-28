extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/wind_market.json"))
var active=false
var phase="idle"
var index=0
var duration=0.0
var left=0.0
var progress=0.0
var lamps:Array[Vector2]=[]
var slot=-1
var foe=null
var p=Vector2.ZERO
var path:Array[Vector2]=[]
var leg=0
var shadows=[]
var hits=0
var _previous=Vector2.ZERO

func _init():
	var center=Vector2(rules.center[0],rules.center[1])
	for sign in [-1,1]:
		lamps.append(center+Vector2.RIGHT*rules.offset*sign)
		shadows.append({"phase":"idle","start":Vector2.ZERO,"p":Vector2.ZERO,
			"target":Vector2.ZERO,"goal":Vector2.ZERO,"dir":Vector2.ZERO,"progress":0.0,"hit":false})

func _enter(state):
	phase=state
	duration=0.0 if state=="idle" else rules[state]
	left=duration
	progress=0.0
	if state!="run":
		for s in shadows:
			s.phase="idle"
			s.progress=0.0
			s.hit=false

func _retire():
	if foe!=null:
		foe.erase("lamp_bandit")
		if foe.hp>0: foe.hp=0
		foe=null
	path.clear()
	_enter("idle")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	slot=-1
	p=Vector2.ZERO
	leg=0
	hits=0
	_previous=Vector2.ZERO

func lit(at:Vector2) -> bool:
	if not active: return false
	for i in 2:
		if phase=="run" and i==slot: continue
		if lamps[i].distance_squared_to(at)<=rules.radius**2: return true
	return false

func _warn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	slot=(index-1)%2
	leg=0
	hits=0
	var room=g.FIELD.grow(-rules.inset)
	var corner=room.position if slot==0 else room.end
	p=lamps[slot]
	path.assign([p,corner,Vector2(room.end.x if slot==0 else room.position.x,corner.y)])
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.lamp_bandit=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.foe_radius)
	foe.dir=p.direction_to(corner)
	for i in 2:
		var sign=1 if i==slot else -1
		var s=shadows[i]
		s.start=g.CENTER+Vector2(-rules.shadow_x,rules.shadow_y)*sign
		s.p=s.start
		s.goal=s.start
		s.target=s.start
		s.dir=Vector2.ZERO
	_enter("warn")
	g.fx("ring",p,g.GOLD,0.3,foe.r+14)
	g.play_fx("warning")
	g.lamplight.begin(g)

func defeat(_g,e):
	if foe!=null and is_same(e,foe) and e.hp<=0: _retire()

func restore(g) -> bool:
	if phase!="run" or foe==null or foe.hp<=0: return false
	_enter("safe")
	foe.weak=maxf(foe.weak,duration)
	g.fx("ring",lamps[slot],g.GOLD,0.35,rules.radius)
	g.burst(p,g.MINT,6)
	g.play_fx("parry")
	return true

func _aim(g,s,at:Vector2):
	s.target=at
	s.dir=s.start.direction_to(at if at!=s.start else g.CENTER)
	var reach=s.start.distance_to(at)+rules.overshoot
	for axis in 2:
		if absf(s.dir[axis])<0.000001: continue
		var edge=g.FIELD.end[axis] if s.dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-s.start[axis])/s.dir[axis])
	s.goal=s.start+s.dir*reach

func _touch(g,s,old:Vector2,at:Vector2):
	if s.hit: return
	var a=_previous-old
	var relative=(at-s.p)-a
	var t=clampf(-a.dot(relative)/relative.length_squared(),0.0,1.0) if relative!=Vector2.ZERO else 0.0
	var delta=a+relative*t
	if delta.length_squared()>rules.width**2: return
	s.hit=true
	if hits>0 or lit(_previous.lerp(at,t)) or g.dash>0 or g.invul>0: return
	hits=1
	g.hurt(rules.source,-delta)

func _shadow(g,s,t,at):
	if t < -0.000001 or s.phase=="spent": return
	if t<rules.eyes-0.000001:
		s.phase="eyes"
		s.progress=maxf(0,t/rules.eyes)
		_aim(g,s,at)
		return
	t-=rules.eyes
	if t<rules.lock-0.000001:
		if s.phase!="lock":
			_aim(g,s,at)
			s.phase="lock"
			g.play_fx("warning")
		s.progress=maxf(0,t/rules.lock)
		return
	t-=rules.lock
	if s.phase!="pounce": g.play_fx("slash")
	s.phase="pounce"
	s.progress=clampf(t/rules.pounce,0.0,1.0)
	var old=s.p
	s.p=s.start.lerp(s.goal,s.progress)
	_touch(g,s,old,at)
	if t>=rules.pounce-0.000001: s.phase="spent"

# Split large frames at the turn and attack boundaries. This preserves
# the decoy's two true interception segments and the exact lock position.
func _span(now,dt) -> float:
	if now<rules.turn-0.000001: dt=minf(dt,rules.turn-now)
	for delay in rules.delays:
		var edge=delay
		if now<edge-0.000001: return minf(dt,edge-now)
		edge+=rules.eyes
		if now<edge-0.000001: return minf(dt,edge-now)
		edge+=rules.lock
		if now<edge-0.000001: return minf(dt,edge-now)
		edge+=rules.pounce
		if now<edge-0.000001: return minf(dt,edge-now)
	return dt

func _run(g,at):
	var t=duration-left
	var old=p
	leg=0 if t<rules.turn-0.000001 else 1
	var ratio=t/rules.turn if leg==0 else (t-rules.turn)/(duration-rules.turn)
	p=path[leg].lerp(path[leg+1],clampf(ratio,0,1))
	foe.p=p
	foe.dir=path[leg].direction_to(path[leg+1])
	g.lamplight.intercept(g,old,p)
	if phase!="run": return
	for i in shadows.size():
		_shadow(g,shadows[i],t-rules.delays[i],at)

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _retire()
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		_previous=g.hero
		return
	foe.push=Vector2.ZERO
	foe.p=p
	while dt>0.000001 and phase!="idle":
		var span=minf(left,dt)
		if phase=="run": span=_span(duration-left,span)
		var at=_previous.lerp(g.hero,span/dt)
		left-=span
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		if phase=="run": _run(g,at)
		_previous=at
		dt-=span
		if left>0: continue
		match phase:
			"warn": _enter("run")
			"run": _enter("rest")
			"safe","rest": _retire()
