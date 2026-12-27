extends SceneTree

var game
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if not ok:
		printerr("FAIL ",reason)
		errors+=1

func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	game._input(e)

func snap(scene,id):
	if DisplayServer.get_name()=="headless": return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/decoy_"+id+".png")

func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound_on=false
	game.activate("pick")
	game.activate("variant")
	for key in [KEY_1,KEY_4,KEY_TAB]: press(key)
	check(game.pair==[game.FOX,game.STAG] and game.starter()[1]==game.BAIT,"starter")
	game.begin_hunt()
	game.finish_wave()
	var save=game.Checkpoint.snapshot(game).duplicate(true)
	press(KEY_V)
	var p=game.practice
	p.set_process(false)
	press(KEY_F)
	press(KEY_E)
	for i in 104: p.step(1.0/60)
	var z=p.live_decoy()
	check(z!=null and z.caught==3 and p.blocked==3,"catch aimed volleys")
	await snap(p,"full")
	var hp=p.enemies[0].hp
	press(KEY_SPACE)
	check(p.live_decoy()==null and p.traps_fired==1 and p.enemies[0].hp<hp,"burst reaches shooter")
	p.tick_effects(0.06)
	await snap(p,"burst")
	press(KEY_F)
	check(p.waiting and not p.live_fire and p.blocked==0,"back to dummies")
	press(KEY_ESCAPE)
	check(game.Checkpoint.snapshot(game)==save,"reward remains intact")
	game.pair=[game.CROW,game.FOX]
	game.variant_index=0
	game.begin_hunt()
	game.finish_wave()
	press(KEY_V)
	p=game.practice
	p.set_process(false)
	press(KEY_F)
	for i in 82: p.step(1.0/60)
	press(KEY_Q)
	p.slot=1 # Select Wind for the circular parry.
	press(KEY_E)
	check(p.parries==3 and p.hp==8,"parry drill")
	press(KEY_ESCAPE)
	game.pair=[game.FOX,game.CROW]
	game.begin_hunt()
	game.enemies.clear()
	game.collection=[game.BAIT,game.WIND]
	game.awake=0
	game.cast_card()
	z=game.live_decoy()
	for i in 4: game.projectile(game.hero,Vector2.RIGHT)
	game.update_shots(0.01)
	check(z.caught==3 and game.hp==7,"over capacity can hit hunter")
	game.dash_cd=0.2
	game.do_dash()
	check(game.live_decoy()!=null,"cooldown prevents burst")
	game.dash_cd=0
	var target=game.spawn(3,game.hero+Vector2(110,0))
	game.arm_fuse(target,game.CROW,false)
	game.do_dash()
	check(target.hp==7 and target.stored==0 and game.dealt[game.FOX]==57,"owner and no direct charge")
	game.elapsed=2.02
	game.update_zones(0.02)
	check(game.delayed.is_empty() and target.hp<=0 and game.previous_card==game.BAIT,"aftercast survives")
	game.begin_hunt()
	game.collection=[game.BAIT,game.WIND]
	game.cast_card()
	target=game.spawn(3,game.hero)
	game.update_zones(2.1)
	game.do_dash()
	check(target.hp==64 and game.live_decoy()==null,"expiry without burst")
	print("decoy failures: ",errors)
	quit(1 if errors else 0)
