extends SceneTree
var g
func _initialize():
	call_deferred("run")

func snap(id):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	seed(632)
	g.activate("pick")
	g.activate("variant")
	g.activate("go")
	for i in 2:
		g.finish_wave()
		g.activate("take",0,true)
		if not i: g.activate("continue")
	g.activate("card",0)
	g.activate("confirm_awake")
	await snap("fork_prompt")
	var camp=g.Checkpoint.snapshot(g)
	g.activate("fork")
	await snap("fork")
	g.activate("challenge")
	for i in 103: g.step(1.0/60)
	await snap("priest")
	g.damage(g.hunt.foe,10000)
	for i in 12: g.step(1.0/60)
	await snap("earned")
	g.finish_wave()
	await snap("copy_reward")
	g.activate("take",0)
	g.activate("card",3,true)
	g.activate("card",2,true)
	g.activate("continue")
	g.finish_wave()
	g.activate("take",1)
	await snap("seven")
	g.activate("continue")
	g.damage(g.boss,9999)
	g.step(1.0/60)
	g.prior_result=g.last_result.duplicate(true)
	g.prior_result.route=0
	g.prior_result.bonus=false
	g.activate("compare")
	await snap("fork_compare")
	g.comparing=false
	g.Checkpoint.restore(g,camp)
	g.activate("fork")
	g.activate("choose_route",2)
	g.activate("choose_copy",1)
	g.activate("challenge")
	for i in 125: g.step(1.0/60)
	await snap("trap_cast")
	g.walking=Vector2.DOWN
	for i in 64: g.step(1.0/60)
	await snap("trap_live")
	quit()
