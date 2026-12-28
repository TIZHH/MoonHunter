extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=195):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func aim(p):
	g.manual=true
	g.cursor=p
	g.choose_aim()

func natural():
	g.new_hunt()
	g.hunt_seed=12301
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth before crossing")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	previous_road()
	check(g.span_selected and g.free_road_name()=="悬桥渡口","route from wire")
	await snap("rb123_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.span_selected,"resume")
	key(KEY_ENTER)
	if not reach("warn"): return
	frames(8)
	await snap("rb123_warn")
	check(k.can_cast(g) and g.next_card()==g.WIND,"wind snaps to endangered panel")
	key(KEY_E)
	print("caught ",k.held.size()," count ",k.count(g)," hp ",g.hp)
	check(k.held.size()>=2 and k.wind_owner==g.CROW,"capture two flanking guards")
	frames(34,Vector2.DOWN)
	check(not f.rect.has_point(g.hero) and k.count(g)>0,"step off while enemies stay")
	await snap("rb123_wind")
	key(KEY_Q)
	aim(f.rect.get_center())
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0 and k.can_cast(g),"fresh throw after wind")
	await snap("rb123_aim")
	g.request_card()
	g.manual=false
	print("thrown ",k.thrown," fallen ",k.fallen," hp ",g.hp," phase ",f.phase)
	check(k.thrown and k.fallen>0 and f.phase=="gap" and k.owner==g.FOX and k.partner==g.CROW and g.hp==8,"swap collapse")
	frames(11)
	await snap("rb123_gap")
	g.walking=Vector2.UP
	g.do_dash()
	frames(11)
	print("dash bank ",g.hero," top ",f.rect.position.y," hp ",g.hp)
	check(g.hero.y<f.rect.position.y and f.hits==0 and g.hp==8,"upward dash lands safely across missing planks")
	await snap("rb123_dash")
	if not reach("idle"): return
	await snap("rb123_reset")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and k.held.is_empty() and k.owner<0 and k.fallen==0,"retry clears")
	if not reach("warn"): return
	aim(f.knot)
	check(k.preview(g),"crow can strike from the opening spot")
	await snap("rb123_aim_knot")
	if not reach("saved",48): return
	check(k.owner==g.CROW and k.partner==g.FOX and g.hp==8,"manual arrow protects panel")
	g.manual=false
	frames(7)
	await snap("rb123_saved")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=g.free_build.rules.roads[3].find("span")
	if form>=0: check(g.growth.take(mask,form),"growth form")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=1
	g.elapsed=f.rules.events[0]-0.001
	g.manual=false
	frames(1)
	g.enemies.assign([f.foe])

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func shapes():
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]:
		rig(mask,(mask+1)%4)
		var mob=body(g.CENTER+Vector2(92,38))
		var cutter=f.foe
		aim(f.knot)
		g.attack_cd=0
		check(k.preview(g),"preview "+str(mask))
		if not reach("saved",45): return
		check(k.owner==mask and cutter.hp<cutter.maxhp and mob.hp<500,"counter covers bridge "+str(mask))
		if mask==g.CROW: check(mob.ice>0,"freeze wave")
		if mask==g.WOLF: check(mob.burn>0 and cutter.burn>0,"burn rope")
		if mask==g.STAG: check(cutter.hp<=cutter.maxhp-k.rules.counter-k.rules.conduct,"conduct through pack")
		g.manual=false
		frames(3)
		if mask==g.STAG or mask==g.WOLF: await snap("rb123_cut"+str(mask))
	for form in [g.growth.WIDE,g.growth.FOCUSED]:
		rig(g.CROW,g.FOX,form)
		var edge=body(g.CENTER+Vector2(156,25))
		var cutter=f.foe
		aim(f.knot)
		g.attack_cd=0
		frames(1)
		key(KEY_Q)
		if not reach("saved",24): return
		print("counter form ",form," hp ",cutter.hp," edge ",edge.hp)
		check(k.owner==g.CROW and g.current()==g.FOX and k.form==form,"arrow retains growth")
		check((edge.hp<500)==(form==g.growth.WIDE),"width distinction")
		check(cutter.hp<=cutter.maxhp-k.rules.counter-k.rules.slash-(k.rules.focused if form==g.growth.FOCUSED else 0),"center difference")

func water():
	rig(g.CROW,g.FOX)
	g.subtle=true
	g.hero=g.CENTER+Vector2(0,122)
	var mob=body(g.CENTER)
	var cutter=f.foe
	g.elapsed+=f.left-0.2
	f.tick(g,f.left-0.2)
	await snap("rb123_late")
	if not reach("gap"): return
	check(k.fallen==1 and mob.hp<=0 and g.kills==1 and g.hp==8,"drop catches one")
	var hp=cutter.hp
	for i in 12: body(g.CENTER+Vector2(i*5,16))
	frames(3)
	check(k.fallen==k.rules.limit and g.kills==k.fallen and cutter.hp==hp,"late arrivals capped and single recoil")
	check(not g.enemies.any(func(e):return f.rect.has_point(e.p)),"overflow pushed ashore")
	g.subtle=false
	rig(g.CROW,g.FOX)
	var held=body(g.CENTER+Vector2(155,0))
	g.request_card()
	check(held.has("bridge_hold"),"gust caught")
	aim(f.knot)
	g.attack_cd=0
	if not reach("saved",30): return
	check(k.held.is_empty() and not held.has("bridge_hold") and held.hp>0,"saving bridge releases live enemies")
	rig(g.CROW,g.FOX)
	key(KEY_Q)
	g.hero=g.CENTER+Vector2(0,86)
	aim(g.CENTER)
	g.attack_cd=0
	frames(2)
	check(f.phase=="warn" and not k.preview(g) and k.can_cast(g),"wide swing does not spoil aimed throw")
	aim(f.knot)
	check(k.preview(g),"direct rope aim still works")
	rig(g.FOX,g.CROW)
	check(g.free_build.mains[0]==g.WIND,"first slot wind")
	key(KEY_Q)
	aim(g.CENTER+Vector2(180,0))
	check(not k.can_cast(g),"off-panel throw")
	g.request_card()
	check(f.phase=="warn" and not k.thrown,"ordinary throw does not sink bridge")
	rig(g.CROW,g.FOX)
	key(KEY_Q)
	body(g.CENTER+Vector2(48,0))
	g.request_card()
	check(f.phase=="warn" and not k.thrown and g.hp==8,"auto throw never drops hunter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/rb123-"+DisplayServer.get_name()+".dat"
	f=g.rope_span
	k=g.rigging
	await natural()
	g.save_path=""
	await shapes()
	await water()
	print("rope bridge play failures: ",errors)
	quit(int(errors>0))
