extends "res://tests/tide_sail_play.gd"

func reach(phase,n=180):
	for i in n:
		if f.phase==phase: return true
		frames(1)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func camp_mine():
	g.new_hunt()
	g.hunt_seed=8402
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before keeper")
			key(KEY_1)
		finish_act()
		if act==1:
			key(KEY_G)
			key(KEY_G)
			check(g.free_road_name()=="荆棘围城","no earlier imprint")
		if act==2:
			for i in range(g.free_build.rules.roads[3].size()-5): previous_road()
		if act<3: key(KEY_ENTER)
	check(g.quarry_selected and g.bell_itinerary()==[g.QUARRY],"mine as first echo")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen exempt")
	key(KEY_G)
	await snap("bq_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[g.QUARRY],"camp restore")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_roads==[g.QUARRY] and not g.quarry.active,"no ordinary giant")

func flank():
	var d=f.dir.orthogonal()
	if not g.FIELD.has_point(g.hero+d*92): d=-d
	frames(22,d)

func walk_cover():
	var target=f.p+f.dir*85
	for i in 75:
		if g.hero.distance_to(target)<4 or f.phase!="cover": break
		frames(1,target-g.hero)
	print("rock ",f.p," shelter ",g.hero," window ",f.left)
	check(f.covered(g.hero) and not f.danger(g.hero),"walked behind stone")

func natural():
	await camp_mine()
	for i in 560:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.phase=="track" and g.bell_kind==g.QUARRY,"natural third attack")
	print("natural echo ",g.elapsed," s; life ",g.hp," keeper ",g.boss.hp)
	await snap("bq_track")
	if not reach("lock"): return
	flank()
	await snap("bq_lock")
	if not reach("roll"): return
	frames(8)
	await snap("bq_roll")
	if not reach("cover"): return
	check(not f.hit_player,"side step clears stone")
	await snap("bq_rays")
	walk_cover()
	await snap("bq_safe")
	if not reach("return"): return
	check(f.charged and f.owner==g.FOX and g.free_build.casts==0,"backup counters without E")
	key(KEY_Q)
	frames(5)
	await snap("bq_fire")
	if not reach("idle"): return
	check(f.counters==1 and f.owner==g.FOX and g.boss.weak>0 and g.boss.pattern==3 and g.bell_kind==0,"charged impact after swap")
	frames(5)
	await snap("bq_hit")

func restart_echo():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.boss.pattern==0 and g.bell_index==0 and f.owner<0 and not f.active,"restart without residue")
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.pattern=2
	g.boss.cd=0
	frames(1)
	check(f.phase=="track" and g.bell_index==1,"first bell ready")

func direct():
	g.subtle=true
	restart_echo()
	if not reach("lock"): return
	await snap("bq_wind")
	key(KEY_E)
	key(KEY_Q)
	g.attack_cd=INF
	check(f.phase=="return" and not f.charged and f.owner==g.CROW and g.card_cd<=0 and g.other_card_cd>0,"early E and swap")
	if not reach("idle"): return
	check(f.counters==1 and g.boss.pattern==3 and f.owner==g.CROW and g.hp==8,"interrupt without volley")
	restart_echo()
	key(KEY_Q)
	g.attack_cd=INF
	if not reach("lock"): return
	flank()
	if not reach("cover"): return
	g.manual=true
	g.cursor=f.p
	await snap("bq_throw")
	g.request_card()
	g.attack_cd=INF
	check(f.owner==g.FOX and not f.charged and f.phase=="return","throw at stationary rock")
	if not reach("idle"): return
	check(g.boss.weak<=0 and f.counters==1 and g.hp==8 and g.bell_index==1,"no bonus vulnerability")

func second_hand():
	restart_echo()
	if not reach("lock"): return
	flank()
	if not reach("cover"): return
	key(KEY_Q)
	g.attack_cd=INF
	walk_cover()
	await snap("bq_crow")
	if not reach("return"): return
	check(f.charged and f.owner==g.CROW,"changing reserve changes counter")
	if not reach("idle"): return
	check(g.boss.weak>0 and g.boss.frost==2 and g.hp==8,"frost followup and shelter")
	await snap("bq_frost")

func exposed():
	restart_echo()
	if not reach("lock"): return
	flank()
	if not reach("cover"): return
	var point=f.source+f.dir.rotated(f.rules.angles.back())*210
	for i in 50:
		if g.hero.distance_to(point)<4: break
		frames(1,point-g.hero)
	check(f.danger(g.hero) and not f.covered(g.hero),"standing in side beam")
	await snap("bq_exposed")
	if not reach("idle"): return
	check(f.salvo_hit and g.hp==7 and g.last_hit==f.rules.salvo_source and f.counters==0,"salvo hit feedback")
	await snap("bq_miss")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-quarry-"+DisplayServer.get_name()+".dat"
	f=g.bell_quarry
	await natural()
	await direct()
	await second_hand()
	await exposed()
	print("bell quarry play failures: ",errors)
	quit(int(errors>0))
