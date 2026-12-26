extends SceneTree

var game
var failures=0

func _initialize():
	call_deferred("run")

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	game._input(event)

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound_on=false
	game.hunt_seed=16
	game.begin_hunt(true)
	game.finish_wave()
	var before=game.Checkpoint.snapshot(game).duplicate(true)
	var rng=game.encounter_rng.state
	press(KEY_V)
	var p=game.practice
	p.set_process(false)
	check(p.deck==[0,1,2] and p.collection.back()==game.choices[0],"first candidate")
	press(KEY_RIGHT)
	press(KEY_TAB)
	check(p.deck==[2,0,1] and p.collection.back()==game.choices[1],"switch order")
	press(KEY_1)
	press(KEY_Q)
	for i in 222: p.step(1.0/60)
	press(KEY_Q)
	check(p.swaps==2 and p.link_notice!="","linked")
	if DisplayServer.get_name()!="headless":
		p.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.build/practice.png")
	press(KEY_R)
	check(p.waiting and p.swaps==0,"restart")
	press(KEY_ESCAPE)
	check(game.practice==null and game.mode=="reward" and game.encounter_rng.state==rng,"return")
	check(game.Checkpoint.snapshot(game)==before,"reward intact")
	press(KEY_ENTER)
	check(game.deck==[2,0,1] and game.collection.back()==game.choices[0],"commit on enter only")
	print("practice failures: ",failures)
	quit(1 if failures else 0)
