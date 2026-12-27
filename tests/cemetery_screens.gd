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
	seed(72)
	g.activate("pick")
	g.activate("variant")
	g.activate("go")
	for i in 4:
		g.finish_wave()
		g.activate("take",0,true)
		if i==1:
			g.activate("card",0)
			g.activate("confirm_awake")
		if i<3: g.activate("continue")
	await snap("keeper_path")
	g.activate("destination")
	await snap("grave_path")
	g.activate("continue")
	g.walking=Vector2.LEFT
	for i in 70: g.step(1.0/60)
	g.walking=Vector2.ZERO
	for i in 78: g.step(1.0/60)
	await snap("grave1")
	g.walking=Vector2.DOWN
	for i in 85: g.step(1.0/60)
	await snap("grave2")
	g.walking=Vector2.RIGHT
	g.damage(g.boss,g.boss.hp*0.55)
	for i in 335: g.step(1.0/60)
	await snap("grave3")
	for i in 240:
		if g.mode=="end" or (g.loom.order==[2,0,1] and g.loom.left>0.1): break
		g.step(1.0/60)
	await snap("grave4")
	quit()
