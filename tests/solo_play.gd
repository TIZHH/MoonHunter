extends SceneTree

var g
var failures=0

func check(ok,what):
	if not ok:
		failures+=1
		print("FAIL ",what)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func button(at,index=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.button_index=index
	e.position=at
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func frame(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-"+label+".png")

func _initialize():
	call_deferred("run")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path="user://solo-play-test.dat"
	await frame("title")
	check(g.buttons.all(func(b): return b[1]!="aim" and b[1]!="speed"),"clean title")
	button(Vector2(571,602))
	check(g.mode=="solo_settings","title opens settings")
	await frame("settings")
	button(Vector2(846,238))
	check(g.aim_mouse,"mouse selection")
	key(KEY_TAB)
	await frame("settings-mouse")
	button(Vector2(919,336))
	check(g.run_rules.speeds[g.speed_index]==2.0,"double speed")
	key(KEY_ESCAPE)
	check(g.mode=="title","return from settings")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.solo_id==0 and not g.aim_mouse,"automatic ranger")
	check(g.max_life==100 and g.hp==100 and not g.bond.enabled and g.glade.active,"solo spawn")
	check(not g.checkpoint.is_empty() and not g.save_failed,"initial checkpoint")
	var start=g.hero
	key(KEY_Q)
	key(KEY_SPACE)
	g.step(1.0/60)
	check(g.hero==start and g.dash<=0 and g.hand==0 and g.combo==1 and g.firearm.bullets.size()==1,"only normal fire")
	check(g.aim.dot(g.hero.direction_to(g.nearest(g.hero).p))>0.99,"nearest target")
	key(KEY_E)
	for i in 32: g.step(1.0/60)
	check(g.firearm.rapid_left>0 and g.combo>=3 and g.card_cd>9,"rapid auto shots")
	await frame("ranger")
	key(KEY_ESCAPE)
	await frame("pause")
	key(KEY_I)
	await frame("stats")
	check(g.mode=="solo_stats","inspect all stats")
	key(KEY_ESCAPE)
	key(KEY_TAB)
	check(g.mode=="solo_settings" and g.settings_from=="pause","settings while paused")
	var frozen=g.elapsed
	g._process(0.1)
	check(g.elapsed==frozen,"settings freeze")
	key(KEY_TAB)
	key(KEY_ESCAPE)
	check(g.mode=="pause" and g.aim_mouse,"change aim on pause")
	key(KEY_ESCAPE)
	g._process(0.05)
	check(is_equal_approx(g.elapsed-frozen,0.1),"speed scales combat time")
	g.manual=g.manual_input()
	g.cursor=g.hero+Vector2.LEFT*200
	g.step(1.0/60)
	check(g.aim==Vector2.LEFT,"mouse override")
	g.night.add_xp(g,g.night.need())
	g.night.resolve(g)
	check(g.mode=="improve" and g.options.size()==3,"blue pickup")
	await frame("level")
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(1020,350)
	g._input(motion)
	check(g.night.focus==2,"mouse hover matches keyboard")
	key(KEY_LEFT)
	check(g.night.focus==1,"keyboard focus overrides mouse")
	key(KEY_2 if g.options[0].id=="dodge" else KEY_1)
	check(g.build.ranks.size()==1 and g.mode=="fight","keyboard stat")
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="fight" and g.night.gold==1,"separate back-to-back picks")
	g.elapsed=g.next_pick
	g.night.resolve(g)
	await frame("mod")
	var first=g.options[0].id
	button(Vector2(250,358))
	check(g.build.rank(first)==1 and g.night.gold==0,"weapon pickup")
	g.hurt("test")
	var hp=g.hp
	# A real heart always accompanies a kill and its XP drop. Early shots
	# can miss on some seeds, so don't rely on a previous kill here.
	g.night.loot.drop(g,{"p":g.hero})
	g.night.loot._place(g.night.loot.HEART,g.hero)
	g.night.loot.tick(g,0.1)
	check(g.night.loot.valid(g.night.loot.snapshot()),"valid heart fixture")
	check(hp<g.max_life and g.hp==g.max_life,"life scale")
	g.save_boundary()
	var checkpoint=g.SoloSave.read(g)
	check(not checkpoint.is_empty() and checkpoint.build.ranks==g.build.ranks,"persist earned upgrades")
	g.begin_run(1,234)
	g.aim_mouse=false
	g.step(1.0/60)
	await frame("distance")
	check(g.firearm.ammo==2,"wolf holds fire at long range")
	g.aim_mouse=true
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*215
	g.build.apply("clip")
	g.firearm.refresh(g)
	for i in 24: g.step(1.0/60)
	check(g.firearm.ammo==1 and g.firearm.reload_left==0,"third shell ready")
	for i in 21: g.step(1.0/60)
	check(g.firearm.ammo==0 and g.firearm.reload_left>0,"three shells")
	var reload=g.firearm.reload_left
	button(g.hero+Vector2.UP*170,MOUSE_BUTTON_RIGHT)
	check(g.firearm.reload_left==reload and g.firearm.bullets.back().skill and g.aim==Vector2.UP,"mouse shock during reload")
	for i in 8: g.step(1.0/60)
	await frame("wolf")
	g._action("pause")
	g._action("leave")
	check(g.mode=="title" and not g.save_failed,"save and leave")
	await frame("continue")
	g.checkpoint=g.SoloSave.read(g)
	if not g.checkpoint.is_empty():
		var expected=g.build.offer(true)
		key(KEY_ENTER)
		check(g.solo_id==1 and g.mode=="fight" and g.firearm.capacity==3 and g.firearm.ammo==0 and g.firearm.reload_left>0 and g.card_cd>0,"checkpoint resume")
		check(g.build.offer(true)==expected,"same offers after restore")
		g.manual=false
		g.enemies.clear()
		for i in 78: g.step(1.0/60)
		check(g.firearm.ammo==3 and g.firearm.reload_left==0,"full expanded clip after resume")
	else: check(false,"file checkpoint")
	check_auto_fire()
	check_progression()
	g.begin_run(1,234)
	g.subtle=true
	g.hp=0
	g.step(1.0/60)
	check(g.mode=="free_result" and not g.win,"defeat")
	await frame("result")
	key(KEY_ENTER)
	check(g.hp==100 and g.firearm.ammo==2 and g.card_cd==0 and g.firearm.bullets.is_empty(),"fresh retry")
	g.walking=Vector2.UP
	for i in 18: g.step(1.0/60)
	check(is_equal_approx(start.y-g.hero.y,69),"walk at 230 without dash")
	g.walking=Vector2.ZERO
	g.night.king.enter_hunt(g)
	for i in 12: g.step(1.0/60)
	check(g.night.king.active,"boss warning")
	await frame("king")
	g.begin_run(1,234)
	g.elapsed=g.night.rules.duration-0.01
	g.night.director.resume(g)
	g.step(1.0/60)
	check(g.win and g.mode=="free_result","survive")
	g.save_boundary()
	check(g.SoloSave.read(g).is_empty(),"clear checkpoint")
	for ch in g.channels: ch.stop()
	g.queue_free()
	await process_frame
	print("solo play failures: ",failures)
	quit(int(failures>0))

func check_auto_fire():
	g.begin_run(1,172)
	g.aim_mouse=false
	g.enemies.clear()
	g.next_spawn=999
	g.build.apply("clip")
	g.firearm.refresh(g)
	var close=g.spawn(0,g.hero+Vector2.RIGHT*130)
	close.speed=0
	close.hp=200
	close.maxhp=200
	g.step(1.0/60)
	check(g.firearm.ammo==2,"first close auto shot")
	close.p=g.hero+Vector2.RIGHT*155
	for i in 21: g.step(1.0/60)
	check(g.firearm.ammo==1 and g.firearm.reload_left==0,"do not stop outside opening arc")
	g.save_boundary()
	var d=g.SoloSave.read(g)
	check(not d.is_empty() and d.ammo==1 and d.reload_left==0,"save last round")
	g.SoloSave.resume(g,d)
	g.next_spawn=999
	var far=g.spawn(0,g.hero+Vector2.LEFT*220)
	far.speed=0
	for i in 21: g.step(1.0/60)
	check(g.firearm.ammo==0 and g.firearm.reload_left>0 and g.aim.x<0,"retarget at full range after resume")

func check_progression():
	g.begin_run(0,88)
	g.night.add_xp(g,60)
	check(g.night.level==2 and g.night.pending==1 and g.night.xp==34,"one blue choice at 60 crystals")
	g.night.add_xp(g,10)
	check(g.night.level==3 and g.night.pending==2 and g.night.xp==0,"second choice at 70")
	g.night.resolve(g)
	g.pick(0)
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(not saved.is_empty() and saved.pending==1 and saved.pick_wait>0,"persist queued upgrade")
	g.SoloSave.resume(g,saved)
	check(g.mode=="fight" and g.next_pick>0,"do not reopen immediately")
	g.elapsed=g.next_pick
	g.night.resolve(g)
	check(g.mode=="improve","queued upgrade retained")
	g.begin_run(0,88)
	for key_id in ["elite","execute","regen","knockback","guard","dodge"]:
		var expected=g.stat_value(key_id,1)
		g.build.apply(key_id)
		g._refresh_stats()
		check(g.stat_value(key_id)==expected,"preview "+key_id)
	var e=g.enemies[0]
	e.night_elite=true
	e.hp=33
	e.maxhp=100
	g.solo_hit(e,10,false,Vector2.RIGHT,0,"shot")
	check(is_equal_approx(e.hp,15.5) and e.push.x>0,"elite, execute and knockback")
	g.hp=90
	g.elapsed=9.99
	g.step(1.0/60)
	check(g.hp==92,"ten-second recovery")
	g.solo_rng.seed=13
	for i in 500:
		var state=g.solo_rng.state
		if g.solo_rng.randf()<g.build.stat("dodge"):
			g.solo_rng.state=state
			break
	g.invul=0
	g.hurt("test")
	check(g.hp==92 and g.invul>g.Book.balance.hunter.hurt_invulnerability,"dodge protection")
