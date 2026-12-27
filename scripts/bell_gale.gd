extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_gale.json"))
var active=false
var start=Vector2.ZERO
var second_target=Vector2.ZERO
var second_rays:Array[Vector2]=[]
var _keeper=null
var _event=0
var _landing=Vector2.ZERO

func _owns(f) -> bool:
	return active and f.active and f.index==_event and f.source==_landing

func clear(g):
	if active:
		# The second act can reuse this index. Only missiles actually fired
		# by this echo belong to us. Friendly return flights live elsewhere.
		for i in range(g.shots.size()-1,-1,-1):
			var b=g.shots[i]
			if b.mask==-1 and b.get("bell_gale",false) and b.get("gale_event",-1)==_event:
				b.t=0
				g.shots.remove_at(i)
		var f=g.gale
		if _owns(f):
			f._retire()
			f.active=false
	active=false
	start=Vector2.ZERO
	second_target=Vector2.ZERO
	second_rays.clear()
	_keeper=null
	_landing=Vector2.ZERO
	_event=0

func _aim(g,point:Vector2):
	var f=g.gale
	f.target=g.bound(point)
	var right=f.target.x<g.CENTER.x or (f.target.x==g.CENTER.x and f.index%2==1)
	var side=1 if right else -1
	f.wind=Vector2.DOWN if f.index%2 else Vector2.UP
	var room=g.FIELD.grow(-_keeper.r)
	var y=f.target.y+f.wind.y*rules.rise
	if y<room.position.y or y>room.end.y: f.wind=-f.wind
	_landing=f.target+Vector2(side*rules.distance,f.wind.y*rules.rise)
	f.source=_landing
	var x=f.target.x+side*f.rules.band_offset-f.rules.width*0.5
	f.band=Rect2(x,g.FIELD.position.y,f.rules.width,g.FIELD.size.y)
	# Aim the second centre into the first fan's gap. Both paths are
	# fixed before takeoff, using the same bend as the actual projectiles.
	second_target=f.target+f.wind*rules.shift
	var first=f.heading(f.source,f.target)*rules.speed
	var second=f.heading(f.source,second_target)*rules.speed
	f.rays.clear()
	for angle in rules.angles:
		f.rays.append(first.rotated(angle))
		second_rays.append(second.rotated(angle))
	_keeper.dir=first.normalized()

func begin(g,target:Vector2) -> float:
	clear(g)
	var f=g.gale
	if f.active or g.boss==null or g.boss.hp<=0: return 0.0
	active=true
	_keeper=g.boss
	start=_keeper.p
	f.active=true
	f.index+=1
	_event=f.index
	f.shots=0
	_aim(g,target)
	f._enter("step",rules.step,"守钟者后跳 · 留意风向")
	g.fx("ring",f.source,g.GOLD,rules.step,_keeper.r+12)
	g.play_fx("raise")
	return rules.step+rules.warn

func _fire(g,fan):
	var f=g.gale
	f.shots+=1
	for velocity in fan:
		g.projectile(f.source,velocity)
		var b=g.shots.back()
		b.gale_event=_event
		b.bell_gale=true
	g.fx("ring",f.source,g.GOLD,0.23,_keeper.r+8)
	g.play_fx("arrow")

func tick(g,dt) -> bool:
	if not active: return true
	var f=g.gale
	if not _owns(f) or _keeper==null or _keeper.hp<=0 or not is_same(_keeper,g.boss):
		clear(g)
		return true
	f.left=maxf(0.0,f.left-dt)
	if f.left<0.000001: f.left=0.0
	f.progress=1.0-f.left/f.duration
	_keeper.p=_landing
	match f.phase:
		"step":
			if f.left>0:
				_keeper.p=start.lerp(_landing,smoothstep(0.0,1.0,f.progress))
			else:
				f._enter("warn",rules.warn,"两轮错位扇射 · 看清折向")
				g.play_fx("warning")
		"warn":
			if f.left<=0:
				f._enter("blow",rules.blow,"扇射已出 · 反转风向")
				_fire(g,f.rays)
		"blow":
			if f.shots==1 and f.duration-f.left+0.000001>=rules.second:
				_fire(g,second_rays)
	if f.left<=0:
		clear(g)
		return true
	return false
