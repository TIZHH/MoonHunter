extends "res://tests/tide_sail_play.gd"

func reach(phase,n=250):
	for i in n:
		if f.phase==phase: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+phase+" got "+f.phase+" at "+str(g.elapsed))
	return false

func lake_camp():
	g.new_hunt()
	g.hunt_seed=8708
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.pair==[g.CROW,g.WOLF] and g.deck.is_empty() and g.other_deck.is_empty(),"bare crow and wolf")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before lake")
			key(KEY_2 if act==0 and t<10 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-6): previous_road()
	check(g.lake_selected and g.free_build.roads[3]==6 and g.free_road_name()=="薄冰湖","lake road")
	await snap("lk_camp")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.lake_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and g.wave==3 and not g.quarry.active and not g.wire.active and g.raid.is_empty(),"isolated lake route")

func reset_lake():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.phase=="idle" and f.foe==null and f.impacts==0,"restore fresh ice")
	g.next_spawn=INF
	g.enemies.clear()
	g.attack_cd=INF

func natural():
	await lake_camp()
	if not reach("track"): return
	frames(41,Vector2.LEFT)
	await snap("lk_track")
	if not reach("lock"): return
	check(f.p==g.hero and f.index==1,"tracks moving hunter")
	frames(11,Vector2.RIGHT)
	await snap("lk_start")
	frames(35,Vector2.RIGHT)
	print("live before aim ",g.elapsed," phase ",f.phase," freeze ",f.extended," hp ",g.hp," remaining ",f.left)
	check(f.phase=="lock" and f.outside(g.hero),"walk out before breaking")
	g.manual=true
	g.cursor=f.p
	frames(1)
	await snap("lk_aim")
	if not reach("impact"): return
	print("live ",f.reason," at ",g.elapsed," hp ",g.hp," hits ",f.hits," counters ",f.counters)
	check(f.owner==g.CROW and f.reason=="manual" and f.counters==1 and g.free_build.casts==0,"focused shot triggers early collapse")
	frames(7)
	await snap("lk_hit")
	g.manual=false

func dummy(offset):
	var e=g.spawn(0,f.p+offset)
	e.hp=400
	e.maxhp=400
	e.speed=0
	return e

func fire():
	reset_lake()
	if not reach("lock"): return
	frames(46,Vector2.RIGHT)
	var pack=[dummy(Vector2.LEFT*180),dummy(Vector2.UP*195),dummy(Vector2.DOWN*190)]
	key(KEY_E)
	g.attack_cd=INF
	check(f.extended and f.left>f.rules.lock and f.foe.ice>0,"wind frost extends once")
	for e in pack: check(not f.outside(e.p),"frozen beast pulls pursuers")
	frames(9)
	await snap("lk_cold")
	key(KEY_Q)
	check(g.current()==g.WOLF and g.card_cd<=0 and g.other_card_cd>0,"wolf has separate throw")
	g.manual=true
	g.cursor=f.p
	frames(1)
	await snap("lk_throw")
	g.request_card()
	g.attack_cd=INF
	frames(1)
	check(f.reason=="wall" and f.owner==g.WOLF and f.hits==3 and g.free_build.casts==2,"wall melts frozen lake and hits pack")
	frames(8)
	await snap("lk_fire")
	print("fire ",f.reason," hits ",f.hits," kills ",g.kills," hp ",g.hp)
	frames(75)
	check(f.phase=="idle" and f.impacts==1 and g.hp==8,"secondary echoes never duplicate collapse")
	g.manual=false

func evade():
	reset_lake()
	g.subtle=true
	if not reach("lock"): return
	frames(90,Vector2.RIGHT)
	await snap("lk_safe")
	if not reach("impact"): return
	check(f.reason=="timeout" and g.hp==8 and f.counters==0,"walking clear with no E")
	if not reach("lock",440): return
	frames(133)
	await snap("lk_late")
	if not reach("impact"): return
	check(f.index==2 and f.impacts==2 and g.hp==7 and g.last_hit==f.rules.source,"second collapse hits once")
	await snap("lk_hurt")
	frames(120)
	check(g.mode=="growth" and f.phase=="idle","fourth act draft after second collapse")
	key(KEY_1)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==4 and not f.active and not g.quarry.active and g.bell_roads==[g.STAR],"preserve prior echo only")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/thin-ice-"+DisplayServer.get_name()+".dat"
	f=g.lake
	await natural()
	await fire()
	await evade()
	print("thin ice play failures: ",errors)
	quit(int(errors>0))
