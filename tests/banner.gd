extends SceneTree

var g
var errors=0
func _initialize():
	call_deferred("run")

func check(ok,note):
	if not ok:
		printerr("FAIL ",note)
		errors+=1

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/banner_"+id+".png")

func setup():
	g.hunt_seed=16
	g.begin_hunt(true)
	g.wave=1
	g.start_wave()
	g.enemies.clear()
	g.elapsed=8
	g.direct_wave(0)
	check(g.raid.style==g.BANNER and g.raid.entries.size()==3,"first raid")

func fire():
	for e in g.enemies: g.update_enemy(e,g.banner.windup+0.01,null)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	setup()
	g.direct_wave(0.5)
	await snap("start")
	g.hero=g.raid.entries[0][0]
	g.direct_wave(2)
	check(g.enemies.is_empty() and g.free_card,"capture")
	g.cast_card()
	g.cast_card()
	g.cast_card()
	check(g.swaps==2 and g.card_cd>0 and not g.free_card,"two real swaps only")
	for route in ["freeze","kill","interrupt"]:
		setup()
		g.direct_wave(2)
		g.card_cd=2
		var leader=g.enemies[0]
		if route=="freeze": g.chill(leader,3)
		if route=="kill": g.damage(leader,999)
		if route=="interrupt": g.interrupt_attack(leader,g.MINT)
		check(g.banner_won and g.card_cd==0 and not g.free_card,"refund "+route)
		check(g.enemies.all(func(e):return e.windup==0 and e.rays.is_empty()),"stand down")
		g.cast_card()
		g.damage(leader,999)
		check(g.card_cd>0,"no double refund")
	setup()
	g.direct_wave(2)
	await snap("lock")
	fire()
	check(g.shots.size()==5 and g.shots.all(func(b):return b.gold_tail),"five marked arrows")
	g.damage(g.enemies[0],999)
	check(not g.banner_won,"too late")
	for i in 67: g.update_shots(1.0/60)
	await snap("incoming")
	g.switch_mask()
	g.collection[g.deck[g.slot]]=g.WIND
	g.cast_card()
	check(g.banner_won and g.parries>0 and g.card_cd==0,"counter resets E")
	await snap("refund")
	setup()
	g.collection=[g.BAIT,g.WIND]
	g.direct_wave(2)
	fire()
	g.cast_card()
	for i in 100: g.update_shots(1.0/60)
	check(g.banner_won and g.live_decoy().caught>0,"decoy")
	setup()
	g.direct_wave(2)
	fire()
	g.ground_shot(g.hero,g.enemies[0].p)
	check(g.free_card and g.shots.size()==4,"relay")
	g.start_wave()
	check(not g.free_card and not g.banner_won,"reset")
	print("banner failures: ",errors)
	quit(1 if errors else 0)
