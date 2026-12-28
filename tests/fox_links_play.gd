extends "res://tests/ferry_play.gd"

func play(sub):
	g.new_hunt()
	if sub==g.CROW: key(KEY_Q)
	else:
		for i in sub+1: key(KEY_TAB)
	g.hunt_seed=7000+sub
	g.subtle=sub==g.STAG
	key(KEY_ENTER)
	g.invul=100
	frames(545)
	check(g.current()==g.FOX and g.pair[1-g.hand]==sub and g.deck.is_empty(),"fox bare start")
	check(g.mode=="growth" and g.free_build.offers[0]==[g.FOX,0],"first pick")
	var at=g.elapsed
	var file=FileAccess.get_file_as_bytes(g.save_path)
	if sub==g.CROW: await snap("fox_draft")
	for form in [0,4]:
		if form==4: key(KEY_RIGHT)
		key(KEY_V)
		var room=g.trial_room
		if not room:
			check(false,"failed to open trial")
			return
		room.guide=true
		room.manual=true
		room.cursor=room.hero+Vector2.RIGHT*400
		for i in 4: room.step(DT)
		var links=room.fox_links
		check(room.offer==[g.FOX,form] and room.opening_linked() and links.armed,"first cut")
		check(links.points.size()==(2 if form==0 else 1),"mark count")
		room.queue_redraw()
		await snap("fox_"+str(sub)+"_"+str(form))
		room.walking=Vector2.DOWN
		for i in 17: room.step(DT)
		print(sub," / ",form," return ",links.counters," end ",links.last_end," hits ",links.last_hits)
		check(links.counters==1 and links.last_end.distance_to(room.CENTER)>25 and links.last_hits>0,"moving return")
		room.queue_redraw()
		await snap("fox_return"+str(sub)+"_"+str(form))
		key(KEY_TAB)
		check(not links.armed and links.counters==0,"plain comparison")
		if sub==g.CROW and form==0: await snap("fox_plain")
		key(KEY_TAB)
		room.step(DT)
		key(KEY_Q)
		check(links.armed and room.current()==sub,"switch holds marks")
		room.queue_redraw()
		if sub==g.CROW and form==0: await snap("fox_swap")
		key(KEY_R)
		check(not links.armed and links.counters==0,"reset clears marks")
		key(KEY_V)
		check(g.mode=="growth" and g.elapsed==at and g.growth.owned[g.FOX].is_empty(),"return to paused pick")
		check(file==FileAccess.get_file_as_bytes(g.save_path),"trial did not save")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned[g.FOX]==[4],"take thrust")
	frames(35)
	if sub==g.CROW:
		key(KEY_ESCAPE)
		await snap("fox_pause")
		key(KEY_ESCAPE)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==1 and not g.fox_links.armed,"next wave")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.fox_links.form_for(g)==4 and not g.fox_links.armed,"restored shape")

func shield():
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=4
	g.free_build.edit=1
	g.growth.take(g.FOX,4)
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=2.49
	frames(60)
	if not g.guard.foe:
		check(false,"no mirror guard")
		return
	g.manual=true
	g.cursor=g.guard.foe.p
	g.attack_cd=0
	frames(2)
	print("guard ",g.guard.energy," stamps ",g.fox_links.points)
	check(g.fox_links.armed and g.guard.energy==1,"charge front")
	check(g.fox_links.aligned(g),"rear mark preview")
	var pos=g.hero
	g.hero=g.guard.foe.p+Vector2.DOWN*180
	check(not g.fox_links.aligned(g),"off-line preview")
	g.hero=pos
	await snap("fox_guard")
	frames(19)
	check(g.guard.counters==1 and g.guard.owner==g.CROW and g.fox_links.counters==1,"frost rear hit breaks guard")
	await snap("fox_counter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/fox-play-"+DisplayServer.get_name()+".dat"
	for sub in [g.CROW,g.WOLF,g.STAG]: await play(sub)
	await shield()
	print("fox links play failures: ",errors)
	quit(int(errors>0))
