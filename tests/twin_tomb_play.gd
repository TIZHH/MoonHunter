extends "res://tests/tide_sail_play.gd"

var s

func reach(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" got "+f.phase+" time "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=11401
	for i in range(g.free_build.rules.roads[0].size()-8): previous_road()
	check(g.tomb_selected and g.free_road_name()=="双生冢","first act reverse")
	await snap("tt114_menu")
	key(KEY_ENTER)
	check(f.active and g.deck.is_empty() and g.other_deck.is_empty() and g.next_card()<0,"bare opening")
	if not reach("pair"): return
	frames(9)
	check(s.can_cast(g),"pair in pull range")
	await snap("tt114_pair")
	var beasts=f.members.duplicate()
	key(KEY_E)
	check(g.card_cd>0 and g.other_card_cd<=0,"unmodified bare skill cost")
	frames(5)
	await snap("tt114_gather")
	print("opening hp ",beasts[0].hp," ",beasts[1].hp," separation ",beasts[0].p.distance_to(beasts[1].p))
	check(beasts[0].ice>0 and beasts[1].ice>0,"crow entry freezes both")
	g.manual=true
	for i in 200:
		if f.clears>0 or f.phase=="spent": break
		var other=f.members[1-f.down_slot] if f.phase=="down" else f.members[1]
		if other!=null: g.cursor=other.p
		frames(1)
	g.manual=false
	print("clear ",f.clears," phase ",f.phase," time ",g.elapsed," hp ",g.hp," owner ",s.owner," partner ",s.partner," hits ",s.hits)
	check(f.clears==1 and s.flash>0 and not s.pending,"first unupgraded double kill")
	await snap("tt114_sweep")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and f.active and s.owner==-1 and not s.pending,"fresh retry")
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","nine second draft")
	key(KEY_2)
	check(g.growth.FOCUSED in g.growth.owned[g.CROW],"focused upgrade")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.roads[0]=8
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.manual=false
	g.attack_cd=INF
	g.free_build.picks=2
	g.elapsed=1.999
	frames(1)
	check(f.phase=="pair" and not s.pending,"new pair")

func entries():
	for mask in 4:
		rig(mask,(mask+1)%4)
		var original=f.members.duplicate()
		g.manual=true
		g.cursor=g.hero+Vector2.LEFT*200
		g.choose_aim()
		check(not s.can_cast(g),"wrong aim not eligible")
		g.cursor=original[0].p
		g.choose_aim()
		check(s.can_cast(g),"directed gather "+str(mask))
		g.request_card()
		g.manual=false
		g.attack_cd=INF
		frames(1)
		var x=original[0]
		var y=original[1]
		print("skill ",mask," hp ",x.hp," ",y.hp)
		check(x.hp<x.maxhp and y.hp<y.maxhp,"both caught by mask skill "+str(mask))
		if mask==g.WOLF: check(x.burn>0 and y.burn>0,"fire wall")
		if mask==g.STAG: check(g.zones.any(func(z):return z.k=="post"),"lightning post")
		key(KEY_Q)
		check(g.card_cd<=0 and g.other_card_cd>0 and f.phase=="pair","Q keeps separate cooldowns")
		g.attack_cd=INF
		frames(4,Vector2.LEFT)
		check(g.hp==8,"safe gathering")

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=e.hp
	e.speed=0
	return e

func finish(e,mask):
	g.damage(e,e.hp+1,false,mask)

func partners():
	for mask in 4:
		var sub=(mask+1)%4
		var form=g.growth.WIDE if mask%2 else g.growth.FOCUSED
		rig(mask,sub,form)
		var x=f.members[0]
		var y=f.members[1]
		x.p=g.CENTER+Vector2(-120,-100)
		y.p=g.CENTER+Vector2(120,-100)
		y.speed=0
		finish(x,mask)
		var line=s.preview(g)
		check(line.size()==3 and s.can_cast(g),"down guide")
		var wide=form==g.growth.WIDE
		var span=s.rules.reach if wide else s.rules.long_reach
		check(is_equal_approx(line[0].distance_to(x.p),span),"range derives from attack")
		var p=x.p+Vector2(65,0)
		var e=target(p)
		var flank=target(p+Vector2.DOWN*92)
		# The wide capsule includes its round end and the enemy radius.
		var far_end=target(y.p+Vector2.RIGHT*355)
		var outside=target(p+Vector2.DOWN*280)
		if mask==g.CROW:
			g.subtle=true
			await snap("tt114_down")
			g.subtle=false
		finish(y,mask)
		check(s.pending and s.owner==mask and s.partner==sub,"finisher captured")
		key(KEY_Q)
		g.attack_cd=INF
		frames(1)
		check(not s.pending and s.owner==mask and g.current()==sub,"swap does not change the sweep")
		check(s.a==line[0] and s.b==line[1] and s.width==line[2],"guide and result agree")
		check(s.hits==2 and outside.hp==500,"only the two inside")
		check((flank.hp<500)==wide or sub==g.STAG,"wide sweep")
		check((far_end.hp<500)==(not wide),"focused sweep")
		match sub:
			g.FOX: check(e.hp<500-s.rules.damage,"slash")
			g.CROW: check(e.ice>0,"freeze")
			g.WOLF: check(e.burn>0,"fire")
			g.STAG: check(flank.hp<500,"lightning outside lane")
		var hp=e.hp
		s.resolve(g)
		check(e.hp==hp,"no second sweep")
		frames(4)
		await snap("tt114_sub"+str(sub))

func revive():
	rig(g.FOX,g.CROW)
	var x=f.members[0]
	var y=f.members[1]
	y.speed=0
	finish(x,g.FOX)
	frames(58)
	await snap("tt114_ghost")
	frames(65)
	await snap("tt114_urgent")
	if not reach("spent"): return
	check(f.revived and f.members[0].hp==f.rules.copy_hp,"single revive with reduced hp")
	frames(10)
	await snap("tt114_spent")
	rig(g.CROW,g.WOLF)
	x=f.members[1]
	y=f.members[0]
	finish(x,g.CROW)
	var gap=y.p.distance_to(f.ghost)
	check(s.can_cast(g),"lone survivor in range")
	key(KEY_E)
	check(y.p.distance_to(f.ghost)<gap and f.phase=="down","move survivor to the ghost")
	await snap("tt114_pull")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/tomb114-"+DisplayServer.get_name()+".dat"
	f=g.tomb
	s=g.soul
	await natural()
	g.save_path=""
	entries()
	await partners()
	await revive()
	print("twin tomb play failures: ",errors)
	quit(int(errors>0))
