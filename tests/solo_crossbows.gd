extends SceneTree

var g
var failures=0
const STEP=1.0/60

func check(ok,label):
	if ok: return
	print("FAIL ",label)
	failures+=1

func snap(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-"+label+".png")

func key(code):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	g._input(ev)

func range_setup():
	g.begin_run(0,174)
	g.next_spawn=999
	g.enemies.clear()
	g.hero=Vector2(421,361)
	g.cursor=g.hero+Vector2.RIGHT*541
	g.manual=true
	g.aim_mouse=true
	for offset in [Vector2(158,0),Vector2(223,-64),Vector2(259,56),Vector2(316,0),Vector2(389,-58),Vector2(447,0)]:
		var e=g.spawn(0,g.hero+offset)
		e.speed=0
		e.maxhp=450
		e.hp=450

func offer():
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="improve" and g.options.size()==3,"reward opens")
	return g.options.map(func(c): return c.id)

func _initialize():
	call_deferred("run")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path="user://crossbow-check.dat"
	range_setup()
	offer()
	check(g.ui.choice.previews.size()==3,"all early crossbow choices have real previews")
	await snap("bow-first")
	for form in ["volley","star","moon"]:
		await exercise(form)
	await loaded_bow()
	for ch in g.channels: ch.stop()
	g.queue_free()
	await process_frame
	await process_frame
	print("solo crossbows failures: ",failures)
	quit(int(failures>0))

func exercise(form):
	range_setup()
	g.subtle=form=="moon"
	g.build.apply("headshot")
	g.build.apply("heavy")
	g.firearm.refresh(g)
	g.card_cd=8
	var ids=offer()
	var menu=g.ui.choice
	check(menu.previews.size()==3 and form in ids,"third star and range")
	if not menu.previews.has(form): return
	var demo=menu.previews[form]
	var before=[g.solo_rng.state,g.firearm._count,g.elapsed,g.enemies[0].hp,g.build.snapshot()]
	if form=="volley": await snap("bow-evolution")
	elif form=="moon": await snap("bow-still")
	var clock=demo.attack_cd
	for i in 40: g._process(0.05)
	check(before==[g.solo_rng.state,g.firearm._count,g.elapsed,g.enemies[0].hp,g.build.snapshot()],"live range isolation")
	check(is_equal_approx(clock,demo.attack_cd)==g.subtle,"reduced motion freezes card")
	key(KEY_1+ids.find(form))
	check(g.mode=="fight" and g.card_cd==0 and g.firearm.profile[form],"pick, ready E")
	check(menu.previews.is_empty() and g.feedback.notice>0,"close previews")
	check(g.firearm.profile==demo.firearm.profile,"identical build")
	g.subtle=false
	g.manual=true
	for i in 25: g.step(STEP)
	check(g.enemies[0].hp<450,"normal "+form)
	await snap("bow-"+form)
	var count=g.firearm.bullets.size()
	key(KEY_E)
	check(g.card_cd>0 and g.firearm.rapid_left>0,"E on "+form)
	if form=="moon":
		check(count>0 and g.firearm.bullets.all(func(b): return b.returning),"immediate recall")
		g.walking=Vector2.DOWN
	for i in (8 if form=="moon" else 27): g.step(STEP)
	if form=="moon":
		check(g.firearm.bullets.any(func(b): return b.returning and b.dir.y>0),"return follows real movement")
	await snap("bow-"+form+"-e")
	g.walking=Vector2.ZERO
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(not saved.is_empty() and saved.get("rapid_left",0)>0,"save in rapid")
	if saved.is_empty(): return
	g.SoloSave.resume(g,saved)
	check(g.firearm.profile[form] and g.firearm._count==saved.count and g.firearm.rapid_left==saved.rapid_left,"resume burst phase")
	g.elapsed=g.next_pick
	var after=offer()
	check(after.all(func(k): return k not in g.build.path_rules().forms),"same form, new options")
	if form=="moon": await snap("bow-after")

func loaded_bow():
	range_setup()
	for k in ["twin","repeater","star","split","dual","feather","pierce","headshot","heavy","bounce"]:
		check(g.build.apply(k),"build "+k)
	g.firearm.refresh(g)
	var w=g.firearm.profile
	check(w.count==3 and w.dual and w.bounce==4,"dual with side arrows and one extra jump")
	check(g.stat_value("crit")=="15%" and g.stat_value("crit_bonus")=="200%","headshots in stats")
	check(g.stat_value("speed")=="780" and g.stat_value("reach")=="540","feathers in stats")
	for k in ["crit","crit_bonus","speed","reach"]:
		var expected=g.stat_value(k,1)
		g.build.apply(k)
		g.firearm.refresh(g)
		check(g.stat_value(k)==expected,"stat change with mods "+k)
	g._trigger()
	for i in 35: g.step(STEP)
	await snap("bow-mixed")
	key(KEY_ESCAPE)
	await snap("bow-pause")
	key(KEY_I)
	await snap("bow-stats")
	g.begin_run(1,175)
	check(not g.firearm.profile.star and g.firearm.bullets.is_empty() and g.feedback.notice==0,"no stale bow on wolf")
