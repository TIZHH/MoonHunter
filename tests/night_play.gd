extends "res://tests/ferry_play.gd"

var n
var focus_losses=0

# Windowed screenshots yield to the desktop. If it moved focus while the
# scripted fight was frozen, resume through the normal input path and retake.
func snap(id):
	var fighting=g.mode=="fight"
	var before=focus_losses
	await super.snap(id)
	if fighting and g.mode=="pause" and focus_losses>before:
		var at=g.elapsed
		key(KEY_ESCAPE)
		check(g.mode=="fight" and g.elapsed==at,"resume after desktop focus loss")
		await super.snap(id)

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
	g.activate("help")
	await snap("n131_help")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and n.active,"title opens forest")
	g.hunt_seed=12801
	key(KEY_TAB)
	key(KEY_Q)
	await snap("n130_select")
	key(KEY_Q)
	for i in 5: key(KEY_TAB)
	key(KEY_G)
	key(KEY_1)
	await snap("n130_menu")
	key(KEY_ENTER)
	check(g.glade.active and g.deck.is_empty() and g.other_deck.is_empty() and f.stats.size()==10 and f.stats.count(0)==10,"no road, points or cards before launch")
	check(g.mode=="fight" and not g.save_failed and g.checkpoint.has("night_version"),"new snapshot")
	frames(175)
	await snap("n130_forest")
	var blue=false
	var golden=false
	for turn in 8:
		if golden and blue: break
		wait_for_pick()
		if g.mode=="night_stat":
			if not blue: await snap("n130_stat")
			var before=g.elapsed
			var slot=maxi(0,n.stat_offers.find(0))
			var chosen=n.stat_offers[slot]
			var amount=f.stats[chosen]
			check(n.stat_offers.size()==3,"three choices")
			key(KEY_4)
			check(g.mode=="night_stat","no unoffered fourth pick")
			frames(6)
			key(KEY_1+slot)
			check(f.stats[chosen]==amount+1 and g.power==g.other_power and before==g.elapsed,"shared investment")
			blue=true
		elif g.mode=="growth":
			await snap("n130_gold")
			var stars=n.gold
			var first=f.offers.duplicate(true)
			check(n.gold>0 and first.size()==3 and first[0][0]==g.CROW and first[2][0]==g.WOLF,"first golden pickup")
			key(KEY_4)
			check(g.mode=="growth","no fourth choice")
			key(KEY_V)
			check(g.trial_room!=null,"preview")
			await snap("n130_trial")
			key(KEY_ESCAPE)
			key(KEY_R)
			check(g.mode=="night_skill" and n.editing==g.hand and n.choices(g).size()==4,"R opens four E choices")
			await snap("n131_first_skill")
			key(KEY_R)
			check(g.mode=="growth" and n.gold==stars and first==f.offers,"R returns without spending gold")
			key(KEY_R)
			key(KEY_ESCAPE)
			check(g.mode=="growth" and n.gold==stars and first==f.offers,"trial and skill tab preserve options")
			key(KEY_R)
			key(KEY_Q)
			check(n.editing!=g.hand and n.gold==stars,"Q edits the other E without switching or spending")
			await snap("n130_skill")
			key(KEY_2)
			check(n.gold==stars-1 and f.offers.is_empty(),"one E upgrade costs one star instead of a passive")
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
	await snap("n131_extra")
	key(KEY_1)
	check(g.card_cd==cd and f.links[1]==g.ECHO,"skill award keeps cooldown")
	for i in 2:
		n.add_gold(g)
		n.resolve(g)
		key(KEY_R)
		await snap("n131_upgrade_"+str(i))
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
		check(n.focus==1,"right column")
		var chosen=n.stat_offers[n.focus]
		var count_before=f.stats[chosen]
		key(KEY_ENTER)
		check(f.stats[chosen]==count_before+1,"focus selection")
	var elite=null
	for e in g.enemies:
		if e.get("night_elite",false): elite=e
	check(elite!=null,"first elite")
	if elite==null: return
	await snap("n130_elite")
	var count=n.loot.totals[1]
	g.damage(elite,1e5)
	check(n.loot.totals[1]==count+1,"elite guaranteed gold")
	await snap("n130_loot")
	g.hero=elite.p
	frames(2)
	check(g.mode=="growth","elite star offers attacks")
	var selected=f.offers.front()
	key(KEY_1)
	check(selected[0]==g.WOLF and g.growth.owned[g.WOLF]==[selected[1]],"attack change")
	while g.mode=="night_stat": key(KEY_3)
	g.elapsed=59.999
	g.impact_time=0
	g._process(DT)
	check(not g.save_failed and g.checkpoint.elapsed>=60,"minute saved")
	var saved=g.checkpoint.duplicate(true)
	key(KEY_ESCAPE)
	await snap("n130_pause")
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(828,247)
	g._input(motion)
	await snap("n131_pause_skill")
	motion.position=Vector2(802,382)
	g._input(motion)
	await snap("n131_pause_passive")
	check(g.mode=="pause" and g.elapsed==saved.elapsed,"inspect skills without resuming")
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	await snap("n130_resume")
	key(KEY_ENTER)
	check(g.mode=="fight" and absf(g.elapsed-60)<0.05 and g.hand==1,"resume at minute")
	check(n.loot.snapshot()==saved.loot and g.growth.owned==saved.owned and f.ranks==saved.ranks and f.stats==saved.stats,"resume rewards and loot")
	check(g.next_card()==g.THROW and g.card_cd==saved.card_cd and n.director.next_elite>g.elapsed,"resume E timers")
	g.elapsed=1157.99
	n.director.resume(g)
	frames(3)
	check(g.enemies.filter(func(e): return e.get("night_elite",false)).size()==3,"late elite team")
	await snap("n130_late")
	g.elapsed=1199.99
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_result" and g.win and g.checkpoint.is_empty(),"survive dawn")
	await snap("n130_win")
	key(KEY_ENTER)
	check(g.mode=="free_result","no cycle")
	key(KEY_R)
	check(g.mode=="fight" and n.active and n.level==1 and n.loot.active.is_empty() and f.mains==[-1,-1],"clean one-key retry")
	g.hp=0
	frames(1)
	check(g.mode=="free_result" and not g.win,"defeat")

func run():
	root.focus_exited.connect(func(): focus_losses+=1)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/night129-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	n=g.night
	await start()
	print("night play failures: ",errors)
	quit(int(errors>0))
