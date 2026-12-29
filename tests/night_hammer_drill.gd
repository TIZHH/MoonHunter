extends "res://tests/night_hammer.gd"

func _capture(room,id):
	room.queue_redraw()
	await snap("n170_"+id)

func _fresh(room):
	var h=room.night.hammer
	check(room.hammer_drill and room.trainer.get("hammer_lesson",false),"dedicated hammer lesson")
	check(room.elapsed==0 and room.enemies.size()==4 and not room.night.active,"reset the same four practice enemies")
	check(room.current()==g.pair[f.edit] and room.card_cd<=0 and room.other_card_cd<=0,"restore both masks and skills")
	check(h.landed<0 and h.shock_at<0 and h.shock_shell==null and room.zones.is_empty(),"no previous tower or arcs")
	check(room.hammer_follow<0 and room.drill_beetle in room.enemies,"fresh target with no weapon hit")
	check(room.night.creatures.shell_source.is_empty() and room.night.recap.event.is_empty(),"no old crack or event")

func _attempt(room,branch):
	_fresh(room)
	var h=room.night.hammer
	var guard=room.trainer
	var beetles=room.enemies.filter(func(e): return e.get("hammer_beetle",false))
	check(beetles.size()==1,"one runner replaced by a shield")
	if beetles.size()!=1: return
	var shell=beetles.front()
	for i in 300:
		if i==82 and branch=="tower":
			await _capture(room,"cast")
			key(KEY_E)
			key(KEY_Q)
			check(room.current()!=g.STAG and room.other_card_cd>0,"switch out without refunding the tower")
			await _capture(room,"wait")
		room.step(DT)
		if guard.windup>0: break
	check(guard.windup>0 and room.in_slam(guard.slam),"red circle locks the starting position")
	if guard.windup<=0: return
	var cast=branch in ["tower","reserve"]
	if branch=="reserve":
		check(room.current()!=g.STAG,"stag starts in reserve")
		key(KEY_Q)
	# Leave time to read the warning before committing to the cast and dodge.
	for i in 12: room.step(DT)
	check(h.can_break(room,guard,shell) and room.night.creatures._armored(room,shell),"preview without early damage "+branch)
	if branch=="walk":
		await _capture(room,"lock")
		if DisplayServer.get_name()!="headless":
			check(room.night_art.hammer_shell_ready,"visible crack preview")
	if branch=="reserve":
		check(room.current()==g.STAG,"stag can place a tower after switching in")
		check(room.night.thunder.hammer_site(room,guard)==room.hero,"ready in the practice room")
		key(KEY_E)
	if cast: check(h.tower(room,guard)!=null,"live tower under the hammer "+branch)
	var move=Vector2.DOWN if branch=="reserve" else Vector2.UP
	for i in 60:
		room.walking=move if branch!="stay" and i<39 else Vector2.ZERO
		room.step(DT)
		if i==35 and branch=="tower": await _capture(room,"tower")
		if guard.pattern>0: break
	room.walking=Vector2.ZERO
	check(guard.pattern==1 and h.scattered and h.landed==room.elapsed,"push real runners "+branch)
	check(room.hp==8 and h.caught==(branch=="stay"),"safe practice records a missed dodge "+branch)
	check(shell.get("shell_until",0)>room.elapsed and room.night.creatures.shell_source=="hammer_shell","hammer broke the shield "+branch)
	check((h.shock_at==h.landed)==cast and (h.shock_shell!=null)==cast,"second arc only with a tower "+branch)
	check(room.hammer_follow<0,"landing and arc are not weapon hits "+branch)
	check(room.night.recap.event.is_empty() and room.drops.is_empty(),"no hunt rewards or credit")
	print("hammer drill ",branch," at ",snapped(room.elapsed,0.01)," caught ",h.caught," arc ",h.shock_shell!=null)
	for i in 14: room.step(DT)
	await _capture(room,"shock" if branch=="tower" else branch)
	# Aiming away leaves just the turret and splash. A late shot cannot
	# retroactively turn that result into a weapon follow-up.
	room.manual=true
	var miss=branch=="reserve"
	for i in (165 if miss else 54):
		room.cursor=room.hero+Vector2.DOWN*150 if miss else shell.p
		room.step(DT)
	room.manual=false
	if miss:
		check(room.elapsed>=shell.shell_until and room.hammer_follow<0 and shell.hp>0,"missed opening despite tower fire")
		await _capture(room,"miss")
		room.hit(shell,10,g.CROW,-1,false,room.hero,true)
		check(room.hammer_follow<0,"no credit for a late arrow")
	elif branch=="stay": check(room.hammer_follow<0,"caught cannot clear the lesson")
	else:
		check(room.hammer_follow==g.CROW,"real frost arrow during opening "+branch)
		if branch=="tower": await _capture(room,"follow")

func _practice_pair(branch):
	var before=[g.pair.duplicate(),f.edit,g.encounter_rng.state,g.growth.owned.duplicate(true)]
	key(KEY_R)
	key(KEY_TAB)
	var room=g.trial_room
	check(room!=null and room.hammer_drill,"enter through the preparation menu")
	if room==null or not room.hammer_drill: return
	await _attempt(room,branch)
	key(KEY_R)
	_fresh(room)
	if branch=="walk": await _attempt(room,"stay")
	key(KEY_TAB)
	check(room.pincer_drill and room.trainer==null and room.drill_beetle==null and room.hammer_follow<0 and room.night.hammer.shock_at<0,"leave for pincer")
	key(KEY_TAB)
	check(room.crossfire_drill and not room.trainer.has("hammer_lesson"),"crossfire keeps its own rules")
	key(KEY_ESCAPE)
	check(g.trial_room==null and g.mode=="free_menu","back to preparation")
	check(before==[g.pair,f.edit,g.encounter_rng.state,g.growth.owned],"no changes outside the range")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="user://hammer-drill-test.dat"
	g.new_hunt(true)
	g.launch_wave()
	var saved=g.checkpoint.duplicate(true)
	g.new_hunt(true)
	g.subtle=false
	await _practice_pair("walk")
	key(KEY_TAB)
	key(KEY_Q)
	await _practice_pair("tower")
	key(KEY_Q)
	g.subtle=true
	await _practice_pair("reserve")
	check(saved.has("night_version") and g.checkpoint==saved and g.RunSave.read(g,g.save_path)==saved,"saved hunt unchanged")
	print("night hammer drill failures: ",errors)
	quit(int(errors>0))
