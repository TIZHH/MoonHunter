extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_saw.json"))
var active=false
var broken=false
var fired=false
var origin=Vector2.ZERO
var rays:Array[Vector2]=[]
var _keeper=null

func _live(g) -> bool:
	return active and g.saw.echo and _keeper!=null and _keeper.hp>0 and g.hp>0 and is_same(_keeper,g.boss) and is_same(_keeper,g.saw.foe)

func clear(g):
	var f=g.saw
	if active and f.echo and _keeper!=null and is_same(f.foe,_keeper):
		if _keeper.hp>0:
			_keeper.contact_after=maxf(_keeper.get("contact_after",0.0),g.elapsed+rules.grace)
		f.reset_blade()
		g.saw_counter.clear()
	active=false
	broken=false
	fired=false
	rays.clear()
	origin=Vector2.ZERO
	_keeper=null

func begin(g,target:Vector2) -> float:
	clear(g)
	var f=g.saw
	if f.active or g.boss==null or g.boss.hp<=0: return 0.0
	active=true
	_keeper=g.boss
	origin=_keeper.p
	g.saw_counter.clear()
	f.active=true
	f.echo=true
	f.index+=1
	f.foe=_keeper
	f.place(g,target,_keeper.r)
	f._enter("step","守钟者后跳 · 留意投刃方向",rules.step)
	g.fx("ring",f.start,g.GOLD,rules.step,_keeper.r+12)
	g.play_fx("raise")
	return rules.step+f.rules.warn

func break_guard(g) -> bool:
	if broken or not _live(g) or g.saw.phase not in ["bend","returning"]: return false
	broken=true
	_keeper.weak=maxf(_keeper.weak,rules.weak)
	g.saw.hint="破甲 · 钟弹已打断"
	g.fx("ring",_keeper.p,g.MINT,0.32,_keeper.r+26)
	g.play_fx("crack")
	return true

func _recover(g,f):
	if broken:
		f._enter("rest","破甲 · 追击守钟者",rules.stun)
		return
	# Aim once on recovery. The forecast and the real shots share velocities.
	var aim=f.goal.direction_to(g.hero)
	if aim==Vector2.ZERO: aim=f.goal.direction_to(g.CENTER)
	_keeper.dir=aim
	for i in int(rules.count):
		rays.append(aim.rotated(i*TAU/rules.count)*rules.speed)
	f._enter("volley","钟弹将至 · 移入弹道间隙",rules.volley)
	g.fx("ring",f.goal,g.GOLD,rules.volley,_keeper.r+18)
	g.play_fx("warning")

# Project onto each gap bisector, clipping at the wall and keeping the
# hunter far enough from the muzzle for both adjacent bullets to miss.
func nearest_gap(g):
	if rays.is_empty(): return null
	var arena=g.FIELD.grow(-g.PLAYER_RADIUS-1)
	var muzzle=g.saw.goal
	var angle=PI/rays.size()
	var minimum=(g.SHOT_HIT_RADIUS+rules.gap_margin)/sin(angle)
	var delta=g.hero-muzzle
	var best=null
	var distance=INF
	for v in rays:
		var axis=v.normalized().rotated(angle)
		var length=maxf(minimum,delta.dot(axis))
		for i in 2:
			if absf(axis[i])<0.00001: continue
			var edge=arena.end[i] if axis[i]>0 else arena.position[i]
			length=minf(length,(edge-muzzle[i])/axis[i])
		if length<minimum: continue
		var point=muzzle+axis*length
		var cost=g.hero.distance_squared_to(point)
		if cost+0.01<distance:
			best=point
			distance=cost
	return best

func _volley(g,f):
	fired=true
	f._enter("rest","",rules.rest)
	for v in rays:
		g.projectile(f.goal,v)
		g.shots.back().saw_event=f.index
	g.play_fx("bell")

func tick(g,dt) -> bool:
	if not _live(g):
		clear(g)
		return true
	var f=g.saw
	_keeper.push=Vector2.ZERO
	match f.phase:
		"step":
			f.clock(dt)
			_keeper.p=origin.lerp(f.start,smoothstep(0.0,1.0,f.progress))
			if f.left<=0:
				_keeper.p=f.start
				_keeper.dir=f.start.direction_to(f.wall)
				f._enter("warn","旋刃将至 · 横移避开")
				g.play_fx("warning")
		"volley","rest":
			f.clock(dt)
			_keeper.p=f.goal
			if f.left<=0:
				if f.phase=="volley": _volley(g,f)
				else:
					clear(g)
					return true
		_:
			var recovered=f.advance(g,dt,rules.source)
			# A counter can kill the keeper synchronously inside advance().
			if not _live(g):
				clear(g)
				return true
			if recovered: _recover(g,f)
	return false
