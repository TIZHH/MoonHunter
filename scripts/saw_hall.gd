extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/saw_hall.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var start=Vector2.ZERO
var wall=Vector2.ZERO
var goal=Vector2.ZERO
var p=Vector2.ZERO
var via=null
var hit=false
var hits=0
var hint=""
var _origin=Vector2.ZERO
var _hero=Vector2.ZERO

func _enter(state,message):
	phase=state
	duration=0.0 if state=="idle" else rules[state]
	left=duration
	progress=0.0
	_origin=p
	hint=message
	if state=="out" or state=="back": hit=false

func _retire():
	if foe!=null:
		foe.erase("sawyer")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle","")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	start=Vector2.ZERO
	wall=Vector2.ZERO
	goal=Vector2.ZERO
	p=Vector2.ZERO
	via=null
	hit=false
	hits=0
	_origin=Vector2.ZERO
	_hero=Vector2.ZERO

func _warn(g):
	var room=g.FIELD.grow(-rules.radius)
	var x=clampf(g.hero.x,room.position.x,room.end.x)
	var above=g.hero.y>=room.get_center().y
	start=Vector2(x,room.position.y if above else room.end.y)
	wall=Vector2(x,room.end.y if above else room.position.y)
	goal=start+Vector2.RIGHT*(rules.shift if x<=room.get_center().x else -rules.shift)
	p=start
	via=null
	hit=false
	hits=0
	var state=g.encounter_rng.state
	foe=g.spawn(3,start)
	g.encounter_rng.state=state
	foe.sawyer=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.sawyer_radius)
	foe.dir=start.direction_to(wall)
	_enter("warn","旋刃将至 · 横移避开")
	g.fx("ring",start,g.GOLD,0.32,rules.radius+12)
	g.play_fx("warning")
	g.saw_counter.reset_wave(g)

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	foe=null
	# The stolen blade keeps both its destination and its remaining sweep.
	if phase!="bend" and phase!="returning": _retire()

func turn(g,point=null) -> bool:
	if not active or foe==null or foe.hp<=0: return false
	if phase!="out" and phase!="stick" and phase!="back": return false
	goal=foe.p
	via=null if point==null else g.bound(point)
	if via==null: _enter("returning","夺刃 · 反斩投刃手")
	else: _enter("bend","夺刃 · 折向反斩")
	g.fx("ring",p,g.MINT,0.22,rules.radius+14)
	g.burst(p,g.MINT,6)
	g.play_fx("parry")
	return true

func _sweep(g,old:Vector2,previous:Vector2):
	if hit: return
	# Sweep in the player's moving frame, including a dash through the disc.
	var a=previous-old
	var b=g.hero-p
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	if foot.length_squared()>(rules.radius+g.PLAYER_RADIUS)**2: return
	hit=true
	if g.dash<=0 and g.invul<=0:
		hits+=1
		g.hurt(rules.source,-foot)

func tick(g,dt):
	if not active: return
	var previous=_hero
	_hero=g.hero
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			if g.enemies.size()<g.MOB_LIMIT: _warn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if foe!=null:
		foe.push=Vector2.ZERO
		if phase=="warn" or phase=="out": foe.p=start
		elif phase=="stick": foe.p=start.lerp(goal,progress)
		else: foe.p=goal
		if phase=="stick": foe.dir=foe.p.direction_to(wall)
	var old=p
	if phase=="out" or phase=="back":
		var target=wall if phase=="out" else goal
		p=target if left<=0 else _origin.lerp(target,progress)
		_sweep(g,old,previous)
	elif phase=="bend" or phase=="returning":
		var target=via if phase=="bend" else goal
		p=target if left<=0 else _origin.lerp(target,progress)
		g.saw_counter.sweep(g,old,p)
	if left>0: return
	match phase:
		"warn":
			_enter("out","旋刃出手 · 侧移或夺刃")
			g.play_fx("slash")
		"out":
			_enter("stick","旋刃卡墙 · 留意斜向回程")
			g.fx("ring",wall,g.GOLD,0.22,rules.radius+12)
			g.burst(wall,g.GOLD,7)
			g.play_fx("thud")
		"stick":
			_enter("back","旋刃回收 · 避开斜线")
			g.play_fx("slash")
		"bend": _enter("returning","夺刃 · 反斩投刃手")
		"back","returning": _enter("rest","")
		"rest": _retire()
