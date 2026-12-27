extends SceneTree

var g
var p
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func advance(ticks,dir=Vector2.ZERO):
	p.walking=dir
	for i in ticks: p.step(1.0/60)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	if g.practice!=null: g.practice.queue_redraw()
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/lessons_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	g.checkpoint={"untouched":true}
	g.hunt_seed=912
	g.forms=[2,1,0,0]
	g.power=2.5
	g.awake=1
	var rng=g.encounter_rng.state
	await snap("pick")
	key(KEY_V)
	p=g.practice
	p.set_process(false)
	check(p.forms==[0,0,0,0] and p.awake==-1 and p.power==1.0,"starter only")
	await snap("intro")
	key(KEY_E)
	advance(243)
	key(KEY_E)
	advance(38,Vector2.RIGHT)
	check(p.completed==[0],"walk out and hit both")
	advance(40)
	await snap("win")
	key(KEY_RIGHT)
	p.waiting=false
	p.manual=true
	p.cursor=p.CENTER+Vector2.LEFT*260
	p.cast_card()
	advance(243)
	p.cursor=p.CENTER+Vector2.RIGHT*295
	await snap("wire")
	p.cast_card()
	advance(182)
	check(p.completed==[0,1],"wire multiple targets")
	key(KEY_3)
	key(KEY_E)
	p.walking=Vector2.RIGHT
	key(KEY_SPACE)
	advance(85,Vector2.RIGHT)
	advance(160)
	key(KEY_E)
	advance(57,Vector2.DOWN)
	advance(188)
	await snap("net")
	key(KEY_E)
	check(p.completed==[0,1,2],"net multiple targets")
	key(KEY_TAB)
	key(KEY_R)
	check(p.completed.size()==3 and p.success=="" and p.waiting,"retry keeps session stars")
	key(KEY_F)
	check(p.live_fire and not p.waiting,"live drill")
	await snap("live")
	key(KEY_ESCAPE)
	check(g.mode=="pick" and g.pair==[0,1] and g.variant_index==0,"cancel")
	check(g.hunt_seed==912 and g.encounter_rng.state==rng and g.checkpoint=={"untouched":true},"run untouched")
	key(KEY_V)
	key(KEY_RIGHT)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.practice==null and g.mode=="pick" and g.variant_index==1 and g.pair==[1,0],"apply to picker only")
	g.rematch=true
	g.pool_size=g.Book.LEGACY
	key(KEY_V)
	key(KEY_RIGHT)
	key(KEY_3)
	check(g.practice.variant_index==0,"legacy has two openings")
	key(KEY_ESCAPE)
	g.rematch=false
	for i in 4:
		for j in range(i+1,4):
			g.pair=[i,j]
			g.variant_index=0
			key(KEY_V)
			p=g.practice
			p.set_process(false)
			for variant in 3:
				check(p.collection==p.starter().slice(1) and p.variant_index==variant,"starter loaded")
				if i==2 and j==3 and variant==1: await snap("free")
				key(KEY_E)
				advance(2)
				key(KEY_RIGHT)
			key(KEY_ESCAPE)
	g.pair=[0]
	key(KEY_V)
	check(g.practice==null,"pair required")
	print("lesson failures: ",errors)
	quit(1 if errors else 0)
