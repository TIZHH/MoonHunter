extends SceneTree

const DT=1.0/60
var g
var d
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if ok: return
	errors+=1
	printerr("FAIL ",msg)

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func draw_sample(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/drill_"+id+".png")

func tap(action):
	if DisplayServer.get_name()=="headless":
		if action=="boss_practice": g.activate(action)
		else: d.command(action)
		return
	var node=g.practice if g.practice!=null else g
	for button in node.buttons:
		if button[1]!=action: continue
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=button[0].get_center()
		for pressed in [true,false]:
			event.pressed=pressed
			g._input(event)
		return
	check(false,"missing button "+action)

func frames(n,dir=Vector2.ZERO):
	d.walking=dir
	for i in n: d.advance(DT)
	d.walking=Vector2.ZERO

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	key(KEY_B)
	g.page=0
	await draw_sample("ledger")
	tap("boss_practice")
	d=g.practice
	d.set_process(false)
	await draw_sample("intro")
	tap("start")
	frames(97)
	check(d.bell_kind==1 and d.bell_lanes.resonant,"start in matching row")
	frames(34,Vector2.UP)
	await draw_sample("tide")
	frames(53)
	check(d.drill.successes==1 and d.boss.weak>0,"walk out of tide")
	await draw_sample("counter")
	key(KEY_R)
	key(KEY_RIGHT)
	key(KEY_TAB)
	key(KEY_F)
	await draw_sample("options")
	key(KEY_ENTER)
	frames(95)
	var dir=d.hero.direction_to(d.bell_post.p)
	frames(50,dir)
	key(KEY_E)
	frames(38,-dir)
	check(d.live_decoy()!=null and d.drill.successes==1 and d.bell_post.phase=="held","decoy stays inside ring")
	await draw_sample("post")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	frames(98)
	check(d.bell_kind==2 and d.bell_lanes.rects.size()==2,"second furnace lane")
	await draw_sample("fire")
	frames(46,Vector2.LEFT)
	frames(45)
	check(d.drill.successes==1,"leave both furnace lanes")
	frames(1500)
	check(d.finished,"end of practice")
	await draw_sample("score")
	tap("start")
	check(not d.finished and not d.waiting and d.elapsed==0 and not d.drill.successes,"replay resets score")
	key(KEY_ESCAPE)
	key(KEY_RIGHT)
	key(KEY_V)
	d=g.practice
	d.set_process(false)
	key(KEY_ENTER)
	frames(58)
	await draw_sample("queen")
	var anchor=d.loom.current()
	check(anchor!=null and d.queen,"queen anchor")
	if anchor!=null:
		d.manual=true
		d.cursor=anchor.p
		frames(65)
		check(d.drill.successes>0 and d.drill.successes==d.loom.broken,"break a live anchor with weapon")
	await draw_sample("break")
	tap("leave")
	check(g.practice==null and g.mode=="ledger" and g.page==1,"return to same row")
	print("drill play failures: ",errors)
	quit(1 if errors else 0)
