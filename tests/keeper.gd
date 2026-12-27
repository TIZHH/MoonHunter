extends SceneTree

const DT=1.0/60
var g
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/keeper_"+id+".png")

func advance(frames):
	for i in frames:
		g.elapsed+=DT
		g.tick_effects(DT)
		g.update_enemy(g.boss,DT,null)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.variant_index=g.Book.BARE
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.hunt_seed=1110
	for wave in 4:
		g.finish_wave()
		g.activate("skip")
		if wave==2: await snap("route")
		if wave==3: await snap("camp")
		g.activate("continue")
	var save=g.Checkpoint.snapshot(g)
	check(g.bell_roads==[1,4,2] and g.Checkpoint.valid(save),"new itinerary")
	var report=g.Trial.summary(g)
	print("keeper play code ",g.Ledger.encode(report))
	for enabled in [false,true]:
		for flags in 8:
			report.bells=enabled
			report.roads=flags
			var code=g.Ledger.encode(report)
			var decoded=g.Ledger.decode(code)
			check(decoded.bells==enabled and decoded.roads==flags,"share "+code)
			check(g.Ledger.decode(code.left(-1)).is_empty(),"reject truncated code")
	var old=save.duplicate(true)
	old.erase("bells")
	check(g.Checkpoint.restore(g,old) and not g.next_bell(),"old save")
	g.boss.pattern=2
	g.boss.cd=0
	advance(49)
	check(g.shots.size()==11 and g.bell_kind==0,"original ring")
	check(g.Checkpoint.restore(g,save) and g.next_bell()==1,"new save")
	for subset in 8:
		g.road_flags=subset
		g.start_wave()
		check(g.bell_roads==[1,4,2].filter(func(flag): return (flag&subset)!=0),"only chosen routes")
	g.road_flags=7
	g.start_wave()
	var e=g.boss
	e.p=Vector2(820,304)
	g.hero=Vector2(420,308)
	e.pattern=2
	e.cd=0.6
	await snap("guide")
	advance(45)
	check(g.bell_kind==1 and g.bell_lanes.resonant,"bridge lock")
	g.hero.y=475
	advance(37)
	await snap("water")
	advance(44)
	check(e.weak>0 and e.pattern==3 and e.charge<=0 and g.shots.is_empty(),"counter not ring")
	await snap("counter")
	advance(28)
	check(g.bell_kind==0 and g.next_bell()==4,"post queued")
	e.pattern=5
	e.cd=0
	advance(22)
	check(g.bell_post.phase=="open","tower")
	await snap("post")
	g.hero=g.bell_post.p
	advance(28)
	check(g.bell_post.phase=="held" and e.pattern==6 and e.windup<=0,"capture cancels")
	await snap("held")
	advance(60)
	check(not g.bell_kind and g.next_bell()==2,"forge queued")
	g.boss_enraged=true
	e.pattern=8
	e.cd=0
	g.subtle=true
	g.hero=Vector2(e.p.x,532)
	advance(23)
	check(g.bell_lanes.rects.size()==2 and g.bell_kind==2,"enraged")
	await snap("fire")
	g.hero.x=150
	advance(92)
	check(e.pattern==9 and g.next_bell()==1 and g.bell_kind==0,"loop")
	g.road_flags=4
	g.start_wave()
	g.boss.pattern=2
	g.boss.cd=0
	advance(157)
	check(g.bell_post.phase=="hostile","hostile")
	await snap("red")
	g.start_wave()
	check(not g.bell_post.active and g.bell_roads==[4] and not g.bell_index,"restart")
	g.queen=true
	g.start_wave()
	check(not g.next_bell() and g.bell_kind==0,"queen isolated")
	g.queen=false
	g.trial_day=g.Trial.today()
	g.start_wave()
	check(not g.next_bell(),"trial isolated")
	g.trial_day=0
	g.road_flags=7
	g.start_wave()
	# Unmodified attack sequence, including normal cooldown, charge and fan.
	var seen=[]
	for i in 2400:
		g.invul=1
		g.attack_cd=1
		g.walking=Vector2.from_angle(i*0.018)
		g.step(DT)
		if g.bell_index>seen.size(): seen.append(g.bell_kind)
		if seen.size()==3: break
	check(seen==[1,4,2],"full keeper cycle")
	print("keeper sequence ",seen," failures: ",failures)
	quit(1 if failures else 0)
