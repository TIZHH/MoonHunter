extends "res://tests/tide_sail_play.gd"

func setup_act(form):
	g.new_hunt()
	g.hunt_seed=7900+form
	key(KEY_Q)
	key(KEY_ENTER)
	check(g.current()==g.FOX and g.deck.is_empty() and g.other_deck.is_empty(),"bare fox")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","first act choice")
		if t==9 and form==g.growth.FOCUSED: key(KEY_RIGHT)
		key(KEY_ENTER)
	check(g.fox_links.form_for(g)==form,"chosen shape")
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-5): previous_road()
	check(g.free_road_name()=="双镰庭" and g.free_build.roads[1]==5 and g.twin_selected,"twin selection")
	await snap("ts_camp")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.twin_selected and not g.sail_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and not g.reed.active and not g.sail.active and g.stage.id==0,"isolated second act")

func retry_twins():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.phase=="idle" and f.index==0 and f.counters==0,"fresh saved opening")
	g.next_spawn=INF
	g.enemies.clear()
	g.attack_cd=INF

func wait_phase(phase,n=150):
	for i in n:
		if f.phase==phase: return true
		frames(1)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func fox(form):
	await setup_act(form)
	var tag="ts_full" if form==g.growth.WIDE else "ts_tip"
	# Leave the real opening pack alive and let the ordinary attack rhythm run.
	if not wait_phase("inner"): return
	var before=g.hp
	await snap(tag+"_start")
	g.manual=true
	g.cursor=f.a.p
	for i in 43:
		if f.cut_ready or f.phase!="inner": break
		frames(1)
	check(f.cut_ready and f.phase=="inner","real return reserves second sweep")
	print(tag," time ",g.elapsed," phase ",f.phase," reserved ",f.cut_ready," hits ",g.fox_links.last_hits," hp ",g.hp)
	await snap(tag+"_cut")
	g.manual=false
	frames(31,Vector2.DOWN)
	if not wait_phase("rest",50): return
	check(f.counters==1 and f.owner==g.CROW and g.free_build.casts==0,"one counter without E")
	check(g.hp==before,"leaving first circle is safe")
	frames(5)
	await snap(tag+"_counter")

func center_cast():
	retry_twins()
	key(KEY_Q)
	g.attack_cd=INF
	if not wait_phase("inner"): return
	frames(34,Vector2.DOWN)
	await snap("ts_out")
	if not wait_phase("outer"): return
	frames(13)
	await snap("ts_ring")
	frames(34,Vector2.UP)
	await snap("ts_center")
	var side=g.spawn(0,f.center+Vector2.DOWN*172)
	side.hp=125
	side.maxhp=125
	var rim=g.spawn(0,f.center+Vector2.UP*210)
	rim.hp=125
	rim.maxhp=125
	var skill=g.next_card()
	key(KEY_E)
	check(g.current()==g.CROW and skill==g.WIND and g.card_cd>0 and g.free_build.casts==1,"main skill cast")
	check(f.phase=="rest" and f.counters==1 and f.owner==g.FOX,"reserve fox stops ring")
	check(f.swept==2 and rim.hp<125 and rim.p.y<f.center.y-225,"fox sweeps the rim target beyond wind range")
	check(side.hp<125 and side.p.distance_to(g.hero)<=113,"wind collects the nearer survivor after the sweep")
	key(KEY_Q)
	frames(6)
	check(g.card_cd<=0 and g.other_card_cd>0 and g.hp==8 and f.counters==1,"swap keeps counter and cooldown")
	await snap("ts_e")

func dodge():
	retry_twins()
	if not wait_phase("inner"): return
	frames(34,Vector2.DOWN)
	if not wait_phase("outer"): return
	frames(34,Vector2.UP)
	if not wait_phase("rest"): return
	check(g.hp==8 and f.counters==0 and g.free_build.casts==0,"movement only")
	g.elapsed=8.99
	frames(1)
	key(KEY_1)
	if not wait_phase("inner"): return
	check(absf(f.a.p.y-f.b.p.y)>200,"vertical pincer")
	await snap("ts_vertical")
	g.elapsed=20.99
	frames(1)
	key(KEY_1)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.phase=="idle" and f.a==null and f.b==null,"act cleanup")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/ts-"+DisplayServer.get_name()+".dat"
	f=g.twin
	await fox(g.growth.WIDE)
	await center_cast()
	g.subtle=true
	await fox(g.growth.FOCUSED)
	await dodge()
	print("twin scythe play failures: ",errors)
	quit(int(errors>0))
