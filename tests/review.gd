extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/review_"+id+".png")

func setup(cards,mask=0):
	g.pair=[mask,g.FOX]
	g.begin_hunt(true)
	g.enemies.clear()
	g.collection=cards
	g.deck=range(cards.size())

func cast():
	g.card_cd=0
	g.cast_card()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=7
	setup([g.WIND,g.SHADE,g.ECHO])
	cast()
	cast()
	check(g.link_results[0]==g.ATTEMPTED,"empty pull")
	g.spawn(3,g.hero+Vector2.RIGHT*58).hp=2000
	cast()
	check(g.link_results[1]==g.LANDED,"extra blade")
	g.other_deck=[0,1,2]
	g.switch_mask()
	cast()
	cast()
	check(g.link_results[4]==g.LANDED and g.link_results[0]==g.ATTEMPTED,"opposite face")
	g.finish_wave()
	g.preview_choice=1
	g.preview_slot=2
	var before=g.Checkpoint.snapshot(g).duplicate(true)
	await snap("reward")
	press(KEY_R)
	var p=g.practice
	p.set_process(false)
	check(p.turn==0 and p.deck==g.deck,"prioritize missed")
	await snap("drill")
	press(KEY_E)
	for i in 222: p.step(1.0/60)
	press(KEY_E)
	check(p.link_results[0]==g.LANDED,"real E sequence")
	await snap("done")
	press(KEY_LEFT)
	check(p.turn==2 and p.hand==0 and p.slot==2,"wrap and reverse")
	press(KEY_R)
	check(p.turn==2 and p.previous_card==-1 and p.link_results[0]==0,"clean restart")
	press(KEY_ESCAPE)
	check(g.practice==null and g.preview_choice==1 and g.preview_slot==2 and g.Checkpoint.snapshot(g)==before and g.link_results[0]==g.ATTEMPTED,"untouched run")
	setup([g.FIRE,g.SHADE])
	cast()
	var dummy=g.spawn(3,g.hero+Vector2.RIGHT*75)
	dummy.hp=999
	cast()
	check(g.link_results[0]==g.ATTEMPTED,"no early blast")
	g.update_zones(0.5)
	check(g.link_results[0]==g.LANDED,"delayed blast")
	setup([g.SHADE,g.ECHO],g.STAG)
	cast()
	g.spawn(3,g.hero+Vector2.RIGHT*66)
	cast()
	check(g.link_results[0]==g.ATTEMPTED,"post needs a tick")
	g.update_zones(0.02)
	check(g.link_results[0]==g.LANDED and g.bonus_turn==-1,"post hit")
	setup([g.THROW,g.FUSE])
	dummy=g.spawn(3,g.hero+Vector2.RIGHT*68)
	dummy.hp=999
	cast()
	cast()
	check(g.link_results[0]==g.ATTEMPTED,"rear cannot count for wire")
	g.explode(dummy)
	check(g.link_results[0]==g.LANDED,"real wire hit")
	g.finish_wave()
	var state=g.Checkpoint.snapshot(g)
	check(g.Checkpoint.restore(g,state) and g.reviewed_wave and g.link_results[0]==g.LANDED,"restore reward recap")
	state.review[1]=3
	check(not g.Checkpoint.valid(state),"invalid result rejected")
	state.erase("review")
	check(g.Checkpoint.restore(g,state) and not g.reviewed_wave,"older reward saved without results")
	g.start_wave()
	check(not g.reviewed_wave and g.link_results[0]==0,"wave reset")
	print("review failures: ",errors)
	quit(1 if errors else 0)
