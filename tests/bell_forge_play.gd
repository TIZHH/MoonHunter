extends "res://tests/tide_sail_play.gd"

var lanes

func keeper_camp():
	g.new_hunt()
	g.hunt_seed=9206
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare hunt")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before forge")
			key(KEY_1)
		finish_act()
		if act==1:
			key(KEY_G)
			key(KEY_G)
			check(g.free_build.roads[2]==2,"no earlier imprint")
		if act==2:
			key(KEY_G)
			check(g.free_road_name()=="烬铁工坊","forge selected")
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[lanes.FORGE],"forge first")
	await snap("bf_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"no queen imprint")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[lanes.FORGE],"camp restore")
	key(KEY_ENTER)
	check(g.bell_roads==[lanes.FORGE] and not g.kiln.active and not f.active,"no act four gate")

func ring():
	for i in 100:
		if not lanes.warning: break
		frames(1)
	check(g.boss.pattern==3 and not lanes.warning,"single bell")

func natural():
	await keeper_camp()
	var preview=false
	for i in 560:
		if f.active or g.mode!="fight": break
		if not preview and g.preparing_lane():
			await snap("bf_preview")
			preview=true
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and lanes.warning and preview,"third keeper move")
	if not f.active: return
	print("forge at ",g.elapsed," hp ",g.hp," keeper ",g.boss.hp," lanes ",lanes.rects.size()," hero ",g.hero," gate ",f.targets[0]," boss ",g.boss.p)
	frames(12)
	g.manual=true
	g.cursor=f.targets[0]
	g.choose_aim()
	check(g.kiln_aim()==0,"preview first gate")
	await snap("bf_aim")
	for i in 45:
		if f.safe: break
		frames(1)
	check(f.safe and f.partner==g.FOX and f.can_relay(g),"first physical arrow")
	print("closed ",g.elapsed," remaining ",lanes.windup-lanes.age)
	g.manual=false
	await snap("bf_ready")
	key(KEY_E)
	check(f.relayed and not f.fired and g.free_build.casts==1,"committed wind")
	frames(12)
	await snap("bf_tether")
	key(KEY_Q)
	key(KEY_E)
	check(g.current()==g.FOX and f.partner==g.FOX and g.card_cd>0 and g.other_card_cd>0 and g.free_build.casts==2,"second cast independent")
	var hp=g.hp
	ring()
	print("charge ",f.hint," hp ",g.hp," boss ",g.boss.hp)
	check(g.hp==hp and f.fired and g.boss.weak>0 and g.bell_index==1,"keeper hit once")
	frames(3)
	await snap("bf_hit")
	frames(27)
	check(not f.active and not f.relayed and not g.bell_kind,"afterglow cleared")

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.boss.pattern==0 and g.bell_index==0 and not f.active,"clean checkpoint")
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.pattern=2
	g.boss.cd=0
	g.boss.speed=0

func corner():
	restart()
	g.subtle=true
	key(KEY_Q)
	g.hero=g.FIELD.position
	g.boss.hp=g.boss.maxhp*0.5
	frames(14)
	check(f.targets.size()==2 and lanes.warning and g.current()==g.FOX,"two orange lanes")
	if f.targets.size()!=2: return
	g.manual=true
	g.cursor=f.targets[0]
	g.choose_aim()
	check(g.kiln_aim()==0,"corner reachable by blade")
	await snap("bf_corner")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	check(f.safe and f.partner==g.CROW and f.can_relay(g),"fox swing closes one grate")
	frames(11)
	await snap("bf_dual")
	key(KEY_E)
	frames(16)
	await snap("bf_loaded")
	ring()
	check(g.hp==8 and f.fired and g.boss.weak>0,"safe despite two fires")
	frames(4)
	await snap("bf_frost")

func remote():
	restart()
	g.subtle=false
	g.boss.hp=g.boss.maxhp*0.5
	g.hero=Vector2(360,360)
	frames(5)
	check(f.targets.size()==2,"two targets available")
	if f.targets.size()!=2: return
	var at=f.targets[1]
	g.manual=true
	g.cursor=at
	g.choose_aim()
	check(g.kiln_aim()==1,"can pick distant second lane")
	await snap("bf_far")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	key(KEY_Q)
	var dir=Vector2.RIGHT
	g.walking=dir
	key(KEY_SPACE)
	for i in 72:
		if f.can_relay(g): break
		frames(1,dir)
	check(f.partner==g.FOX and f.selected==1 and g.current()==g.FOX and f.can_relay(g),"swap in flight and reach far gate")
	print("far gate ",f.selected," hero ",g.hero," remaining ",lanes.windup-lanes.age)
	await snap("bf_dash")
	key(KEY_E)
	ring()
	check(g.hp==8 and f.fired,"far gate can return")

func change_caster():
	restart()
	g.hero=Vector2(685,323)
	g.boss.p=Vector2(733,222)
	g.card_cd=3.5
	frames(1)
	g.manual=true
	g.cursor=f.targets[0]
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	frames(14)
	g.manual=false
	check(f.safe and f.can_relay(g) and "Q" in f.prompt(g),"suggest available second cast")
	key(KEY_E)
	check(not f.relayed and g.free_build.casts==0,"cooldown does not arm")
	await snap("bf_switch")
	key(KEY_Q)
	key(KEY_E)
	check(f.relayed and g.current()==g.FOX and f.partner==g.FOX and g.free_build.casts==1,"other E arms the original counter")
	ring()
	check(f.fired,"charged after swap")

func dodge():
	restart()
	g.hero=g.FIELD.position
	frames(18)
	for i in 65:
		if lanes.escaped: break
		frames(1,Vector2.RIGHT)
	check(not f.safe and lanes.escaped and lanes.warning,"walk out from arena edge")
	ring()
	check(g.hp==8 and not f.fired,"normal dodge remains")
	restart()
	frames(1)
	var original=g.boss.hp
	g.card_cd=3.0
	g.other_card_cd=2.0
	check("反噬" in f.prompt(g) and not ("按 E" in f.prompt(g)),"fallback when neither E will recover")
	frames(16,Vector2.LEFT)
	ring()
	check(not f.safe and lanes.escaped and lanes.resonant and original-g.boss.hp==lanes.rules.backlash,"unaltered ordinary backlash")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-forge-"+DisplayServer.get_name()+".dat"
	f=g.bell_forge
	lanes=g.bell_lanes
	await natural()
	await corner()
	await remote()
	await change_caster()
	dodge()
	print("bell forge play failures: ",errors)
	quit(int(errors>0))
