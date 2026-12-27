extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func snap(scene,id):
	if DisplayServer.get_name()=="headless": return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/elements_"+id+".png")

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	key(KEY_3)
	await snap(g,"pick")
	key(KEY_V)
	var p=g.practice
	p.set_process(false)
	key(KEY_TAB)
	key(KEY_E)
	for i in 245: p.step(1.0/60)
	key(KEY_Q)
	key(KEY_E)
	p.tick_effects(0.06)
	check(p.reactions==[true],"fire path then frost")
	await snap(p,"freeze")
	key(KEY_TAB)
	key(KEY_E)
	for i in 14: p.step(1.0/60)
	check(p.reactions==[true,false],"frost then wolf shadow")
	await snap(p,"flare")
	key(KEY_ESCAPE)
	g.begin_hunt()
	g.enemies.clear()
	var main=g.spawn(3,g.CENTER)
	var around=[]
	for i in 5: around.append(g.spawn(3,g.CENTER+Vector2.RIGHT.rotated(i*TAU/5)*(100+i*10)))
	var last=g.spawn(3,g.CENTER+Vector2.RIGHT*260)
	for e in [main,around[0]]: g.ignite(e)
	around[1].immune=1
	g.chill(main,2)
	g.hit(main,1,g.STAG,g.ICE)
	check(around[0].ice>0 and around[1].ice==0 and around[2].ice>0 and around[3].ice>0 and around[4].ice==0 and last.ice==0,"three, no secondary or immune")
	g.ignite(main)
	check(around[1].burn==0,"refresh fire cannot launch")
	g.enemies.clear()
	main=g.spawn(3,g.CENTER)
	g.chill(main,3)
	around.clear()
	for i in 4: around.append(g.spawn(3,g.CENTER+Vector2.RIGHT*(110+i*49)))
	g.arm_fuse(around[0],g.CROW,false)
	g.chill(around[1],3)
	g.hit(main,3,g.FOX,g.FIRE)
	check(main.ice==0 and g.combo_hits[g.FOX]==1,"fox still shatters")
	check(around[0].hp==50 and around[0].stored==0 and around[0].fire_owner==g.FOX,"indirect and owner")
	check(around[1].ice>0 and around[2].burn>0 and around[3].burn==0,"flare cap, no recursion")
	g.finish_wave()
	g.choices=[g.ICE,g.FIRE,g.SILK]
	g.collection=[g.ICE,g.FUSE]
	g.preview_choice=1
	g.preview_slot=1
	await snap(g,"reward")
	print("element failures: ",errors)
	quit(1 if errors else 0)
