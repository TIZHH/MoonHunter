extends "res://tests/night_creatures.gd"

var west
var east

func _capture(id):
	await snap("n139_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n139_"+id)

func _pair():
	_reset()
	west=_spawn("moth",-330)
	east=_spawn("moth",330)
	species.wings.begin(g,west,east)
	check(west.get("wing_order",0)==1 and east.get("wing_order",0)==2,"both flanks marked")
	_wait_for(west)
	check(east.windup<=0 and g.shots.is_empty(),"left leads, right waits")

func _wait_for(e):
	for i in 220:
		if e.windup>0 or g.mode!="fight": break
		frames(1)
	check(e.windup>0 and g.mode=="fight","live warning for "+str(e.get("wing_order",0)))
	check(west.hp<=0 or east.hp<=0 or minf(west.windup,east.windup)<=0,"only one warning at a time")

func _release(e):
	var overlap=false
	for i in 100:
		if e.windup<=0 or g.mode!="fight": break
		if west.hp>0 and east.hp>0 and west.windup>0 and east.windup>0: overlap=true
		frames(1)
	check(not overlap and e.windup<=0 and not e.has("wing_order"),"one completed warning, clear marker")

func _sequence(move):
	_pair()
	if move:
		g.night.add_gold(g)
		g.night.resolve(g)
		check(g.mode=="fight" and g.night.gold==1,"hold the reward through both volleys")
		frames(14)
		await _capture("first")
	_release(west)
	check(g.shots.size()==2 and g.shots.all(func(b): return b.v.x>0),"two from the west")
	if g.shots.size()==2:
		check(g.shots[0].v.y*g.shots[1].v.y<0,"opening gap straddles the player")
	_wait_for(east)
	check(g.hp==8 and east.lock==g.hero,"first gap is safe and second aim locks on the hunter")
	if east.windup<=0: return
	var origin=east.p
	var target=east.lock
	var gap=signf(east.dir.y)
	if move:
		var start=g.hero
		g.subtle=true
		await _capture("second")
		frames(20,Vector2.DOWN*gap)
		check(g.hero.distance_to(start)>70 and g.hero.distance_to(start)<80,"walk into gap without a dash")
		check(east.lock==target and g.mode=="fight","sidestep does not drag the aim")
		await _capture("gap")
		g.subtle=false
	_release(east)
	var shots=g.shots.filter(func(b): return b.v.x<0)
	check(shots.size()==2,"two from the east")
	var direct=0
	var side=0
	for shot in shots:
		if shot.v.normalized().dot(origin.direction_to(target))>0.9999: direct+=1
		elif signf(shot.v.y)==gap: side+=1
	check(direct==1 and side==1,"one shot on the lock, one beyond the gap")
	var travel=origin.distance_to(target)/species.by_id.moth.shot_speed
	frames(floori(travel/DT)-6)
	check(g.mode=="fight","no choice during the second approach")
	frames(12)
	if move:
		check(g.hp==8,"ordinary walking avoids all four shots")
		frames(75)
		check(g.mode=="growth" and g.night.gold==1,"open one deferred choice after crossing")
	else:
		check(g.hp==7 and g.last_hit==species.by_id.moth.name,"standing still costs one heart")

func _cancel():
	_pair()
	g.damage(west,west.hp)
	_wait_for(east)
	check(g.shots.is_empty(),"defeated lead cannot fire")
	_release(east)
	check(g.shots.size()==2 and g.shots.all(func(b): return b.v.x<0),"only the survivor fires")
	_pair()
	g.damage(east,east.hp)
	_release(west)
	check(g.shots.size()==2,"early kill leaves the lead intact")
	frames(150)
	check(g.hp==8 and not g.night.defer_choices(g),"no second shot or lingering choice lock")
	_pair()
	_release(west)
	_wait_for(east)
	g.interrupt_attack(east,g.MINT)
	frames(110)
	check(not east.has("wing_order") and east.windup<=0,"interruption spends the marked volley")
	check(g.shots.all(func(b): return b.v.x>0) and g.hp==8,"no right-side shot after interruption")

func _opening(crowd=false):
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.invul=0
	g.elapsed=367.46 if crowd else 370.46
	g.night.director.resume(g)
	g.attack_cd=0
	frames(181 if crowd else 1)
	west=species.wings.first
	east=species.wings.second
	print("spawn ",g.elapsed," group ",g.enemies.size()," hp ",g.hp," mode ",g.mode)
	check(west!=null and east!=null,"paired pack in live schedule")
	if west==null or east==null: return
	_wait_for(west)
	frames(18)
	if not crowd: await _capture("intro")
	_wait_for(east)
	print("lock ",g.elapsed," lead ",west.hp," second ",east.hp," hunter ",g.hp," mode ",g.mode)
	if east.windup<=0: return
	await _capture("crowd" if crowd else "turn")
	frames(20,Vector2.DOWN*signf(east.dir.y))
	for i in 190:
		if not species.wings.busy(g): break
		frames(1)
	print("escape ",g.elapsed," hp ",g.hp," last hit ",g.last_hit," mode ",g.mode)
	check(g.hp==8 and not species.wings.busy(g),"sidestep in live pack")

func _edges():
	for corner in [g.FIELD.position,g.FIELD.end]:
		_reset()
		g.hero=g.bound(corner)
		g.elapsed=370.46
		g.night.director.resume(g)
		frames(1)
		west=species.wings.first
		east=species.wings.second
		check(west!=null and east!=null,"usable sites near the wall")
		if west==null or east==null: continue
		g.next_spawn=INF
		_wait_for(east)
		check(g.creature_cues.has_gap(g,east,species.by_id.moth),"safe gate stays inside the field")
		frames(20,Vector2.DOWN*signf(east.dir.y))
		frames(165)
		check(g.hp==8,"walk into the room away from a wall")
	_reset()
	g.elapsed=370.46
	g.night.director.resume(g)
	_spawn("moth",256)
	frames(1)
	check(species.wings.first==null and species.wings.second==null,"one existing moth prevents the paired spawn")
	_pair()
	g.night.director.resume(g)
	check(not species.wings.busy(g),"restored schedule forgets old warnings")

func _return():
	arena(g.CROW,g.FOX)
	g.hero=g.CENTER
	g.invul=0
	g.night.director.next_panther=INF
	west=_spawn("moth",-330)
	east=_spawn("moth",330)
	species.wings.begin(g,west,east)
	_wait_for(east)
	_release(east)
	frames(59)
	key(KEY_Q)
	var bystander=dummy(169)
	var hp=east.hp
	await _capture("before")
	key(KEY_E)
	var expected=16*g.night.rules.skill_scale[g.FOX]*species.by_id.moth.reflect
	check(g.parries==1 and g.night.recap.event=="wing_return","Q to fox, E returns the direct pellet")
	check(is_equal_approx(east.hp,hp-expected) and bystander.hp==bystander.maxhp,"return hits shooter over nearer enemy")
	check(is_equal_approx(g.dealt[g.FOX],expected) and g.dealt[g.CROW]==0,"fox receives return credit once")
	frames(6)
	await _capture("return")
	frames(36)
	check(g.hp==8 and g.parries==1,"parried round cannot hit twice")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	await _sequence(false)
	await _sequence(true)
	_cancel()
	await _opening()
	await _opening(true)
	_edges()
	await _return()
	print("night wings failures: ",errors)
	quit(int(errors>0))
