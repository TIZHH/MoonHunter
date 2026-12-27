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
	root.get_texture().get_image().save_png("res://.build/outpost_"+id+".png")

func camp(cards):
	g.pair=[g.CROW,g.FOX]
	g.variant_index=0 if cards else g.Book.BARE
	g.begin_hunt()
	g.hunt_seed=1110
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	g.finish_wave()
	g.activate("skip")
	if cards:
		g.activate("card",0)
		g.activate("confirm_awake")
	check(g.mode=="deck" and g.wave_name()=="月弩哨关","default post")

func advance(frames):
	for i in frames:
		g.elapsed+=DT
		g.direct_wave(DT)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	camp(true)
	await snap("camp")
	g.activate("destination")
	check(g.wave_name()==g.WAVE_NAMES[2] and g.road_flags==3,"legacy road")
	g.activate("destination")
	check(g.road_id()==g.STAR,"steppe before tower")
	g.activate("destination")
	g.activate("fork")
	g.activate("challenge")
	check(g.outpost.active and g.hunt.active() and g.hp==7,"elite with tower")
	var state=g.Checkpoint.snapshot(g)
	advance(98)
	var point=g.outpost.p
	check(g.Checkpoint.restore(g,state) and g.outpost.phase=="idle" and g.hp==7,"restore")
	advance(98)
	check(g.outpost.p==point and g.hunt.active(),"same location")
	camp(false)
	g.activate("continue")
	var o=g.outpost
	var start=g.Checkpoint.snapshot(g)
	g.enemies.clear()
	advance(96)
	check(o.phase=="open" and g.enemies.size()==1,"first guard")
	var guard=g.enemies[0]
	g.hero=o.p+Vector2(39,13)
	guard.cd=0
	g.update_enemy(guard,DT,null)
	check(guard.windup>0,"guard warning")
	advance(19)
	await snap("open")
	var saved=o.progress
	g.hero=g.CENTER
	advance(21)
	check(o.progress==saved and saved>0,"leave and return")
	var z=g.zone("bait",o.p,2)
	z.caught=0
	advance(25)
	check(o.phase=="open","no instant capture")
	advance(1)
	check(o.phase=="held" and o.fired==1 and o.owner==g.CROW,"decoy completes capture")
	check(guard.windup==0 and guard.breath>0,"capture stops this guard")
	g.zones.clear()
	g.switch_mask()
	advance(73)
	check(o.owner==g.CROW and g.current()==g.FOX and o.fired==2,"turret keeps owner")
	await snap("held")
	g.activate("pause")
	await snap("pause")
	g.activate("resume")
	advance(155)
	check(o.fired==4 and o.captured==1,"four shots")
	advance(45)
	check(o.phase=="idle" and o.owner==-1,"clear")
	g.start_wave()
	g.enemies.clear()
	g.hero=g.CENTER+Vector2(310,92)
	advance(390)
	check(o.phase=="hostile" and o.dirs.size()==5,"telegraph")
	var dirs=o.dirs.duplicate()
	g.hero=g.CENTER+Vector2(60,-150)
	g.subtle=true
	await snap("hostile")
	advance(62)
	check(g.shots.size()==5 and g.shots[2].v.normalized().is_equal_approx(dirs[2]),"locked volley")
	advance(50)
	check(g.shots.size()==5,"single salvo")
	g.subtle=false
	check(g.Checkpoint.restore(g,start),"restore normal camp")
	# Actual movement, damage and collision. No cards, mask switches or invulnerability overrides.
	for frame in 1810:
		if g.mode!="fight": break
		var dest=g.CENTER+Vector2(310,163)*Vector2.from_angle(frame*0.014)
		if o.phase=="open": dest=o.p
		g.walking=g.hero.direction_to(dest)
		if g.card_cd<=0 and (o.phase=="open" or g.nearest(g.hero,110)!=null): g.cast_card()
		if g.dash_cd<=0 and ((o.phase=="open" and g.hero.distance_to(dest)>185) or g.nearest(g.hero,55)!=null): g.do_dash()
		g.step(DT)
		if frame==164: await snap("play")
	print("post walk: captured=",o.captured," hp=",g.hp," elapsed=",g.elapsed)
	check(g.collection.is_empty() and g.swaps>0 and g.hand==0 and o.captured>0,"cardless capture with base skill")
	check(g.mode=="reward" and g.hp>0,"clear the outpost with no cards")
	if g.mode=="fight": g.finish_wave()
	g.wave=3
	g.start_wave()
	check(not o.active and o.captured==0 and o.phase=="idle" and g.stage.id==2,"clear on transition")
	print("outpost failures: ",failures)
	quit(1 if failures else 0)
