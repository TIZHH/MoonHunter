extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/gale_pass.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var source=Vector2.ZERO
var target=Vector2.ZERO
var band=Rect2()
var wind=Vector2.ZERO
var rays:Array[Vector2]=[]
var shots=0
var hint=""
var _pool=null

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	# Only the live enemy fan belongs to this event. Retargeted shots
	# have already left the shared shot array.
	if _pool!=null:
		for i in range(_pool.size()-1,-1,-1):
			var b=_pool[i]
			if b.mask==-1 and b.get("gale_event",-1)==index:
				b.t=0
				_pool.remove_at(i)
		_pool=null
	band=Rect2()
	source=Vector2.ZERO
	target=Vector2.ZERO
	wind=Vector2.ZERO
	rays.clear()
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	shots=0

func entry(p:Vector2,end:Vector2) -> float:
	if not band.has_area(): return INF
	var first=0.0
	var last=1.0
	var delta=end-p
	for axis in 2:
		var low=band.position[axis]-p[axis]
		var high=band.end[axis]-p[axis]
		if delta[axis]==0:
			if low>0 or high<0: return INF
			continue
		var a=low/delta[axis]
		var b=high/delta[axis]
		first=maxf(first,minf(a,b))
		last=minf(last,maxf(a,b))
		if first>last: return INF
	return first

func bend(v:Vector2,reversed=false) -> Vector2:
	if v==Vector2.ZERO or wind==Vector2.ZERO: return v
	var force=-wind if reversed else wind
	return (v.normalized()+force*rules.bend).normalized()*v.length()

func heading(p:Vector2,q:Vector2) -> Vector2:
	# In the frame pointing against the wind the launch slope s must
	# satisfy s - k * sqrt(1 + s*s) = rise/run. Only the fraction of the
	# flight after crossing the near edge receives the wind correction.
	var horizontal=Vector2(q.x-p.x,0)
	var t=entry(p,p+horizontal)
	if t>1 or absf(horizontal.x)<0.01: return p.direction_to(q)
	var k=rules.bend*(1.0-t)
	var rise=(p-q).dot(wind)/horizontal.length()
	var slope=(rise+k*sqrt(1.0+rise*rise-k*k))/(1.0-k*k)
	return (horizontal.normalized()-wind*slope).normalized()

func _aim():
	var velocity=heading(source,target)*rules.speed
	rays.clear()
	for angle in rules.angles:
		rays.append(velocity.rotated(angle))

func _warn(g):
	target=g.hero
	var right=target.x<g.CENTER.x or (target.x==g.CENTER.x and index%2==1)
	var side=1 if right else -1
	wind=Vector2.DOWN if index%2 else Vector2.UP
	var room=g.FIELD.grow(-rules.radius)
	var y=target.y+wind.y*rules.rise
	if y<room.position.y or y>room.end.y: wind=-wind
	source=target+Vector2(side*rules.distance,wind.y*rules.rise)
	var x=target.x+side*rules.band_offset-rules.width*0.5
	band=Rect2(x,g.FIELD.position.y,rules.width,g.FIELD.size.y)
	shots=0
	_aim()
	_enter("warn",rules.warn,"风隼将扇射 · 留意折向的箭路")
	var state=g.encounter_rng.state
	for offset in rules.escorts:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=source+Vector2(side*offset[0],wind.y*offset[1])
		g.spawn(0,at.clamp(room.position,room.end))
	g.encounter_rng.state=state
	g.fx("ring",source,g.GOLD,0.28,rules.radius+12)
	g.play_fx("raise")

func _fire(g):
	_pool=g.shots
	shots+=1
	for velocity in rays:
		g.projectile(source,velocity)
		g.shots.back().gale_event=index
	g.fx("ring",source,g.GOLD,0.23,rules.radius+6)
	g.play_fx("arrow")

func reverse(g) -> bool:
	if phase!="blow": return false
	_enter("reverse",rules.reverse,"风向已反转")
	g.fx("ring",source,g.MINT,0.23,rules.radius+10)
	g.play_fx("parry")
	return true

func tick(g,dt):
	if not active: return
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="warn" and left<=0:
		_enter("blow",rules.blow,"手瞄风隼 · 反转风向")
		_fire(g)
	elif phase=="blow" or phase=="reverse":
		if phase=="blow" and shots==1 and duration-left+0.000001>=rules.second:
			_fire(g)
		if left<=0: _retire()
