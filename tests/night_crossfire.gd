extends "res://tests/night_weapons.gd"

var shot
var guard
var bow
var lamp

func _line():
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.walking=Vector2.ZERO
	g.invul=0
	g.night.director.next_panther=INF
	guard=g.spawn(3,g.hero+Vector2.RIGHT*190)
	guard.night_elite=true
	guard.volley_guard=true
	guard.slam=Vector2.ZERO
	guard.speed=0
	guard.cd=0
	bow=g.spawn(2,g.hero+Vector2(330,-146))
	bow.speed=0
	shot.assign(g,bow,guard)
	bow.hp=200
	bow.maxhp=200
	lamp=g.spawn(0,g.hero+Vector2(320,32))
	g.night.creatures.assign(g,lamp,"lantern",1,0)
	guard.hp-=18
	lamp.cd=1.0
	g.update_enemy(guard,DT,null)
	check(is_same(shot.archer,bow) and bow.rays.size()==1 and guard.windup==0,"one arrow locks first")
	check(shot.crossing(g,bow)==null,"no return before ground lock")
	for i in 50:
		g.step(DT)
		if guard.windup>0: break
	check(guard.windup>0 and shot.crossing(g,bow)!=null,"red circle covers the actual arrow")

func _counter():
	_line()
	var center=guard.slam
	var axis=bow.dir.orthogonal()
	var on_line=bow.p+bow.dir*220
	guard.slam=on_line+axis*(g.SLAM_RADIUS+1)
	check(shot.crossing(g,bow)==null,"outside radius")
	guard.slam=on_line+axis*(g.SLAM_RADIUS-1)
	check(shot.crossing(g,bow)!=null,"inside radius")
	guard.slam=bow.p-bow.dir*150
	check(shot.crossing(g,bow)==null,"behind the archer")
	guard.slam=center
	g.switch_mask()
	g.walking=Vector2.DOWN
	for i in 38: g.step(DT)
	check(lamp.windup>0 and is_same(lamp.patient,guard),"real green beam")
	var hp=guard.hp
	for i in 22: g.step(DT)
	check(shot.archer==null and shot.stopped_heal and shot.last_return>0,"strike finished once")
	check(g.hp==8 and guard.hp==hp and lamp.windup<=0 and not lamp.has("patient") and lamp.cd>2,"walk out and break healing")
	check(bow.hp==200-shot.rules.damage and g.dealt[g.WOLF]==shot.rules.damage,"indirect return credited to active mask")
	check(not bow.has("volley_guard") and bow.rays.is_empty() and g.shots.is_empty(),"arrow not fired")
	shot.strike(g,guard)
	check(bow.hp==200-shot.rules.damage and g.night.loot.active.is_empty(),"no duplicate damage or loot")

func _exceptions():
	for reason in ["miss","cancel","kill","snipe","pull","far","stand"]:
		_line()
		var expect_arrow=reason in ["miss","cancel","kill"]
		match reason:
			"miss": guard.slam=g.hero+Vector2.DOWN*180
			"cancel": g.interrupt_attack(guard,g.MINT)
			"kill": g.damage(guard,guard.hp)
			"snipe": g.damage(bow,bow.hp)
			"pull": g.pull(g.hero,bow.p,20)
			"far": lamp.p=g.hero+Vector2.LEFT*300
		if expect_arrow: check(shot.crossing(g,bow)==null,"no false marker "+reason)
		if reason!="stand": g.hero+=Vector2.UP*160
		for i in 85: g.step(DT)
		check(shot.archer==null and g.shots.size()==int(expect_arrow),"one normal arrow or none "+reason)
		check((shot.last_return>0)==(reason in ["stand","far"]),"counter eligibility "+reason)
		if reason=="snipe": check(g.kills==1 and g.night.loot.totals[0]==1,"defeated shooter paid once")
		if reason=="far": check(not shot.stopped_heal,"distant light unaffected")
		if reason=="stand": check(g.hp==7 and g.last_hit=="重甲落锤","counter never negates hammer")

func _segment(minute):
	# Start just before the real elite. Keep the surrounding packs and normal
	# auto attack live. Walk after the red circle locks.
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.invul=0
	g.attack_cd=0
	g.walking=Vector2.ZERO
	g.elapsed=minute*60+34.75
	g.night.director.resume(g)
	var locked=false
	var aimed=false
	for i in 520:
		if g.mode=="pause": key(KEY_ESCAPE)
		if g.mode!="fight": break
		g.step(DT)
		if shot.archer!=null and not aimed:
			aimed=true
			await snap("n1352_aim_"+str(minute))
		if shot.crossing(g,shot.archer)!=null and not locked:
			locked=true
			g.walking=Vector2.UP
			await snap("n1352_line_"+str(minute))
		if shot.last_return>0 and g.elapsed-shot.last_return>=0.18:
			await snap("n1352_return_"+str(minute))
			break
	print("escort ",minute," aim ",aimed," locked ",locked," return ",shot.last_return," heal ",shot.stopped_heal," hp ",g.hp)
	check(locked and shot.last_return>0 and not g.night.hammer.caught,"counter in regular wave "+str(minute))

func _lesson():
	g.new_hunt(true)
	var save=g.checkpoint.duplicate(true)
	key(KEY_R)
	for i in 3: key(KEY_TAB)
	var room=g.trial_room
	check(room!=null and room.crossfire_drill,"fourth lesson")
	if room==null: return
	for move in [Vector2.ZERO,Vector2.UP,Vector2.DOWN]:
		key(KEY_R)
		room.subtle=move==Vector2.DOWN
		var state=room.night.crossfire
		check(room.elapsed==0 and state.archer==null and state.last_return<0,"reset arrow lesson")
		for i in 200:
			room.step(DT)
			if room.trainer.windup>0: break
		check(state.crossing(room,state.archer)!=null,"crossing visible before dodge")
		room.walking=move
		for i in 38: room.step(DT)
		if move!=Vector2.ZERO:
			room.queue_redraw()
			await snap("n1352_low" if room.subtle else "n1352_drill")
		for i in 30: room.step(DT)
		check(room.night.hammer.caught==(move==Vector2.ZERO) and state.last_return>0 and state.stopped_heal,"hammer, shot and healing")
		if move==Vector2.UP:
			room.queue_redraw()
			await snap("n1352_success")
	key(KEY_R)
	for i in 130:
		room.step(DT)
		if room.night.crossfire.archer!=null: break
	room.walking=Vector2.DOWN
	for i in 42: room.step(DT)
	check(room.trainer.windup>0 and room.night.crossfire.crossing(room,room.drill_archer)==null,"early walk misses the line")
	for i in 80: room.step(DT)
	check(room.night.crossfire.last_return<0 and room.drill_archer.pattern==1,"missed shot still fires")
	key(KEY_TAB)
	check(room.clash_drill and room.night.crossfire.archer==null and room.drill_archer==null,"clear crossfire on exit")
	key(KEY_TAB)
	check(room.swap_drill and room.night.clash.charger==null,"exit final lesson")
	key(KEY_ESCAPE)
	check(g.mode=="free_menu" and g.checkpoint==save,"no progress leaks")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	shot=g.night.crossfire
	_counter()
	_exceptions()
	for minute in [12,15]: await _segment(minute)
	await _lesson()
	print("night crossfire failures: ",errors)
	quit(int(errors>0))
