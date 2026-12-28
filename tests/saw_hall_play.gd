extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=185):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=11801
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","normal growth")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-10): previous_road()
	check(g.saw_selected and g.free_road_name()=="旋刃长廊","reverse route")
	await snap("sh118_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.saw_selected,"restore route")
	key(KEY_ENTER)
	check(f.active and not g.dock.active and g.next_card()==g.WIND,"wind + echo")
	if not reach("warn"): return
	frames(30,Vector2.LEFT)
	await snap("sh118_warn")
	frames(31,Vector2.DOWN)
	if not reach("stick"): return
	frames(22)
	await snap("sh118_stick")
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	check(k.preview(g),"manual preview in range")
	await snap("sh118_aim")
	if not reach("returning",60): return
	g.manual=false
	key(KEY_Q)
	frames(13)
	check(k.owner==g.CROW and k.partner==g.FOX and f.hits==0,"natural theft before swap")
	await snap("sh118_return")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and k.owner==-1 and k.hits==0,"retry clears the encounter")

func rig(mask,sub,form=-1,wind=0,blade=false):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=g.free_build.rules.roads[3].find("saw")
	for i in wind: key(KEY_F)
	if blade:
		g.free_build.mains[0]=g.THROW
		key(KEY_F)
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=1
	g.elapsed=1.999
	frames(1)
	g.enemies.assign([f.foe])

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func stuck():
	g.hero=g.CENTER+Vector2.RIGHT*145
	if not reach("stick"): return false
	frames(33)
	g.hero=f.p+f.p.direction_to(f.foe.p)*102
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	return true

func attacks():
	for mask in 4:
		var sub=(mask+1)%4
		var wide=mask%2==1
		rig(mask,sub,g.growth.WIDE if wide else g.growth.FOCUSED)
		if not stuck(): return
		check(k.preview(g),"aim "+str(mask))
		g.attack_cd=0
		frames(1)
		g.manual=false
		g.attack_cd=INF
		if mask==g.CROW: key(KEY_Q)
		if not reach("returning",25): return
		check(k.owner==mask and k.partner==sub and k.method=="普攻","mask snapshot")
		g.shots.clear()
		var centre=f.goal.lerp(f.p,0.5)
		var a=body(centre)
		var b=body(centre+f.p.direction_to(f.goal).orthogonal()*68)
		var thrower=f.foe
		frames(44)
		print("mask ",mask," hits ",k.hits," hp ",a.hp," ",b.hp," thrower ",thrower.hp)
		check(a.hp<500 and k.hits==(2 if wide else 1),"width "+str(mask))
		check(thrower.hp<thrower.maxhp,"thrower contact")

func intercept():
	rig(g.CROW,g.FOX,-1,1)
	if not reach("out"): return
	key(KEY_E)
	if not reach("returning",30): return
	check(g.wind_evo.blocked==1 and k.method=="风盾" and f.hits==0,"shield pays one block")
	await snap("sh118_shield")
	rig(g.CROW,g.FOX,-1,1)
	g.hero=g.CENTER+Vector2.LEFT*150
	if not reach("back",235): return
	g.hero=f.wall.lerp(f.goal,0.66)
	g.subtle=true
	frames(6)
	await snap("sh118_back")
	key(KEY_E)
	if not reach("returning",40): return
	check(k.method=="风盾" and f.hits==0,"shield on diagonal recall")
	g.subtle=false
	rig(g.CROW,g.WOLF,-1,2)
	if not reach("out"): return
	g.manual=true
	g.cursor=f.start+Vector2.LEFT*106
	g.choose_aim()
	g.request_card()
	g.manual=false
	key(KEY_Q)
	if not reach("bend",35): return
	check(k.method=="游龙" and k.owner==g.CROW and g.other_card_cd>0 and g.card_cd<=0,"dragon after swap")
	frames(5)
	await snap("sh118_dragon")
	rig(g.CROW,g.STAG,-1,0,true)
	frames(39)
	var meet=f.start.lerp(f.wall,0.65)
	g.hero=meet+Vector2.RIGHT*112
	g.manual=true
	g.cursor=meet+Vector2.LEFT*112
	g.choose_aim()
	g.request_card()
	g.manual=false
	key(KEY_Q)
	frames(51)
	check(k.owner<0,"windup cannot turn saw")
	if not reach("bend",20): return
	check(k.method=="回刃" and k.owner==g.CROW and k.partner==g.STAG,"actual blade crossing after swap")
	frames(6)
	await snap("sh118_blade")
	for mode in 3:
		rig(g.CROW,g.FOX,-1,0,mode==2)
		if mode==1: g.free_build.mains[0]=g.THROW
		if not stuck(): return
		check(k.can_cast(g)==(mode!=2),"direct E preview "+str(mode))
		g.request_card()
		g.manual=false
		check((k.owner>=0)==(mode!=2),"direct E contact "+str(mode))
		if mode==2:
			frames(57)
			check(k.method=="回刃","delayed contact")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/sh118-"+DisplayServer.get_name()+".dat"
	f=g.saw
	k=g.saw_counter
	await natural()
	g.save_path=""
	await attacks()
	await intercept()
	print("saw hall play failures: ",errors)
	quit(int(errors>0))
