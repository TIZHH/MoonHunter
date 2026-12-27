extends SceneTree

var g
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g._input(event)

func pick(card):
	if DisplayServer.get_name()=="headless":
		g.activate("sample",card)
		return
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=Vector2(411,210+48*card)
	event.pressed=true
	g._input(event)
	event.pressed=false
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/gates_"+id+".png")

func cast(p,point):
	p.waiting=false
	p.cursor=point
	p.manual=true
	p.request_card()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.hunt_seed=7
	g.begin_hunt(true)
	g.activate("pause")
	press(KEY_C)
	var before=g.encounter_rng.state
	await snap("open")
	pick(g.THROW)
	g.hover=Vector2(411,304)
	await snap("library")
	pick(g.ECHO)
	var p=g.practice
	p.set_process(false)
	var home=p.hero
	var goal=home+Vector2.RIGHT*295
	cast(p,goal)
	for i in 246: p.step(1.0/60)
	check(p.next_bonus_kind()=="crossfire" and p.throw_site==goal,"gold ring")
	await snap("gold")
	cast(p,goal)
	check(p.link_results[0]==g.LANDED and p.delayed.size()==1,"bonus shot from ring and single echo")
	p.tick_effects(0.09)
	await snap("attack")
	press(KEY_RIGHT)
	check(p.kind=="recall" and p.hand==0 and p.slot==1,"reverse order")
	cast(p,home+Vector2.LEFT*180)
	for i in 246:
		p.walking=Vector2.LEFT if i<35 else Vector2.ZERO
		p.step(1.0/60)
	p.walking=Vector2.ZERO
	check(p.previous_site==home and p.hero.distance_to(home)>90,"anchor stays")
	var target=p.enemies[1]
	cast(p,target.p)
	for i in 12: p.step(1.0/60)
	check(p.link_results[1]==g.ATTEMPTED and target.p.distance_to(home)>90,"wait for pulse")
	await snap("recall")
	for i in 24: p.step(1.0/60)
	check(p.link_results[1]==g.LANDED and target.p.distance_to(home)<60,"recall to old home")
	await snap("returned")
	press(KEY_TAB)
	check(p.pair==[g.FOX,g.CROW] and p.turn==1,"swap masks")
	press(KEY_ESCAPE)
	check(g.mode=="library" and g.practice==null and g.elapsed==0 and g.swaps==0 and g.encounter_rng.state==before,"paused run untouched")
	g.pair=[]
	press(KEY_V)
	p=g.practice
	p.set_process(false)
	check(p.pair==[g.CROW,g.FOX] and p.collection==[g.THROW,g.ECHO],"fallback from incomplete pair")
	press(KEY_ESCAPE)
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt(true)
	g.enemies.clear()
	g.collection=[g.ECHO,g.THROW]
	g.manual=true
	g.cursor=goal
	g.cast_card()
	g.delayed.clear()
	g.card_cd=0
	g.cast_card()
	g.hand=1
	var dummy=g.spawn(1,goal)
	dummy.hp=500
	dummy.windup=0.5
	var elite=g.spawn(g.BOSS,goal)
	var escaped=g.spawn(1,goal+Vector2.RIGHT*150)
	var rabbit=g.spawn(0,goal)
	rabbit.hare=true
	g.update_zones(0.6)
	check(dummy.p==home and dummy.windup==0 and dummy.ice>0 and g.dealt[g.CROW]>0,"arrival interrupt and correct owner")
	check(escaped.p!=home and elite.p==goal and rabbit.p==goal,"bounds and exclusions")
	check(not g.zones.any(func(z):return z.k=="recall"),"one pulse")
	g.start_wave()
	check(g.next_bonus_kind()=="" and g.zones.is_empty(),"clear both anchors")
	g.activate("code")
	g.code_text="J222-2424-7"
	g.activate("replay")
	check(g.mode=="pick" and g.starter().slice(1)==[g.THROW,g.FUSE],"play guide invite")
	g.activate("go")
	g.finish_wave()
	check(g.choices[0]==g.ECHO,"guaranteed demo draft")
	g.activate("preview_slot",1)
	g.activate("pick_reward",0)
	check(g.deck==[0,2,1] and g.collection[2]==g.ECHO,"play guide order")
	print("gate failures: ",failures)
	quit(1 if failures else 0)
