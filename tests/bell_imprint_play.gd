extends "res://tests/tide_sail_play.gd"

func wait_phase(state,limit=110):
	for i in limit:
		if f.phase==state: return true
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func keeper_camp():
	g.new_hunt()
	g.hunt_seed=9507
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","draft")
			key(KEY_1)
		finish_act()
		if act==1:
			for i in range(g.free_build.rules.roads[2].size()-7): previous_road()
			check(g.imprint_selected and g.free_road_name()=="照影台","third road")
		if act==2:
			key(KEY_F)
			key(KEY_F)
			check(g.free_build.wind[0]==g.wind_evo.DRAGON,"choose dragon")
		if act<3: key(KEY_ENTER)
	var order=[g.IMPRINT,g.WIRE]
	check(g.bell_itinerary()==order,"imprint first")
	await snap("bi_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen untouched")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==order,"route saved")
	key(KEY_ENTER)
	check(g.bell_roads==order and not f.active and not g.save_failed,"keeper start")

func natural():
	await keeper_camp()
	for i in 600:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and f.phase=="step" and g.boss.pattern==2,"natural third move")
	if not f.active: return
	print("keeper step at ",g.elapsed," hp ",g.hp," boss ",g.boss.hp," from ",g.boss.p," to ",f.landing," hero ",g.hero)
	frames(12)
	await snap("bi_step")
	if not wait_phase("record"): return
	g.manual=true
	g.cursor=g.boss.p
	frames(57)
	await snap("bi_record")
	if not wait_phase("lock"): return
	g.manual=false
	check(f.manual and f.shape.mask==g.CROW and f.partner==g.FOX,"recorded arrow")
	frames(5)
	await snap("bi_lock")
	var at=g.imprint_art._escape(g,f.shape)
	if at==null:
		check(false,"visible escape")
		return
	var dir=g.hero.direction_to(at)
	frames(23,dir)
	check(g.wind_on_imprint() and g.wind_center()==f.shape.origin,"safe pull")
	await snap("bi_safe")
	key(KEY_E)
	check(g.wind_evo.dest==f.shape.origin and g.free_build.casts==1,"dragon stays on mark")
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"switch leaves second E ready")
	frames(11)
	await snap("bi_wind")
	if not wait_phase("flash"): return
	check(f.counter and f.counters==1 and g.boss.weak>0,"natural counter")
	print("counter ",f.notice," hits ",f.hits," exposure ",g.boss.weak," hp ",g.hp)
	await snap("bi_hit")
	key(KEY_E)
	check(g.card_cd>0 and g.other_card_cd>0 and g.free_build.casts==2,"independent E follow-up")
	frames(32)
	check(g.boss.pattern==3 and g.next_bell()==g.WIRE and not f.active and g.bell_kind==0,"returns to normal attacks")

func retry():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and not f.active and f.phase=="idle" and g.bell_index==0,"clean retry")
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.cd=0
	g.attack_cd=INF
	g.manual=false
	g.subtle=true

func hold_shadow():
	retry()
	g.boss.p=g.hero+Vector2.RIGHT*400
	frames(1)
	if not wait_phase("record") or not wait_phase("lock"): return
	frames(23,Vector2.UP)
	var mob=g.spawn(0,g.hero+Vector2.LEFT*100)
	mob.hp=800
	mob.maxhp=800
	check(not f.shape.contains(mob.p,mob.r),"chaser outside")
	key(KEY_E)
	frames(30)
	check(g.wind_evo.pulses==5 and f.shape.contains(mob.p,mob.r),"all gust pulses hold the chaser")
	await snap("bi_dragon")
	if not wait_phase("flash"): return
	check(f.hits==2 and f.counter,"chaser and keeper hit together")

func form(mask,choice):
	g.new_hunt()
	g.pair=[mask,g.CROW]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[2]=7
	g.growth.take(mask,choice)
	g.launch_wave()
	g.next_spawn=INF
	g.boss.hp=g.boss.maxhp*0.48
	g.boss.p=g.hero+Vector2.RIGHT*420
	g.boss.pattern=2
	g.boss.cd=0
	g.attack_cd=INF
	g.manual=false
	g.subtle=mask==g.FOX
	frames(1)
	if not wait_phase("record"): return
	check(is_equal_approx(g.hero.distance_to(g.boss.p),float(f.rules.step_distance)),"landing distance")
	g.cursor=g.boss.p
	g.manual=true
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	if not wait_phase("lock"): return
	check(f.manual and f.shape.mask==mask and f.shape.form==choice and f.shape.contains(g.boss.p,g.boss.r),"reachable with "+str([mask,choice]))
	frames(11)
	await snap("bi_"+str(mask)+"_"+str(choice))
	frames(51,Vector2.UP)
	if not wait_phase("flash"): return
	check(f.counter and g.hp==8 and g.boss.weak>0,"walking dodge "+str([mask,choice]))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-imprint-"+DisplayServer.get_name()+".dat"
	f=g.imprint
	await natural()
	await hold_shadow()
	g.save_path=""
	for mask in [g.FOX,g.STAG,g.WOLF]:
		for choice in [g.growth.WIDE,g.growth.FOCUSED]:
			await form(mask,choice)
	print("bell imprint play failures: ",errors)
	quit(int(errors>0))
