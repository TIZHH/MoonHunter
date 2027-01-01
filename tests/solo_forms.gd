extends SceneTree

var g
var failures=0
const STEP=1.0/60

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
	g.set_process_input(false)
	g.sound_on=false
	g.save_path="user://solo-forms-test.dat"
	g.begin_run(1,175)
	g.night.add_gold(g)
	g.night.resolve(g)
	check(not g.ui.choice.previews.is_empty(),"first star shows gun change")
	await frame("first-star")
	for id in ["storm","slug","blast"]: await exercise(id)
	await specialize("storm","breach")
	await specialize("slug","focus")
	await specialize("blast","crossfire")
	await ordinary_mods()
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

func specialize(form,branch):
	g.begin_run(1,181)
	line_up()
	for id in ["evade","sunder",form]: check(g.build.apply(id),"loadout "+id)
	var gun=g.firearm
	gun.refresh(g)
	g.card_cd=4.0
	g.subtle=branch=="focus"
	g.night.add_gold(g)
	g.night.resolve(g)
	var menu=g.ui.choice
	var ids=g.options.map(func(card): return card.id)
	check(ids.size()==3 and menu.previews.has_all(["breach","focus","crossfire"]),"three specialisations after "+form)
	if branch not in ids or not menu.previews.has(branch): return
	var preview=menu.previews[branch]
	var before=[g.solo_rng.state,g.build.snapshot(),gun.ammo,g.elapsed]
	var clock=preview.attack_cd
	await frame("wolf-"+form+"-choices")
	for i in 10: menu.advance(0.05)
	check(before==[g.solo_rng.state,g.build.snapshot(),gun.ammo,g.elapsed],"independent gun range "+branch)
	if g.subtle: check(clock==preview.attack_cd,"low effects freeze the range")
	g.pick(ids.find(branch))
	check(g.mode=="fight" and gun.profile[branch] and g.card_cd==4,"specialisation preserves E cooldown")
	check(preview.firearm.profile==gun.profile,"specialisation preview "+branch)
	g.subtle=false
	g.feedback.tick(g.run_rules.pick_gap)
	g.manual=true
	g.attack_cd=0.0
	g.card_cd=0.0
	gun.profile.crit=0.0
	if branch=="breach":
		g.enemies[0].p=g.hero+Vector2(72,0)
		for side in [-1,1]:
			var e=g.spawn(0,g.hero+Vector2(80,side*26))
			e.hp=350
			e.maxhp=350
			e.speed=0
		for i in 10: g.step(STEP)
		await frame("wolf-breach")
		g._trigger()
		check(gun.breach_ready() and gun.ammo<gun.capacity,"E readies another breach")
	elif branch=="focus":
		g._trigger()
		for i in 8: g.step(STEP)
		check(gun.focus_level==2 and gun.bullets.any(func(b): return b.focused and b.cannon),"focused slug after E")
		await frame("wolf-focus")
	else:
		for i in 22: g.step(STEP)
		var origin=g.hero
		check(gun.casing==origin and gun.ammo==0,"casing left at last shot")
		g.walking=Vector2.DOWN
		for i in 24: g.step(STEP)
		g.walking=Vector2.ZERO
		check(absf(g.hero.y-origin.y-24*STEP*g.run_rules.move*1.35)<0.01,"faster movement during reload")
		await frame("wolf-casing")
		g._action("pause")
		await frame("wolf-pause")
		g._action("play")
	var state=[gun.ammo,gun.reload_left,gun.casing,gun.focus_level,gun.focus_left,gun.breach_ready(),maxf(0,g.card_cd)]
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(not g.save_failed and not saved.is_empty(),"checkpoint "+branch)
	if saved.is_empty(): return
	if branch=="crossfire":
		g._trigger()
		for i in 5: g.step(STEP)
		await frame("wolf-detonate")
	g.SoloSave.resume(g,saved)
	check(gun.profile[branch] and gun.bullets.is_empty(),"resume build without transient shots "+branch)
	check(state==[gun.ammo,gun.reload_left,gun.casing,gun.focus_level,gun.focus_left,gun.breach_ready(),g.card_cd],"resume gun state "+branch)
	if branch=="crossfire":
		line_up()
		var at=gun.casing
		g.cursor=g.enemies[0].p
		for i in ceili(gun.reload_left/STEP)+6: g.step(STEP)
		check(gun.casing==null and gun.bullets.any(func(b): return b.echo and b.origin==at and b.dir.is_equal_approx(at.direction_to(g.cursor))),"restored casing fires at mouse point")
		await frame("wolf-crossfire")
		var start=g.hero
		g.walking=Vector2.UP
		g.step(STEP)
		g.walking=Vector2.ZERO
		check(absf(start.y-g.hero.y-STEP*g.run_rules.move)<0.01,"reload speed bonus ends after refill")
	elif branch=="breach":
		line_up()
		for i in ceili(g.attack_cd/STEP)+1: g.step(STEP)
		g.save_boundary()
		var spent=g.SoloSave.read(g)
		check(not g.save_failed and not spent.is_empty() and not gun.breach_ready(),"spent the primed shot")
		g.SoloSave.resume(g,spent)
		check(not gun.breach_ready() and gun.ammo==2,"resuming mid-clip does not grant a free breach")

func ordinary_mods():
	# Put the three small upgrades side by side for the visual check.
	g.begin_run(1,181)
	for id in ["clip","pellets","storm","focus"]: check(g.build.apply(id),"ordinary mods setup "+id)
	g.firearm.refresh(g)
	g.night.add_gold(g)
	g.mode="improve"
	for id in ["evade","compact","sunder"]: g.options.append(g.build.catalog[id])
	g.ui.choice.prepare(g)
	check(g.ui.choice.previews.has_all(["evade","compact","sunder"]),"three small upgrade previews")
	await frame("wolf-mods")
	g.pick(1)
	check(g.firearm.profile.focus and g.firearm.capacity==4 and g.firearm.ammo==4,"shorter magazine retains specialisation")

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
