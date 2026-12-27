extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,what):
	if not ok:
		errors+=1
		printerr("FAIL ",what)

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/retaliate_"+id+".png")

func drill(second):
	g.activate("sample",g.BAIT)
	g.activate("sample",second)
	var p=g.practice
	p.set_process(false)
	check(p.live_fire and p.waiting,"safe start")
	press(KEY_E)
	for i in 104: p.step(1.0/60)
	check(p.saved_rounds()>0,"catch")
	return p

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	press(KEY_C)
	var p=drill(g.WIND)
	await snap("choice")
	for i in 144: p.step(1.0/60)
	check(p.saved_rounds()==3 and p.live_decoy()==null,"store three")
	await snap("stored")
	press(KEY_E)
	check(p.saved_rounds()==0 and p.link_notice.contains("散射命中 3 / 3"),"fan")
	p.tick_effects(0.08)
	await snap("fan")
	press(KEY_R)
	check(p.saved_rounds()==0 and p.waiting,"clear on reset")
	press(KEY_F)
	check(not p.live_fire,"toggle target type")
	press(KEY_ESCAPE)
	p=drill(g.FUSE)
	press(KEY_SPACE)
	check(p.traps_fired==1 and p.saved_rounds()==0,"dash spends load")
	press(KEY_ESCAPE)
	p=drill(g.FUSE)
	for i in 144: p.step(1.0/60)
	p.manual=true
	p.cursor=p.hero+Vector2.RIGHT*350
	await snap("aim")
	p.cast_card()
	check(p.link_notice.contains("穿射命中 3 / 3") and p.saved_rounds()==0,"ray")
	p.tick_effects(0.08)
	await snap("ray")
	press(KEY_ESCAPE)
	g.hunt_seed=5
	g.begin_hunt(true)
	g.enemies.clear()
	g.collection=[g.BAIT,g.FUSE]
	g.cast_card()
	for i in 3: g.projectile(g.hero,Vector2.ZERO)
	g.update_shots(0.01)
	g.cast_card()
	check(g.saved_rounds()==3,"cooldown keeps ammo")
	var b=g.spawn(3,g.hero+Vector2.RIGHT*520)
	var a=g.spawn(3,g.hero+Vector2.RIGHT*500)
	var c=g.spawn(3,g.hero+Vector2.RIGHT*550)
	var d=g.spawn(3,g.hero+Vector2.RIGHT*570)
	var side=g.spawn(3,g.hero+Vector2(500,100))
	var wall=g.zone("wall",g.hero+Vector2.RIGHT*300,1)
	wall.axis=Vector2.DOWN*120
	g.manual=true
	g.cursor=a.p
	g.card_cd=0
	g.cast_card()
	check(g.live_decoy()==null and g.saved_rounds()==0,"early Q cannot double spend")
	check(a.stored==18 and a.burn>0 and c.burn>0,"mark charge and fire crossing")
	check(a.hp==46 and b.hp==46 and c.hp==46 and d.hp==64 and side.hp==64,"closest three along line")
	check(g.dealt[g.CROW]==54 and g.link_results[0]==g.LANDED,"credit and recap")
	g.start_wave()
	check(g.saved_rounds()==0 and g.return_targets.is_empty(),"no carry")
	print("retaliate failures: ",errors)
	quit(1 if errors else 0)
