extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/breach_alley.json"))
var active=false
var index=0
var phase="idle"
var foe=null
var source=Vector2.ZERO
var dir=Vector2.LEFT
var end_pos=Vector2.ZERO
var wall=Vector2.ZERO
var pieces:Array[Rect2]=[]
var slot=-1
var broken=-1
var gap=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var hits=0
var notice=""
var notice_left=0.0
var hint=""
var _previous=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func _retire():
	if foe!=null:
		foe.erase("ram_beast")
		if foe.hp>0: foe.hp=0
		foe=null
	pieces.clear()
	broken=-1
	slot=-1
	gap=Vector2.ZERO
	lured=false
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	dir=Vector2.LEFT
	end_pos=Vector2.ZERO
	wall=Vector2.ZERO
	hits=0
	notice=""
	notice_left=0.0
	_previous=Vector2.ZERO

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	_retire()
	notice="破城兽倒下 · 矮墙撤去"
	notice_left=rules.notice

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	var mark=bait.p if lured else g.hero
	source.y=clampf(mark.y,g.FIELD.position.y+rules.radius,g.FIELD.end.y-rules.radius)
	foe.p=source
	slot=-1
	for i in pieces.size():
		if pieces[i].has_point(Vector2(wall.x,source.y)):
			slot=i
			break
	# The axis selects a single slab. Stop the leading edge of the beast
	# against that slab, leaving the safe side clear of the damage sweep.
	var stop=g.FIELD.position.x+rules.radius if dir.x<0 else g.FIELD.end.x-rules.radius
	if slot>=0: stop=wall.x-dir.x*(rules.half+rules.radius)
	end_pos=Vector2(stop,source.y)
	hint="引到墙后 · 让破城兽撞墙" if slot<0 else "守在墙后 · 引兽撞开缺口"
	if lured: hint="假身引冲 · 注意冲锋路线"

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	var reach=1.5*rules.height
	var y=clampf(g.hero.y+rules.shifts[index-1],g.FIELD.position.y+reach,g.FIELD.end.y-reach)
	wall=Vector2(g.hero.x-dir.x*rules.offset,y)
	for i in 3:
		var corner=wall+Vector2(-rules.half,(i-1.5)*rules.height)
		pieces.append(Rect2(corner,Vector2(2*rules.half,rules.height)))
	source=Vector2(g.FIELD.end.x-rules.inset if right else g.FIELD.position.x+rules.inset,y)
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	foe.ram_beast=true
	foe.dir=dir
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	hits=0
	notice=""
	notice_left=0.0
	_enter("track",rules.track,"")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.23,foe.r+14)
	g.play_fx("raise")

func _charge(g,previous):
	var old=foe.p
	foe.p=end_pos if left<=0 else source.lerp(end_pos,progress)
	if hits==0 and g.dash<=0 and g.invul<=0:
		var a=old-previous
		var b=foe.p-g.hero
		var nearest=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if nearest.length_squared()<=rules.width*rules.width:
			hits=1
			g.hurt(rules.source,-dir)
	if left>0: return
	if slot<0:
		_enter("miss",rules.miss,"冲锋已过")
		return
	broken=slot
	gap=pieces[broken].get_center()
	_enter("stun",rules.stun,"破城兽易伤 · 穿过缺口反击")
	foe.weak=maxf(foe.weak,left)
	g.fx("slam",gap,g.GOLD,0.25,rules.height*0.6)
	g.burst(gap,g.GOLD,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	# Rubble can kill the beast and retire this encounter immediately.
	g.rubble.breach(g)

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	var previous=_previous
	_previous=g.hero
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_spawn(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	foe.push=Vector2.ZERO
	match phase:
		"track":
			_aim(g)
			if left<=0:
				_enter("lock",rules.lock,"站到墙后或避开红道" if slot>=0 else "没有遮挡 · 上下避让")
				g.fx("ring",source,g.RED,0.22,foe.r+12)
				g.play_fx("warning")
		"lock":
			if left<=0:
				_enter("charge",source.distance_to(end_pos)/rules.speed,"避开冲锋")
				g.play_fx("dash")
		"charge": _charge(g,previous)
		"stun","miss":
			if left<=0: _retire()
