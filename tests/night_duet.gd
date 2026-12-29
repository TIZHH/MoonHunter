extends "res://tests/ferry_play.gd"

var room
var duel

func _capture(id):
	room.queue_redraw()
	await snap("n142_"+id)

func _step(count,dir=Vector2.ZERO):
	room.walking=dir
	for i in count: room.step(DT)
	room.walking=Vector2.ZERO

func _until(phase,warning=false):
	for i in 360:
		if duel.phase==phase and (not warning or (duel.foe!=null and duel.foe.windup>0)): return true
		if room.practice_finished(): break
		room.step(DT)
	check(false,"expected "+phase+" got "+duel.phase+" at "+str(room.elapsed))
	return false

func _fresh():
	duel=room.duet
	check(room.duet_drill and duel.phase=="mantis" and room.hp==2,"fresh two-heart challenge")
	check(not duel.swept and not duel.answered and room.elapsed==0,"clear both counters and clock")
	check(room.current()==g.pair[f.edit] and room.card_cd<=0 and room.other_card_cd<=0,"restore original masks and skills")
	check(room.shots.is_empty() and room.zones.is_empty() and room.night.creatures.chime.caster==null,"no old shots, towers or ring")

func _retry():
	key(KEY_R)
	_fresh()

func _frozen():
	var before=[room.elapsed,room.hp,room.current(),room.card_cd,room.dash_cd]
	for code in [KEY_Q,KEY_E,KEY_SPACE]: key(code)
	_step(5)
	check(room.practice_finished() and before==[room.elapsed,room.hp,room.current(),room.card_cd,room.dash_cd],"result waits for retry")

func _both():
	if not _until("mantis",true): return
	_step(32,Vector2.UP)
	await _capture("sweep")
	if not _until("break"): return
	check(duel.swept and not duel.answered and room.hp==2,"walk out of the fan and scatter runners")
	_step(10)
	check(room.night.creatures.sweep.trap.caught_at>=0,"the tutorial push reaches a real patch")
	await _capture("break")
	if not _until("oracle",true): return
	_step(41)
	await _capture("ring")
	if not _until("win"): return
	check(duel.swept and duel.answered and room.hp==2,"two counters in one attempt")
	print("double counter ",room.elapsed," life ",room.hp)
	await _capture("win")
	_frozen()

func _loss():
	_retry()
	room.attack_cd=INF
	if not _until("break"): return
	check(room.hp==1 and not duel.swept,"take the first slash and continue")
	key(KEY_E)
	key(KEY_Q)
	var cooldown=room.other_card_cd
	# Move away from the runners that survived the missed counter.
	_step(37,Vector2.LEFT)
	if not _until("oracle"): return
	check(room.hp==1 and room.current()==g.WOLF,"keep health and mask between encounters")
	check(room.other_card_cd>0 and room.other_card_cd<cooldown and room.card_cd<=0,"reserve E keeps cooling down")
	if not _until("oracle",true): return
	_step(25,Vector2.UP)
	if not _until("lose"): return
	check(room.hp==0 and room.last_hit==room.night.creatures.by_id.oracle.name and not duel.answered,"standing in the red band can lose the challenge")
	await _capture("lose")
	_frozen()

func _stay():
	_retry()
	_step(410)
	check(duel.phase=="lose" and not duel.swept,"default auto fire alone cannot clear the challenge")
	print("stand still ",room.elapsed," life ",room.hp," phase ",duel.phase," last ",room.last_hit)

func _kills():
	_retry()
	room.damage(duel.foe,duel.foe.hp)
	if not _until("oracle",true): return
	room.damage(duel.foe,duel.foe.hp)
	if not _until("win"): return
	check(not duel.swept and not duel.answered,"direct kills pass without counter credit")
	_retry()
	room.damage(duel.foe,duel.foe.hp)
	if not _until("oracle",true): return
	_step(48,Vector2.UP)
	if not _until("win"): return
	check(not duel.answered and room.hp==2,"leaving the ring is safe without a counter")

func _enter(id,click):
	var rows=g.night.creatures.rows
	for i in rows.size():
		if rows[g.creature_index].id==id: break
		key(KEY_RIGHT)
	check(rows[g.creature_index].id==id,"select "+id)
	await snap("n142_"+id)
	if not click: key(KEY_ENTER)
	elif DisplayServer.get_name()=="headless": g.activate("creature_duet")
	else:
		var buttons=g.buttons.filter(func(b):return b[1]=="creature_duet")
		check(buttons.size()==1,"one visible challenge button")
		if buttons.size()!=1: return false
		var event=InputEventMouseButton.new()
		event.position=buttons.front()[0].get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=true
		g._input(event)
		event.pressed=false
		g._input(event)
	room=g.trial_room
	check(room!=null and room.duet_drill,"enter from "+id)
	if room==null: return false
	_fresh()
	return true

func _leave():
	var selected=g.creature_index
	key(KEY_ESCAPE)
	check(g.mode=="creatures" and g.trial_room==null and g.creature_index==selected,"return to same page")
	key(KEY_ESCAPE)
	check(g.mode=="free_menu","return to preparation")

func _tower():
	for i in g.night.PAIRS.size():
		if g.STAG in g.pair: break
		key(KEY_TAB)
	if g.pair[f.edit]!=g.STAG: key(KEY_Q)
	key(KEY_B)
	if not await _enter("oracle",true): return
	check(room.current()==g.STAG,"selected starter enters either page")
	if not _until("mantis",true): return
	_step(32,Vector2.DOWN)
	if not _until("oracle",true): return
	key(KEY_E)
	key(KEY_Q)
	_step(48,Vector2.UP)
	await _capture("tower")
	if not _until("win"): return
	print("tower ",room.elapsed," life ",room.hp," sweep ",duel.swept," reply ",duel.answered)
	check(room.current()!=g.STAG and duel.answered and room.night.creatures.chime.relayed,"leave a live tower and switch")
	_retry()
	room.damage(duel.foe,duel.foe.hp)
	if not _until("oracle",true): return
	key(KEY_E)
	room.hp=1
	_step(24,Vector2.UP)
	if not _until("lose"): return
	check(duel.answered and room.last_hit==room.night.creatures.by_id.oracle.name,"tower scores even on a lethal ring")
	_retry()
	_leave()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="user://duet-test.dat"
	g.new_hunt(true)
	g.launch_wave()
	var saved=g.checkpoint.duplicate(true)
	check(saved.has("night_version"),"existing test checkpoint")
	g.new_hunt(true)
	var pair=g.pair.duplicate()
	var rng=g.encounter_rng.state
	var owned=g.growth.owned.duplicate(true)
	key(KEY_B)
	g.activate("creature_pick",0)
	key(KEY_ENTER)
	check(g.mode=="creatures" and g.trial_room==null,"ordinary enemies have no duet")
	if await _enter("mantis",false):
		await _both()
		_stay()
		await _loss()
		_kills()
		_leave()
		check(g.pair==pair and g.growth.owned==owned and g.encounter_rng.state==rng,"no progress or encounter RNG leaks")
		await _tower()
		check(g.checkpoint==saved and g.RunSave.read(g,g.save_path)==saved,"saved hunt untouched")
		key(KEY_R)
		check(g.trial_room!=null and g.trial_room.swap_drill and not g.trial_room.duet_drill,"reuse room for ordinary practice")
		key(KEY_ESCAPE)
	print("night duet failures: ",errors)
	quit(int(errors>0))
