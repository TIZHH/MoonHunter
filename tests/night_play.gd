extends "res://tests/ferry_play.gd"

var n
func wait_for_pick():
	for i in 1800:
		if g.mode!="fight": break
		var near=null
		for item in n.loot.active:
			if near==null or item.kind==1 or g.hero.distance_to(item.p)<g.hero.distance_to(near.p): near=item
			if item.kind==1: break
		var d=g.hero.direction_to(near.p) if near!=null else Vector2.from_angle(g.elapsed*1.5)
		frames(1,d)

func start():
	key(KEY_ENTER)
	check(g.mode=="free_menu" and n.active,"title opens forest")
	g.hunt_seed=12801
	key(KEY_TAB)
	key(KEY_Q)
	await snap("n128_select")
	key(KEY_Q)
	for i in 5: key(KEY_TAB)
	key(KEY_G)
	key(KEY_1)
	await snap("n128_menu")
	key(KEY_ENTER)
	check(g.glade.active and g.deck.is_empty() and g.other_deck.is_empty() and f.stats==[0,0,0,0,0,0,0,0],"no road, points or cards before launch")
	check(g.mode=="fight" and not g.save_failed and g.checkpoint.has("night_version"),"new snapshot")
	frames(175)
	await snap("n128_forest")
	var blue=false
	var golden=false
	for turn in 8:
		if golden and blue: break
		wait_for_pick()
		if g.mode=="night_stat":
			if not blue: await snap("n128_stat")
			var before=g.elapsed
			var damage=g.power
			frames(6)
			key(KEY_1)
			check(g.power>damage and g.power==g.other_power and before==g.elapsed,"shared investment")
			blue=true
		elif g.mode=="growth":
			await snap("n128_gold")
			check(n.gold>0 and f.offers==[[g.CROW,1],[g.WOLF,1]],"first golden pickup")
			key(KEY_V)
			check(g.trial_room!=null,"preview")
			await snap("n128_trial")
			key(KEY_ESCAPE)
			key(KEY_R)
			key(KEY_Q)
			await snap("n128_skill")
			key(KEY_2)
			check(g.hand==0 and g.deck.is_empty() and f.mains==[-1,g.THROW],"reserve main without swapping")
			golden=true
		else: break
	print("opening ",g.elapsed," kills ",g.kills," level ",n.level," XP ",n.xp)
	check(blue and golden,"natural kill, chase and pickup")
	if not (blue and golden): return
	while g.mode=="night_stat": key(KEY_2)
	key(KEY_E)
	key(KEY_Q)
	check(g.current()==g.WOLF and g.next_card()==g.THROW and g.other_card_cd>0 and g.card_cd<=0,"independent E installed on reserve")
	key(KEY_E)
	var cd=g.card_cd
	n.add_gold(g)
	n.resolve(g)
	key(KEY_R)
	key(KEY_1)
	check(g.card_cd==cd and f.links[1]==g.ECHO,"skill award keeps cooldown")
	for i in 2:
		n.add_gold(g)
		n.resolve(g)
		key(KEY_R)
		key(KEY_1)
	check(f.ranks==[0,4] and f.returns[1],"return and awakening")
	g.card_cd=0
	g.request_card()
	check(g.blade.phase!="idle" and g.delayed.size()>=2,"evolved E and doubled echo")
	g.elapsed=29.99
	frames(2)
	check(g.mode=="fight" and g.glade.active and n.active and g.hand==1,"no break after 30s")
	g.elapsed=34.99
	n.director.resume(g)
	frames(2)
	if g.mode=="night_stat":
		key(KEY_RIGHT)
		check(n.focus==4,"right column")
		key(KEY_ENTER)
		check(f.stats[4]==1,"focus selection")
	var elite=null
	for e in g.enemies:
		if e.get("night_elite",false): elite=e
	check(elite!=null,"first elite")
	if elite==null: return
	await snap("n128_elite")
	var count=n.loot.totals[1]
	g.damage(elite,1e5)
	check(n.loot.totals[1]==count+1,"elite guaranteed gold")
	await snap("n128_loot")
	g.hero=elite.p
	frames(2)
	check(g.mode=="growth","elite star offers attacks")
	key(KEY_1)
	check(g.growth.owned[g.WOLF]==[1],"attack change")
	while g.mode=="night_stat": key(KEY_3)
	g.elapsed=59.999
	g.impact_time=0
	g._process(DT)
	check(not g.save_failed and g.checkpoint.elapsed>=60,"minute saved")
	var saved=g.checkpoint.duplicate(true)
	key(KEY_ESCAPE)
	await snap("n128_pause")
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	await snap("n128_resume")
	key(KEY_ENTER)
	check(g.mode=="fight" and absf(g.elapsed-60)<0.05 and g.hand==1,"resume at minute")
	check(n.loot.snapshot()==saved.loot and g.growth.owned==saved.owned and f.ranks==saved.ranks and f.stats==saved.stats,"resume rewards and loot")
	check(g.next_card()==g.THROW and g.card_cd==saved.card_cd and n.director.next_elite>g.elapsed,"resume E timers")
	g.elapsed=1157.99
	n.director.resume(g)
	frames(3)
	check(g.enemies.filter(func(e): return e.get("night_elite",false)).size()==3,"late elite team")
	await snap("n128_late")
	g.elapsed=1199.99
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_result" and g.win and g.checkpoint.is_empty(),"survive dawn")
	await snap("n128_win")
	key(KEY_ENTER)
	check(g.mode=="free_result","no cycle")
	key(KEY_R)
	key(KEY_ENTER)
	check(n.active and n.level==1 and n.loot.active.is_empty() and f.mains==[-1,-1],"clean retry")
	g.hp=0
	frames(1)
	check(g.mode=="free_result" and not g.win,"defeat")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/night128-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	n=g.night
	await start()
	print("night play failures: ",errors)
	quit(int(errors>0))
