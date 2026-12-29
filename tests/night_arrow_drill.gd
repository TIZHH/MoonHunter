extends "res://tests/night_duet.gd"

func _shot(id):
	room.queue_redraw()
	await snap("n164_"+id)

func _fresh():
	duel=room.arrow_room
	check(duel.phase=="first" and duel.round_no==1 and room.elapsed==0 and room.hp==2,"start with two hearts")
	check(room.uses_night_arrows() and not room.night.active and room.glade.active,"night arrows without the hunt director")
	check(room.current()==g.pair[f.edit] and room.card_cd<=0 and room.other_card_cd<=0,"restore masks and both skills")
	check(duel.first_reply.is_empty() and not room.practice_finished(),"clear previous scores")
	check(room.shots.is_empty() and room.night.fox_return.active.is_empty() and room.night.fox_return.hits==0,"no arrows left in either direction")
	check(not room.night.creatures.heal_cut.by_arrow and room.grass.left.max()==0,"no residual cut or fire")

func _open_arrow(click=false):
	key(KEY_B)
	var rows=g.night.creatures.rows
	for i in rows.size():
		if rows[g.creature_index].id=="lantern": break
		key(KEY_RIGHT)
	check(rows[g.creature_index].id=="lantern","select the lantern")
	await snap("n164_book")
	if not click: key(KEY_ENTER)
	elif DisplayServer.get_name()=="headless": g.activate("creature_duet")
	else:
		var buttons=g.buttons.filter(func(b): return b[1]=="creature_duet")
		check(buttons.size()==1,"single challenge button")
		if buttons.size()!=1: return false
		var event=InputEventMouseButton.new()
		event.position=buttons.front()[0].get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		for down in [true,false]:
			event.pressed=down
			g._input(event)
	room=g.trial_room
	check(room!=null and room.arrow_drill,"enter the lantern challenge")
	if room==null or not room.arrow_drill: return false
	_fresh()
	return true

func _lock(stage):
	if not _until(stage): return false
	for i in 150:
		if duel.shooter!=null and duel.shooter.windup>0:
			check((duel.shooter.p.x>room.hero.x)==(stage=="first"),"opposite bows "+stage)
			return true
		if duel.phase!=stage: break
		room.step(DT)
	check(false,"no bow warning "+stage+" at "+str(room.elapsed))
	return false

func _cut(low=false):
	if not _lock("first"): return false
	check(room.arrow_cut_target(duel.shooter)!=null,"red line crosses the green beam")
	if not low: await _shot("first")
	_step(22,Vector2.UP)
	for i in 210:
		if room.night.creatures.heal_cut.by_arrow or duel.phase!="first": break
		room.step(DT)
	check(room.night.creatures.heal_cut.by_arrow and room.hp==2,"cut the beam and sidestep")
	if not low: await _shot("cut")
	if not _until("break"): return false
	check(not duel.first_reply.is_empty() and room.hp==2,"remember the first counter")
	if not low: await _shot("gap")
	return _lock("second")

func _walk():
	if not await _cut(): return
	var patch=room.ember_target(duel.shooter)
	check(patch>=0,"second line aims at a patch")
	await _shot("second")
	_step(22,Vector2.DOWN)
	for i in 250:
		if duel.settling() or duel.finished(): break
		room.step(DT)
	_step(5)
	await _shot("blast")
	if not _until("win"): return
	check(room.hp==2 and room.current()==g.CROW and room.night.fox_return.hits==0,"win by walking only")
	check(patch>=0 and room.grass.blasts==1 and room.grass.hits>0 and room.dealt[g.CROW]>0,"ignite the occupied patch and hit the flank")
	print("walk ",snapped(room.elapsed,0.01)," ",duel.first_reply," / ",duel.reply)
	await _shot("win")
	_frozen()
	_retry()
	if not await _cut(true): return
	_step(22,Vector2.DOWN)
	_step(39,Vector2.LEFT)
	if not _until("win"): return
	check(room.hp==2 and room.grass.blasts==1,"keep tracking the arrow after running towards the bow")

func _miss():
	_retry()
	if not _lock("first"): return
	for i in 80:
		if room.shots.any(func(b): return b.has("ember_owner")): break
		room.step(DT)
	check(room.shots.any(func(b): return b.has("ember_owner")),"restart with a live hostile arrow")
	_retry()
	_step(780)
	check(duel.phase=="lose","standing still cannot win")
	await _shot("lose")
	_frozen()
	_retry()
	_step(48,Vector2.UP)
	if not _until("lose"): return
	check(duel.round_no==1 and not room.night.creatures.heal_cut.by_arrow,"moving before lock misses the beam")
	await _shot("early")
	_retry()

func _reflect():
	for i in g.night.PAIRS.size():
		if g.pair==[g.CROW,g.FOX]: break
		key(KEY_TAB)
	if g.pair[f.edit]!=g.FOX: key(KEY_Q)
	g.subtle=true
	if not await _open_arrow(true): return
	check(room.subtle and room.current()==g.FOX,"low effects and selected fox")
	if not await _cut(true): return
	for i in 240:
		if room.shots.any(func(b): return b.has("ember_owner") and b.p.distance_to(room.hero)<115): break
		if room.practice_finished(): break
		room.step(DT)
	await _shot("ready_low")
	key(KEY_E)
	check(not room.night.fox_return.active.is_empty(),"return the second arrow before it reaches the grass")
	_step(6)
	await _shot("flight_low")
	if not _until("win"): return
	check(room.hp==2 and room.night.fox_return.hits>0 and room.grass.left.max()==0,"actual reflected hit instead of grass fire")
	print("fox ",snapped(room.elapsed,0.01)," ",duel.first_reply," / ",duel.reply)
	await _shot("win_low")
	_frozen()
	_retry()
	_leave()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="user://arrow-drill-test.dat"
	g.new_hunt(true)
	g.launch_wave()
	var saved=g.checkpoint.duplicate(true)
	check(saved.has("night_version"),"isolated checkpoint")
	g.new_hunt(true)
	var before=[g.pair.duplicate(),f.edit,g.encounter_rng.state,g.growth.owned.duplicate(true)]
	if await _open_arrow():
		await _walk()
		await _miss()
		_leave()
		check(before==[g.pair,f.edit,g.encounter_rng.state,g.growth.owned],"hunt and menu unchanged")
		await _reflect()
		check(g.checkpoint==saved and g.RunSave.read(g,g.save_path)==saved,"existing save untouched")
		key(KEY_R)
		check(g.trial_room!=null and g.trial_room.swap_drill and not g.trial_room.uses_night_arrows(),"ordinary lesson disables arrow rules")
		key(KEY_ESCAPE)
	print("night arrow drill failures: ",errors)
	quit(int(errors>0))
