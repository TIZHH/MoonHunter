extends "res://tests/night_duet.gd"

func _shot(id):
	room.queue_redraw()
	await snap("n167_"+id)

func _fresh():
	duel=room.web_room
	var web=room.night.web
	check(duel.phase=="first" and duel.round_no==1 and room.elapsed==0 and room.hp==duel.rules.hearts,"fresh first leap")
	check(room.uses_night_web() and not room.night.active and room.glade.active,"web rules without the night director")
	check(room.current()==g.pair[f.edit] and room.card_cd<=0 and room.other_card_cd<=0,"reset both masks and skills")
	check(duel.peak==0 and duel.burned==0 and duel.first_reply.is_empty(),"no old scores")
	check(not web.active(room) and web.burn_at==-INF and web.embers.is_empty(),"no old silk or sparks")
	check(room.shots.is_empty() and room.zones.is_empty() and room.night.snare.spider==null,"no old walls or locks")

func _open_web():
	key(KEY_B)
	var rows=g.night.creatures.rows
	if not g.subtle: await snap("n167_index")
	for i in rows.size():
		if rows[g.creature_index].id=="spider": break
		key(KEY_RIGHT)
	check(rows[g.creature_index].id=="spider","select spider in bestiary")
	if not g.subtle: await snap("n167_book")
	key(KEY_ENTER)
	room=g.trial_room
	check(room!=null and room.web_drill,"enter spider challenge")
	if room==null or not room.web_drill: return false
	_fresh()
	return true

func _lock(stage):
	for i in 160:
		if duel.phase!=stage: break
		var spider=room.night.snare.spider
		if spider!=null and spider.windup>0:
			check((spider.p.x>room.hero.x)==(stage=="first"),"opposite launch sides "+stage)
			return true
		room.step(DT)
	check(false,"missing leap "+stage+" at "+str(room.elapsed))
	return false

func _grass(show=false):
	if show: await _shot("start")
	_step(30,Vector2.UP)
	if not _lock("first"): return false
	check(room.night.snare.holds_patch(room,0),"first leap locks onto the upper grass")
	if show: await _shot("grass")
	if not _until("break"): return false
	check(not duel.first_reply.is_empty() and room.hp==duel.rules.hearts,"safe grass landing")
	if show: await _shot("gap")
	if not _until("second") or not _lock("second"): return false
	if show: await _shot("lock")
	return true

func _catch_pair():
	_step(45,Vector2.RIGHT)
	var web=room.night.web
	var waiting=false
	for i in 270:
		if web.count==2 or duel.finished(): break
		if web.count==1 and not waiting and g.WOLF in room.pair:
			waiting=duel.prompt(room,room.web_cast_contact()).contains("等两只")
		room.step(DT)
	if g.WOLF in room.pair: check(waiting,"show the choice to wait for both runners")
	check(web.active(room) and web.count==2 and duel.peak==2,"two live pursuers slowed together")
	return web.count==2

func _burn():
	if not await _grass(true): return
	if not _catch_pair(): return
	var web=room.night.web
	var cue=room.web_cast_contact()
	check(room.current()==g.CROW and cue!=null,"reserve fire preview")
	await _shot("swap")
	key(KEY_Q)
	check(room.current()==g.WOLF and room.web_cast_contact()==cue,"swap to wolf without losing contact")
	check(not duel.prompt(room,cue).contains("Q"),"no stale switch cue on the same frame")
	await _shot("ready")
	key(KEY_E)
	check(not web.active(room) and web.contact==cue and web.embers.size()==2,"burn two at the previewed knot")
	_step(16)
	check(not duel.finished(),"let the player see the fire before scoring")
	await _shot("burn")
	if not _until("win"): return
	check(room.hp==duel.rules.hearts and duel.burned==2 and duel.peak==2,"credit both ignitions")
	print("burn ",snapped(room.elapsed,0.01)," ",duel.first_reply," / ",duel.reply)
	await _shot("win")
	_frozen()

func _miss():
	_retry()
	if not _until("lose"): return
	check(duel.round_no==1 and room.hp<duel.rules.hearts and duel.peak==0,"first leap punishes standing still")
	await _shot("lose")
	_frozen()
	_retry()
	room.damage(duel.spider,duel.spider.hp)
	if not _until("lose"): return
	check(duel.round_no==1 and duel.first_reply.is_empty() and room.hp==duel.rules.hearts,"early kill cannot earn a grass catch")
	_retry()
	if not await _grass(): return
	if not _until("lose"): return
	check(duel.round_no==2 and duel.peak==0 and duel.burned==0,"second direct hit gives no web")
	_retry()
	if not await _grass(): return
	if not _catch_pair(): return
	_retry()

func _timing():
	# Use a real skill between rounds, then check that the second
	# landing starts clean without refunding either skill.
	_step(30,Vector2.UP)
	if not _until("break"): return
	key(KEY_Q)
	key(KEY_E)
	var cd=room.card_cd
	check(cd>0 and not room.zones.is_empty(),"wall in the opening lane")
	if not _until("second"): return
	check(room.current()==g.WOLF and room.zones.is_empty(),"only the mask carries over")
	check(room.card_cd>0 and room.card_cd<cd and room.other_card_cd<=0,"retain both skill timers")
	_retry()
	if not await _grass(): return
	_step(29,Vector2.RIGHT)
	_step(40)
	check(room.night.web.active(room) and room.night.web.count==0,"empty web before pursuit")
	key(KEY_Q)
	key(KEY_E)
	if not _until("lose"): return
	check(duel.peak==0 and duel.burned==0 and duel.reply.contains("太早"),"burning too early gives a specific retry hint")
	_retry()

func _walk():
	for i in g.night.PAIRS.size():
		if g.WOLF not in g.pair: break
		key(KEY_TAB)
	g.subtle=true
	if not await _open_web(): return
	check(room.subtle and g.WOLF not in room.pair,"low effects without wolf")
	var reached=await _grass()
	if reached and _catch_pair():
		check(room.web_cast_contact()==null,"no wolf hint without wolf")
		await _shot("web_low")
		if _until("win"):
			check(room.hp==duel.rules.hearts and duel.peak==2 and duel.burned==0,"win with movement alone")
			print("walk ",snapped(room.elapsed,0.01)," ",duel.first_reply," / ",duel.reply)
			await _shot("win_low")
	_leave()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="user://web-drill-test.dat"
	g.new_hunt(true)
	g.launch_wave()
	var saved=g.checkpoint.duplicate(true)
	check(saved.has("night_version"),"isolated checkpoint")
	g.new_hunt(true)
	var before=[g.pair.duplicate(),f.edit,g.encounter_rng.state,g.growth.owned.duplicate(true)]
	if await _open_web():
		await _burn()
		await _miss()
		await _timing()
		_leave()
		check(before==[g.pair,f.edit,g.encounter_rng.state,g.growth.owned],"hunt and menu unchanged")
		await _walk()
		check(g.checkpoint==saved and g.RunSave.read(g,g.save_path)==saved,"saved hunt untouched")
		key(KEY_R)
		check(g.trial_room!=null and g.trial_room.swap_drill and not g.trial_room.uses_night_web(),"ordinary practice stays isolated")
		key(KEY_ESCAPE)
	print("night web drill failures: ",errors)
	quit(int(errors>0))
