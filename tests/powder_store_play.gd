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
	g.hunt_seed=11701
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for act in 2:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","normal growth")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	previous_road()
	check(g.powder_selected and g.free_road_name()=="火药库","reverse route")
	key(KEY_W)
	check(g.free_build.links[0]==g.SHADE,"choose shade")
	await snap("ps117_shade_menu")
	key(KEY_S)
	await snap("ps117_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.powder_selected and g.free_build.links[0]==g.ECHO,"restore route and echo")
	key(KEY_ENTER)
	check(f.active and not g.alley.active and g.next_card()==g.WIND,"wind + echo")
	if not reach("warn"): return
	frames(17)
	await snap("ps117_warn")
	if not reach("burn"): return
	frames(12)
	check(k.can_cast(g),"wind can reach first barrel")
	await snap("ps117_burn")
	key(KEY_E)
	check(g.free_build.casts==1 and k.blasts==1 and k.next==1 and k.link==g.ECHO,"first barrel + ordinary cast")
	frames(8)
	await snap("ps117_first")
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"independent cooldown")
	frames(20)
	check(k.blasts==1,"echo cannot detonate early")
	frames(5)
	print("echo ",k.blasts," blasts ",k.hits," hits, hp ",g.hp," at ",g.elapsed," timer ",k.wait)
	check(k.blasts==2 and k.next<0 and k.owner==g.CROW and k.partner==g.FOX and g.hp==8,"echo belongs to original pair and spares player")
	await snap("ps117_second")
	frames(60)
	check(f.phase=="idle" and k.blasts==2,"no looping")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and k.owner==-1 and k.blasts==0,"retry clears the encounter")

func rig(mask,sub,form=-1,link=-1,main=-1,lit=true):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=g.free_build.rules.roads[2].find("powder")
	if form>=0: check(g.growth.take(mask,form),"form")
	if link>=0: check(g.free_build.select(0,true,link),"link")
	if main>=0: check(g.free_build.select(0,false,main),"main")
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=1
	g.elapsed=f.rules.events[0]-0.001
	frames(1)
	g.enemies.assign([f.foe])
	return reach("burn",55) if lit else f.phase=="warn"

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func attacks():
	for mask in 4:
		var sub=(mask+1)%4
		var wide=mask%2==1
		if not rig(mask,sub,g.growth.WIDE if wide else g.growth.FOCUSED): return
		var p=f.barrels[0]
		g.hero=p+Vector2.DOWN*107
		var center=body(p+Vector2(-60,-50))
		var side=body(p+Vector2.UP*179)
		var tail=body(p+Vector2(252,0))
		g.manual=true
		g.cursor=p
		g.choose_aim()
		check(k.aim_point(g)==p,"barrel in range "+str(mask))
		if mask==g.CROW: await snap("ps117_aim")
		g.attack_cd=0
		frames(1)
		g.manual=false
		g.attack_cd=INF
		if mask==g.CROW: key(KEY_Q)
		if not reach("claimed",25): return
		check(k.owner==mask and k.partner==sub and k.link<0 and k.blasts==1,"manual contact keeps partner")
		print("shape ",mask," direct ",k.hits," hp center/side/tail ",center.hp," ",side.hp," ",tail.hp)
		# Stag can reach the side probe indirectly from the center.
		var side_damage=500-side.hp
		check(center.hp<500 and (side_damage>=k.rules.damage)==wide and (tail.hp<500)==(not wide),"shape changes victim set "+str(mask))
		match sub:
			g.FOX: check(center.hp<=500-k.rules.damage-k.rules.slash,"fox slash")
			g.WOLF: check(center.burn>0,"wolf fire")
			g.STAG: check(is_equal_approx(side_damage,k.rules.arc),"one relay outside the focused blast")
			g.CROW: check(center.ice>0,"crow freeze")
		k.commit(g)
		check(k.blasts==1 and k.next<0,"no copied manual strike")
		if mask==g.CROW: await snap("ps117_pierce")

func spark_only():
	if not rig(g.CROW,g.WOLF): return
	frames(40)
	g.hero=f.spark+Vector2.DOWN*130
	g.cursor=f.spark
	g.manual=true
	g.choose_aim()
	check(k.aim_point(g)==f.spark,"perpendicular shot targets the moving spark")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	if not reach("claimed",20): return
	check(k.blasts==1 and k.first==0,"spark-only hit seizes first barrel")

func ignition():
	if not rig(g.FOX,g.CROW,-1,g.FIRE,g.THROW): return
	var p=f.barrels[0]
	g.hero+=Vector2.DOWN*116
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*100
	check(not k.can_cast(g),"throw cannot seize from a missed landing")
	g.cursor=p
	g.choose_aim()
	check(k.can_cast(g),"throw reaches barrel")
	var line=body(f.barrels[1]+Vector2.LEFT*26)
	var outside=body(f.barrels[1]+Vector2(-45,-105))
	g.request_card()
	g.manual=false
	check(line.burn>0 and line.hp==500-k.rules.scorch and outside.hp==500,"fire travels along the fuse beyond the blast")
	check(k.blasts==1 and g.elements_tool.fire_owner==g.FOX,"fire keeps regular trail")
	frames(6)
	await snap("ps117_fire")
	if not rig(g.FOX,g.CROW,-1,g.FIRE,g.BAIT,false): return
	g.hero=f.barrels[0]+Vector2(82,-78)
	frames(22)
	key(KEY_E)
	key(KEY_Q)
	frames(34,Vector2.DOWN)
	print("trail phase ",f.phase," link ",k.link," owner ",k.owner," stamps ",g.elements_tool.trail_count)
	check(g.current()==g.CROW and k.blasts==1 and k.owner==g.FOX and k.link==g.FIRE,"moving fire trail cuts the fuse after Q")

func trap():
	for early in [true,false]:
		if not rig(g.CROW,g.WOLF,-1,g.SHADE,g.WIND): return
		var p=f.barrels[0]
		var victim=body(p+Vector2(166,128))
		key(KEY_E)
		check(k.held==1 and victim.p.distance_to(p)<k.radius and k.next==0 and k.blasts==0,"shade pulls but waits")
		var rat=f.foe
		if rat!=null: g.damage(rat,rat.hp+10,false,g.CROW)
		frames(6)
		await snap("ps117_trap")
		if early:
			g.walking=Vector2.LEFT
			key(KEY_SPACE)
			frames(12,Vector2.LEFT)
			check(k.blasts==1,"dash triggers pincer before timeout")
		else:
			frames(30)
			check(k.blasts==0,"still waiting")
			frames(6)
		check(k.blasts==1 and victim.hp<500 and k.next<0,"trap resolves once after rat death")
		frames(45)
		check(k.blasts==1,"no second trigger")

func late():
	if not rig(g.CROW,g.FOX): return
	g.subtle=true
	frames(126)
	check(f.slot==1 and f.phase=="burn" and f.hits==0,"second barrel threat")
	await snap("ps117_late")
	key(KEY_E)
	frames(33)
	check(k.first==1 and k.blasts==2 and g.hp==8,"last-barrel echo only repeats there")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/ps117-"+DisplayServer.get_name()+".dat"
	f=g.powder
	k=g.kegs
	await natural()
	g.save_path=""
	await attacks()
	spark_only()
	await ignition()
	await trap()
	await late()
	print("powder store play failures: ",errors)
	quit(int(errors>0))
