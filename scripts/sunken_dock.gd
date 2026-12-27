extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/sunken_dock.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var p=Vector2.ZERO
var radius=0.0
var bells:Array[Vector2]=[]
var target=Vector2.ZERO
var hit=false
var hits=0
var rung=false
var hint=""
var notice=""
var notice_left=0.0
var _previous=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	if foe!=null:
		foe.erase("bell_striker")
		if foe.hp>0: foe.hp=0
		foe=null
	radius=0.0
	_enter("idle",0.0,"")

func _place(center:Vector2):
	bells.clear()
	bells.append(center+Vector2.UP*rules.bell_offset)
	bells.append(center+Vector2.DOWN*rules.bell_offset)

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	hit=false
	hits=0
	rung=false
	p=Vector2.ZERO
	target=Vector2.ZERO
	_previous=Vector2.ZERO
	notice=""
	notice_left=0.0
	_place(Vector2(rules.center[0],rules.center[1]))

func _report(message):
	notice=message
	notice_left=rules.notice

func defeat(g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	var stopped=phase!="rest"
	if not g.chimes.spent: g.chimes.clear()
	_retire()
	_report("击钟人倒下 · 声环消散" if stopped else "击钟人倒下")

func _warn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	_place(g.CENTER)
	p=g.CENTER+Vector2.RIGHT*(rules.offset if index%2 else -rules.offset)
	target=g.hero
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.bell_striker=true
	foe.r=int(rules.foe_radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.dir=p.direction_to(target if p!=target else g.CENTER)
	hit=false
	hits=0
	rung=false
	radius=0.0
	notice=""
	notice_left=0.0
	_enter("warn",rules.warn,"击钟人蓄力 · 准备穿环")
	g.fx("ring",p,g.GOLD,0.28,foe.r+15)
	g.play_fx("raise")
	g.chimes.prepare(g)

func _touch(g,old,next,start,end,source=""):
	if hit: return
	var before=p.distance_to(start)-old
	var after=p.distance_to(end)-next
	var width=rules.width+g.PLAYER_RADIUS
	if minf(before,after)>width or maxf(before,after)<-width: return
	# Crossing while immune also spends this wave. A second crossing
	# after the dash ends cannot deal a delayed hit.
	hit=true
	if g.dash>0 or g.invul>0:
		_report("避开声环")
		return
	hits=1
	g.hurt(rules.source if source=="" else source,p-g.hero)

func _rest(minimum=0.0):
	radius=0.0
	_enter("rest",maxf(rules.rest,minimum),"钟声已停 · 追击击钟人")

func _advance(g):
	var old=radius
	var next=rules.radius*progress
	var reach=p.distance_to(bells[0])
	var start=_previous
	if not rung and next+0.000001>=reach:
		# Both bells are equidistant. Split a long frame at their common
		# arrival time: a lethal counter stops only the remaining sweep.
		next=maxf(next,reach)
		var crossing=start.lerp(g.hero,(reach-old)/(next-old))
		_touch(g,old,reach,start,crossing)
		radius=reach
		rung=true
		g.chimes.ring(g)
		if foe==null or phase!="ring": return
		if foe.hp<=0:
			defeat(g,foe)
			return
		if g.chimes.duet:
			_rest(g.chimes.rules.duet_weak)
			_report("双钟齐鸣 · 声环消散")
			return
		old=reach
		start=crossing
	radius=next
	_touch(g,old,radius,start,g.hero)
	if left<=0: _rest()

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		_previous=g.hero
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	foe.p=p
	foe.push=Vector2.ZERO
	if phase=="ring":
		_advance(g)
	elif left<=0:
		if phase=="warn":
			_enter("ring",rules.ring,"冲刺穿环 · 或撤到声环外")
			g.fx("ring",p,g.RED,0.21,foe.r+6)
			g.play_fx("bell")
		elif phase=="rest": _retire()
	_previous=g.hero
