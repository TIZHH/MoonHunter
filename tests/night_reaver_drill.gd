extends "res://tests/night_duet.gd"

func _shot(id):
	room.queue_redraw()
	await snap("n152_"+id)

func _fresh():
	duel=room.reaver_room
	check(duel.phase=="first" and duel.round_no==1 and room.hp==2 and room.elapsed==0,"reset both throws")
	check(duel.cuts==0 and duel.parries==0 and duel.blocks==0 and not room.practice_finished(),"clear counter credit")
	check(room.current()==g.pair[f.edit] and room.card_cd<=0 and room.other_card_cd<=0,"restore starter and both skills")
	check(room.shots.is_empty() and room.zones.is_empty() and not room.night.creatures.reaver.active(),"no remaining blades or zones")
	check(room.enemies.size()==4 and duel.foe!=null and duel.foe.p.x>room.hero.x,"right thrower with three escorts")

func _open_reaver(click=false):
	key(KEY_B)
	var rows=g.night.creatures.rows
	for i in rows.size():
		if rows[g.creature_index].id=="reaver": break
		key(KEY_RIGHT)
	check(rows[g.creature_index].id=="reaver","select the thrower")
	await snap("n152_book")
	if not click: key(KEY_ENTER)
	elif DisplayServer.get_name()=="headless": g.activate("creature_duet")
	else:
		var launch=g.buttons.filter(func(b): return b[1]=="creature_duet")
		check(launch.size()==1,"one challenge button")
		if launch.size()!=1: return false
		var event=InputEventMouseButton.new()
		event.position=launch[0][0].get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		for down in [true,false]:
			event.pressed=down
			g._input(event)
	room=g.trial_room
	check(room!=null and room.reaver_drill and not room.duet_drill,"open the reaver drill")
	if room==null or not room.reaver_drill: return false
	_fresh()
	return true

func _crossing():
	var reaver=room.night.creatures.reaver
	for stage in ["first","second"]:
		if not _until(stage,true): return
		var dir=Vector2.DOWN if stage=="first" else Vector2.UP
		check(duel.foe.p.direction_to(duel.foe.reaver_flank).dot(dir)>0.99,"read alternating flank "+stage)
		_step(10)
		await _shot(stage)
		_step(18,dir)
		for i in 190:
			if reaver.active() and reaver.blade.stage=="wait": break
			_step(1)
		check(reaver.dangerous(),"real return "+stage)
		if not reaver.dangerous(): return
		await _shot(stage+"_return")
		var score=2 if stage=="first" else 4
		for i in 90:
			if duel.cuts==score: break
			_step(1)
		check(duel.cuts==score and room.hp==2,"two live cuts "+stage)
		_step(4)
		await _shot(stage+"_hit")
		if stage=="first":
			if not _until("break"): return
			await _shot("gap")
	if not _until("win"): return
	check(room.hp==2 and duel.cuts==4 and duel.parries==0,"both volleys, no button or upgrade")
	print("double return ",snapped(room.elapsed,0.01)," cuts ",duel.cuts," hearts ",room.hp)
	await _shot("win")
	_frozen()

func _interruptions():
	_retry()
	if not _until("first",true): return
	for i in 100:
		if room.night.creatures.reaver.active(): break
		room.step(DT)
	check(room.night.creatures.reaver.active(),"wait for a live blade")
	_retry()
	room.damage(duel.foe,duel.foe.hp)
	if not _until("break"): return
	_retry()
	# Neither an early kill nor switching masks should reset the player.
	_step(12,Vector2.UP)
	var position=room.hero
	key(KEY_E)
	key(KEY_Q)
	var cooldown=room.other_card_cd
	room.damage(duel.foe,duel.foe.hp)
	if not _until("second"): return
	check(duel.round_no==2 and duel.foe.p.x<room.hero.x,"opposite side")
	check(room.hero==position and room.current()==room.WOLF,"carry position and mask")
	check(room.other_card_cd>0 and room.other_card_cd<cooldown and room.card_cd<=0,"reserve skill continues cooling")
	room.damage(duel.foe,duel.foe.hp)
	if not _until("win"): return
	check(duel.cuts==0 and duel.parries==0 and room.hp==2,"early kills clear without counter credit")
	_frozen()
	_retry()
	_step(720)
	check(duel.phase=="lose" and room.hp==0,"standing in both lanes loses")
	_frozen()
	_retry()
	room.damage(duel.foe,duel.foe.hp)
	room.hero=room.FIELD.position
	if _until("second"):
		check(duel.foe.p.x>room.hero.x and room.enemies.size()==4,"switch flank at the corner")
		for e in room.enemies: check(room.FIELD.has_point(e.p) and e.p.distance_to(room.hero)>300,"safe wall spawn")
	_retry()

func _fox_drill():
	for i in g.night.PAIRS.size():
		if g.pair==[g.CROW,g.FOX]: break
		key(KEY_TAB)
	if not await _open_reaver(true): return
	var reaver=room.night.creatures.reaver
	# The reserve can catch a blade without a button press. Only a
	# reflected shot earns the separate parry score.
	if not _until("first",true): return
	_step(10)
	_step(18,Vector2.DOWN)
	if not _until("break"): return
	check(duel.parries==0 and duel.blocks==1 and room.hp==2,"reserve block is not an E deflection")
	await _shot("guard")
	if not _until("second",true): return
	for i in 180:
		if reaver.dangerous() and room.hero.distance_to(reaver.blade.p)<90: break
		_step(1)
	key(KEY_Q)
	key(KEY_E)
	if not _until("win"): return
	check(duel.blocks==1 and duel.parries==1 and room.hp==2,"keep separate scores across throws")
	await _shot("mixed")
	_retry()
	for i in 240:
		if reaver.dangerous() and room.hero.distance_to(reaver.blade.p)<90: break
		room.step(DT)
	check(reaver.dangerous() and room.hp==2,"incoming blade before contact")
	key(KEY_Q)
	await _shot("fox")
	key(KEY_E)
	if _until("break"):
		check(room.current()==room.FOX and duel.parries==1 and duel.cuts==0 and room.hp==2,"switch and parry the outgoing blade")
		await _shot("parry")
		if _until("second"):
			check(duel.parries==1 and room.card_cd>0,"keep credit and cooldown into second throw")
	_retry()
	_leave()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="user://reaver-drill-test.dat"
	g.new_hunt(true)
	g.launch_wave()
	var saved=g.checkpoint.duplicate(true)
	check(saved.has("night_version"),"seed isolated checkpoint")
	g.new_hunt(true)
	var before=[g.pair.duplicate(),f.edit,g.encounter_rng.state,g.growth.owned.duplicate(true)]
	if await _open_reaver():
		await _crossing()
		_interruptions()
		_leave()
		check(before==[g.pair,f.edit,g.encounter_rng.state,g.growth.owned],"no changes to the hunt or menu")
		await _fox_drill()
		check(g.checkpoint==saved and g.RunSave.read(g,g.save_path)==saved,"checkpoint untouched")
	print("night reaver drill failures: ",errors)
	quit(int(errors>0))
