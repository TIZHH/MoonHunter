extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/pendulum.json"))
const CUTS=["冲刺","剑气","雷索","回刃","远投"]

var active=false
var foe=null
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var source=Vector2.ZERO
var p=Vector2.ZERO
var ball=Vector2.ZERO
var from_point=Vector2.ZERO
var owner=-1
var lured=false
var notice=""
var notice_left=0.0
var index=0
var counters=0
var impacts=0
var hits=0
var _side=-1
var _seen=[]

func begin(enabled:bool):
	if foe!=null: foe.hp=0
	foe=null
	active=enabled
	source=Vector2.ZERO
	p=Vector2.ZERO
	ball=Vector2.ZERO
	from_point=Vector2.ZERO
	owner=-1
	notice=""
	notice_left=0.0
	index=0
	counters=0
	impacts=0
	hits=0
	_side=-1
	_idle()

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _idle():
	_enter("idle",0.0)
	_seen.clear()
	lured=false
	if foe!=null: foe.lured=false

func _report(text):
	notice=text
	notice_left=rules.notice

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	p=bait.p if lured else g.hero
	ball=p
	if p!=source: foe.dir=source.direction_to(p)

func _start(g):
	if foe==null:
		if g.enemies.size()>=g.MOB_LIMIT: return
		source=g.CENTER+Vector2(rules.offset[0]*_side,rules.offset[1])
		_side=-_side
		var state=g.encounter_rng.state
		foe=g.spawn(3,source)
		g.encounter_rng.state=state
		foe.pendulum=true
		foe.r=int(rules.caster_radius)
		foe.speed=0
		foe.hp=rules.hp
		foe.maxhp=foe.hp
	foe.p=source
	foe.push=Vector2.ZERO
	hits=0
	owner=-1
	from_point=Vector2.ZERO
	_enter("track",rules.track)
	_aim(g)
	g.fx("ring",source,g.GOLD,0.27,40)
	g.play_fx("raise")

func defeat(g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	var cancelled=phase=="track" or phase=="lock"
	foe=null
	_idle()
	if cancelled:
		g.fx("interrupt",source,g.MINT,0.3)
		g.fx("ring",p,g.MINT,0.2,rules.core)
		_report("击破悬灯使 · 坠灯中止")

func cut(g,a,b,width,mask,kind:String) -> bool:
	if not active or phase!="lock" or foe==null or foe.hp<=0: return false
	if kind not in CUTS or mask<0 or mask>=g.HUES.size(): return false
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
	var reach=rules.core+maxf(0.0,width)
	if foot.distance_squared_to(p)>reach*reach: return false
	# Commit before any callback: even overlapping sword trails or two ends
	# of one lightning cord can turn the lamp around only once.
	from_point=p
	ball=p
	owner=mask
	counters+=1
	_enter("return",maxf(rules.min_return,p.distance_to(source)/rules.return_speed))
	_report(kind+"断芯 · 悬灯回击")
	g.fx("ring",p,g.MINT,0.24,rules.core*2.0)
	g.fx("cut",p,g.GOLD,0.2,rules.core,Vector2.ZERO,(b-a).angle())
	g.burst(p,g.HUES[owner],8)
	g.impact_time=maxf(g.impact_time,0.035)
	g.play_fx("parry")
	return true

func _impact(g):
	_enter("impact",rules.impact)
	impacts+=1
	g.fx("pulse",p,g.FLAME,rules.impact,rules.radius)
	g.burst(p,g.GOLD,11)
	g.play_fx("boom")
	if g.invul<=0 and g.dash<=0 and p.distance_squared_to(g.hero)<=rules.radius*rules.radius:
		g.hurt(rules.source,source-g.hero)

func _already_hit(e) -> bool:
	for old in _seen:
		if is_same(e,old): return true
	return false

func _sweep(g,old):
	# Resolve in travel order, including at zero distance. Only ordinary
	# enemies use the pierce budget; the caster always has a separate hit.
	var distance=old.distance_to(ball)
	while hits<int(rules.limit):
		var first=INF
		var victim=null
		for e in g.enemies:
			if e.hp<=0 or e.k>=g.BOSS or e.has("pendulum") or e.has("hare") or e.has("knot"): continue
			if _already_hit(e): continue
			var reach=rules.width+e.r
			var fraction=0.0
			if old.distance_squared_to(e.p)>reach*reach:
				if distance<=0: continue
				fraction=Geometry2D.segment_intersects_circle(old,ball,e.p,reach)
				if fraction<0: continue
			if fraction<first:
				first=fraction
				victim=e
		if victim==null: break
		_seen.append(victim)
		hits+=1
		g.fx("cut",victim.p,g.HUES[owner],0.15,19,Vector2.ZERO,(source-from_point).angle())
		g.damage(victim,rules.damage,false,owner)
		# A marked enemy may die and kill the caster inside damage().
		if phase!="return" or foe==null: return

func _backlash(g):
	_idle()
	g.fx("interrupt",source,g.MINT,0.29)
	g.fx("ring",source,g.GOLD,0.23,54)
	g.burst(source,g.HUES[owner],9)
	g.impact_time=maxf(g.impact_time,0.048)
	g.play_fx("crack")
	g.damage(foe,rules.backlash,false,owner)
	if foe!=null and foe.hp>0:
		foe.weak=maxf(foe.weak,rules.weak)
		_report("灯击破防 · 趁机追击")
	else:
		_report("回灯击破悬灯使")

func tick(g,dt):
	if not active: return
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left==0: notice=""
	if foe!=null:
		if foe.hp<=0: defeat(g,foe)
		else:
			foe.p=source
			foe.push=Vector2.ZERO
	var due=false
	while index<rules.events.size() and g.elapsed>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _start(g)
		return
	if phase=="track":
		if foe.ice>0 or foe.get("bound_until",0)>g.elapsed: return
		_aim(g)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="return":
		var old=ball
		ball=source if left==0.0 else from_point.lerp(source,progress)
		_sweep(g,old)
		if phase=="return" and left==0.0: _backlash(g)
		return
	if left>0: return
	match phase:
		"track":
			_enter("lock",rules.lock)
			g.fx("ring",p,g.GOLD,0.22,rules.core)
			g.play_fx("warning")
		"lock": _impact(g)
		"impact": _idle()
