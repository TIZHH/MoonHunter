extends "res://tests/tide_sail_play.gd"

func natural():
	g.new_hunt()
	g.hunt_seed=10401
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","early growth")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-8): previous_road()
	check(g.maw_selected and g.free_road_name()=="吞月兽巢","fourth road")
	await snap("mm104_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.maw_selected,"restore den")
	key(KEY_ENTER)
	check(f.active and not g.well.active and g.raid.is_empty(),"isolated den")
	frames(122)
	if f.foe==null:
		check(false,"missing first beast")
		return
	g.manual=true
	g.cursor=f.source
	g.choose_aim()
	await snap("mm104_draw")
	key(KEY_E)
	frames(15)
	print("natural E ",g.feast.rescued," left ",f.members.size()," mask ",g.current())
	check(g.card_cd>0 and g.other_card_cd<=0,"E separate cooldown")
	await snap("mm104_wind")
	g.manual=true
	for i in 140:
		if not f.members.is_empty():
			g.cursor=f.members[0].p
			g.choose_aim()
		frames(1)
	check(g.feast.rescued==2 and f.eaten==0 and g.feast.support==g.FOX,"follow the last enemy with piercing arrows")
	print("meal ",f.eaten," state ",f.phase," assist ",g.feast.support)
	await snap("mm104_meal")
	g.manual=false
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and g.feast.support<0 and g.feast.rescued==0,"retry clears feast")

func rig(mask,sub):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=8
	g.free_build.select(0,false,g.WIND)
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=1.999
	frames(1)
	check(f.phase=="draw" and f.members.size()==3,"draw starts")

func deny(sub):
	rig((sub+1)%4,sub)
	check(g.feast.can_pull(g)==2,"two in initial reach")
	key(KEY_E)
	check(g.feast.rescued==2 and f.members.size()==1,"real E takes two")
	var last=f.members[0]
	# Separate rejection from the area damage of the following reserve skill.
	last.hp=500
	last.maxhp=500
	frames(104)
	g.chill(last,3,g.CROW,false)
	check(last.ice>0 and last.has("maw_food"),"ice on a living tracked enemy")
	frames(48)
	check(f.eaten==0 and last.hp>0 and not last.has("maw_food"),"frozen enemy survives meal")
	check(g.feast.support==sub and f.phase=="recover" and f.foe.weak>0,"empty triggers reserve "+str(sub))
	check(g.other_card_cd<=0 and g.free_build.casts==1,"no E spent on support")
	match sub:
		g.CROW: check(f.foe.ice>0,"reserve freeze")
		g.FOX: check(f.foe.hp<f.rules.hp,"reserve slash")
		g.WOLF: check(g.zones.any(func(z):return z.k=="wall" and z.p.distance_to(f.source)<1),"reserve wall")
		g.STAG: check(g.zones.any(func(z):return z.k=="post" and z.p==f.source),"reserve post")
	if sub==g.STAG: await snap("mm104_support")

func dragon():
	rig(g.CROW,g.FOX)
	g.free_build.wind[0]=g.wind_evo.DRAGON
	g.manual=true
	g.cursor=f.source
	g.choose_aim()
	g.request_card()
	check(g.feast.rescued==2,"initial gust")
	frames(32)
	check(g.feast.rescued==3 and f.members.is_empty(),"dragon reaches third enemy once")
	key(KEY_Q)
	g.attack_cd=INF
	frames(120)
	print("dragon ",g.feast.support," food ",f.eaten," ice ",f.foe.ice," immune ",f.foe.immune," hp ",f.foe.hp," main ",g.current())
	check(g.feast.support==g.CROW and f.eaten==0 and f.foe.hp<f.rules.hp,"Q before bite changes reserve")
	g.manual=false

func hot(lethal):
	rig(g.WOLF,g.CROW)
	frames(130)
	g.ignite(f.members[0],0,g.WOLF,false)
	key(KEY_Q)
	g.attack_cd=INF
	frames(14)
	var beast=f.foe
	if lethal: beast.hp=1
	var credit=g.dealt[g.WOLF]
	frames(8)
	check(g.current()==g.CROW and g.dealt[g.WOLF]>credit,"original fire owner after Q")
	if lethal:
		check(f.foe==null and f.phase=="idle" and f.rays.is_empty(),"lethal burn cancels fan")
		return
	check(f.phase=="lock" and f.rays.size()==7 and beast.hp<f.rules.hp,"fire hurts beast but feeds fan")
	await snap("mm104_lock")
	var hp=g.hp
	frames(55,Vector2.UP)
	frames(31)
	await snap("mm104_spit")
	frames(80,Vector2.UP)
	check(g.hp==hp,"dodge locked fan")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/maw104-"+DisplayServer.get_name()+".dat"
	f=g.maw
	await natural()
	g.save_path=""
	for sub in 4: await deny(sub)
	dragon()
	await hot(false)
	await hot(true)
	print("moon maw play failures: ",errors)
	quit(int(errors>0))
