extends "res://tests/tide_sail_play.gd"

func forge_camp():
	g.new_hunt()
	g.hunt_seed=9108
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before forge")
			key(KEY_2 if act==0 and t<10 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	key(KEY_G)
	check(g.free_road_name()=="烬铁工坊" and g.free_build.roads[3]==1,"camp selection")
	await snap("fg_camp")
	key(KEY_ENTER)
	check(g.wave==3 and g.valve.active and g.pair==[g.CROW,g.WOLF],"live workshop")

func live():
	await forge_camp()
	frames(185)
	await snap("fg_core")
	frames(273)
	check(f.active and not f.safe and g.stage.hazard_index==1,"first double grate")
	if not f.active: return
	var side=0 if g.hero.x<=640 else 1
	var dir=Vector2.LEFT if side==0 else Vector2.RIGHT
	g.cursor=f.targets[side]
	g.manual=true
	frames(1,dir)
	check(g.kiln_aim()==side,"aimed bow preview")
	await snap("fg_warning")
	for n in 78:
		frames(1,dir)
		if f.safe: break
	print("manual gate ",g.elapsed," hits ",f.hits," hero ",g.hero," hp ",g.hp)
	check(f.safe and f.partner==g.WOLF and f.hits>0,"physical arrow triggers wolf counter")
	g.manual=false
	if not f.safe: return
	frames(4,dir)
	await snap("fg_strike")
	for n in 120:
		if f.can_relay(g) and not g.stage.warning: break
		frames(1,dir)
	check(f.can_relay(g),"walk across into the opened lane")
	await snap("fg_safe")
	key(KEY_E)
	print("relay ",g.elapsed," hits ",f.hits," casts ",g.free_build.casts)
	check(f.relayed and g.free_build.casts==1,"wind and relay")
	frames(5)
	await snap("fg_relay")
	key(KEY_Q)
	key(KEY_E)
	check(f.partner==g.WOLF and g.card_cd>0 and g.other_card_cd>0 and g.free_build.casts==2,"Q and second independent E")
	frames(65)
	check(not f.active and not f.safe,"furnace closed")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.stage.hazard_index==0 and not f.active and g.valve.active,"save reload")

func start(mask):
	g.new_hunt()
	g.pair=[mask,g.CROW if mask!=g.CROW else g.FOX]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=1
	g.free_build.mains[0]=g.FUSE
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.stage.group_index=g.stage.rules[g.stage.FORGE].groups.size()

func valve():
	start(g.FOX)
	g.elapsed=3.01
	frames(1)
	g.manual=true
	g.cursor=g.valve.foe.p
	g.choose_aim()
	await snap("fg_fuse")
	g.request_card()
	check(g.valve.safe and not f.active and g.free_build.casts==1,"fixed fuse still cuts")
	frames(5)
	await snap("fg_cut")

func manual_gate(mask):
	start(mask)
	g.elapsed=12.21
	frames(1)
	var at=f.targets[1]
	g.hero=at+Vector2.LEFT*110
	g.manual=true
	g.cursor=at
	g.choose_aim()
	check(g.kiln_aim()==1,"manual target "+g.MASKS[mask])
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	key(KEY_Q)
	frames(18)
	check(f.safe and f.lane==g.stage.rects[1] and f.partner==g.current(),"physical hit keeps original partner "+g.MASKS[mask])

func miss():
	start(g.CROW)
	g.elapsed=7.62
	frames(1)
	g.subtle=true
	g.hero=f.targets[0]
	g.manual=false
	g.attack_cd=0
	var e=g.spawn(0,g.hero+Vector2.RIGHT*150)
	e.speed=0
	e.hp=500
	frames(65)
	check(not f.safe and g.kiln_aim()==-1,"auto play cannot select gate")
	await snap("fg_miss")
	frames(27)
	check(not f.active and g.hp==7 and g.last_hit=="工坊炉火","both lanes ignite when ignored")
	await snap("fg_hot")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/forge-"+DisplayServer.get_name()+".dat"
	f=g.kiln
	await live()
	g.save_path=""
	await valve()
	for m in [g.CROW,g.FOX,g.WOLF,g.STAG]: manual_gate(m)
	await miss()
	print("forge play failures: ",errors)
	quit(int(errors>0))
