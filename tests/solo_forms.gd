extends SceneTree

var g
var failures=0

func check(ok,what):
	if not ok:
		failures+=1
		print("FAIL ",what)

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
	g.save_path="user://solo-forms-test.dat"
	g.begin_run(1,175)
	g.night.add_gold(g)
	g.night.resolve(g)
	check(not g.ui.choice.previews.is_empty(),"first star shows gun change")
	await frame("first-star")
	for id in ["storm","slug","blast"]: await exercise(id)
	await hybrid()
	for hunter in [0,1]:
		g.begin_run(hunter,173)
		var loot=g.night.loot
		for i in 80: loot.drop(g,{"p":g.hero})
		check(loot.totals[loot.GOLD]==2,"two early mods at 80 regular kills")
		for i in 44: loot.drop(g,{"p":g.hero})
		check(loot.totals[loot.GOLD]==3,"both hunters reach evolution by 124 regular kills")
	for ch in g.channels: ch.stop()
	g.queue_free()
	await process_frame
	await process_frame
	print("solo forms failures: ",failures)
	quit(int(failures>0))

func line_up():
	g.enemies.clear()
	g.next_spawn=999
	g.aim_mouse=true
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*330
	for offset in [Vector2(124,0),Vector2(184,-42),Vector2(208,42),Vector2(231,0),Vector2(301,0),Vector2(365,0)]:
		var e=g.spawn(0,g.hero+offset)
		e.speed=0
		e.hp=350
		e.maxhp=350

func exercise(id):
	g.begin_run(1,173)
	line_up()
	g.build.apply("pellets")
	g.build.apply("clip")
	g.firearm.refresh(g)
	g.card_cd=6
	g.subtle=id=="slug"
	g.night.add_gold(g)
	g.night.resolve(g)
	var choice=g.ui.choice
	check(g.mode=="improve" and choice.previews.size()==3,"three live choices")
	if choice.previews.size()!=3: return
	var before=[g.solo_rng.state,g.elapsed,g.firearm.ammo,g.enemies[0].hp,g.build.snapshot()]
	if id=="storm": await frame("evolution")
	var preview=choice.previews[id]
	var initial=preview.solo_rng.state
	for i in 40: g._process(0.05)
	check((initial==preview.solo_rng.state)==g.subtle,"live range or still frame")
	check(before==[g.solo_rng.state,g.elapsed,g.firearm.ammo,g.enemies[0].hp,g.build.snapshot()],"preview cannot touch combat")
	var ids=g.options.map(func(card): return card.id)
	g.pick(ids.find(id))
	check(g.mode=="fight" and g.build.rank(id)==1 and g.card_cd==0,"evolve and ready E")
	check(choice.previews.is_empty() and g.feedback.notice>0,"close range and announce")
	g.subtle=false
	check(preview.firearm.profile==g.firearm.profile,"demo matches real gun")
	for i in 14: g.step(1.0/60)
	check(g.enemies[0].hp<350,"real hit "+id)
	await frame(id)
	g._trigger()
	check(g.card_cd>0,"immediate cast")
	for i in 8: g.step(1.0/60)
	await frame(id+"-e")
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(not saved.is_empty(),"form saves")
	g.SoloSave.resume(g,saved)
	check(g.build.rank(id)==1 and g.card_cd>0 and g.feedback.notice==0,"form resumes")

func hybrid():
	g.begin_run(1,173)
	for key in ["clip","clip","slug","clip","double"]: g.build.apply(key)
	g.firearm.refresh(g)
	for i in 12:
		g.night.add_gold(g)
		g.night.resolve(g)
		var ids=g.options.map(func(card): return card.id)
		if "storm" in ids:
			var card=g.options[ids.find("storm")]
			var tip=g.ui.choice._mod_tip(g,card,card.trade)
			check(tip.contains("→"),"storm previews combined slug damage")
			await frame("mixed-star")
			break
		var pick=ids.find_custom(func(key): return key not in g.build.rules.wolf.forms)
		g.pick(pick)
		g.elapsed=g.next_pick
	check(g.ui.choice.previews.has("storm"),"later storm offer")
	g.begin_run(1,174)
	for key in ["clip","clip","slug","clip","double","storm","blast","bore","armor","regen"]:
		check(g.build.apply(key),"stack "+key)
	g.firearm.refresh(g)
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(saved.get("ammo")==7,"full seven-shell save")
	g.SoloSave.resume(g,saved)
	var gun=g.firearm
	check(gun.profile.cannon and gun.profile.storm and gun.profile.demolition,"hybrid restore")
	line_up()
	g.invul=0
	g.hurt("test")
	var hp=g.hp
	g.elapsed=9.99
	g.shake_on=false
	g.step(1.0/60)
	check(g.hp>hp and g.feedback.offset()==Vector2.ZERO,"regen and shake setting")
	check(gun.ammo==5 and gun.barrels==2,"first two of seven")
	g.solo_hit(g.enemies[0],44,true,Vector2.RIGHT,0,"shot")
	for i in 12: g.step(1.0/60)
	await frame("hybrid")
	g._action("pause")
	await frame("hybrid-pause")
