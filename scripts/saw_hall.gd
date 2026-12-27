extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/saw_hall.json"))
var active=false
var echo=false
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

func _enter(state,message,seconds=-1.0):
	phase=state
	duration=seconds if seconds>=0 else rules[state]
	left=duration
	progress=0.0
	_origin=p
	hint=message
	if state=="out" or state=="back": hit=false

func _retire():
	if foe!=null and foe.has("sawyer"):
		foe.erase("sawyer")
		if foe.hp>0: foe.hp=0
	foe=null
	_enter("idle","",0.0)

func begin(enabled:bool):
	if not echo: _retire()
	reset_blade()
	active=enabled
	index=0

# Release the keeper without retiring a real enemy or resetting the volley ID.
func reset_blade():
	foe=null
	active=false
	echo=false
	start=Vector2.ZERO
	wall=Vector2.ZERO
	goal=Vector2.ZERO
	p=Vector2.ZERO
	via=null
	hit=false
	hits=0
	_hero=Vector2.ZERO
	_enter("idle","",0.0)

func place(g,target:Vector2,inset:float):
	var room=g.FIELD.grow(-rules.radius)
	var launch=g.FIELD.grow(-maxf(inset,rules.radius))
	var x=clampf(target.x,launch.position.x,launch.end.x)
	var above=target.y>=room.get_center().y
	start=Vector2(x,launch.position.y if above else launch.end.y)
	wall=Vector2(x,room.end.y if above else room.position.y)
	goal=start+Vector2.RIGHT*(rules.shift if x<=room.get_center().x else -rules.shift)
	p=start
	via=null
	hit=false
	hits=0

func _warn(g):
	place(g,g.hero,rules.radius)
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
	if echo or foe==null or not is_same(e,foe) or e.hp>0: return
	foe=null
	# The stolen blade keeps both its destination and its remaining sweep.
	if phase!="bend" and phase!="returning": _retire()

func turn(g,point=null) -> bool:
	if not active or foe==null or foe.hp<=0: return false
	if phase!="out" and phase!="stick" and phase!="back": return false
	goal=foe.p
	via=null if point==null else g.bound(point)
	if via==null: _returning()
	else: _enter("bend","夺刃 · 折向反斩")
	g.fx("ring",p,g.MINT,0.22,rules.radius+14)
	g.burst(p,g.MINT,6)
	g.play_fx("parry")
	return true

func _returning():
	_enter("returning","夺刃 · 反斩守钟者" if echo else "夺刃 · 反斩投刃手")

func _sweep(g,old:Vector2,previous:Vector2,source):
	if hit: return
	# Sweep in the player's moving frame, including a dash through the disc.
	var a=previous-old
	var b=g.hero-p
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	if foot.length_squared()>(rules.radius+g.PLAYER_RADIUS)**2: return
	hit=true
	if g.dash<=0 and g.invul<=0:
		hits+=1
		g.hurt(source,-foot)

func tick(g,dt):
	if not active or echo: return
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			if g.enemies.size()<g.MOB_LIMIT: _warn(g)
		return
	if phase=="rest":
		clock(dt)
		if left<=0: _retire()
	elif advance(g,dt,rules.source):
		_enter("rest","")

func clock(dt):
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration

# Both fights use the same moving disc. Its owner decides what happens
# on recovery, including whether to fire a volley or release the actor.
func advance(g,dt,source) -> bool:
	var previous=_hero
	_hero=g.hero
	clock(dt)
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
		_sweep(g,old,previous,source)
	elif phase=="bend" or phase=="returning":
		var target=via if phase=="bend" else goal
		p=target if left<=0 else _origin.lerp(target,progress)
		g.saw_counter.sweep(g,old,p)
	if left>0: return false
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
		"bend": _returning()
		"back","returning": return true
	return false
