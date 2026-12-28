extends "res://tests/ferry_play.gd"

func start_pair(sub):
	g.new_hunt()
	for i in [1,3,0,5][sub]: key(KEY_TAB)
	if sub!=g.STAG: key(KEY_Q)
	g.hunt_seed=7100+sub
	g.subtle=sub==g.STAG

func play(sub):
	start_pair(sub)
	key(KEY_ENTER)
	check(g.current()==g.WOLF and g.pair[1-g.hand]==sub and g.deck.is_empty(),"bare wolf")
	g.invul=100
	frames(545)
	check(g.mode=="growth" and g.free_build.offers[0]==[g.WOLF,0],"first pick")
	var at=g.elapsed
	var file=FileAccess.get_file_as_bytes(g.save_path)
	if sub==g.CROW: await snap("wolf_draft")
	for form in [0,4]:
		if form==4: key(KEY_RIGHT)
		key(KEY_V)
		var room=g.trial_room
		if not room:
			check(false,"trial not accessible")
			return
		var links=room.wolf_links
		check(room.offer==[g.WOLF,form] and links.counters==0,"clean trial")
		room.manual=true
		room.guide=true
		room.cursor=room.hero+Vector2.RIGHT*510
		room.step(DT)
		room.queue_redraw()
		if sub==g.CROW:
			await snap("wolf_aim"+str(form))
			if DisplayServer.get_name()!="headless":
				check(room.wolf_art.predicted>=3,"reticle anticipates link")
		for i in (9 if form==0 else 20): room.step(DT)
		print(sub," / ",form," targets ",room.opening_count()," pellets ",room.opening_peak()," counters ",links.counters," pending ",links.pending)
		check(room.opening_linked() and links.counters==1,"hit triggers link")
		if form==0: check(room.opening_peak()>=3 and links.pending==0,"pellet focus")
		else: check(room.opening_count()==3 and room.opening_peak()==1 and links.pending==1,"pierce three")
		room.queue_redraw()
		await snap("wolf_"+str(sub)+"_"+str(form))
		key(KEY_TAB)
		check(links.counters==0 and links.pending==0 and not room.opening_linked(),"compare clears return")
		for i in 24: room.step(DT)
		check(links.counters==0,"unshaped control")
		if sub==g.CROW and form==4: await snap("wolf_plain")
		key(KEY_TAB)
		room.step(DT)
		key(KEY_Q)
		for i in 21: room.step(DT)
		check(room.current()==sub and links.counters==1 and links.last_sub==sub,"switch in flight")
		if form==4:
			for i in 10: room.step(DT)
			room.queue_redraw()
			await snap("wolf_swap"+str(sub))
			for i in 10: room.step(DT)
			check(links.pending==0,"last point resolved")
		key(KEY_R)
		check(links.counters==0 and links.pending==0,"R reset")
		key(KEY_V)
		check(g.mode=="growth" and g.elapsed==at and g.growth.owned[g.WOLF].is_empty(),"draft intact")
		check(file==FileAccess.get_file_as_bytes(g.save_path),"no trial writes")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned[g.WOLF]==[4],"take slug")
	frames(45)
	if sub==g.CROW:
		key(KEY_ESCAPE)
		await snap("wolf_pause")
		key(KEY_ESCAPE)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==1 and g.wolf_links.counters==0 and g.wolf_links.pending==0,"clean next wave")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.wolf_links.form_for(g)==4 and g.current()==g.WOLF,"restored shape")

func grass(form):
	start_pair(g.CROW)
	g.launch_wave()
	check(not g.save_failed,"clean base save before grass fixture")
	g.growth.take(g.WOLF,form)
	g.next_spawn=INF
	g.invul=50
	g.enemies.clear()
	var point=g.glade.patches[0]
	g.hero=point-Vector2.RIGHT*(82 if form==0 else 246)
	g.manual=true
	g.cursor=point+Vector2.RIGHT*120
	for i in (1 if form==0 else 3):
		var e=g.spawn(0,point-Vector2.RIGHT*82*i)
		e.hp=130
		e.maxhp=130
		e.speed=0
		e.bound_until=INF
	frames(24)
	check(g.grass.left[0]>0 and g.grass.frost[0]>0 and g.wolf_links.counters==1,"one volley dual grass")
	g.enemies.clear()
	g.attack_cd=INF
	g.manual=false
	var now=g.elapsed
	g.elapsed=19.8
	var event_index=g.glade.index
	g.glade.index=1
	check(g.grass.lure_reminder(g),"second pounce reminder")
	g.elapsed=now
	g.glade.index=event_index
	await snap("wolf_grass"+str(form))
	# The long shot is outside the 230px lure. Walk up after firing.
	if form==4:
		check(g.glade._fire_lure(g)==-1,"long shot outside lure range")
		frames(18,Vector2.RIGHT)
	frames(270 if form==0 else 252)
	check(g.glade.fire_target==0,"lure to primed grass")
	frames(58)
	check(g.glade.frozen_trip,"ice locks pounce")
	await snap("wolf_lock"+str(form))
	frames(85)
	check(g.grass.blooms==1 and g.grass.blasts==1,"one grass burst")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/wolf-play-"+DisplayServer.get_name()+".dat"
	for sub in [g.CROW,g.FOX,g.STAG]: await play(sub)
	for form in [0,4]: await grass(form)
	print("wolf links play failures: ",errors)
	quit(int(errors>0))
