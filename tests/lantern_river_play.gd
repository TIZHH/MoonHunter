extends "res://tests/tide_sail_play.gd"

var l

func natural():
	g.new_hunt()
	g.hunt_seed=10501
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","early growth")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-8): previous_road()
	check(g.river_selected and g.free_road_name()=="浮灯河","reverse from reeds")
	await snap("lr105_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.river_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and g.raid.is_empty() and not g.shoal.active,"river in isolation")
	frames(143)
	await snap("lr105_path")
	frames(57)
	await snap("lr105_aim")
	frames(16)
	check(f.blocks==1 and l.stock==1,"first catch")
	await snap("lr105_flash")
	frames(17,Vector2.DOWN)
	await snap("lr105_stock")
	frames(43)
	check(f.blocks==2 and l.stock==2,"second catch")
	frames(17,Vector2.DOWN)
	await snap("lr105_two")
	frames(43)
	print("three catches ",f.blocks," health ",g.hp," arrow count ",l.returned," reserve ",l.partner," archer ",f.foe.hp if f.foe!=null else 0)
	check(l.returned==3 and l.releases==1 and l.partner==g.FOX and g.card_cd<=0 and g.other_card_cd<=0,"auto counter without E costs")
	frames(2)
	await snap("lr105_three")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and l.stock==0 and l.returned==0,"reload resets boat")

func rig(mask,sub,form=-1,card=0):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=8
	g.free_build.select(0,false,card)
	if form>=0: check(g.growth.take(mask,form),"growth")
	g.launch_wave()
	g.free_build.picks=2
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=f.rules.events[0]-0.001
	g.manual=false
	frames(95)
	check(f.shots==1 and l.stock==1 and f.blocks==1,"loaded boat")

func aimed_shot(mask,form):
	rig(mask,(mask+1)%4,form)
	g.manual=true
	g.cursor=f.boat
	g.choose_aim()
	var who=str([mask,form])
	check(l.aimed(g),"in boat range "+who)
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if mask in [g.CROW,g.WOLF]:
		check(l.stock==1,"projectile must arrive "+who)
		key(KEY_Q)
		g.attack_cd=INF
	g.manual=false
	frames(20)
	check(l.releases==1 and l.stock==0 and l.owner==mask and l.partner<0 and f.foe.hp<f.rules.hp,"one release per volley "+who)
	check(g.card_cd<=0 and g.other_card_cd<=0,"no E consumed")

func skills(sub,card):
	rig((sub+1)%4,sub,-1,card)
	var side=g.spawn(0,g.hero+Vector2(-260,120))
	var lane=g.spawn(0,g.hero+Vector2(-325,0))
	for e in [side,lane]:
		e.hp=500
		e.maxhp=500
	if sub==g.FOX: g.projectile(g.hero+Vector2(-270,0),Vector2.RIGHT*60)
	key(KEY_E)
	check(l.releases==1 and l.stock==0 and l.partner==sub and l.swept==1,"E launches with partner "+str(sub))
	check(g.card_cd>0 and g.other_card_cd<=0 and g.free_build.casts==1,"cost exactly one E")
	check(f.foe.hp<f.rules.hp and lane.hp<500,"lane hits archer and the enemy behind us")
	match sub:
		g.CROW: check(lane.ice>0 and f.foe.ice>0,"freeze whole lane")
		g.FOX: check(g.shots.is_empty() and g.parries>0,"intercept incoming round")
		g.WOLF:
			check(g.fire_crossing(g.hero+Vector2.UP*60,g.hero+Vector2.DOWN*60)!=null,"fire crossing available to later projectiles")
			frames(3)
			check(lane.burn>0,"wall ignites")
			await snap("lr105_fire")
		g.STAG: check(l.jumps==1 and side.hp<500,"branching hits off-lane enemy")
	frames(12)
	check(l.releases==1,"no repeated release")

func frozen():
	rig(g.FOX,g.CROW)
	key(KEY_E)
	g.attack_cd=INF
	check(f.sealed and l.stock==0,"reserve ice arms the string")
	frames(23,Vector2.UP)
	check(not f.covered(g.hero) and f.sealed,"can leave the safe strip")
	await snap("lr105_ice")
	frames(39)
	check(not f.sealed and f.shots==2 and f.blocks==1 and l.stock==1 and g.hp==8 and f.sweep_flash==0,"frozen rain falls on the boat")
	frames(60)
	check(g.hp==7 and f.shots==3 and l.stock==1,"only one frozen volley")

func full_chain():
	rig(g.STAG,g.CROW)
	frames(17,Vector2.DOWN)
	frames(43)
	check(l.stock==2 and f.blocks==2,"two arrows before Q")
	key(KEY_Q)
	g.attack_cd=INF
	frames(17,Vector2.DOWN)
	var mobs=[]
	for i in 4:
		var e=g.spawn(0,f.end_pos+Vector2((i-1.5)*110,-175))
		e.hp=400
		e.speed=0
		mobs.append(e)
	frames(43)
	check(l.stock==0 and l.partner==g.STAG and l.jumps==3 and l.owner==g.CROW,"Q selects reserve before third shot")
	check(mobs.filter(func(e):return e.hp<400).size()==3,"one distinct arc per arrow")
	frames(3)
	await snap("lr105_chain")

func partial():
	rig(g.CROW,g.STAG)
	g.subtle=true
	frames(47)
	check(f.phase=="drift" and f.covered(g.hero) and f.until_shot()<0.3 and not f.end_pos.is_equal_approx(f.boat),"approaching second volley")
	await snap("lr105_warn")
	frames(74)
	check(f.phase=="open" and l.stock==1 and g.hp<8,"stationary hunter loses cover")
	g.manual=true
	g.cursor=f.boat
	g.choose_aim()
	await snap("lr105_open")
	g.attack_cd=0
	frames(18)
	check(l.releases==1 and l.returned==1 and f.foe.hp<f.rules.hp,"partial return after last volley")
	g.manual=false
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/river105-"+DisplayServer.get_name()+".dat"
	f=g.river
	l=g.lantern
	await natural()
	g.save_path=""
	for mask in 4:
		for form in [-1,g.growth.WIDE,g.growth.FOCUSED]:
			aimed_shot(mask,form)
		await skills(mask,g.WIND if mask%2==0 else g.THROW)
	await frozen()
	await full_chain()
	await partial()
	print("lantern river play failures: ",errors)
	quit(int(errors>0))
