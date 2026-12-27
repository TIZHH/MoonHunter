extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if not ok:
		errors+=1
		printerr("FAIL ",reason)

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/forge_"+id+".png")

func arena(mask,choice):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt()
	g.enemies.clear()
	g.forms[mask]=choice
	g.hero=Vector2(420,355)
	g.trained=true

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.begin_hunt()
	g.finish_wave()
	var early=g.Checkpoint.snapshot(g)
	early.forms[0]=2
	check(not g.Checkpoint.valid(early),"no forge before first draft")
	key(KEY_0)
	check(g.forms==[1,1,0,0],"skipping still unlocks")
	key(KEY_RIGHT)
	key(KEY_TAB)
	key(KEY_E)
	key(KEY_C)
	key(KEY_ESCAPE)
	check(g.forms==[2,1,0,0] and g.pair==[1,0],"tied to original first")
	await snap("choice")
	if DisplayServer.get_name()!="headless":
		var mouse=InputEventMouseButton.new()
		mouse.position=Vector2(root.size)/Vector2(1280,720)*Vector2(380,75)
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=true
		root.push_input(mouse,false)
		check(g.forms==[1,1,0,0],"click scaled forge")
		key(KEY_RIGHT)
	var state=g.Checkpoint.snapshot(g)
	g.begin_hunt()
	check(g.forms==[0,0,0,0] and g.Checkpoint.restore(g,state) and g.forms==[2,1,0,0],"resume")
	var legacy=state.duplicate(true)
	for k in ["forms","masteries","other_deck","edit_hand"]: legacy.erase(k)
	check(g.Checkpoint.restore(g,legacy) and g.forms==[1,1,0,0],"legacy chooses default")
	key(KEY_E)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	key(KEY_LEFT)
	check(g.forms==[2,1,0,0],"locked during fight")
	g.finish_wave()
	key(KEY_1)
	key(KEY_1)
	key(KEY_ENTER)
	key(KEY_RIGHT)
	check(g.awake==0 and g.forms==[2,1,0,0],"awakening separate")
	key(KEY_ENTER)
	g.finish_wave()
	key(KEY_2)
	key(KEY_RIGHT)
	check(g.masteries==[2,2,0,0] and g.forms==[2,1,0,0],"independent mastery")
	await snap("second")
	key(KEY_ENTER)
	g.cast_card()
	await snap("swap")
	g.mode="pause"
	await snap("pause")
	var result=g.Trial.summary(g)
	check(g.Trial.valid_result(result) and result.forms==[2,1,0,0],"results remember forge")
	result.forms[3]=2
	check(not g.Trial.valid_result(result),"no off-pair forge")
	g.activate("retry")
	check(g.forms==[0,0,0,0],"retry fresh")
	for choice in [1,2]:
		arena(g.CROW,choice)
		for i in 6: g.spawn(3,g.hero+Vector2(54+i*76,0))
		g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1,g.FIRE,false,false)
		check(g.shots.size()==(3 if choice==1 else 1),"arrow pattern")
		for i in 40: g.update_shots(1.0/60)
		var targets=g.enemies.filter(func(e):return e.burn>0)
		check(targets.size()==(2 if choice==1 else 5) and g.enemies[0].frost==1,"pierce and no triple stacking %d hits %d"%[choice,targets.size()])
		arena(g.FOX,choice)
		var back=g.spawn(3,g.hero-Vector2(105,0))
		var far=g.spawn(3,g.hero+Vector2(195,0))
		g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1,-1,false,true)
		check((back.hp<64)==(choice==1) and (far.hp<64)==(choice==2),"fox geometry")
		arena(g.WOLF,choice)
		var enemy=g.spawn(3,g.hero+Vector2(52,0))
		g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1,g.ICE,false,false)
		check(g.shots.size()==(7 if choice==1 else 3),"pellet count")
		for i in 10: g.update_shots(1.0/60)
		check(g.combo_hits[g.WOLF]==1 and enemy.frost==2 and enemy.burn>0,"one shock and frost cap")
		arena(g.STAG,choice)
		for i in 5: g.spawn(3,g.hero+Vector2(96+74*i,0))
		g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1,g.FIRE,false,false)
		check(g.enemies.filter(func(e):return e.burn>0).size()==(5 if choice==1 else 3),"chain versus beam")
		if choice==2: check(g.effects[0].to==g.enemies[2].p,"stop beam at third enemy")
		await snap("stag"+str(choice))
	arena(g.STAG,2)
	var post=g.zone("post",g.hero+Vector2(260,0),8)
	var focus=g.spawn(3,post.p+Vector2(240,0))
	var off=g.spawn(3,post.p+Vector2(240,84))
	g.projectile(g.hero+Vector2(160,0),Vector2.LEFT)
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	check(g.shots.is_empty() and focus.hp<64 and off.hp==64,"relay intercept and beam width")
	print("forge failures: ",errors)
	quit(1 if errors else 0)
