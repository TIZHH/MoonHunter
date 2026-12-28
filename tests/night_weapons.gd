extends "res://tests/ferry_play.gd"

func arena(main,sub):
	g.new_hunt(true)
	g.pair=[main,sub]
	g.hunt_seed=12802
	g.launch_wave()
	check(g.enemies.front().hp==46.0,"opening health")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func dummy(x,y=0):
	var e=g.spawn(0,g.hero+Vector2(x,y))
	e.hp=200.0
	e.maxhp=e.hp
	e.speed=0
	return e

func shoot():
	g.attack(g.current(),g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	for step in 48: g.update_shots(DT)

func level_to(level):
	while g.night.level<level:
		g.night.add_xp(g,g.night.need())
	g.night.resolve(g)
	while g.mode=="night_stat":
		for i in g.night.stat_offers.size():
			if g.night.stat_offers[i] not in [0,4]:
				key(KEY_1+i)
				break

func ice():
	arena(g.CROW,g.WOLF)
	var front=dummy(110)
	var back=dummy(174)
	shoot()
	check(front.hp==184 and back.hp==200 and front.frost>0,"single arrow and no splash")
	var at=front.p
	front.speed=100
	g.update_enemy(front,0.1,null)
	check(is_equal_approx(at.distance_to(front.p),6.0),"movement slow")
	front.speed=0
	g.chill(front,3)
	g.chill(front,3)
	check(front.ice<=0 and front.hp==184,"no freeze or shatter")
	await snap("n129_chill")
	for i in 100: g.update_enemy(front,DT,null)
	check(front.frost==0,"natural thaw")
	g.traits.tick(g,DT,500)
	shoot()
	check(is_equal_approx(front.hp,159.2) and g.traits.bow_distance==0,"movement stores one charged arrow")
	var growth=g.growth
	check(growth.take(g.CROW,1) and growth.take(g.CROW,2),"learn slow and chase")
	shoot()
	check(is_equal_approx(front.hp,137.6) and front.slow_left>2.2 and front.slow_factor==0.5,"chase on existing slow")
	level_to(11)
	check(not growth.take(g.CROW,0) and not growth.take(g.CROW,4),"both shapes locked at level 11")
	level_to(12)
	check(not growth.take(g.WOLF,4),"upgrade count belongs to one mask")
	g.night.add_gold(g)
	g.night.resolve(g)
	check(f.offers.has([g.CROW,0]) and f.offers.has([g.CROW,4]),"two shape options at 12")
	await snap("n129_shape")
	key(KEY_V)
	check(g.trial_room.weapon(g.CROW).count==3 and g.weapon(g.CROW).count==1,"new shape isolated in practice")
	key(KEY_ESCAPE)
	key(KEY_2)
	check(g.weapon(g.CROW).pierce==5 and not growth.take(g.CROW,0),"mutually exclusive straight line")
	shoot()
	check(back.hp<200,"paid penetration")

func pellets():
	arena(g.WOLF,g.CROW)
	var close=dummy(48)
	var behind=dummy(110)
	shoot()
	check(close.hp==170 and close.burn>0 and behind.hp==200,"five pellets with no third impact shock")
	for frame in 34: g.update_enemy(close,DT,null)
	check(close.hp==167.5,"one non-stacking burn tick")
	for id in [1,2,3]: check(g.growth.take(g.WOLF,id),"learn fire skill")
	shoot()
	check(close.hp==118 and close.burn>3,"third pellet against a burning target")
	await snap("n129_burn")
	g.traits.tick(g,1.0,0.0)
	check(g.traits.progress(g)==1,"hold to charge a shell")
	shoot()
	check(g.traits.steady==0,"charge spent on one volley")
	g.enemies.clear()
	var far=dummy(290)
	shoot()
	check(far.hp==189 and far.burn>0 and far.frost>0 and far.ice<=0 and g.bond.ready,
		"fourth volley, one central pellet and one slow from reserve")
	g.do_dash()
	frames(12)
	check(not g.bond.ready and g.resonance_uses>0,"charged dash spends resonance")
	arena(g.FOX,g.STAG)
	check(g.blade_arc(g.weapon(g.FOX),2)<TAU,"third swing requires a learned form to circle")

func electricity():
	arena(g.STAG,g.CROW)
	var center=dummy(149)
	var side=dummy(160,38)
	var far=dummy(270,35)
	shoot()
	check(center.hp==186 and side.hp==194 and far.hp==200,"limited splash on nearby enemies")
	key(KEY_E)
	var tower=g.zones.front()
	check(tower.has("night_tower") and tower.p==g.hero,"tower at player's feet")
	g.update_zones(DT)
	check(center.hp==175 and side.hp==194,"tower direct single target")
	var source=tower.p
	g.hero-=Vector2(110,55)
	await snap("n129_tower")
	key(KEY_Q)
	for frame in 48: g.update_zones(DT)
	check(center.hp==164 and tower.p==source,"tower remains after swap")
	g.night.thunder.cast(g,source,0.6)
	check(g.zones.size()==1 and tower.mult==1.0 and tower.cd==0.0,"weaker echo recharges")
	g.night.thunder.cast(g,g.hero,1.0)
	g.night.thunder.cast(g,g.hero-Vector2(80,0),1.0)
	check(g.zones.size()==2 and tower.t==0,"two tower limit")
	for frame in 550: g.update_zones(DT)
	check(g.zones.is_empty(),"tower expiration")
	g.mask_cd=0
	key(KEY_Q)
	g.hero=source
	for id in [1,2,3]: check(g.growth.take(g.STAG,id),"learn storm skill")
	g.night.thunder.cast(g,source,1.0).cd=5
	var hp=center.hp # direct damage is separate from tower shots
	shoot()
	check(hp-center.hp==26,"tower adds one strike")
	for frame in 21: g.update_zones(DT)
	check(hp-center.hp==35,"one delayed strike")
	level_to(12)
	check(g.growth.take(g.STAG,0),"unlock fork")
	hp=center.hp
	shoot()
	# The triangle additionally triggers one 5-damage frost assist.
	check(g.stag_links.counters==1 and hp-center.hp==31 and center.frost>0 and center.ice<=0,
		"one center, one tower bonus and one frost triangle, no adjacent splash")
	await snap("n129_fork")

func attributes():
	arena(g.CROW,g.WOLF)
	var n=g.night
	var original=g.weapon(g.CROW).reach
	var recovery=1.5
	g.dash_cd=recovery
	var wanted=[4,5,6,7]
	# Each block contains every stat. At most four blocks to get these
	# four, even if several of the desired attributes share the same row.
	for i in 12:
		if wanted.is_empty(): break
		n.add_xp(g,n.need())
		n.resolve(g)
		var slot=0
		for j in n.stat_offers.size():
			if n.stat_offers[j] in wanted:
				slot=j
				wanted.erase(n.stat_offers[j])
				break
			if n.stat_offers[j] not in [0,4]: slot=j
		key(KEY_1+slot)
	check(g.weapon(g.CROW).reach>original and wanted.is_empty(),"offered stats by slot")
	check(g.dash_cd<recovery and f.pickup()>1,"dash haste and attraction")
	var e=dummy(95)
	f.crit_meter=95
	shoot()
	check(e.hp==168 and f.crit_meter==0,"guaranteed critical hit")
	f.crit_meter=60
	var saved=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,saved),"new save")
	f.crit_meter=0
	g.new_hunt(true)
	n.restore(g,saved)
	check(f.stats==saved.stats and f.crit_meter==60,"crit meter persists")
	saved.crit_meter=100
	check(not g.RunSave.valid(g,saved),"reject bad meter")
	saved.erase("crit_meter")
	saved.night_version=1
	saved.level=5
	saved.stats=[4,0,0,0]
	saved.owned[g.CROW]=[0]
	check(g.RunSave.valid(g,saved),"legacy save with early form")
	g.new_hunt(true)
	n.restore(g,saved)
	check(f.stats==[4,0,0,0,0,0,0,0] and g.weapon(g.CROW).count==3,"legacy points and form stay")
	g.new_hunt(false)
	check(f.stats.size()==4 and g.growth.night_level==0,"archived rules reset")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await ice()
	await pellets()
	await electricity()
	attributes()
	print("night weapons failures: ",errors)
	quit(int(errors>0))
