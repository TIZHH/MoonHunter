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
	g.activate("pick")
	g.activate("variant")
	g.activate("variant")
	g.activate("variant")
	await snap("new_starter")
	g.activate("library")
	await snap("book10")
	g.activate("library")
	g.activate("go")
	g.walking=Vector2.RIGHT
	for i in 85: g.step(1.0/60)
	g.cast_card()
	for i in 17: g.step(1.0/60)
	await snap("primed")
	g.do_dash()
	for i in 13: g.step(1.0/60)
	await snap("shadowstrike")
	g.walking=Vector2.LEFT
	for i in 229: g.step(1.0/60)
	g.awake=1
	g.cast_card()
	for i in 249:
		g.walking=Vector2.from_angle(0.8-i/140.0)
		g.step(1.0/60)
	await snap("silk")
	g.cast_card()
	for i in 6: g.step(1.0/60)
	await snap("cut")
	g.finish_wave()
	g.choices=[8,9,4]
	g.preview_choice=1
	g.preview_slot=1
	await snap("insertion")
	g.activate("take",1,true)
	await snap("rotate")
	g.activate("library")
	await snap("active_book")
	quit()
