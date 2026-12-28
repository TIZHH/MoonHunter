extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=210):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func aim(i):
	g.manual=true
	g.cursor=f.spots[i]
	g.choose_aim()

func natural():
	g.new_hunt()
	g.hunt_seed=12401
	previous_road()
	check(g.plumes_selected and g.free_road_name()=="落羽坡","opening hill")
	await snap("fh124_menu")
	key(KEY_ENTER)
	check(f.active and g.deck.is_empty() and g.other_deck.is_empty() and g.next_card()<0,"bare opening")
	if not reach("warn"): return
	frames(4)
	await snap("fh124_warn")
	aim(1)
	check(k.preview(g)==1 and k.extra(g)==1,"center ready")
	for i in 46:
		if f.taken[1]: break
		frames(1)
	g.manual=false
	check(f.taken==[false,true,false] and k.remaining(g)==0 and k.extra(g)!=1,"center made safe")
	frames(12)
	await snap("fh124_take")
	if not reach("sweep"): return
	frames(26)
	await snap("fh124_first")
	frames(17)
	await snap("fh124_reply")
	print("natural hp ",g.hp," foe ",f.foe.hp if f.foe else 0," counters ",k.triggers," kills ",g.kills)
	check(k.triggers==1 and k.owners[1]==g.CROW and k.partner(1)==g.FOX and g.card_cd<=0 and g.current()==g.CROW,"reserve responds without E or swap")
	frames(46)
	check(f.hits==0 and g.hp==8,"stand in stolen lane")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and k.attacks==0 and k.owners==[-1,-1,-1],"retry clears")
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","first growth")
	key(KEY_1)
	check(g.growth.WIDE in g.growth.owned[g.CROW],"wide first perk")

func rig(mask,sub,form=-1,index=0):
	g.new_hunt()
	g.pair=[mask,sub]
	previous_road()
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.manual=false
	g.free_build.picks=2
	f.index=index
	g.elapsed=f.rules.events[index]-0.001
	frames(1)
	g.enemies.assign([f.foe])

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func shoot(i,swap=false):
	aim(i)
	check(k.preview(g)==i,"manual preview "+str(i))
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if swap: key(KEY_Q)
	g.manual=false
	frames(19)
	check(f.taken[i],"actual feather contact "+str(i))

func combos():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub)
		shoot(1)
		if not reach("sweep"): return
		var p=f.spots[1]
		var target=body(p+f.dir*188)
		var side=body(p+Vector2(24,68))
		frames(46)
		check(k.triggers==1 and k.owners[1]==mask and k.partner(1)==sub and g.hp==8,"primary + reserve "+str(mask))
		print("mask ",mask," target ",target.hp," side ",side.hp," hawk ",f.foe.hp if f.foe else 0)
		match mask:
			g.CROW: check(target.ice>0 and target.p.distance_to(p)<65 and side.ice>0,"fox pulls into frost ring")
			g.FOX: check(target.burn>0 and target.hp<500-k.rules.sweep and g.fire_crossing(p,p)!=null,"slash through fire road")
			g.WOLF: check(target.burn>0 and side.hp<500,"wolf lane and reserve lightning")
			g.STAG: check(side.ice>0 and target.ice>0 and side.hp<500 and target.hp<500,"crow freezes before chain")
		await snap("fh124_combo"+str(mask))
		var old=k.triggers
		k.trigger(g,1)
		check(k.triggers==old,"no repeat")

func fire_and_storm():
	for mask in [g.WOLF,g.STAG]:
		rig(mask,g.WOLF if mask==g.STAG else g.STAG)
		shoot(1)
		if not reach("sweep"): return
		var p=f.spots[1]
		var a=body(p+f.dir*52+Vector2.UP*89)
		var b=body(p+f.dir*222+Vector2.UP*88)
		var c=body(p+f.dir*294+Vector2.DOWN*82)
		frames(44)
		await snap("fh124_storm"+str(mask))
		print("storm ",mask," hp ",a.hp," ",b.hp," ",c.hp," burn ",b.burn)
		if mask==g.WOLF:
			check(a.hp<500 and b.hp<500 and c.hp==500 and b.burn==0,"fire path releases two side arcs")
			aim(1)
			g.attack_cd=0
			frames(1)
			check(g.shots.any(func(s):return s.mask==g.WOLF and s.heated),"lane ignites passing pellets")
			g.manual=false
		else:
			check(a.burn>0 and b.burn>0 and c.burn>0 and c.hp<500,"wolf reserve spreads fire over chained targets")
	rig(g.FOX,g.CROW,g.growth.WIDE)
	aim(1)
	g.attack_cd=0
	frames(38)
	check(k.attacks==1 and k.remaining(g)==1,"wide swing does not take next feather while holding the first")
	aim(0)
	frames(22)
	check(k.attacks==2 and k.remaining(g)==0,"retarget for the second capture")
	g.manual=false

func growth():
	rig(g.CROW,g.FOX,g.growth.WIDE,1)
	shoot(1)
	shoot(2)
	check(k.remaining(g)==0 and k.extra(g)==0,"two shots and closest E")
	key(KEY_E)
	g.attack_cd=INF
	check(k.skill==0 and f.taken==[true,true,true] and g.card_cd>0,"three separate captures")
	await snap("fh124_all")
	if not reach("rest"): return
	check(k.triggers==3 and f.hits==0 and f.spent==[true,true,true],"all three converted")
	rig(g.WOLF,g.STAG,g.growth.FOCUSED)
	shoot(1,true)
	check(k.owners[1]==g.WOLF and g.current()==g.STAG and k.remaining(g)==0,"in-flight owner")
	var bird=f.foe
	var before=bird.hp
	if not reach("sweep"): return
	frames(41)
	check(before-bird.hp>=k.rules.damage+k.rules.focused-0.01,"focused knock")
	rig(g.CROW,g.FOX)
	aim(1)
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	key(KEY_Q)
	check(k.extra(g)==1 and g.card_cd<=0,"swap only")
	key(KEY_E)
	g.attack_cd=INF
	frames(16)
	check(k.owners[1]==g.FOX and k.attacks==0 and k.remaining(g)==1 and g.other_card_cd<=0,"E beats arrow to same feather")
	shoot(0)
	check(f.taken==[true,true,false],"another manual capture")
	rig(g.CROW,g.FOX)
	g.subtle=true
	g.hero=g.CENTER+Vector2.DOWN*50
	g.attack_cd=0
	if not reach("sweep"): return
	frames(52)
	await snap("fh124_gap")
	frames(35)
	check(k.triggers==0 and g.hp==8 and f.hits==0,"auto ignores feathers, dodge in gap")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/fh124-"+DisplayServer.get_name()+".dat"
	f=g.plumes
	k=g.pluck
	await natural()
	g.save_path=""
	await combos()
	await growth()
	await fire_and_storm()
	print("feather hill play failures: ",errors)
	quit(int(errors>0))
