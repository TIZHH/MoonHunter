extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/starfall.json"))
var active=false
var foe=null
var p=Vector2.ZERO
var source=Vector2.ZERO
var phase="idle"
var hint=""
var radius:float=rules.radius
var left=0.0
var duration=0.0
var progress=0.0
var owner=-1
var lured=false
var aligned=false
var index=0
var hits=0
var impacts=0
var backfires=0
var targets=[]

func begin(_g,enabled:bool):
	_clear()
	active=enabled
	index=0
	impacts=0
	backfires=0

func _enter(state,seconds,message):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0
	hint=message

func _clear():
	if foe!=null: foe.hp=0
	foe=null
	source=Vector2.ZERO
	p=Vector2.ZERO
	owner=-1
	lured=false
	aligned=false
	hits=0
	targets.clear()
	_enter("idle",0.0,"")

func _spawn(g,event):
	source=g.CENTER+Vector2(event[1],event[2])
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	g.encounter_rng.state=state
	foe.oracle=true
	foe.r=int(rules.oracle_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=0
	foe.dir=source.direction_to(g.CENTER)
	_enter("track",rules.track,"")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.32,38)
	g.play_fx("raise")

func enemy(_g,e,_dt):
	if not is_same(e,foe): return
	e.p=source
	e.push=Vector2.ZERO
	if not source.is_equal_approx(p): e.dir=source.direction_to(p)

func defeat(g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	match phase:
		"track":
			g.fx("interrupt",source,g.MINT,0.32)
			g.fx("note",source,g.MINT,0.64,0,Vector2.ZERO,0,0,"落星中止")
			_clear()
		"lock":
			# The locked position survives its caster, including the warning.
			aligned=false
			hint="落星仍会砸下 · 离开红圈"
		"impact":
			hint=""
		"rest":
			_clear()

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	p=bait.p if lured else g.hero
	owner=bait.get("mask",g.current()) if lured else g.current()
	if not source.is_equal_approx(p): foe.dir=source.direction_to(p)
	var reach=radius+foe.r
	aligned=source.distance_squared_to(p)<=reach*reach
	if aligned: hint="假身已罩住星占者 · 远离假身" if lured else "已罩住星占者 · 变红后离开"
	elif lured: hint="假身引星 · 将怪群引入圈内"
	elif g.next_card()==g.BAIT and g.card_cd<=0: hint="E 留假身引星 · 变红后撤离"
	else: hint="金圈罩住星占者 · 变红后撤离"

func _collect(g):
	# Keep the closest enemies in stable order. The oracle has its own hit
	# and does not use a slot, even when the circle contains a large pack.
	targets.clear()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("oracle") or e.has("hare") or e.has("knot"): continue
		var distance=p.distance_squared_to(e.p)
		var reach=radius+e.r
		if distance>reach*reach: continue
		var slot=targets.size()
		while slot>0 and distance<p.distance_squared_to(targets[slot-1].p):
			slot-=1
		if slot>=rules.limit: continue
		if targets.size()>=rules.limit: targets.pop_back()
		targets.insert(slot,e)

func _impact(g):
	# Commit before any lethal damage or fuse callback can retire the caster.
	_enter("impact",rules.impact,"")
	impacts+=1
	_collect(g)
	# A buried beast has its own counter hit. Spawn it after selecting ground targets.
	if g.burrow.active: g.burrow.strike(g,p,radius,owner)
	g.fx("pulse",p,g.GOLD,rules.impact,radius)
	g.burst(p,g.FLAME,12)
	g.play_fx("boom")
	g.impact_time=maxf(g.impact_time,0.045)
	if g.dash<=0 and g.invul<=0 and p.distance_squared_to(g.hero)<=radius*radius:
		g.hurt(rules.source,source-g.hero)
	if aligned and foe!=null and foe.hp>0:
		backfires+=1
		g.fx("note",source+Vector2.UP*32,g.MINT,0.74,0,Vector2.ZERO,0,0,"落星反噬")
		g.fx("ring",source,g.MINT,0.25,44)
		g.damage(foe,rules.backfire,false,owner)
		if foe!=null and foe.hp>0:
			foe.weak=maxf(foe.weak,rules.weak)
			hint="星占者易伤 · 趁机追击"
	for e in targets:
		if e.hp<=0: continue
		hits+=1
		g.fx("ring",e.p,g.GOLD,0.16,20)
		g.damage(e,rules.damage,false,owner)
	targets.clear()
	if hits>0:
		g.fx("note",p+Vector2.DOWN*19,g.GOLD,0.62,0,Vector2.ZERO,0,0,"落星 × "+str(hits))
	# Capture only a real impact, never a cancelled tracking circle.
	if g.relic.active: g.relic.drop(g,p)

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=-1
	while index<rules.events.size() and g.elapsed>=rules.events[index][0]:
		due=index
		index+=1
	if phase=="idle":
		if due>=0 and g.enemies.size()<g.MOB_LIMIT: _spawn(g,rules.events[due])
		return
	if phase=="track":
		if foe.ice>0 or foe.get("bound_until",0)>g.elapsed: return
		_aim(g)
	elif phase=="rest" and foe.weak<=0:
		hint=""
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left>0.000001: return
	match phase:
		"track":
			_enter("lock",rules.lock,"落星锁定 · 离开红圈")
			g.fx("ring",p,g.RED,0.18,radius)
			g.play_fx("warning")
		"lock":
			_impact(g)
		"impact":
			if foe==null: _clear()
			else: _enter("rest",rules.rest,hint)
		"rest":
			g.fx("ring",source,g.GOLD,0.23,30)
			_clear()
