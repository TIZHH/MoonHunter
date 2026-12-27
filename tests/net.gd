extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/net_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.trained=true
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	g.activate("variant")
	g.activate("variant")
	await snap("pick")
	for plus in [false,true]:
		g.begin_hunt()
		g.enemies.clear()
		if plus: g.awake=1
		g.hero=Vector2(250,200)
		g.cast_card()
		g.hero=Vector2(330,200)
		g.walking=Vector2.RIGHT
		g.do_dash()
		for i in 10: g.step(1.0/60)
		check(g.thread_corner==Vector2(330,200) and g.pursuit_casts==1,"dash starts net and strikes")
		g.hero=Vector2(900,200)
		g.card_cd=0
		g.cast_card()
		g.tick_effects(1)
		g.announcement=0
		g.card_cd=0
		var center=g.spawn(3,Vector2(575,337))
		var corner=g.spawn(3,g.thread_corner)
		var edge=g.spawn(3,Vector2(700,196))
		var outside=g.spawn(3,Vector2(1035,200))
		check(not g.on_thread(center) and not g.on_thread(outside),"collapsed net stays finite")
		g.hero=Vector2(655,571)
		check(g.on_thread(center) and g.on_thread(edge) and not g.on_thread(outside),"triangle inside and outside")
		if plus: await snap("ready")
		var middle=g.silk_center()
		if plus: g.reap_thread()
		else:
			g.switch_mask()
			g.slot=1
			g.cast_card()
		check(g.thread_hits==3 and g.dealt[g.CROW]==102 and corner.hp==30,"credit once even at vertex")
		check(corner.p.distance_to(middle)<=34.1 if plus else corner.p==Vector2(330,200),"awakened center")
		check(g.thread_corner==null and g.thread_anchor==null,"clear on reap")
		if not plus: check(g.dash_primed and g.swaps==3,"third E reaps and prepares next dash")
		g.start_wave()
		g.cast_card()
		g.do_dash()
		g.start_wave()
		check(g.thread_corner==null,"no net across waves")
	print("net failures: ",errors)
	quit(1 if errors else 0)
