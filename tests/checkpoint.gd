extends SceneTree
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/test-hunt.dat"
var errors=0

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func game():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	check(g.save_path.is_empty(),"test tree isolated from default save")
	g.save_path=FILE
	g.checkpoint=Save.read_state(FILE)
	return g

func _initialize():
	call_deferred("run")

func run():
	check(change_scene_to_file("res://main.tscn")==OK,"game scene loads")
	await scene_changed
	check(current_scene.save_path=="user://hunt-v1.dat","startup enables checkpoints only on main scene")
	unload_current_scene()
	Save.write_state(FILE,{})
	var g=game()
	g.activate("go")
	check(not g.save_failed and g.checkpoint.mode=="fight","first wave saved")
	var original=g.enemies.duplicate(true)
	for i in 60: g.step(1.0/60)
	g.activate("pause")
	g.activate("title")
	g.activate("pick")
	g.activate("mask",g.pair[1])
	g.activate("go")
	check(g.mode=="pick","cannot confirm an incomplete pair")
	g.activate("mask",g.checkpoint.pair[1])
	g.activate("go")
	check(g.mode=="replace","new game confirmation")
	g.activate("title")
	g.activate("restore")
	check(g.mode=="fight" and g.elapsed==0 and g.enemies==original,"restart wave at checkpoint")
	for i in 4:
		g.elapsed=29.999
		g._process(0.02)
		check(g.mode=="reward" and not g.save_failed,"save at reward")
		var s=Save.read_state(FILE)
		var fresh=game()
		fresh.activate("restore")
		check(fresh.mode=="reward" and fresh.choices==g.choices and fresh.wave==i+1,"draft survives restart")
		g.free()
		g=fresh
		if i%2: g.activate("edit_mask")
		if i==3: g.activate("preview_slot",2)
		g.activate("take",0,i==3)
		if i==3:
			s=Save.read_state(FILE)
			check(s.deck==[0,1,5,3] and s.awake==2 and s.mode=="deck","quick equip and reserved awakening saved together")
		if i==1:
			check(Save.read_state(FILE).mode=="awaken","pending awakening")
			g.activate("card",2)
			g.activate("confirm_awake")
		if i<2: g.activate("card",i+2)
		g.activate("reverse")
		if i%2==0: g.activate("edit_mask")
		s=Save.read_state(FILE)
		check(s.deck==g.deck and s.pair==g.pair and s.awake==g.awake and s.mode=="deck","draft edits committed")
		var broken=s.duplicate(true)
		broken.deck=[0,0]
		check(not Save.restore(g,broken) and not Save.write_state(FILE,broken),"duplicate card index")
		broken.deck=[0,999]
		check(not Save.valid(broken),"missing card index")
		g.activate("continue")
		check(Save.read_state(FILE).mode=="fight","combat checkpoint")
	var final=game()
	final.activate("restore")
	check(final.boss!=null and final.deck==[0,1,5,3] and final.awake==2 and final.reserve_cards().has(2),"restore boss wave")
	final.damage(final.boss,50000)
	final._process(0.03)
	check(final.mode=="end" and Save.read_state(FILE).is_empty(),"victory invalidates save")
	final.activate("retry")
	final.hp=0
	final._process(0.035)
	check(final.mode=="end" and Save.read_state(FILE).is_empty(),"defeat invalidates save")
	final.activate("go")
	final.activate("pause")
	final.activate("title")
	final.activate("pick")
	final.activate("variant")
	final.activate("variant")
	final.activate("go")
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=KEY_ENTER
	final._input(event)
	check(final.mode=="replace" and Save.read_state(FILE).starting_variant!=final.variant_index,"double enter cannot replace")
	event.keycode=KEY_Y
	final._input(event)
	check(final.mode=="fight" and Save.read_state(FILE).starting_variant==final.variant_index,"explicit replacement")
	for i in 4:
		final.elapsed=29.999
		final._process(0.02)
		final.activate("skip")
		if i==1:
			final.activate("card",0)
			final.activate("confirm_awake")
		final.activate("continue")
	var skipped=Save.read_state(FILE)
	check(skipped.wave==4 and skipped.collection.size()==2 and skipped.awake==0,"minimal build persists")
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	f.store_32(1500)
	f.store_32(1989)
	f.close()
	check(Save.read_state(FILE).is_empty(),"truncated file")
	print("checkpoint checks failed: ",errors)
	quit(1 if errors else 0)
