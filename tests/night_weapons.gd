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
		var chosen=-1
		for i in g.night.stat_offers.size():
			var stat=g.night.stat_offers[i]
			if stat in [0,4]: continue
			chosen=i
			if stat not in [8,9]: break
		check(chosen>=0,"a non-damage option is available")
		if chosen<0: return
		key(KEY_1+chosen)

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
	level_to(4)
	for id in growth.SHAPES: check(not growth.take(g.CROW,id),"all shapes locked at level 4")
	var early=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,early),"valid level 4 checkpoint")
	for id in [12,13]:
		early.owned[g.CROW]=[1,2,id]
		check(not g.RunSave.valid(g,early),"reject new form below level 5")
	level_to(5)
	for id in growth.SHAPES: check(not growth.take(g.WOLF,id),"upgrade count belongs to one mask")
	g.night.add_gold(g)
	g.night.resolve(g)
	# Only the crow is eligible. The draft guarantees a form, not a given
	# form or card position. Compare and buy the same offered upgrade.
	var slot=-1
	for i in f.offers.size():
		if f.offers[i][0]==g.CROW and growth.is_shape(f.offers[i][1]):
			slot=i
			break
	check(slot>=0,"one eligible crow form offered at level 5")
	if slot<0: return
	var form=f.offers[slot][1]
	f.focus=slot
	await snap("n130_shape")
	key(KEY_V)
	check(form in g.trial_room.growth.owned[g.CROW] and form not in growth.owned[g.CROW],"new shape isolated in practice")
	key(KEY_ESCAPE)
	key(KEY_1+slot)
	check(growth.shape_id(g.CROW)==form and growth.learned(g.CROW)==2,"form has its own slot")
	for id in growth.SHAPES: check(not growth.take(g.CROW,id),"offered forms mutually exclusive")
	if form==growth.WIDE:
		g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
		check(g.shots.size()==growth.card(g.CROW,form).count,"paid arrow spread")
	else:
		shoot()
		check(back.hp<200,"single arrow reaches second enemy")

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
	g.cursor=center.p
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
	g.cursor=center.p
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

func _projectile(mask):
	arena(mask,g.FOX)
	var w=g.weapon(mask)
	var velocity=w.speed
	var reach=w.reach
	var size=1.0+4*f.stat(8).step
	var speed=1.0+2*f.stat(9).step
	# Stand just outside the outermost lane. Its widened edge must clip the
	# dummy without an adjacent pellet or an earlier hit affecting the test.
	var axis=Vector2.RIGHT.rotated(floori(w.count/2.0)*w.spread)
	var edge=dummy(0)
	var gap=edge.r+g.SHOT_RADIUS*(1.0+size)*0.5
	edge.p=g.hero+axis*(velocity*speed*8*DT)+Vector2(-axis.y,axis.x)*gap
	shoot()
	check(edge.hp==edge.maxhp,"base projectile misses outside edge "+g.MASKS[mask])
	g.shots.clear()
	f.stats[8]=4
	f.stats[9]=2
	var interval=g.attack(mask,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(is_equal_approx(interval,w.interval) and g.weapon(mask).speed==velocity,"projectile speed leaves attack interval and base profile alone")
	check(g.shots.size()==w.count,"real volley launched")
	for shot in g.shots:
		check(is_equal_approx(shot.v.length(),velocity*speed) and is_equal_approx(shot.t*shot.v.length(),reach),"faster shots keep their range")
		check(is_equal_approx(shot.volley.get("scale",-1.0),size),"volley remembers hit radius")
	f.stats[8]=0
	for frame in 9: g.update_shots(DT)
	check(edge.hp<edge.maxhp,"in-flight widening survives a build change "+g.MASKS[mask])

func _fox_shape(form):
	g.growth.night_level=int(g.growth.night_rules.shape_level)
	for id in [5,6,form]: check(g.growth.take(g.FOX,id),"unlock fox form")

func _instant(mask,focused=false):
	arena(mask,g.CROW)
	if focused: _fox_shape(g.growth.FOCUSED)
	var w=g.weapon(mask)
	var edge=dummy(0)
	var scale=1+2*f.stat(8).step
	if mask==g.FOX:
		edge.p=g.hero+Vector2.RIGHT.rotated(w.arc*(1+scale)*0.25)*w.reach*0.75
	else:
		var center=dummy(100)
		edge.p=center.p+Vector2.DOWN*(edge.r+g.night.thunder.rules.attack.radius*(1+scale)*0.5)
		g.cursor=center.p
	var normal=g.attack(mask,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(edge.hp==edge.maxhp,"original swing or splash misses "+g.MASKS[mask])
	f.stats[8]=2
	f.stats[9]=2
	var faster=g.attack(mask,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(is_equal_approx(faster,normal/(1+2*f.stat(9).instant_step)),"converted projectile speed "+g.MASKS[mask])
	check(edge.hp<edge.maxhp,"wider swing or splash hits "+g.MASKS[mask])

func _full_moon():
	arena(g.FOX,g.CROW)
	_fox_shape(g.growth.WIDE)
	var reach=g.weapon(g.FOX).reach
	f.stats[8]=2
	var bonus=2*f.stat(8).step
	var near=dummy(0)
	var far=dummy(0)
	near.p=g.hero+Vector2.LEFT*(near.r+reach*(1+bonus*0.25))
	far.p=g.hero+Vector2.LEFT*(far.r+reach*(1+bonus*0.75))
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(near.hp<near.maxhp and far.hp==far.maxhp,"full moon converts half the size bonus into reach")

func attributes():
	arena(g.CROW,g.WOLF)
	var n=g.night
	var original=g.weapon(g.CROW).reach
	var recovery=1.5
	g.dash_cd=recovery
	var wanted=[4,5,6,7,8,9]
	# Each four-level block contains every stat, even if wanted cards collide.
	for i in 4*wanted.size():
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
	check(saved.night_version==4 and saved.stats.size()==10 and g.RunSave.valid(g,saved),"ten-stat V4 save")
	f.crit_meter=0
	g.new_hunt(true)
	n.restore(g,saved)
	check(f.stats==saved.stats and f.crit_meter==60,"crit meter persists")
	saved.crit_meter=100
	check(not g.RunSave.valid(g,saved),"reject bad meter")
	saved.crit_meter=60
	saved.erase("recap")
	check(not g.RunSave.valid(g,saved),"V4 requires recap")
	saved.night_version=3
	check(g.RunSave.valid(g,saved),"ten-stat V3 checkpoint")
	saved.night_version=2
	saved.level=9
	saved.stats=[1,1,1,1,1,1,1,1]
	saved.owned[g.CROW]=[4]
	check(g.RunSave.valid(g,saved),"eight-stat V2 checkpoint")
	g.new_hunt(true)
	n.restore(g,saved)
	check(f.stats==saved.stats+[0,0] and f.crit_meter==60,"V2 retains all points and crit remainder")
	var upgraded=g.RunSave.snapshot(g)
	check(upgraded.night_version==4 and g.RunSave.valid(g,upgraded),"V2 can be re-saved as V4")
	check(g.growth.shape_id(g.CROW)==4,"legacy form retained")
	upgraded.owned[g.CROW]=[1,2,12]
	check(g.RunSave.valid(g,upgraded),"migrated level 9 save can learn a new form")
	upgraded.owned[g.CROW]=[4]
	upgraded.stats.resize(8)
	check(not g.RunSave.valid(g,upgraded),"V4 rejects a truncated stat array")
	saved.erase("crit_meter")
	saved.night_version=1
	saved.level=5
	saved.stats=[4,0,0,0]
	saved.owned[g.CROW]=[0]
	check(g.RunSave.valid(g,saved),"legacy save with early form")
	g.new_hunt(true)
	n.restore(g,saved)
	check(f.stats==[4,0,0,0,0,0,0,0,0,0] and f.crit_meter==0 and g.weapon(g.CROW).count==3,"V1 retains points and early form")
	check(g.RunSave.valid(g,g.RunSave.snapshot(g)),"V1 can be re-saved as V4")
	g.new_hunt(false)
	check(f.stats.size()==4 and g.growth.night_level==0 and f.projectile_size()==1 and f.projectile_speed()==1 and f.instant_haste()==1,"archived rules reset")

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
	_projectile(g.CROW)
	_projectile(g.WOLF)
	_instant(g.FOX)
	_instant(g.FOX,true)
	_instant(g.STAG)
	_full_moon()
	attributes()
	print("night weapons failures: ",errors)
	quit(int(errors>0))
