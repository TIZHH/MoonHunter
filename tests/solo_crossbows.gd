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
	# Ignore physical mouse motion when the OS places the test window.
	# The keyboard and aim points below are injected explicitly.
	g.set_process_input(false)
	g.sound_on=false
	g.save_path="user://crossbow-check.dat"
	range_setup()
	offer()
	check(g.ui.choice.previews.size()==3,"all early crossbow choices have real previews")
	await snap("bow-first")
	for form in ["volley","star","moon"]:
		await exercise(form)
	for branch in ["pin","relay","crescent","lance"]:
		await specialize(branch)
	spread()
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

func specialize(branch):
	range_setup()
	var form="volley" if branch in ["pin","relay"] else "moon"
	for id in ["headshot","heavy",form]: check(g.build.apply(id),"set up "+branch)
	g.firearm.refresh(g)
	g.subtle=branch in ["relay","lance"]
	var ids=offer()
	var menu=g.ui.choice
	check(branch in ids and menu.previews.has(branch),"fourth star preview "+branch)
	if branch not in ids or not menu.previews.has(branch): return
	var demo=menu.previews[branch]
	var before=[g.build.snapshot(),g.solo_rng.state,g.enemies[0].hp,g.firearm._count]
	var clock=demo.attack_cd
	for i in 13: menu.advance(0.05)
	check(before==[g.build.snapshot(),g.solo_rng.state,g.enemies[0].hp,g.firearm._count],"sandbox "+branch)
	check(is_equal_approx(clock,demo.attack_cd)==g.subtle,"reduced motion "+branch)
	await snap("bow-"+form+"-branches"+("-still" if g.subtle else ""))
	g.pick(ids.find(branch))
	check(g.firearm.profile[branch] and demo.firearm.profile==g.firearm.profile,"preview matches actual build "+branch)
	if branch=="lance":
		await snap("bow-specialized")
		key(KEY_ESCAPE)
		await snap("bow-specialized-pause")
		key(KEY_ESCAPE)
	g.subtle=false
	g.feedback.tick(g.run_rules.pick_gap)
	g.aim=Vector2.RIGHT
	g.firearm.profile.crit=0.0
	match branch:
		"pin": await pin()
		"relay": await relay()
		"crescent": await crescent()
		"lance": await lance()
	g.save_boundary()
	var saved=g.SoloSave.read(g)
	check(not saved.is_empty(),"save "+branch)
	if saved.is_empty(): return
	g.SoloSave.resume(g,saved)
	check(g.firearm.profile[branch] and g.firearm.bullets.is_empty() and g.firearm.pin_foe==null,"restore path without transient targets "+branch)

# Run just the real projectile and feedback clocks. Keep the range fixed
# and don't let a second automatic shot obscure which hit did the work.
func fly(frames):
	for i in frames:
		g.elapsed+=STEP
		g.solo_art.tick(g,STEP)
		g.feedback.tick(STEP)
		g.firearm.tick(g,STEP)

func pin():
	var gun=g.firearm
	var mark=g.enemies[0]
	for rapid in [false,true]:
		if rapid: gun.cast(g)
		var n=2 if rapid else 3
		for i in n:
			var hp=mark.hp
			gun.shoot(g,true)
			fly(16)
			var last=i==n-1
			var scale=gun.rules.mods.pin.damage if last else 1.0
			check(is_equal_approx(hp-mark.hp,gun.profile.damage*scale),"pin single cash-out at hit "+str(n))
			check(gun.pin_count==(0 if last else i+1),"pin counter")
			if not rapid and i==1: await snap("bow-pin-mark")
		if not rapid: await snap("bow-pin")
	gun.shoot(g,true)
	fly(16)
	check(is_same(gun.pin_foe,mark),"started a new sequence")
	fly(ceili(gun.rules.mods.pin.window/STEP)+1)
	check(gun.pin_count==0 and gun.pin_foe==null,"lost target expires")

func relay():
	var gun=g.firearm
	gun.shoot(g,true)
	fly(18)
	check(gun.bullets.is_empty() and g.enemies[1].hp==450,"no relay on nonlethal hit")
	for rapid in [false,true]:
		if rapid: gun.cast(g)
		for e in g.enemies: e.hp=1.0
		var kills=g.kills
		gun.shoot(g,true)
		fly(18)
		check(gun.bullets.size()==1 and gun.bullets[0].hops==1 and gun.bullets[0].dir.y<0,"lethal hit redirects one bolt")
		if not rapid: await snap("bow-relay")
		fly(50)
		check(g.kills-kills==(4 if rapid else 3) and gun.bullets.is_empty(),"relay limit including original kill")

func crescent():
	var gun=g.firearm
	var front=g.enemies[0]
	for rapid in [false,true]:
		gun.shoot(g,true)
		fly(16)
		if rapid: gun.cast(g)
		fly(4)
		var arc=gun.bullets.front()
		var mod=gun.rules.mods.crescent
		check(arc.returning and arc.pivot.x<g.enemies[3].p.x,"first contact cuts outward flight short")
		check(is_equal_approx(arc.r,gun.profile.radius+(mod.rapid_radius if rapid else mod.radius)),"crescent sweep width")
		if not rapid:
			fly(2)
			await snap("bow-crescent")
		fly(20)
		check(front.push.x>0 and is_equal_approx(front.push.length(),mod.rapid_push if rapid else mod.push),"push away from hunter")
		check(gun.bullets.is_empty() and g.enemies[3].hp==450,"near sweep leaves the distant line untouched")

func lance():
	var gun=g.firearm
	for mode in ["auto","charged","early"]:
		g.card_cd=0
		gun.rapid_left=0
		var front=g.enemies[0]
		var hp=front.hp
		gun.shoot(g,true)
		fly(16 if mode=="early" else (34 if mode=="charged" else 47))
		if mode=="charged":
			check(gun.bullets.front().charged and not gun.bullets.front().returning,"signal full draw before E")
			await snap("bow-charged")
		if mode!="auto": gun.cast(g)
		var arrow=gun.bullets.front()
		check(arrow.returning and arrow.charged==(mode!="early"),"early recall trades away the charge")
		if mode=="auto":
			fly(4)
			await snap("bow-lance")
		fly(40)
		var mult={"early":1.0,"auto":gun.rules.mods.lance.damage,"charged":gun.rules.mods.lance.recall_damage}
		check(is_equal_approx(hp-front.hp,gun.profile.damage*(1+mult[mode])),"outward hit plus exactly one return "+mode)

func spread():
	range_setup()
	for id in ["twin","twin","volley","pin","twin","dual","split"]:
		check(g.build.apply(id),"wide build "+id)
	var gun=g.firearm
	gun.refresh(g)
	gun.shoot(g,true)
	check(gun.bullets.size()==14 and gun.bullets.filter(func(b): return b.pin).size()==1,"only the central primary bolt advances pin")
	for i in 3:
		for side in 2:
			check(is_equal_approx(gun.bullets[1+2*i+side].damage,gun.profile.damage*[0.45,0.25,0.15][i]),"outer lanes taper")
	fly(16)
	check(gun.pin_count==1 and gun.bullets.all(func(b): return not b.fragment or not b.pin),"no repeated credit from a full spread")
	g.begin_run(1,180)
	gun.shoot(g,true)
	check(gun.pin_foe==null and gun.pin_count==0 and gun.bullets.all(func(b): return not (b.pin or b.relay or b.crescent or b.lance or b.charged) and b.hops==0),"pool cleared on hunter change")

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
