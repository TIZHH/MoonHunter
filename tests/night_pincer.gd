extends "res://tests/night_weapons.gd"

func _begin(at):
	arena(g.CROW,g.WOLF)
	g.hero=at
	g.elapsed=247.0
	g.invul=0
	g.night.director.resume(g)

func _ranks(at):
	_begin(at)
	var d=g.night.director
	var state=g.encounter_rng.state
	var front=0
	var wing=0
	var count=0
	var total=0
	var last=g.elapsed
	var origin=at
	while g.next_spawn<261:
		check(g.next_spawn>last,"schedule increases")
		last=g.next_spawn
		g.elapsed=last
		var begin=g.enemies.size()
		d.pack(g)
		count+=1
		for i in range(begin,g.enemies.size()):
			var e=g.enemies[i]
			total+=1
			check(g.FIELD.has_point(e.p) and e.p.distance_to(g.hero)>=245,"safe spawn even at the walls")
			if not e.has("rank_until"): continue
			if e.wing: wing+=1
			else: front+=1
			check(e.k==0 and not e.has("species"),"rank of ordinary pursuers")
			for j in i: check(g.enemies[j].p.distance_to(e.p)>=44,"rank spacing")
		if count==1 or count==3: g.hero=g.bound(origin+Vector2(70,30))
		else: g.hero=origin
		if count>8: break
	check(front==5 and wing==5 and count==7 and total==18,"two ranks, unchanged head count")
	check(g.next_spawn-last>6.5 and g.next_spawn<262 and g.encounter_rng.state==state,"quiet window and unchanged random stream")
	g.elapsed=258.0
	d.resume(g)
	check(g.next_spawn>261 and not d.pincer_hint(g).is_empty(),"no reinforcements after seeking into break")
	g.elapsed=302
	d.resume(g)
	check(d.pincer_hint(g).is_empty() and d._minute==5,"ordinary schedule restored")

func _visible(id):
	if DisplayServer.get_name()=="headless": return
	await snap(id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap(id)
	check(g.mode=="fight","pincer visible")

func _escape():
	# No weapon, dash, control or invulnerability. Isolate the ten pursuers
	# from earlier enemies to check that their own formation leaves an exit.
	_begin(g.CENTER)
	g.walking=Vector2.ZERO
	for i in 360:
		if i==100: await _visible("n135_rank")
		if i==209: await _visible("n135_wing")
		if i>=210: g.walking=Vector2(-1,-0.2).normalized()
		g.step(DT)
	check(g.hp==8 and g.hero.x<200 and g.dash_cd<=0 and g.kills==0,"walk out of the pincer")
	g.elapsed=258.0
	g.enemies.clear()
	g.night.director.resume(g)
	g.walking=Vector2.ZERO
	for i in 120: g.step(DT)
	check(g.enemies.is_empty(),"time to collect")
	await _visible("n135_clear")

func _rewards():
	_begin(g.CENTER)
	var n=g.night
	var loot=n.loot
	g.elapsed=248.0-DT
	check(not n.director.pincer_active(g),"no delay before the first rank")
	# Include a guaranteed first star, a separate elite star and two levels.
	var pity=int(loot.rules.first.pity)
	for i in range(pity+1):
		loot.drop(g,{"p":g.hero,"night_elite":i==pity})
		g.kills+=1
	g.hp-=1
	loot._place(loot.HEART,g.hero)
	g.step(DT)
	check(g.hp==8 and loot.active.is_empty(),"healing and collection still work")
	check(g.mode=="fight" and n.gold==2 and n.pending==2,"both choices held at first rank")
	var drops=loot.snapshot()
	key(KEY_E)
	key(KEY_Q)
	check(g.current()==g.WOLF and g.other_card_cd>0,"cast and swap with pending picks")
	g.walking=Vector2.LEFT
	for i in 30: g.step(DT)
	g.walking=Vector2.ZERO
	check(g.hero.x<g.CENTER.x and g.mode=="fight","keep moving after pickup")
	await _visible("n135_waiting")
	g.elapsed=256.2-DT
	n.resolve(g)
	check(g.mode=="fight","no menu during retreat")
	var offer=n.draft.choices(g)
	g.elapsed=256.2
	n.resolve(g)
	check(g.mode=="growth" and f.offers==offer and offer[0][0]==g.WOLF,"deal for current mask at break")
	g.activate("night_e")
	g.activate("night_skill",0)
	check(n.gold==1 and g.mode=="growth" and f.ranks[g.hand]==1,"one skill, one star left")
	g.activate("growth_take",0)
	for level in [2,3]:
		check(g.mode=="night_stat" and n.stat_offers==n.stat_draft.choices(level),"stat order after stars")
		g.activate("night_stat",0)
	check(g.mode=="fight" and n.gold==0 and n.pending==0 and loot.snapshot()==drops,"all paid once, pity intact")
	check(g.RunSave.valid(g,g.RunSave.snapshot(g)),"checkpoint valid after picks")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	for x in [54,190,640,1020,1226]:
		for y in [87,225,351,568,615]: _ranks(Vector2(x,y))
	await _escape()
	await _rewards()
	print("night pincer failures: ",errors)
	quit(int(errors>0))
