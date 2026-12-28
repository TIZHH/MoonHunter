extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=240):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" time "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=12101
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","first act draft")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-11): previous_road()
	check(g.silent_selected and g.free_road_name()=="静音回廊","hall from reeds")
	await snap("sn121_menu")
	key(KEY_Q)
	await snap("sn121_fox")
	key(KEY_Q)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.silent_selected,"resume route")
	key(KEY_ENTER)
	check(f.active and g.next_card()==g.WIND and not g.reed.active,"wind opener")
	if not reach("listen"): return
	frames(14,Vector2.LEFT)
	check(f.steps>0 and not f.skill and f.noise==g.CENTER,"quiet short step during auto attack")
	await snap("sn121_listen")
	key(KEY_Q)
	g.manual=true
	g.cursor=Vector2(g.hero.x,g.FIELD.position.y)
	g.choose_aim()
	var mark=k.preview(g)
	check(mark==g.cursor and g.next_card()==g.THROW,"select wall by cursor")
	await snap("sn121_preview")
	g.request_card()
	g.manual=false
	frames(45,Vector2.DOWN)
	check(f.method=="远投" and f.noise==mark and f.wall and g.card_cd>0,"throw overrides new footsteps")
	await snap("sn121_throw")
	if not reach("lock"): return
	check(k.owner==g.FOX and k.partner==g.CROW,"thrower leads")
	key(KEY_Q)
	check(g.current()==g.CROW and g.card_cd<=0 and g.other_card_cd>0,"switch without casting")
	await snap("sn121_lock")
	if not reach("pounce"): return
	frames(15)
	await snap("sn121_leap")
	if not reach("stun"): return
	print("natural hp ",g.hp," hound ",f.foe.hp," hits ",k.hits," stop ",f.p)
	check(f.wall and f.hits==0 and f.foe.ice>0 and f.foe.weak>0 and g.hp==8,"lure into wall with reserve crow")
	frames(5)
	await snap("sn121_crash")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and k.owner<0 and k.hits==0 and not f.skill,"retry clears hunt")

func rig(card,mask=0,sub=1,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.advance()
	g.wave=1
	for i in range(g.free_build.rules.roads[1].size()-11): previous_road()
	check(g.free_build.select(0,false,card),"second act kit")
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.manual=false
	g.free_build.picks=2
	g.elapsed=f.rules.events[0]-0.001
	frames(1)
	g.enemies.assign([f.foe])

func body(at):
	var e=g.spawn(0,at)
	e.speed=0
	e.hp=500
	e.maxhp=500
	return e

func use_at(at):
	g.manual=true
	g.cursor=at
	g.choose_aim()
	var shown=k.preview(g)
	g.request_card()
	g.attack_cd=INF
	g.manual=false
	return shown

func group():
	rig(g.WIND)
	var a=body(g.hero+Vector2(135,89))
	var b=body(g.hero+Vector2(135,-89))
	frames(100)
	var mark=use_at(g.hero+Vector2.RIGHT*100)
	check(mark==f.noise and a.p.distance_to(mark)<30 and b.p.distance_to(mark)<30,"wind collects both")
	frames(25,Vector2.UP)
	await snap("sn121_wind")
	if not reach("rest"): return
	check(k.hits==2 and a.hp<440 and b.hp<440 and f.hits==0,"hound sweeps pack once")
	await snap("sn121_pack")
	rig(g.FUSE)
	var victim=body(g.hero+Vector2(212,-33))
	var neighbor=body(victim.p+Vector2.UP*89)
	frames(116)
	check(use_at(victim.p)==victim.p and f.method=="引信" and victim.mark>0,"mark locks actual enemy")
	key(KEY_Q)
	g.attack_cd=INF
	frames(31,Vector2.DOWN)
	if not reach("pounce"): return
	frames(18)
	await snap("sn121_fuse")
	if not reach("rest"): return
	check(k.owner==g.CROW and k.blasts==1 and victim.mark==0 and neighbor.hp<500 and k.hits==1,"crossed fuse detonates once after switch")

func bait():
	for pause in [0,114]:
		rig(g.BAIT)
		frames(pause)
		var mark=use_at(g.hero)
		check(f.noise==mark and g.live_decoy()!=null,"real decoy")
		key(KEY_Q)
		g.attack_cd=INF
		frames(30,Vector2.UP)
		if not reach("pounce"): return
		frames(16)
		print("bait at ",pause," remaining ",g.live_decoy()!=null)
		check(g.live_decoy()!=null and k.endpoint(g)!=f.goal,"bait survives through the preview")
		if pause==0: await snap("sn121_bait")
		frames(15)
		check(f.trapped and f.phase=="stun" and not f.wall and g.live_decoy()==null and k.owner==g.CROW,"bait holds and traps once "+str(pause))
		if pause>0: await snap("sn121_trap")
	rig(g.BAIT)
	frames(120)
	use_at(g.hero)
	key(KEY_SPACE)
	frames(110,Vector2.UP)
	check(g.live_decoy()==null and not f.trapped,"dash bursts lure before contact")

func builds():
	var wide_hp=0.0
	for shape in [g.growth.WIDE,g.growth.FOCUSED]:
		rig(g.THROW,g.WOLF,g.FOX,shape)
		var aim=Vector2(g.hero.x,g.FIELD.position.y)
		var goal=f.project(g,aim)
		var mid=f.start.lerp(goal,0.32)
		var dog=f.foe
		var centre=body(mid)
		var offset=body(mid+f.start.direction_to(goal).orthogonal()*61)
		frames(87)
		var mark=use_at(aim)
		key(KEY_Q)
		g.attack_cd=INF
		check(f.noise==mark and f.wall,"diagonal forecast")
		if not reach("lock"): return
		var end=f.goal
		use_at(g.hero+Vector2.DOWN*200)
		check(f.goal==end and f.noise==mark,"second E after lock does not reroute")
		if not reach("stun"): return
		print("form ",shape," dog ",dog.hp," enemies ",centre.hp," ",offset.hp)
		check(k.form==shape and k.owner==g.WOLF and k.partner==g.FOX,"retain pre-swap shooter")
		check(centre.hp==500-k.rules.damage and (offset.hp<500)==(shape==g.growth.WIDE),"shape changes sweep")
		# Both runs also cross the wolf's fire wall. Compare the exact delta
		# without treating the wall's own damage as a second landing.
		if shape==g.growth.WIDE:
			wide_hp=dog.hp
			check(wide_hp<=dog.maxhp-k.rules.impact-k.rules.slash,"wall and reserve attack")
		else: check(is_equal_approx(wide_hp-dog.hp,k.rules.focused),"focused wall strike")
		var hp=dog.hp
		k.land(g)
		check(dog.hp==hp and dog.weak>0 and k.hits==(2 if shape==g.growth.WIDE else 1),"no double landing")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/sn121-"+DisplayServer.get_name()+".dat"
	f=g.silent
	k=g.howl
	await natural()
	g.save_path=""
	await group()
	await bait()
	builds()
	print("silent hall play failures: ",errors)
	quit(int(errors>0))
