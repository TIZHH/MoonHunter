extends "res://tests/tide_sail_play.gd"

func until(state,limit=240):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func camp_valley():
	g.new_hunt()
	g.hunt_seed=9305
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","growth before valley")
		key(KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-6): previous_road()
	check(g.honey_selected and g.free_road_name()=="夜蜜花谷" and g.free_build.roads[1]==6,"honey road")
	await snap("hv_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.honey_selected,"camp restores valley")
	key(KEY_ENTER)
	check(f.active and not g.puppet.active and not g.twin.active and not g.sail.active and not g.reed.active,"isolated flower valley")

func retry_valley():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.foe==null and g.honey_sting.marked.is_empty(),"clean valley save")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func natural():
	await camp_valley()
	if not until("warn"): return
	frames(16)
	await snap("hv_warning")
	if not until("chase"): return
	frames(12)
	check(f.marked() and f.counters==0,"auto shots do not transfer")
	await snap("hv_chase")
	g.manual=true
	g.cursor=f.source
	if not until("return",65): return
	check(f.reason=="manual" and f.owner==g.FOX,"manual volley")
	g.manual=false
	print("natural transfer ",g.elapsed," enemies ",g.enemies.size()," target ",f.target," owner ",f.owner)
	frames(6)
	await snap("hv_turn")
	if not until("rest"): return
	print("natural result ",f.notice," hp ",g.hp)
	check(f.counters==1 and g.hp==8,"single safe return")
	frames(4)
	await snap("hv_burst")

func gust():
	retry_valley()
	if not until("chase"): return
	frames(43)
	await snap("hv_gust")
	key(KEY_E)
	check(f.reason=="gust" and f.owner==g.FOX and g.free_build.casts==1,"fixed E reflects")
	frames(8)
	await snap("hv_back")
	if not until("rest"): return
	check(f.hits==1 and g.hp==8,"returned to keeper")
	frames(5)
	await snap("hv_fox")

func lock():
	retry_valley()
	g.subtle=true
	if not until("lock",280): return
	frames(18,Vector2.UP)
	await snap("hv_lock")
	if not until("dash"): return
	frames(6)
	await snap("hv_dash")
	if not until("rest"): return
	check(g.hp==8 and f.reason=="miss","perpendicular dodge")
	frames(240)
	check(g.mode=="growth" and f.phase=="idle","first draft between swarms")
	key(KEY_1)
	if not until("warn"): return
	check(f.index==2 and f.source.x<g.hero.x,"second wave on left")
	frames(390)
	check(g.hp==7 and f.reason=="hit" and f.phase=="idle","one hostile hit")
	g.elapsed=20.999
	frames(1)
	check(g.mode=="growth","second draft")
	key(KEY_1)
	if not until("chase"): return
	check(f.index==3,"last swarm")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.index==0 and f.foe==null and g.star.active,"third act cleanup")
	g.subtle=false

func set_actor(mask,main):
	g.new_hunt()
	g.pair=[mask,g.FOX if mask==g.CROW else g.CROW]
	g.free_build.advance()
	g.free_build.roads[1]=6
	g.free_build.mains[0]=main
	g.wave=1
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.enemies.clear()
	g.elapsed=2
	frames(1)
	check(f.phase=="warn","fixture release")

func dummy(at):
	var e=g.spawn(0,at)
	e.speed=0
	e.hp=500
	e.maxhp=500
	return e

func spread(mask):
	set_actor(mask,g.WIND)
	var aim=g.hero+Vector2.LEFT*96
	var first=dummy(aim)
	if mask==g.CROW:
		for i in 2: dummy(aim+Vector2.LEFT*(i+1)*70)
	elif mask==g.WOLF:
		for s in [-1,1]: dummy(g.hero+Vector2.LEFT.rotated(s*0.26)*200)
	else:
		for s in [-1,1]: dummy(aim+Vector2.UP*s*55)
		if mask==g.FOX: dummy(g.hero+Vector2.LEFT*34)
	g.manual=true
	g.cursor=aim
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	key(KEY_Q)
	if not until("return",40): return
	frames(15)
	print(g.MASKS[mask]," marks ",g.honey_sting.marked.size()," reason ",f.reason)
	check(f.owner==g.current() and f.reason=="manual" and is_same(f.victim,first),"volley partner preserved")
	check(g.honey_sting.marked.size()==2,"two separate secondaries "+g.MASKS[mask])
	if mask==g.CROW: await snap("hv_pierce")
	if not until("rest"): return
	check(g.honey_sting.hits==2 and g.honey_sting.marked.is_empty() and f.counters==1,"one sting per secondary")

func blocker():
	set_actor(g.WOLF,g.WIND)
	if not until("chase"): return
	var e=dummy(g.CENTER+Vector2.RIGHT*112)
	frames(42)
	check(f.armed and not f.lured,"clear hive before guard")
	await snap("hv_block")
	if not until("return"): return
	check(f.reason=="body" and is_same(f.victim,e),"enemy took the mark without a manual shot")
	frames(8)
	await snap("hv_guard")
	if not until("rest"): return
	check(f.owner==g.CROW and g.hp==8 and e.frost==2,"body block triggers reserve arrow")

func bait():
	set_actor(g.CROW,g.BAIT)
	key(KEY_E)
	var z=g.live_decoy()
	g.attack_cd=INF
	frames(40,Vector2.UP)
	if not until("chase"): return
	frames(36)
	await snap("hv_bait")
	if not until("rest"): return
	check(f.reason=="bait" and z.caught==1 and g.hp==8,"actual decoy catches one swarm")
	print("decoy stored ",z.caught," life ",z.t)
	var target=dummy(z.p+Vector2.LEFT*150)
	frames(14)
	await snap("hv_caught")
	key(KEY_SPACE)
	check(g.live_decoy()==null and target.hp<target.maxhp,"stored swarm extends decoy blast")
	frames(5)
	await snap("hv_decoy")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/honey-"+DisplayServer.get_name()+".dat"
	f=g.honey
	await natural()
	await gust()
	await lock()
	g.save_path=""
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]: await spread(mask)
	await blocker()
	await bait()
	print("honey play failures: ",errors)
	quit(int(errors>0))
