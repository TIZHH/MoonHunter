extends SceneTree
var g
var errors=0
func _initialize():
	call_deferred("run")
func check(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)
func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/feedback_"+id+".png")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=true
	g.trained=false
	g.subtle=false
	g.activate("settings")
	g.activate("subtle")
	await snap("settings")
	g.activate("pick")
	for p in g.Ledger.PAIRS:
		for i in 3:
			g.pair=p.duplicate()
			g.variant_index=i
			g.begin_hunt()
			g.elapsed=3
			var prompt=g.opening_tip()
			check(g.MASKS[p[0]] in prompt and g.CARDS[g.collection[0]] in prompt,"preview")
			if p==[0,1] and i==0: await snap("first")
			g.request_card()
			if g.dash_primed: g.do_dash()
			check(g.MASKS[p[0]] in g.opening_tip(),"second preview")
			g.card_cd=0.22
			g.request_card()
			check(not g.queued_card,"too early")
			g.card_cd=0.18
			g.request_card()
			g.request_card()
			check(g.queued_card and g.swaps==1,"debounce")
			for f in 12: g.step(1.0/60)
			check(g.swaps==2 and not g.queued_card and g.slot==0 and g.opening_tip().is_empty(),"fire once")
	g.begin_hunt()
	g.card_cd=0.15
	g.request_card()
	g.activate("pause")
	g.activate("resume")
	for f in 12: g.step(1.0/60)
	check(not g.swaps,"cancel on pause")
	g.card_cd=0.12
	g.request_card()
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not g.queued_card,"cancel focus loss")
	g.start_wave()
	g.elapsed=7
	g.projectile(g.hero+Vector2(10,0),Vector2(-200,0))
	g.update_shots(1.0/60)
	g.hurt("冲锋",Vector2.DOWN)
	check(g.hp==7 and g.hit_dir==Vector2.RIGHT and g.last_hit=="敌方弹幕","incoming and immune")
	await snap("hit")
	for f in 46: g.step(1.0/60)
	check(g.hit_left<=0,"fade")
	g.hit_left=0.7
	g.start_wave()
	check(g.hit_left<=0 and g.hit_dir==Vector2.ZERO,"clear per wave")
	g.trial_day=g.Trial.today()
	check(g.opening_tip().is_empty(),"daily not covered")
	g.trial_day=0
	g.begin_hunt()
	g.request_card()
	g.card_cd=0
	g.request_card()
	g._process(0.02)
	check(g.trained,"completed")
	g.activate("guide")
	check(not g.trained and g.guide,"restart")
	g.activate("guide")
	check(not g.guide,"disable")
	g.queue_free()
	await process_frame
	print("feedback failures: ",errors)
	quit(1 if errors else 0)
