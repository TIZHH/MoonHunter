extends "res://tests/ferry_play.gd"

func start_pair(sub):
	g.new_hunt()
	for i in [2,4,5][sub]: key(KEY_TAB)
	key(KEY_Q)
	g.hunt_seed=7200+sub
	g.subtle=sub==g.WOLF
	key(KEY_ENTER)
	check(g.current()==g.STAG and g.pair[1-g.hand]==sub and g.deck.is_empty(),"bare stag")
	g.invul=100

func play(sub):
	start_pair(sub)
	frames(545)
	check(g.mode=="growth" and g.free_build.offers[0]==[g.STAG,0],"first pick")
	var at=g.elapsed
	var file=FileAccess.get_file_as_bytes(g.save_path)
	if sub==g.CROW: await snap("stag_draft")
	for form in [0,4]:
		if form==4: key(KEY_RIGHT)
		key(KEY_V)
		var room=g.trial_room
		if not room:
			check(false,"no trial")
			return
		var links=room.stag_links
		check(room.offer==[g.STAG,form] and links.counters==0,"clean trial")
		room.manual=true
		room.guide=true
		room.cursor=room.hero+Vector2.RIGHT*90
		room.attack_cd=0.06
		room.step(DT)
		room.queue_redraw()
		if sub==g.CROW:
			await snap("stag_aim"+str(form))
			if DisplayServer.get_name()!="headless":
				check(room.stag_art.predicted.size()==(3 if form==0 else 2),"manual preview")
		for i in 7: room.step(DT)
		print(sub," / ",form," direct ",room.opening_count()," links ",links.counters," extra ",links.last_hits," points ",links.last_points)
		check(room.opening_linked() and links.counters==1 and links.last_hits>0,"trainer triggers link")
		check(room.opening_count()==(3 if form==0 else 4),"only count direct hits")
		if sub==g.CROW and DisplayServer.get_name()!="headless":
			check(room.stag_art.predicted==links.last_points,"predicted points match")
		room.queue_redraw()
		await snap("stag_"+str(sub)+"_"+str(form))
		if sub==g.FOX and form==0:
			var blocked=0
			for i in 140:
				room.step(DT)
				blocked=maxi(blocked,links.last_blocks)
				if blocked>0: break
			print("trial blocked ",blocked)
			check(blocked>0 and links.total_blocks>0,"exercisable intercept")
			room.queue_redraw()
			await snap("stag_block")
		key(KEY_TAB)
		check(links.counters==0 and links.total_blocks==0 and not room.opening_linked(),"clear comparison")
		for i in 18: room.step(DT)
		check(links.counters==0,"plain staff")
		if sub==g.CROW and form==4: await snap("stag_plain")
		key(KEY_TAB)
		room.step(DT)
		key(KEY_Q)
		check(room.current()==sub and links.counters==1 and room.opening_linked(),"opening held after swap")
		key(KEY_R)
		check(links.counters==0 and not room.opening_linked(),"clear on retry")
		key(KEY_V)
		check(g.mode=="growth" and g.elapsed==at and g.growth.owned[g.STAG].is_empty(),"draft intact")
		check(file==FileAccess.get_file_as_bytes(g.save_path),"no trial writes")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned[g.STAG]==[4],"take beam")
	frames(45)
	if sub==g.CROW:
		key(KEY_ESCAPE)
		await snap("stag_pause")
		key(KEY_ESCAPE)
	g.elapsed=20.999
	frames(2)
	key(KEY_1)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	if sub==g.CROW: key(KEY_G)
	key(KEY_ENTER)
	check(g.wave==1 and g.stag_links.counters==0 and not g.save_failed,"clean next wave")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.stag_links.form_for(g)==4 and g.current()==g.STAG,"restored form")
	if sub==g.CROW: await stone()

func dummy(p):
	var e=g.spawn(0,p)
	e.hp=250
	e.maxhp=e.hp
	e.speed=0
	e.bound_until=INF
	return e

func stone():
	var cave=g.cave
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(245)
	check(cave.active and cave.charge_left>0 and cave.foe!=null,"charged stone")
	if cave.foe==null: return
	g.hero=cave.pillar-Vector2.RIGHT*295
	g.cursor=cave.pillar
	g.manual=true
	g.guide=true
	var other=dummy(cave.foe.p+Vector2.DOWN*146)
	frames(1)
	await snap("stag_pillar_aim")
	g.attack_cd=0
	frames(3)
	check(g.stag_links.last_relay and other.ice>0 and cave.uses==0 and cave.charge_left>0,"stone conducts without spending E")
	await snap("stag_pillar_cast")
	frames(25,Vector2.RIGHT)
	key(KEY_E)
	check(cave.uses==1 and cave.last_mask==g.CROW,"E can release sound after refraction")

func post():
	start_pair(g.CROW)
	g.growth.take(g.STAG,4)
	g.enemies.clear()
	g.next_spawn=INF
	g.manual=true
	g.guide=true
	g.cursor=g.hero+Vector2.RIGHT*170
	dummy(g.hero+Vector2.RIGHT*263)
	var side=dummy(g.hero+Vector2(263,130))
	frames(1)
	check(g.stag_links.counters==0,"one direct without relay")
	key(KEY_E)
	check(g.zones.any(func(z):return z.k=="post") and g.stag_links.counters==0,"base E places post")
	frames(2)
	await snap("stag_post_aim")
	frames(7)
	check(g.stag_links.counters==1 and g.stag_links.last_relay and side.ice>0,"post enables a single direct hit")
	await snap("stag_post")
	var cd=g.card_cd
	key(KEY_Q)
	check(g.current()==g.CROW and g.card_cd==0 and g.other_card_cd==cd,"independent cooldowns")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/stag-play-"+DisplayServer.get_name()+".dat"
	for sub in [g.CROW,g.FOX,g.WOLF]: await play(sub)
	await post()
	print("stag links play failures: ",errors)
	quit(int(errors>0))
