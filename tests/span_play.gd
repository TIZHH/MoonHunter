extends "res://tests/drill_play.gd"

func tap(action):
	if DisplayServer.get_name()!="headless" and d!=null and d.buttons.is_empty():
		d.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	super.tap(action)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	key(KEY_B)
	g.page=0
	await draw_sample("span_ledger")
	if DisplayServer.get_name()=="headless": key(KEY_T)
	else: await tap("span_practice")
	d=g.practice
	d.set_process(false)
	d.clock_time=1.56
	await draw_sample("span_intro")
	await tap("start")
	frames(83)
	check(d.wire.phase=="live" and d.wire_art.crossing(d,d.wire)!=null,"default dash crosses")
	await draw_sample("span_live")
	key(KEY_SPACE)
	frames(24)
	check(d.coil.friendly and d.coil.discharges>0,"stand still then space triggers ally")
	await draw_sample("span_ally")
	frames(800)
	check(d.span.shocks>0 and d.span.shocks<=6,"keep actual shock count")
	check(d.finished and d.won and d.span.result.contains("倒戈") and d.best_time>0 and d.new_best,"win by overloading")
	await draw_sample("span_result")
	var record=d.best_time
	await tap("start")
	check(d.best_time==record and not d.new_best,"same configuration retains record")
	frames(900)
	check(d.finished and d.elapsed>record and d.best_time==record and not d.new_best,"slower finish keeps time")
	await tap("cards")
	check(d.waiting and d.best_time==0,"card run separate")
	await tap("lead")
	check(d.current()==d.FOX,"reverse starting masks")
	await tap("hard")
	await draw_sample("span_cards")
	await tap("start")
	key(KEY_E)
	frames(35,Vector2(1,-1))
	frames(46)
	check(d.wire.grounded and d.coil.friendly and d.span.result.contains("牵丝"),"silk ground with real enemies")
	await draw_sample("span_silk")
	await tap("reset")
	await tap("cards")
	await tap("lead")
	check(d.hard and d.best_time==0,"hard has own record")
	key(KEY_ENTER)
	frames(900)
	check(d.finished and d.hp==0 and not d.won and d.best_time==0,"standing still loses hard")
	await draw_sample("span_loss")
	key(KEY_ENTER)
	frames(83)
	key(KEY_SPACE)
	frames(16)
	frames(80,Vector2.UP)
	frames(85,Vector2.LEFT)
	frames(95,Vector2.DOWN)
	frames(122,Vector2.LEFT)
	frames(500)
	check(d.won and d.hp==1 and d.new_best and d.span.total==10,"hard clear with movement")
	await draw_sample("span_hard")
	key(KEY_F)
	check(d.best_time==record,"switch back to original setup")
	key(KEY_T)
	g.page=6
	key(KEY_T)
	d=g.practice
	d.set_process(false)
	key(KEY_ENTER)
	frames(225)
	var shot=null
	for b in d.shots:
		if b.has("heavy_coil"): shot=b
	check(shot!=null,"uninterrupted round")
	if shot!=null:
		for i in 90:
			if shot.p.distance_to(d.hero)<120: break
			frames(1)
		await draw_sample("span_parry")
		key(KEY_E)
		frames(1)
		check(shot.get("detonated",false) and d.span.result.contains("重弹反击"),"bare fox E parry")
	key(KEY_TAB)
	key(KEY_ENTER)
	key(KEY_Q)
	check(d.next_card()==d.WIND,"reserve opens with wind")
	frames(225)
	shot=null
	for b in d.shots:
		if b.has("heavy_coil"): shot=b
	check(shot!=null,"heavy on reverse cycle")
	if shot!=null:
		for i in 90:
			if shot.p.distance_to(d.hero)<185: break
			frames(1)
		await draw_sample("span_wind")
		key(KEY_E)
		frames(1)
		check(shot.get("detonated",false) and d.span.result.contains("卷雷引爆"),"reserve wind detonated the shot")
	key(KEY_ESCAPE)
	check(g.practice==null and g.page==6,"back to ledger")
	print("span play failures: ",errors)
	quit(1 if errors else 0)
