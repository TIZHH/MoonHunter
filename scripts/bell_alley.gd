extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_alley.json"))
var active=false
var start=Vector2.ZERO
var impact=Vector2.ZERO
var rays:Array[Vector2]=[]
var _keeper=null
var _previous=Vector2.ZERO

func clear(g):
	# The borrowed alley never owns the keeper. In particular it must not
	# retire him, or clear a third-act wall that replaced this echo.
	var f=g.alley
	if active and _keeper!=null and is_same(f.foe,_keeper):
		f.foe=null
		f.active=false
		f.pieces.clear()
		f.broken=-1
		f.slot=-1
		f.gap=Vector2.ZERO
		f.lured=false
		f._enter("idle",0.0,"")
	active=false
	_keeper=null
	rays.clear()
	impact=Vector2.ZERO
	start=Vector2.ZERO
	_previous=Vector2.ZERO

func begin(g,target:Vector2) -> float:
	clear(g)
	var f=g.alley
	if f.active or g.boss==null or g.boss.hp<=0: return 0.0
	_keeper=g.boss
	start=_keeper.p
	_previous=g.hero
	active=true
	f.active=true
	f.foe=_keeper
	f.index+=1
	f.hits=0
	f.notice=""
	f.notice_left=0.0
	f.broken=-1
	f.gap=Vector2.ZERO
	f.pieces.clear()
	var side=1 if g.hero.x<=g.CENTER.x else -1
	var reach=f.rules.height*1.5
	f.wall=Vector2(g.hero.x+side*f.rules.offset,clampf(g.hero.y,g.FIELD.position.y+reach,g.FIELD.end.y-reach))
	f.source=Vector2(g.hero.x+side*rules.distance,clampf(g.hero.y,g.FIELD.position.y+rules.inset,g.FIELD.end.y-rules.inset))
	f._enter("step",rules.step,"守钟者后跳 · 准备借墙")
	_aim(g,target)
	g.fx("ring",f.source,g.GOLD,rules.step,_keeper.r+16)
	g.play_fx("raise")
	return rules.step+rules.track+rules.lock

func _raise_wall(g):
	var f=g.alley
	for i in 3:
		var corner=f.wall+Vector2(-f.rules.half,(i-1.5)*f.rules.height)
		f.pieces.append(Rect2(corner,Vector2(f.rules.half*2,f.rules.height)))
	f._enter("track",rules.track,"引守钟者撞墙")
	g.fx("ring",f.wall,g.GOLD,0.25,f.rules.height*0.5)
	g.play_fx("thud")

func _exit(g,f) -> Vector2:
	# The hunter can stand on the field edge. A missed charge has to sweep
	# all the way there, even when the keeper approaches on a shallow angle.
	var room=g.FIELD
	var distance=INF
	for i in 2:
		if is_zero_approx(f.dir[i]): continue
		var edge=room.end[i] if f.dir[i]>0 else room.position[i]
		distance=minf(distance,(edge-f.source[i])/f.dir[i])
	return f.source+f.dir*distance

func _aim(g,target):
	var f=g.alley
	var bait=g.live_decoy()
	f.lured=bait!=null
	var mark=bait.p if f.lured else target
	f.dir=f.source.direction_to(mark)
	if f.dir==Vector2.ZERO: f.dir=Vector2(signf(f.wall.x-f.source.x),0)
	_keeper.dir=f.dir
	f.slot=-1
	f.end_pos=_exit(g,f)
	impact=Vector2.ZERO
	# Classify the ray at the face encountered first, then back up along
	# the very same line until the keeper's leading edge touches it.
	var side=signf(f.source.x-f.wall.x)
	if side*f.dir.x < -0.00001:
		var face=f.wall.x+side*f.rules.half
		var t=(face-f.source.x)/f.dir.x
		var y=f.source.y+f.dir.y*t
		for i in f.pieces.size():
			var slab=f.pieces[i]
			if y<slab.position.y or y>=slab.end.y: continue
			f.slot=i
			impact=Vector2(face,y)
			f.end_pos=f.source+f.dir*(t-_keeper.r/absf(f.dir.x))
			break
	if f.phase=="track":
		f.hint="引向石墙 · 躲在墙后" if f.slot<0 else "假身诱撞" if f.lured else "躲在墙后 · 等待缺口"
	rays.clear()
	for angle in rules.angles:
		rays.append(f.source+f.dir.rotated(angle)*rules.speed*rules.lock)

func _lock(g):
	var f=g.alley
	f._enter("lock",rules.lock,"躲在墙后 · 等冲锋" if f.slot>=0 else "冲锋偏离墙面 · 侧移避开")
	for ray in rays:
		g.projectile(f.source,(ray-f.source)/rules.lock)
		g.shots.back().alley_event=f.index
	g.fx("ring",f.source,g.RED,0.28,_keeper.r+12)
	g.play_fx("arrow")

func _charge(g):
	var f=g.alley
	var a=_keeper.p-_previous
	_keeper.p=f.end_pos if f.left<=0 else f.source.lerp(f.end_pos,f.progress)
	if f.hits==0 and g.dash<=0 and g.invul<=0:
		var b=_keeper.p-g.hero
		var at=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if at.length_squared()<=f.rules.width*f.rules.width:
			f.hits=1
			g.hurt(rules.source,-f.dir)
	if f.left>0: return
	if f.slot<0:
		f._enter("miss",f.rules.miss,"冲锋已过")
		return
	f.broken=f.slot
	f.gap=f.pieces[f.broken].get_center()
	f._enter("stun",rules.stun,"守钟者易伤 · 穿缺口追击")
	_keeper.weak=maxf(_keeper.weak,rules.stun)
	g.fx("slam",impact,g.GOLD,0.27,f.rules.height*0.6)
	g.burst(impact,g.GOLD,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	g.rubble.breach(g)

func tick(g,dt) -> bool:
	if not active: return true
	var f=g.alley
	if _keeper==null or _keeper.hp<=0 or not is_same(_keeper,g.boss) or not is_same(_keeper,f.foe):
		clear(g)
		return true
	f.left=maxf(0.0,f.left-dt)
	if f.left<0.000001: f.left=0.0
	f.progress=1.0-f.left/f.duration
	match f.phase:
		"step":
			_keeper.p=start.lerp(f.source,smoothstep(0.0,1.0,f.progress))
			if f.left<=0:
				_keeper.p=f.source
				_raise_wall(g)
				_aim(g,g.hero)
		"track":
			_aim(g,g.hero)
			if f.left<=0: _lock(g)
		"lock":
			if f.left<=0:
				f._enter("charge",rules.charge,"避开冲锋")
				g.play_fx("dash")
		"charge": _charge(g)
		"miss","stun":
			if f.left<=0:
				clear(g)
				return true
	_previous=g.hero
	return false
