extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=230):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" time "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=12001
	for i in range(g.free_build.rules.roads[0].size()-9): previous_road()
	check(g.eclipse_selected and g.free_road_name()=="月蚀庭","reverse route to eclipse court")
	await snap("ec120_menu")
	key(KEY_ENTER)
	check(f.active and g.deck.is_empty() and g.other_deck.is_empty() and g.next_card()<0,"no cards")
	if not reach("warn"): return
	frames(6)
	await snap("ec120_warn")
	frames(28,Vector2.UP)
	check(f.cover(g,g.hero)!=null and k.can_cast(g),"walk behind stone")
	await snap("ec120_stone")
	if not reach("sweep"): return
	frames(61)
	print("approach ",g.hero," time ",g.elapsed," hp ",g.hp," phase ",f.phase," foes ",g.enemies.size())
	await snap("ec120_beam")
	frames(13)
	check(k.method=="折光" and k.owner==g.CROW and k.partner==g.FOX and f.sheltered and f.hits==0 and g.card_cd<=0,"counter without E")
	await snap("ec120_counter")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and k.owner<0,"retry at entrance")
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","draft before next sweep")
	key(KEY_2)
	check(g.growth.FOCUSED in g.growth.owned[g.CROW],"focused upgrade")

func rig(mask,sub,form=-1,index=0):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in range(g.free_build.rules.roads[0].size()-9): previous_road()
	if form>=0: check(g.growth.take(mask,form),"form")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.manual=false
	g.free_build.picks=2
	f.index=index
	g.elapsed=f.rules.events[index]-0.001
	frames(1)
	check(f.phase=="warn" and f.foe!=null,"fixture")

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func wings():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub)
		g.hero=f.p+Vector2(103,0)
		g.manual=true
		g.cursor=f.p
		g.choose_aim()
		check(not k.flank(g) and not k.preview(g) and k.can_cast(g),"front is only vulnerable to close E")
		g.attack_cd=0
		frames(1)
		g.attack_cd=INF
		frames(16)
		check(k.owner<0,"frontal hit doesn't interrupt")
		g.hero=f.p+Vector2(23,92)
		g.choose_aim()
		check(k.flank(g) and k.preview(g),"flank preview "+str(mask))
		if mask==g.FOX: await snap("ec120_flank")
		g.attack_cd=0
		frames(1)
		g.attack_cd=INF
		g.manual=false
		if mask in [g.CROW,g.WOLF]: key(KEY_Q)
		frames(14)
		print("wing ",mask," owner ",k.owner," phase ",f.phase," hp ",g.hp)
		check(k.owner==mask and k.partner==sub and k.method=="侧击" and f.phase in ["rest","idle"],"real weapon contact "+str(mask))

func entries():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub,-1,mask)
		g.hero=f.statues[0]+f.dir*145
		frames(6)
		var caster=f.foe
		check(k.can_cast(g),"cast from stone "+str(mask))
		if mask==g.STAG: await snap("ec120_vertical")
		key(KEY_E)
		g.attack_cd=INF
		check(k.method=="影袭" and g.card_cd>0 and f.phase=="rest","interrupted with one E")
		check(k.owner==mask and k.partner==sub and not f.checked,"mask "+str(mask))
		match mask:
			g.CROW: check(caster.ice>0,"extra frost at source")
			g.FOX: check(caster.hp<f.rules.hp-k.rules.damage-k.rules.interrupt-15,"extra spin at source")
			g.WOLF: check(g.zones.filter(func(z):return z.k=="wall").size()==2,"two walls")
			g.STAG: check(g.zones.filter(func(z):return z.k=="post").size()==2,"two posts")
		key(KEY_Q)
		check(g.other_card_cd>0 and g.card_cd<=0 and not k.can_cast(g),"swap cannot repeat")
		frames(4)
		if mask==g.WOLF: await snap("ec120_wall")
		if mask==g.STAG: await snap("ec120_post")
	rig(g.CROW,g.FOX)
	key(KEY_E)
	check(k.owner<0 and g.card_cd>0 and f.phase=="warn","no global E")
	rig(g.CROW,g.FOX)
	g.hero=f.p+f.dir*150
	key(KEY_E)
	check(k.method=="近身破光" and f.phase=="rest","front close E")

func cover():
	for form in [g.growth.FOCUSED,g.growth.WIDE]:
		rig(g.CROW,g.FOX,form)
		g.hero=f.statues[0]+f.dir*180
		var crease=body(f.statues[0])
		var edge=body(f.statues[0]+Vector2(80,59))
		var caster=f.foe
		if not reach("sweep"): return
		frames(94)
		print("shadow form ",form," hp ",caster.hp," edge ",edge.hp," hits ",k.hits)
		check(crease.hp==500-k.rules.damage-k.rules.slash,"one hit on the joint")
		check((edge.hp<500)==(form==g.growth.WIDE),"path width")
		check(is_equal_approx(caster.hp,f.rules.hp-k.rules.damage-k.rules.reflection-k.rules.slash-(k.rules.focused if form==g.growth.FOCUSED else 0)),"focused damage")
	rig(g.CROW,g.WOLF)
	if not reach("sweep"): return
	frames(24)
	var e=body(g.hero+Vector2(-147,33))
	check(f.cover(g,g.hero)==null and not k.can_cast(g),"ordinary shadow too narrow")
	key(KEY_E)
	g.attack_cd=INF
	check(e.ice>0 and f.cover(g,g.hero)==e.p and k.owner<0,"frost widens the blocker")
	g.subtle=true
	frames(36)
	await snap("ec120_ice")
	frames(14)
	check(f.sheltered and f.blocker==e.p and k.method=="折光" and f.hits==0,"borrowed ice shield")
	await snap("ec120_react")
	g.subtle=false

func crystals():
	rig(g.CROW,g.FOX)
	if not reach("sweep"): return
	frames(16)
	# Ordinary 32 HP pursuit enemy. The next real arrow finishes it.
	var e=g.spawn(0,g.hero+Vector2(-155,31))
	check(not k.can_cast(g),"cannot use the ordinary shadow")
	key(KEY_E)
	g.manual=true
	g.cursor=e.p
	frames(28)
	g.manual=false
	check(e.hp<=0 and f.crystals.size()==1 and f.cover(g,g.hero)==e.p,"ice pillar outlives the killed enemy")
	await snap("ec120_crystal")
	key(KEY_Q)
	frames(36)
	check(f.sheltered and k.method=="折光" and k.owner==g.FOX and k.partner==g.CROW and g.hp==8,"crystal survives swap and returns light")
	check(reach("idle") and f.crystals.is_empty(),"clear ice between waves")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/ec120-"+DisplayServer.get_name()+".dat"
	f=g.eclipse
	k=g.eclipse_reply
	await natural()
	g.save_path=""
	await wings()
	await entries()
	await cover()
	await crystals()
	print("eclipse court play failures: ",errors)
	quit(int(errors>0))
