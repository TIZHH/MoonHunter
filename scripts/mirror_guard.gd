extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mirror_guard.json"))
var active=false
var phase="idle"
var foe=null
var source=Vector2.ZERO
var dir=Vector2.LEFT
var energy=0
var owner=-1
var counters=0
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var notice=""
var notice_left=0.0
var broken=false
var spent=0
var hits=0
var _targets=[]

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _detach():
	if foe!=null:
		foe.erase("mirror_guard")
		foe.lured=false
		foe.push=Vector2.ZERO
	foe=null
	energy=0
	lured=false
	_enter("idle",0.0)

func begin(enabled:bool):
	_detach()
	active=enabled
	source=Vector2.ZERO
	dir=Vector2.LEFT
	owner=-1
	counters=0
	index=0
	notice=""
	notice_left=0.0
	broken=false
	spent=0
	hits=0
	_targets.clear()

func _report(text):
	notice=text
	notice_left=rules.notice

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	var target=bait.p if lured else g.hero
	if not source.is_equal_approx(target): dir=source.direction_to(target)
	foe.dir=dir

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	source=g.hero-dir*rules.distance
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	source.y=clampf(source.y,g.FIELD.position.y+foe.r,g.FIELD.end.y-foe.r)
	foe.p=source
	foe.mirror_guard=true
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	owner=-1
	energy=0
	spent=0
	hits=0
	broken=false
	_enter("track",rules.track)
	_aim(g)
	g.fx("ring",source,g.GOLD,0.27,foe.r+20)
	g.play_fx("raise")

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	_detach()
	notice=""
	notice_left=0.0

func _inside(point) -> bool:
	var delta=point-source
	return delta.length_squared()<=rules.reach*rules.reach and delta.dot(dir)>=delta.length()*cos(rules.half_angle)

func _collect(g,shield):
	_targets.clear()
	# Use the very same fan as the hostile attack. A dense pack consumes
	# the six slots from near to far, with spawn order as the tiebreaker.
	for e in g.enemies:
		if e.hp<=0 or is_same(e,shield) or e.k>=g.BOSS or not _inside(e.p): continue
		if e.has("breed") or e.has("hare") or e.has("knot") or e.has("standard") or e.has("slam") or g.fixed_caster(e): continue
		var distance=source.distance_squared_to(e.p)
		var slot=_targets.size()
		while slot>0 and distance<source.distance_squared_to(_targets[slot-1].p):
			slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)

func _expose(g,e):
	_detach()
	e.weak=maxf(e.weak,rules.weak)
	# A backstab can put the hunter inside the body when regular AI resumes.
	# Let the telegraphed fan be the only possible hit during the transition.
	e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+rules.stun)

func _break(g,e,mask):
	# Commit the break before any splash deaths. A fuse on another victim
	# may kill the guard while its original back hit is still resolving.
	spent=energy
	broken=true
	counters+=1
	owner=mask if mask>=0 else g.current()
	_expose(g,e)
	var color=g.GOLD if spent==rules.cap else g.MINT
	if spent>0: g.fx("fan",source,color,0.32,rules.reach,Vector2.ZERO,dir.angle(),2*rules.half_angle)
	g.fx("interrupt",source,g.MINT,0.3)
	g.burst(source,color,10)
	g.impact_time=maxf(g.impact_time,0.045)
	g.play_fx("crack")
	if spent==0:
		_report("空盾击破 · 趁易伤追击")
		return
	_collect(g,e)
	for victim in _targets:
		if victim.hp<=0: continue
		hits+=1
		g.fx("cut",victim.p,g.HUES[owner],0.19,20,Vector2.ZERO,dir.angle())
		g.damage(victim,spent*rules.damage,false,owner)
	_targets.clear()
	var label="满能反扫" if spent==rules.cap else str(spent)+"层反扫"
	_report(label+" · 命中 "+str(hits)+" 敌" if hits>0 else label+"落空 · 盾卫易伤")

func intercept(g,e,amount,mask,origin=null) -> float:
	if not active or foe==null or not is_same(e,foe) or e.hp<=0 or amount<=0 or origin==null:
		return amount
	# Use the actual weapon, husk or return-blade origin. A throw placed
	# directly at the guard's feet neither charges nor breaks the shield.
	var depth=(origin-source).dot(dir)
	if depth<=-rules.back_depth+0.0001:
		_break(g,e,mask)
		return amount if e.hp>0 else 0.0
	if depth<=0.0001: return amount
	if energy<rules.cap:
		energy+=1
		var full=energy==rules.cap
		g.fx("ring",source+dir*e.r,g.GOLD,0.22,34 if full else 18)
		g.play_fx("ready" if full else "pluck")
		if full: _report("镜盾已满 · 从背后击破")
	elif e.hurt<=0:
		g.fx("ring",source+dir*e.r,g.GOLD,0.13,14)
	return amount*rules.front_multiplier

func _swing(g):
	var e=foe
	var interrupted=e.ice>0 or e.get("bound_until",0.0)>g.elapsed
	_expose(g,e)
	if interrupted:
		g.fx("interrupt",source,g.MINT,0.29)
		_report("扇斩中断 · 盾卫易伤")
		return
	g.fx("fan",source,g.RED,0.27,rules.reach,Vector2.ZERO,dir.angle(),2*rules.half_angle)
	g.play_fx("slash")
	if g.dash<=0 and g.invul<=0 and _inside(g.hero):
		g.hurt(rules.source,-dir)
	_report("扇斩收势 · 盾卫易伤")

func tick(g,dt):
	if not active: return
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if foe==null:
		if due: _spawn(g)
		return
	foe.p=source
	foe.push=Vector2.ZERO
	if phase=="track": _aim(g)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return
	if phase=="track":
		_enter("lock",rules.lock)
		g.fx("ring",source+dir*foe.r,g.RED,0.18,30)
		g.play_fx("warning")
	else:
		_swing(g)
