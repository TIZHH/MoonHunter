extends RefCounted

var rules
var phase="idle"
var round_no=0
var shooter=null
var first_reply=""
var reply=""
var hint=""
var _flight=null
var _next=INF
var _limit=INF
var _hearts=0

func reset():
	phase="idle"
	round_no=0
	shooter=null
	first_reply=""
	reply=""
	hint=""
	_flight=null
	_next=INF
	_limit=INF

func begin(g):
	rules=g.range_rules.arrow_drill
	g.hp=int(rules.hearts)
	g.invul=0
	g.glade.begin(true)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	_enter(g,false)

func _enter(g,second):
	var r=g.night.director.rules.arrow_cut
	round_no=2 if second else 1
	phase="second" if second else "first"
	_next=INF
	_limit=g.elapsed+rules.timeout
	_flight=null
	_hearts=g.hp
	reply=""
	if second:
		# Put the hunter between the bow and the grass. The flank closes
		# from behind while the two runners follow the incoming arrow.
		var patch=g.glade.patches[int(rules.plant)]
		# Refresh the lane, not the player's hearts, mask or skill clocks.
		g.night.fox_return.reset()
		g.grass.clear()
		g.grass_wire.begin(g.STAG in g.pair)
		g.shots.clear()
		g.zones.clear()
		g.hero=patch-Vector2.RIGHT*rules.cover_gap
		g.dash=0
		g.invul=0
		for distance in [rules.front,rules.rear]:
			var runner=g.spawn(0,g.hero-Vector2.RIGHT*distance)
			runner.speed=rules.pursuit
		var flank=g.spawn(0,patch+Vector2.RIGHT*rules.flank)
		flank.speed=rules.flank_speed
		hint="先别动 · 等红线对准右边的草"
	else:
		var center=g.hero+Vector2.RIGHT*r.depth
		var lamp=g.spawn(0,center+Vector2.UP*r.spread)
		g.night.creatures.assign(g,lamp,"lantern",r.health,1.0)
		lamp.arrow_lamp=true
		lamp.heal_duration=r.duration
		var ally=g.spawn(0,center+Vector2.DOWN*r.spread)
		ally.arrow_patient=true
		ally.maxhp*=r.patient_health
		ally.hp=ally.maxhp*r.remaining
		ally.bound_until=g.elapsed+g.night.creatures.by_id.lantern.delay+r.duration+r.recovery
		hint="先别动 · 等红线穿过绿线"
	var axis=Vector2.LEFT if second else Vector2.RIGHT
	shooter=g.spawn(2,g.hero+axis*r.archer)
	shooter.arrow_archer=true
	shooter.cd=r.aim_delay

func finished():
	return phase in ["win","lose"]

func settling():
	return phase=="second" and _next!=INF

func _finish(g,won,note):
	phase="win" if won else "lose"
	reply=note
	g.queued_card=false
	g.walking=Vector2.ZERO
	g.play_fx("ready" if won else "boom")

func _advance(g):
	first_reply="断疗后躲开了箭"
	if _hearts>g.hp: first_reply="断疗成功 · 失去一心"
	elif g.night.fox_return.hits>0: first_reply="断疗后折箭命中"
	elif g.parries>0: first_reply="断疗后挡下了箭"
	reply=first_reply+" · 下一箭从左来"
	phase="break"
	_next=g.elapsed+rules.break_time
	# Do not let a stray arrow or a lingering tower solve the next lane.
	g.enemies.clear()
	g.shots.clear()
	g.zones.clear()
	shooter=null
	_flight=null

func _guide(g):
	var fox=g.current()==g.FOX and g.card_cd<=0
	var first=round_no==1
	if _flight==null and shooter.windup<=0: return
	var shot=shooter if _flight==null else _flight
	if first and not g.night.creatures.heal_cut.by_arrow:
		hint="上下移开 · 让箭切断绿线" if g.arrow_cut_target(shot)!=null else "箭偏了 · 下次等金色箭头"
		return
	if _flight!=null and (g.hero-_flight.p).dot(_flight.v)<0:
		hint="断疗成功" if first else "箭已飞过 · 看右边的草"
		return
	if fox:
		if _flight!=null and _flight.t>0 and g.in_technique(g.Book.technique(g.FOX,g.next_card()),g.hero,g.aim,_flight.p): hint="金圈亮了 · 按 E 折箭"
		else: hint="等金圈按 E 折箭 · 或侧移"
	elif first: hint="已断疗 · 小心来箭"
	elif g.ember_target(shot)==rules.plant: hint="上下移开 · 让箭点燃萤草"
	else: hint="没有瞄准草 · 留意红线"

func _in_flight(g):
	if _flight==null: return true
	if _flight.t<=0 or g.elapsed>=_limit: return false
	# Running towards the shooter can put the arrow behind the hunter
	# long before it reaches the patch. Only stop after passing the goal.
	var goal=g.hero if round_no==1 else g.glade.patches[int(rules.plant)]
	return (_flight.p-goal).dot(_flight.v.normalized())<rules.clear

func resolve(g):
	if phase=="break":
		if g.elapsed>=_next: _enter(g,true)
		return
	if settling():
		if g.elapsed>=_next: _finish(g,true,reply)
		return
	if g.hp<=0:
		_finish(g,false,"红线锁定后侧移" if g.last_hit=="敌方弹幕" else "留意身边的追兵")
		return
	if _flight==null:
		for b in g.shots:
			if b.has("ember_owner"):
				_flight=b
				# Exactly one attempt per lane, even during a long retreat.
				shooter.cd=INF
				break
	if _flight==null and (shooter.hp<=0 or g.elapsed>=_limit):
		_finish(g,false,"留住射手 · 先等它放箭")
		return
	if not g.night.fox_return.active.is_empty():
		hint="折箭 · 沿原路打回"
		return
	if _in_flight(g):
		_guide(g)
		return
	if round_no==1:
		if g.night.creatures.heal_cut.by_arrow: _advance(g)
		else: _finish(g,false,"未断疗 · 等金色箭头再移开")
		return
	var returns=g.night.fox_return
	if _flight.get("lit_patch",-1)==rules.plant:
		reply="借箭点草 · 追兵爆燃" if g.grass.blasts>0 else "借箭点燃萤草"
	elif returns.runner_hits>0:
		reply="折箭命中追兵 × %d"%returns.runner_hits
	elif returns.hits>0:
		_finish(g,false,"只打中射手 · 等追兵入线")
		return
	else:
		_finish(g,false,"未点草 · 等红线对准草再移开")
		return
	_next=g.elapsed+rules.result_delay
