extends "res://tests/ferry_play.gd"

func trial_frames(room,n):
	for i in n:
		room.step(DT)

func play(sub):
	g.new_hunt()
	for i in range(sub-1): key(KEY_TAB)
	g.hunt_seed=6900+sub
	g.subtle=sub==g.STAG
	key(KEY_ENTER)
	check(g.pair==[g.CROW,sub] and g.deck.is_empty(),"bare opening")
	g.invul=100
	frames(545)
	check(g.mode=="growth" and g.free_build.offers[0]==[g.CROW,0],"first pick")
	var at=g.elapsed
	var file=FileAccess.get_file_as_bytes(g.save_path)
	await snap("links_draft"+str(sub))
	for form in [0,4]:
		if form==4: key(KEY_RIGHT)
		key(KEY_V)
		var room=g.trial_room
		if not room:
			check(false,"failed to open trial")
			return
		check(room.offer==[g.CROW,form] and room.crow_links.counters==0 and not room.opening_linked(),"offer state")
		room.guide=true
		room.manual=true
		room.cursor=room.hero+Vector2.RIGHT*500
		trial_frames(room,16)
		room.queue_redraw()
		print(sub," / ",form," hit ",room.opening_count()," linked ",room.opening_linked())
		check(room.opening_linked() and room.crow_links.counters==1,"first trial volley links")
		await snap("links_"+str(sub)+"_"+str(form))
		trial_frames(room,15)
		check(room.opening_count()==5,"real direct hits only")
		key(KEY_TAB)
		check(room.crow_links.counters==0 and not room.opening_linked() and not room.crow_links.pending,"comparison clears link")
		trial_frames(room,32)
		check(room.opening_count()==3 and room.crow_links.counters==0,"unshaped control")
		if sub==1 and form==0: await snap("links_before")
		key(KEY_TAB)
		trial_frames(room,7)
		key(KEY_Q)
		trial_frames(room,14)
		check(room.opening_linked() and room.current()==sub and room.crow_links.last_sub==sub,"switch in flight")
		key(KEY_R)
		check(not room.opening_linked() and room.crow_links.counters==0 and not room.crow_links.pending,"R reset")
		key(KEY_V)
		check(g.elapsed==at and g.crow_links.counters==0 and g.growth.owned[g.CROW].is_empty(),"trial did not change live combat")
		check(file==FileAccess.get_file_as_bytes(g.save_path),"trial did not save")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned[g.CROW]==[4],"pick piercing")
	frames(130)
	print("live counters ",g.crow_links.counters)
	if sub==g.FOX:
		await snap("links_live")
		key(KEY_ESCAPE)
		await snap("links_pause")
		key(KEY_ESCAPE)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==1 and g.crow_links.counters==0 and not g.crow_links.pending,"new act starts clean")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.crow_links.form_for(g)==4 and g.pair==[0,sub],"restored form and partner")
	frames(45)
	check(g.crow_links.counters>0,"link on real opening line")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/links-play-"+DisplayServer.get_name()+".dat"
	for sub in [g.FOX,g.WOLF,g.STAG]: await play(sub)
	print("crow links play failures: ",errors)
	quit(int(errors>0))
