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
	root.get_texture().get_image().save_png("res://.build/hare_"+id+".png")

func spawn_hare():
	g.begin_hunt(true)
	g.enemies.clear()
	g.raid_index=1
	g.elapsed=g.hare.config.start
	var stream=g.encounter_rng.state
	g.direct_wave(0)
	check(g.encounter_rng.state==stream,"preserve pack RNG")
	return g.hare.foe

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.hunt_seed=7
	g.begin_hunt(true)
	g.invul=30
	for i in 788: g.step(1.0/60)
	check(g.hare.announced and g.hare.foe==null,"advance warning")
	await snap("warning")
	for i in 136: g.step(1.0/60)
	check(g.hare.foe!=null,"appears during hunt")
	await snap("chase")
	g.manual=true
	for i in 345:
		if g.hare.foe==null: break
		g.cursor=g.hare.foe.p
		g.walking=Vector2.DOWN if g.hero.y<g.hare.exit_point.y-4 else Vector2.ZERO
		g.step(1.0/60)
	check(g.hare.charges==2,"intercept on lane with manual bow")
	await snap("caught")
	g.switch_mask()
	g.tick_effects(0.1)
	check(g.hare.charges==1 and g.slot==1 and g.swaps==1,"one charge, one card")
	await snap("duet")
	g.switch_mask()
	check(g.hare.charges==1,"failed swap preserved")
	g.swap_cd=0
	g.switch_mask()
	check(g.hare.charges==0 and g.zones.filter(func(z):return z.k=="shade").size()==1,"no extra shade")
	g.hunt_seed=6
	var rabbit=spawn_hare()
	var start=rabbit.p
	g.chill(rabbit,3)
	g.update_enemy(rabbit,0.1,null)
	check(rabbit.p==start,"freeze stalls escape")
	g.elapsed=g.hare.config.end
	g.update_enemy(rabbit,0.1,null)
	check(g.hare.foe==null and g.hare.charges==0 and g.kills==0 and g.drops.is_empty(),"miss costs nothing")
	rabbit=spawn_hare()
	check(rabbit.p==start,"seeded route")
	rabbit.p=g.hero+Vector2.RIGHT*80
	rabbit.hp=1
	g.switch_mask()
	check(g.hare.charges==2 and g.swap_cd==0 and g.kills==1,"killing swap cannot spend reward")
	g.collection=[g.WIND,g.WIND]
	var foe=g.spawn(3,g.hero+Vector2.RIGHT*90)
	g.switch_mask()
	check(g.hare.charges==1 and g.combo_hits[g.FOX]>0 and foe.hp<=0,"crow then fox")
	rabbit=spawn_hare()
	g.thread_anchor=rabbit.p
	g.thread_owner=g.CROW
	rabbit.hp=1
	g.switch_mask()
	check(g.hare.charges==2 and g.swap_cd==0,"thread kill before cooldown")
	g.wave=1
	g.start_wave()
	check(g.hare.charges==0 and not g.hare.announced,"wave reset")
	g.wave=0
	g.trial_day=20261227
	g.elapsed=14
	g.direct_wave(0)
	check(not g.hare.announced,"daily trial unchanged")
	print("hare failures: ",errors)
	quit(1 if errors else 0)
