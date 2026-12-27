extends "res://tests/roads.gd"

const DT=1.0/60

func frames(n):
	for i in n:
		if g.mode=="fight": g.step(DT)

func at(time):
	g.elapsed=time
	g.direct_wave(DT)

func setup_forge(bare=true):
	g.pair=[g.CROW,g.FOX] if bare else [g.FOX,g.WOLF]
	g.variant_index=g.Book.BARE if bare else 0
	g.begin_hunt()
	g.hunt_seed=1110
	g.glint_enabled=false
	g.wisp_enabled=false
	g.lamp_enabled=false
	g.coil_enabled=false
	g.burrow_enabled=false
	g.brute_enabled=false # Reproduce the v0.43 workshop starter.
	for i in 3:
		g.finish_wave()
		g.activate("skip")
		if g.mode=="awaken":
			g.activate("card",0)
			g.activate("confirm_awake")
		g.activate("continue")
	check(g.wave==3 and g.valve.active and g.mode=="fight","workshop on default route")

func isolated():
	g.start_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	at(3.01)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var v=g.valve
	setup_forge(false)
	check(g.Ledger.encode(g.Trial.summary(g))=="J222-6CV6-MZ6","published fuse route")
	check(g.next_card()==g.FUSE,"fuse first")
	frames(191)
	await snap("valve_warning")
	check(v.foe!=null and g.stage.warning,"feed before the first ignition")
	check(not g.enemies.any(func(e):return e.get("breed","")=="smith" and e.windup>0),"opening gust cleared")
	if v.foe!=null:
		press(KEY_E)
		check(v.safe and v.successes==1 and v.owner==g.FOX,"automatic fuse lock with E")
		frames(5)
		await snap("valve_cut")
		frames(80)
		check(v.safe and not g.stage.warning,"safe through the fire")
		await snap("valve_pass")
	# Throw into empty ground, then aim the second card through a bystander.
	g.pair=[g.CROW,g.FOX]
	g.variant_index=1
	g.begin_hunt()
	g.wave=3
	g.start_wave()
	g.enemies.clear()
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*300
	g.request_card()
	g.attack_cd=INF
	g.next_spawn=INF
	frames(245)
	check(g.card_cd<=0 and v.foe!=null,"two-card cooldown fits the first warning")
	var wire_end=v.foe.p
	var bystander=g.spawn(0,g.throw_site.lerp(wire_end,0.5))
	bystander.hp=500
	g.cursor=wire_end
	g.request_card()
	frames(2)
	check(v.safe and bystander.burn>0 and bystander.hp<500 and g.link_results[0]==g.LANDED,"instant return wire")
	await snap("valve_wire")
	setup_forge()
	isolated()
	var core=v.foe
	var adjacent=g.stage.rects[0]
	check(v.lane==g.stage.rects[1] and v.target==g.CENTER,"lock nearest hot grate")
	var near=g.spawn(0,core.p+Vector2(32,0))
	near.hp=300
	var kills=g.kills
	g.manual=true
	g.cursor=core.p
	g.request_card()
	check(v.safe and v.frozen and near.ice>0 and v.owner==g.CROW,"bare crow freezes the crowd")
	g.damage(core,999)
	check(g.kills==kills+1 and v.successes==1,"one kill and one response")
	g.switch_mask()
	var normal=g.spawn(0,adjacent.get_center())
	var hp=g.hp
	at(4.53)
	check(g.hp==hp and near.burn<=0 and normal.burn>0,"shut grate protects hero and enemies only in that lane")
	g.hero=normal.p
	at(4.72)
	check(g.hp==hp-1 and g.last_hit==g.stage.rules[2].source,"other lane still burns")
	at(5.5)
	check(not v.safe and v.foe==null and not v.lane.has_area(),"reset after fire")
	isolated()
	g.subtle=true
	frames(49)
	await snap("valve_subtle")
	hp=g.hp
	kills=g.kills
	at(4.46)
	check(v.failed and not v.safe and g.hp==hp-1 and g.last_hit==v.rules.source and g.kills==kills,"failed feed damages once, no kill")
	await snap("valve_fail")
	at(5.55)
	at(7.62)
	check(not v.failed and v.foe==null and not v.safe,"no second event")
	g.enemies.clear()
	at(15.5)
	g.enemies.clear()
	at(16.82)
	check(v.foe!=null,"fourth warning")
	if v.foe!=null:
		core=v.foe
		var pack=[]
		for i in 7:
			var e=g.spawn(0,core.p+Vector2(7*i,0))
			e.hp=300
			pack.append(e)
		var other=g.foes.spawn(g,"core",core.p)
		g.damage(core,999,true,g.WOLF)
		check(v.owner==g.WOLF and v.safe and not v.frozen,"weapon kill disconnects")
		check(pack.filter(func(e): return e.hp<300).size()==v.rules.limit and other.hp==other.maxhp,"bounded blast skips other cores")
	isolated()
	g.dash=0.1
	hp=g.hp
	at(4.5)
	check(g.hp==hp and v.failed,"dash during the explosion")
	isolated()
	core=v.foe
	at(6.5)
	check(v.foe==null and core.hp<=0 and not v.safe,"skipped end retires runner")
	g.start_wave()
	g.enemies.clear()
	g.foes.spawn(g,"core",g.CENTER)
	at(3.02)
	check(v.foe==null and g.stage.rects.size()==2,"no extra core above cap")
	print("valve play failures: ",errors)
	quit(1 if errors else 0)
