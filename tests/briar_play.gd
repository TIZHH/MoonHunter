extends "res://tests/tide_sail_play.gd"

var h

func camp_for(tabs=0):
	g.new_hunt()
	g.hunt_seed=8812
	for i in tabs: key(KEY_TAB)
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare hunt")
	for act in 2:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before trapper")
			key(KEY_2 if act==0 and t<10 else KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[2].size()-4): previous_road()
	if not tabs: key(KEY_Q)
	check(g.hunt.route==2 and g.free_road_name()=="缚地猎手","select trapper")
	if not tabs: await snap("br_camp")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.hunt.route==2,"camp restore")
	key(KEY_ENTER)
	bind_trap()

func bind_trap():
	h=g.hunt
	f=h.briar
	g.manual=false
	check(g.mode=="fight" and h.active() and h.foe.k==g.Hunt.TRAPPER and not f.opened and not g.star.active,"fresh trapper")

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	bind_trap()
	g.enemies=[h.foe]
	g.next_spawn=INF
	g.attack_cd=INF

func wait_trap():
	for i in 200:
		if h.can_cut(): return true
		frames(1)
	check(false,"trapper starts casting")
	return false

func wait_live():
	for i in 95:
		if h.snare>0: return true
		frames(1)
	check(false,"trapper raises thorns")
	return false

func fox():
	await camp_for()
	check(g.current()==g.FOX,"fox leads")
	if not wait_trap(): return
	var mid=h.ends[0].lerp(h.ends[1],0.5)
	var away=h.foe.dir
	frames(19,away)
	check(not f.opened,"auto attack leaves thorns")
	g.manual=true
	g.cursor=mid
	g.choose_aim()
	check(g.briar_aim()!=null,"blade preview in reach")
	await snap("br_aim")
	for i in 46:
		if f.opened: break
		frames(1)
	check(f.opened and f.owner==g.FOX and f.partner==g.CROW and f.half==135,"fox cleaves broad path")
	g.manual=false
	print("live blade at ",g.elapsed," hp ",g.hp," seconds before thorns ",h.foe.windup)
	await snap("br_cut")
	if not wait_live(): return
	var hp=g.hp
	frames(41,-away)
	print("crossed at ",g.elapsed," hits ",f.hits," hp ",g.hp)
	check(h.snare>0 and g.hp==hp and (g.hero-mid).dot(away)<0,"walk through the cut")
	check(f.hits>0 and h.reserved<=2,"guard catches natural runner")
	await snap("br_live")
	frames(45,-away)
	check(not f.opened or h.snare>0,"interruption never leaves a stale guard")
	await snap("br_guard")

func archer():
	restart()
	key(KEY_Q)
	if not wait_trap(): return
	var mid=g.hero
	var away=h.foe.dir
	frames(34,away)
	if not wait_live(): return
	g.manual=true
	g.cursor=mid
	g.attack_cd=0
	frames(1)
	check(not f.opened and g.briar_aim()!=null,"arrow must travel")
	key(KEY_Q)
	frames(16)
	check(f.opened and f.owner==g.CROW and f.partner==g.FOX and g.current()==g.FOX,"airborne arrow retains fox assist")
	g.manual=false
	g.attack_cd=INF
	var e=g.spawn(0,f.center-away*50)
	e.speed=100
	frames(20)
	check(f.hits==1 and e.hp<=0,"fox ambush")
	await snap("br_arrow")
	g.elapsed=13.999
	frames(1)
	check(g.mode=="growth","third act growth")
	key(KEY_1)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==3 and not g.hunt.active() and not g.hunt.briar.opened,"new stage clean")

func fire():
	await camp_for(1)
	if not wait_trap(): return
	check(g.current()==g.CROW and g.WOLF in g.pair,"crow and wolf")
	g.manual=true
	g.cursor=h.ends[0]
	g.attack_cd=0
	frames(2)
	check(f.burning and f.owner==g.CROW and f.partner==g.WOLF,"reserve sets whole vine ablaze")
	g.manual=false
	if not wait_live(): return
	frames(28,h.foe.dir)
	check(f.hits>0,"wolf ignites natural runners")
	await snap("br_fire")
	print("live fire hits ",f.hits," hp ",g.hp)
	restart()
	key(KEY_Q)
	if not wait_trap(): return
	frames(26,h.foe.dir)
	g.manual=true
	g.cursor=h.ends[0].lerp(h.ends[1],0.5)
	g.attack_cd=0
	frames(18)
	check(f.burning and f.owner==g.WOLF,"hand aimed pellet ignites")
	restart()
	g.subtle=true
	key(KEY_Q)
	if not wait_trap(): return
	var mid=g.hero
	frames(24,h.foe.dir)
	g.manual=true
	g.cursor=mid
	frames(1)
	# Keep the simulated mouse position instead of reading the desktop cursor.
	g.request_card()
	g.attack_cd=INF
	check(f.burning and f.owner==g.WOLF and g.free_build.casts==1,"real wolf E ignites without firing")
	key(KEY_Q)
	check(g.current()==g.CROW and g.card_cd<=0 and g.other_card_cd>0,"independent E cooldowns")
	g.manual=false
	if not wait_live(): return
	frames(25)
	await snap("br_wall")
	restart()
	if not wait_trap(): return
	frames(82)
	check(g.hp==7 and g.last_hit=="荆棘封路" and h.snare==0,"uncut trap hits once")

func stag():
	await camp_for(2)
	restart()
	key(KEY_Q)
	if not wait_trap(): return
	var at=g.hero
	frames(31,h.foe.dir)
	g.manual=true
	g.cursor=at
	g.attack_cd=0
	frames(1)
	check(f.opened and f.owner==g.STAG and f.partner==g.CROW,"aimed staff opens path")
	g.manual=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/briar-"+DisplayServer.get_name()+".dat"
	await fox()
	await archer()
	await fire()
	await stag()
	print("briar play failures: ",errors)
	quit(int(errors>0))
