extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/rope_bridge.json"))
var active=false
var phase="idle"
var index=0
var duration=0.0
var left=0.0
var progress=0.0
var slot=-1
var rect=Rect2()
var knot=Vector2.ZERO
var start=Vector2.ZERO
var foe=null
var hit=false
var hits=0
var hint=""

func segment(i:int) -> Rect2:
	var size=Vector2(rules.width,rules.height)
	var center=Vector2(rules.center[0]+(i-1)*size.x,rules.center[1])
	return Rect2(center-size*0.5,size)

func _enter(state,message):
	phase=state
	duration=0.0 if state=="idle" else rules[state]
	left=duration
	progress=0.0
	hint=message

func _retire():
	if foe!=null:
		foe.erase("rope_cutter")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle","")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	slot=-1
	rect=Rect2()
	knot=Vector2.ZERO
	start=Vector2.ZERO
	hit=false
	hits=0

func _warn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	# At an exact seam the right panel owns its left edge, like Rect2.has_point.
	slot=1 if index==1 else clampi(floori((g.hero.x-segment(0).position.x)/rules.width),0,2)
	rect=segment(slot)
	var side=Vector2.UP if index%2==1 else Vector2.DOWN
	knot=rect.get_center()+side*rules.knot_offset
	start=rect.get_center()+side*rules.offset
	hit=false
	hits=0
	var state=g.encounter_rng.state
	foe=g.spawn(3,start)
	g.encounter_rng.state=state
	foe.rope_cutter=true
	foe.r=int(rules.foe_radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.dir=-side
	_enter("warn","斩断钩索保桥 · 或离开红区")
	g.fx("ring",knot,g.GOLD,0.34,32)
	g.play_fx("warning")
	g.rigging.begin(g)

func save_bridge(g) -> bool:
	if phase!="warn": return false
	_enter("saved","钩索已断 · 桥面安全")
	g.fx("ring",knot,g.MINT,0.3,43)
	g.burst(knot,g.MINT,6)
	g.play_fx("parry")
	return true

func defeat(g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	foe=null
	if phase=="warn": save_bridge(g)

# Use the nearest edge. A vertical dash finishes just inside the opposite
# bank, while grazing a corner should not teleport across a whole panel.
func _shore(point:Vector2) -> Vector2:
	var d=point-rect.get_center()
	var margin=rect.size*0.5-d.abs()
	if margin.x<margin.y:
		point.x=rect.position.x-rules.landing if d.x<0 else rect.end.x+rules.landing
	else:
		var above=d.y<0 or (d.y==0 and start.y>point.y)
		point.y=rect.position.y-rules.landing if above else rect.end.y+rules.landing
	return point

func _water(g):
	g.rigging.sink(g)
	if g.dash>0 or not rect.has_point(g.hero): return
	var old=g.hero
	var shore=_shore(old)
	if not hit and g.invul<=0:
		hit=true
		hits=1
		g.hurt(rules.source,old-shore)
	g.hero=shore
	g.fx("ring",old,g.MINT,0.23,24)

func drop(g) -> bool:
	if phase!="warn": return false
	# Lock the outcome before any splash or chain can kill the cutter.
	_enter("gap","断桥 · 绕行或纵向冲刺")
	g.fx("ring",knot,g.RED,0.24,38)
	g.burst(knot,g.GOLD,8)
	g.play_fx("crack")
	g.rigging.collapse(g)
	_water(g)
	return true

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		return
	if foe!=null:
		foe.p=start
		foe.push=Vector2.ZERO
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="gap": _water(g)
	if left>0: return
	if phase=="warn": drop(g)
	else: _retire()
