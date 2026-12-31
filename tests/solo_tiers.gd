extends SceneTree

var g
var failures=0

func check(ok,label):
	if ok: return
	failures+=1
	print("FAIL ",label)

func frame(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if g.mode=="improve":
		check(g.buttons.filter(func(b): return b[1]=="pick").size()==3,"three pick areas "+label)
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-tier-"+label+".png")

func deal(gold=true):
	g.elapsed=g.next_pick
	g.card_cd=5.0
	if gold: g.night.add_gold(g)
	else: g.night.add_xp(g,g.night.need())
	g.night.resolve(g)
	check(g.mode=="improve" and g.options.size()==3,"three rewards")
	var tiers=[]
	for card in g.options:
		tiers.append("stat" if card.has("step") else ("form" if card.id in g.build.path_rules().forms else "mod"))
	var expected=tiers[0] if tiers.count(tiers[0])==3 else "mixed"
	check(g.ui.choice.offer_kind(g.options)==expected,"header follows the actual cards "+str(tiers))
	return tiers

func choose(index,expected,capture=false):
	var id=g.options[index].id
	var rank=g.build.rank(id)
	g.pick(index)
	check(g.mode=="fight" and g.build.rank(id)==rank+1,"apply "+id)
	check(g.feedback.tier==expected and g.feedback.notice>0,"feedback "+id)
	check((g.card_cd==0)==(expected=="form"),"only evolution resets E "+id)
	if capture: await frame("notice-"+expected)
	g.feedback.tick(g.run_rules.pick_gap)
	check(g.feedback.tier=="" and g.feedback.notice==0,"notice expires "+id)

func progress(hunter):
	g.begin_run(hunter,176)
	for card in g.build.catalog.values():
		var kind="stat" if card.has("step") else ("form" if card.get("evolution",false) else "mod")
		check(g.build.tier(card)==kind,"catalog tier "+card.id)
	check(deal(false).count("stat")==3,"blue crystal")
	if hunter==0: await frame("stat")
	await choose(0,"stat",hunter==0)
	var prefix="bow-" if hunter==0 else "wolf-"
	for turn in range(1,6):
		var kind="form" if turn==3 else "mod"
		g.subtle=hunter==1 and turn==3
		var tiers=deal()
		check(tiers.count(kind)==3,prefix+"star "+str(turn))
		if turn==3:
			for demo in g.ui.choice.previews.values():
				var before=demo.attack_cd
				demo.advance(0.1)
				check(is_equal_approx(before,demo.attack_cd)==g.subtle,"motion setting")
		if turn in [1,3]: await frame(prefix+kind)
		await choose(0,kind,hunter==0 and turn in [1,3])
	if hunter==0: return
	# An extra form becomes eligible on the sixth star. It need not be drawn
	# immediately. Keep drafting from the real seeded pool until it appears.
	for i in 12:
		var tiers=deal()
		if "form" in tiers:
			check(tiers.count("form")==1 and "mod" in tiers,"one alternate form")
			g.night.focus=tiers.find("mod")
			await frame("mixed")
			await choose(tiers.find("form"),"form")
			return
		await choose(0,"mod")
	check(false,"expected a mixed wolf deal")

func fallback():
	# Fill the bow except for one feather. Gold now offers a mod and two
	# stat cards, then three stat cards even though the pickup is still gold.
	g.begin_run(0,176)
	for key in ["twin","twin","volley","pin"]: check(g.build.apply(key),"setup "+key)
	for card in g.build.catalog.values():
		if card.has("step") or card.get("legacy",false) or card.get("evolution",false) or card.has("requires"): continue
		var limit=card.limit-int(card.id=="feather")
		for i in range(g.build.rank(card.id),limit): check(g.build.apply(card.id),"cap "+card.id)
	g.firearm.refresh(g)
	var tiers=deal()
	check(tiers.count("stat")==2 and "mod" in tiers,"last mod with two fallback stats")
	await frame("partial")
	await choose(tiers.find("mod"),"mod")
	check(deal().count("stat")==3 and g.night.gold==1,"full fallback from gold")
	await frame("fallback")
	await choose(1,"stat")
	check(g.night.gold==0 and g.night.pending==0,"consumed one gold reward")

func comparisons():
	for setup in [[],["twin","heavy","volley"],["twin","heavy","moon"],["twin","heavy","star"],["clip","quick_reload","slug","storm","blast"]]:
		for hunter in 2:
			if not setup.is_empty() and (hunter==1)!=("slug" in setup): continue
			g.begin_run(hunter,1751)
			for key in setup: check(g.build.apply(key),"mod comparison setup "+key)
			g.firearm.refresh(g)
			var before=g.build.snapshot()
			var state=g.solo_rng.state
			for card in g.build.catalog.values():
				if g.build.tier(card)!="mod" or card.get("legacy",false): continue
				if card.has("requires") and g.build.rank(card.requires)==0: continue
				if card.get("after",0)>=g.build.gold_turn() or g.build.rank(card.id)>=card.limit: continue
				var text=g.ui.choice.ModValue.describe(g,card)
				check(text.contains("→"),"comparison "+card.id)
				check(g.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=288,"fits "+text)
				if card.id=="quick_reload" and setup.is_empty(): check(text.contains("1.25s → 1.00s"),"reload seconds")
				if card.id=="twin" and setup.is_empty(): check(text.contains("1 支 → 3 支"),"arrow count")
				if card.id=="pierce" and g.firearm.profile.moon: check(text.begins_with("回程伤害"),"moon return")
				if card.id=="pellets" and g.firearm.profile.cannon: check(text.begins_with("重弹伤害"),"cannon damage")
			check(g.build.snapshot()==before and state==g.solo_rng.state,"no reroll from comparisons")

func during_trial():
	g.begin_run(1,1751)
	g.enemies.clear()
	g.elapsed=51.0
	g.night.director.resume(g)
	g.night.director.pack(g)
	deal_at_current_time()
	await frame("objective")
	check(g.night.director.opening.trials.mode=="rate" and g.feedback.tier=="mod","trial and mod coexist")
	g.mode="pause"
	await frame("pause-early")

func deal_at_current_time():
	g.night.add_gold(g)
	g.night.resolve(g)
	g.pick(0)

func _initialize():
	call_deferred("run")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="user://solo-tiers-test.dat"
	for hunter in 2: await progress(hunter)
	await fallback()
	g.mode="pause"
	await frame("pause-full")
	comparisons()
	await during_trial()
	g.queue_free()
	await process_frame
	print("solo tiers failures: ",failures)
	quit(int(failures>0))
