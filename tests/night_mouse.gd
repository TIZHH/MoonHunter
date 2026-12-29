extends "res://tests/night_creatures.gd"

func _arrive():
	g.attack_cd=INF
	frames(6)
	var mice=g.enemies.filter(func(e):return e.get("species","")=="mouse")
	check(mice.size()==1 and g.enemies.size()==2,"one mouse replaces a runner")
	if mice.size()!=1: return null
	var e=mice[0]
	check(e.launch in g.glade.patches and e.lock in g.glade.patches and e.launch!=e.lock,"route joins both patches")
	return e

func _encounter():
	_reset()
	g.elapsed=170.99
	g.night.director.resume(g)
	return _arrive()

# Advance only the mouse to isolate contact and escape from the escorts.
func _until(e,state):
	var ticks=0
	while e.mouse_state!=state and e.hp>0 and ticks<480:
		g.update_enemy(e,DT,null)
		ticks+=1
	check(e.mouse_state==state,"reached "+state)
	return ticks

func _escape():
	var e=_encounter()
	if e==null: return
	var before=g.night.loot.snapshot()
	g.hero=g.FIELD.position
	_until(e,"run")
	var origin=e.p
	g.update_enemy(e,DT,null)
	var step=origin.distance_to(e.p)
	g.chill(e,1,g.CROW)
	origin=e.p
	g.update_enemy(e,DT,null)
	var slow=origin.distance_to(e.p)
	check(slow>0 and slow<step,"crow slows the running mouse")
	_until(e,"escaped")
	check(e.hp<=0 and e.p.is_equal_approx(e.lock) and not e.mouse_blocked,"unopposed escape at destination")
	g.damage(e,100,true,g.CROW)
	check(g.hp==8 and g.kills==0 and g.night.loot.snapshot()==before,"escape pays nothing and takes nothing")

func _intercept():
	var e=_encounter()
	if e==null: return
	g.hero=e.mouse_turn
	_until(e,"stumble")
	check(e.weak>0,"interception exposes a weak spot")
	var stop=e.p
	var ticks=_until(e,"run")
	check(e.mouse_blocked and e.p==stop and absf(ticks*DT-species.by_id.mouse.stumble)<=DT+0.0001,"one timed stop")
	var again=false
	for i in 480:
		if e.hp<=0: break
		g.update_enemy(e,DT,null)
		if e.mouse_state=="stumble": again=true
	check(not again and e.mouse_state=="escaped" and g.hp==8,"standing on the bend cannot trap it or cost health")

func _reward():
	_reset()
	g.hero=g.FIELD.position+Vector2(2,2)
	g.elapsed=170.99
	g.night.director.resume(g)
	var saved=g.RunSave.snapshot(g)
	var first=_arrive()
	if first==null: return
	var route=[first.p,first.launch,first.mouse_turn,first.lock]
	g.night.restore(g,saved)
	var e=_arrive()
	if e==null: return
	check(route==[e.p,e.launch,e.mouse_turn,e.lock],"same route after restore near a corner")
	g.damage(e,e.maxhp+1,true,g.WOLF)
	g.damage(e,e.maxhp,true,g.CROW)
	check(g.kills==1 and g.final_hits[g.WOLF]==1 and is_equal_approx(g.dealt[g.WOLF],e.maxhp),"early kill credits one mask once")
	var loot=g.night.loot
	var value=0
	for item in loot.active:
		if item.kind==loot.XP: value+=item.value
	check(value==1+int(species.by_id.mouse.bonus) and loot.gold_wait==1 and loot.heart_wait==1,"extra crystals do not advance pity")
	var paid=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,paid),"bonus crystals survive checkpoint validation")
	var invalid=paid.duplicate(true)
	invalid.elapsed=species.by_id.mouse.start-1
	check(not g.RunSave.valid(g,invalid),"no bonus before the encounter")
	invalid.elapsed=paid.elapsed
	invalid.loot.totals[0]+=1
	check(not g.RunSave.valid(g,invalid),"reject more than one bonus")
	g.night.restore(g,paid)
	check(g.night.loot.snapshot()==paid.loot and g.kills==1,"uncollected reward restored exactly once")

func _photo(id):
	await snap("n146_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n146_"+id)

# Leave the previous pack, automatic attacks and the pickup radius intact.
func _field(mask,intercept):
	arena(mask,g.WOLF if mask!=g.WOLF else g.CROW)
	g.elapsed=168.20
	g.night.director.resume(g)
	g.attack_cd=0
	g.subtle=mask==g.WOLF
	f.stats[0]=3
	f.stats[1]=2
	g.night.level=6
	g.power=f.power()
	g.other_power=g.power
	frames(174)
	var mice=g.enemies.filter(func(e):return e.get("species","")=="mouse")
	check(mice.size()==1,"mouse spawns with automatic attacks")
	if mice.is_empty(): return
	var e=mice[0]
	var stopped=-1
	for i in 420:
		if g.mode!="fight" or e.hp<=0: break
		if i==36 and intercept: await _photo("low" if g.subtle else "route")
		if i==36 and not intercept: await _photo("turn")
		if e.mouse_blocked and stopped<0:
			stopped=i
			if intercept: await _photo("caught_"+str(mask))
		if stopped>=0 and i==stopped+4: key(KEY_E)
		var to=e.mouse_turn if stopped<0 else e.p
		var chase=intercept and i>15 and to.distance_to(g.hero)>5
		frames(1,g.hero.direction_to(to) if chase else Vector2.ZERO)
	print("mouse ",mask," intercept ",intercept," at ",g.elapsed," state ",e.mouse_state," hp ",g.hp," extra ",g.night.loot.totals[0]-g.kills)
	if intercept:
		check(e.mouse_blocked and e.hp<=0 and e.mouse_state!="escaped","a real interception pays")
		check(g.night.loot.totals[0]==g.kills+int(species.by_id.mouse.bonus),"one bonus with crowd")
		await _photo("reward_"+str(mask))
	else:
		check(not e.mouse_blocked and e.mouse_state=="escaped" and g.night.loot.totals[0]==g.kills,"centre does not block the route")
		await _photo("miss")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_escape()
	_intercept()
	_reward()
	await _field(g.FOX,false)
	await _field(g.FOX,true)
	await _field(g.WOLF,true)
	print("night mouse failures: ",errors)
	quit(int(errors>0))
