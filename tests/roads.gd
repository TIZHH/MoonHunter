extends SceneTree

const Save=preload("res://scripts/checkpoint.gd")
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if ok: return
	errors+=1
	printerr("FAIL ",msg)

func press(key):
	var event=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/roads_"+id+".png")

func preview(id):
	# Frame both warnings together to check the overlap with the stage telegraph.
	g.elapsed=3.66
	g.direct_wave(0)
	g.enemies.clear()
	var left=g.foes.spawn(g,"hook" if id==1 else "smith",g.CENTER+Vector2(-250,-89))
	var right=g.foes.spawn(g,"frog" if id==1 else "core",g.CENTER+Vector2(95,45))
	if id==1: right.p+=Vector2(145,72)
	for enemy in [left,right]:
		enemy.cd=0
		g.update_enemy(enemy,0.01,null)
		g.update_enemy(enemy,0.36,null)
		check(enemy.windup>0,"preview lock")
	g.walking=Vector2.UP
	g.hero+=Vector2(0,-115)
	await snap("bridge" if id==1 else "forge")
	g.activate("pause")
	if id==2: await snap("pause")
	g.activate("resume")
	g.start_wave()
	for frame in 60*31:
		g.invul=1
		g.walking=Vector2.from_angle(frame*0.016)
		g.step(1.0/60)
		if frame==280: await snap("tide" if id==1 else "kiln")
		if g.mode!="fight": break
	check(g.mode=="reward" and g.stage.hazard_index==6,"complete road")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.pair=[0,2]
	g.variant_index=g.Book.BARE
	g.begin_hunt()
	g.hunt_seed=1110
	g.finish_wave()
	check(g.road_id()==1 and "上下" in g.scout_report(),"bridge forecast")
	g.activate("skip")
	press(KEY_G)
	check(g.road_id()==0 and g.wave_name()==g.WAVE_NAMES[1],"forest")
	var choice=Save.snapshot(g)
	check(Save.valid(choice),"saved menu")
	press(KEY_G)
	check(Save.restore(g,choice) and g.road_flags==6,"restore forest")
	press(KEY_G)
	check(g.cave_selected and g.road_id()==g.CAVE,"optional cave")
	press(KEY_G)
	check(g.reed_selected and g.road_id()==g.REED,"optional reed bank")
	press(KEY_G)
	await snap("fork")
	press(KEY_ENTER)
	var checkpoint=Save.snapshot(g)
	var pack=g.enemies.duplicate(true)
	g.elapsed=4.6
	g.direct_wave(0)
	check(Save.restore(g,checkpoint) and g.stage.id==1 and g.stage.rects.is_empty() and g.enemies==pack,"restore bridge from start")
	var old=checkpoint.duplicate(true)
	old.erase("roads")
	check(Save.restore(g,old) and g.stage.id==0,"old checkpoint")
	old.roads=8
	check(not Save.valid(old),"invalid flags")
	Save.restore(g,checkpoint)
	await preview(1)
	g.activate("skip")
	press(KEY_G) # Take the old third act
	g.activate("continue")
	check(not g.outpost.active and not g.stage.id and g.stage.rects.is_empty() and g.stage.hint.is_empty(),"intervening forest")
	g.finish_wave()
	g.activate("skip")
	press(KEY_G)
	check(g.road_flags==1 and g.road_id()==0,"independent forks")
	g.activate("destination")
	check(g.road_id()==g.WIRE and g.road_flags==1,"wire before forge")
	g.activate("destination")
	g.activate("continue")
	check(g.stage.id==2,"forge selected")
	await preview(2)
	g.activate("skip")
	press(KEY_G)
	check(g.queen and g.road_flags==3,"boss choice")
	g.activate("continue")
	check(not g.stage.id and g.boss!=null,"boss field")
	var r=g.Trial.summary(g)
	for flags in 8:
		r.roads=flags
		var code=g.Ledger.encode(r)
		var raw=g.Ledger.clean(code)
		check(g.Ledger.decode(code).roads==flags,"code round trip")
		check(g.Ledger.decode(raw.left(-1)).is_empty(),"reject truncated code")
		if flags==2:
			g.mode="code"
			for c in code: press(c.unicode_at(0))
			await snap("share")
			press(KEY_ENTER)
			press(KEY_ENTER)
			check(g.mode=="fight" and g.road_flags==flags,"code launch")
	check(g.Ledger.decode("J222-2422-5").roads==0,"legacy code")
	g.trial_day=g.Trial.today()
	g.begin_hunt()
	g.finish_wave()
	g.activate("skip")
	press(KEY_G)
	g.activate("continue")
	check(not g.road_flags and not g.stage.id,"trial unchanged")
	print("roads failed: ",errors)
	quit(1 if errors else 0)
