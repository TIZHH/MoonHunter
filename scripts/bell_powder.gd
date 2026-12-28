extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_powder.json"))
var active=false
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var p=Vector2.ZERO
var barrel=Vector2.ZERO
var start=Vector2.ZERO
var origin=Vector2.ZERO
var spark=Vector2.ZERO
var rays:Array[Vector2]=[]
var sparks:Array[Vector2]=[]
var hint=""
var hit=false
var hits=0
var broken=false
var used_ice=false
var burn_left=0.0
var _keeper=null
var _previous=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _live(g) -> bool:
	return active and _keeper!=null and _keeper.hp>0 and g.hp>0 and is_same(_keeper,g.boss)

func clear(g):
	if active and _keeper!=null and _keeper.hp>0:
		_keeper.contact_after=maxf(_keeper.get("contact_after",0.0),g.elapsed+rules.grace)
	active=false
	_keeper=null
	_previous=Vector2.ZERO
	_enter("idle",0.0,"")
	p=Vector2.ZERO
	barrel=Vector2.ZERO
	start=Vector2.ZERO
	origin=Vector2.ZERO
	spark=Vector2.ZERO
	rays.clear()
	sparks.clear()
	hit=false
	hits=0
	broken=false
	used_ice=false
	burn_left=0.0
	g.kick.clear()

func begin(g,target:Vector2) -> float:
	clear(g)
	if g.boss==null or g.boss.hp<=0: return 0.0
	active=true
	_keeper=g.boss
	_previous=g.hero
	origin=_keeper.p
	target=g.bound(target)
	var side=1 if target.x<=g.CENTER.x else -1
	# Move the whole fan away from the upper/lower rim so neither wing
	# collapses into the harmless spark, including at the four corners.
	var room=g.FIELD.grow(-rules.spark_radius)
	var y=clampf(target.y,room.position.y+rules.wing,room.end.y-rules.wing)
	start=Vector2(target.x+side*rules.distance,y)
	barrel=Vector2(target.x+side*rules.offset,y)
	p=barrel
	spark=start
	var x=clampf(target.x-side*rules.reach,room.position.x,room.end.x)
	rays.assign([Vector2(x,y-rules.wing),barrel,Vector2(x,y+rules.wing)])
	sparks.assign([start,start,start])
	_enter("step",rules.step,"守钟者后跳 · 留意火药桶")
	g.fx("ring",start,g.GOLD,rules.step,_keeper.r+14)
	g.play_fx("raise")
	return rules.step+rules.warn

func freeze(g) -> bool:
	if phase!="burn" or used_ice or not _live(g): return false
	used_ice=true
	burn_left=left
	_enter("frozen",rules.frozen,"引线冻结 · 仍可踢桶")
	g.fx("frost_ring",p,g.MINT,0.32,42)
	g.play_fx("frost")
	return true

func kick(g) -> bool:
	if phase not in ["burn","frozen"] or not _live(g): return false
	burn_left=0.0
	_enter("roll",rules.roll,"火药桶滚向守钟者")
	g.burst(p,g.GOLD,6)
	g.play_fx("thud")
	return true

func _wing(g,old:Vector2,next:Vector2,at:Vector2):
	if hit: return
	var a=_previous-old
	var b=at-next
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	if foot.length_squared()>(rules.spark_radius+g.PLAYER_RADIUS)**2: return
	hit=true
	if g.invul<=0 and g.dash<=0:
		hits+=1
		g.hurt(rules.fan_source,-foot)

func _fan(g,at:Vector2):
	for i in 3:
		var old=sparks[i]
		sparks[i]=rays[i] if left<=0 else start.lerp(rays[i],progress)
		if i!=1: _wing(g,old,sparks[i],at)
	spark=sparks[1]
	if left>0: return
	burn_left=rules.burn
	_enter("burn",rules.burn,"踢回火药桶 · 或离开红圈")
	g.burst(p,g.FLAME,8)
	g.play_fx("ember")

func _explode(g,at:Vector2):
	_enter("rest",rules.rest,"火药桶已爆炸")
	g.fx("ring",p,g.RED,0.3,rules.radius)
	g.fx("pulse",p,g.FLAME,0.3,rules.radius*0.75)
	g.burst(p,g.GOLD,12)
	g.play_fx("boom")
	if at.distance_squared_to(p)<=rules.radius**2 and g.invul<=0 and g.dash<=0:
		hits+=1
		g.hurt(rules.source,p-at)

func _roll(g):
	p=start if left<=0 else barrel.lerp(start,progress)
	if left>0: return
	# Commit before calling damage. A lethal blast may end the fight now.
	broken=true
	_keeper.weak=maxf(_keeper.weak,rules.weak)
	_enter("rest",rules.stun,"守钟者破甲 · 趁机追击")
	g.kick.blast(g)

func tick(g,dt) -> bool:
	if not active: return true
	if not _live(g):
		clear(g)
		return true
	_keeper.push=Vector2.ZERO
	while dt>0.000001:
		var span=minf(left,dt)
		var at=_previous.lerp(g.hero,span/dt)
		left-=span
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		_keeper.p=start
		match phase:
			"step":
				if left>0: _keeper.p=origin.lerp(start,smoothstep(0.0,1.0,progress))
				else:
					_keeper.dir=start.direction_to(barrel)
					_enter("warn",rules.warn,"避开两翼 · 中路点火")
					g.play_fx("warning")
			"warn":
				if left<=0:
					_enter("fan",rules.fan,"避开两翼 · 中路点火")
					g.play_fx("arrow")
			"fan": _fan(g,at)
			"burn":
				burn_left=left
				if left<=0: _explode(g,at)
			"frozen":
				g.kick.hold_ice(g)
				if left<=0:
					_enter("burn",rules.burn,"引线复燃 · 踢回或离开红圈")
					left=burn_left
					progress=1.0-left/duration
			"roll": _roll(g)
			"rest":
				if left<=0:
					clear(g)
					return true
		if not _live(g):
			clear(g)
			return true
		_previous=at
		dt-=span
	return false
