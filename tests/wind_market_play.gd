extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=250):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" time "+str(g.elapsed))
	return false

func aim(at):
	g.manual=true
	g.cursor=at
	g.choose_aim()

func natural():
	g.new_hunt()
	g.hunt_seed=12501
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","first act draft")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	previous_road()
	check(g.market_selected and g.free_road_name()=="风灯集","market from reeds")
	await snap("wm125_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.market_selected,"resume market")
	key(KEY_ENTER)
	check(f.active and g.next_card()==g.WIND and not g.reed.active,"wind opener")
	if not reach("warn"): return
	await snap("wm125_warn")
	if not reach("run"): return
	frames(14)
	key(KEY_Q)
	aim(f.p)
	check(k.can_cast(g) and g.next_card()==g.THROW and not k.flying,"throw preview")
	await snap("wm125_run")
	g.request_card()
	g.manual=false
	frames(29,Vector2.RIGHT)
	check(k.flying and k.owner==g.FOX and k.partner==g.CROW,"toss returns light")
	await snap("wm125_flight")
	frames(36)
	check(k.relay and not k.flying and f.hits==0,"walk to the second lamp")
	await snap("wm125_relay")
	frames(12)
	key(KEY_Q)
	check(g.current()==g.CROW and g.card_cd<=0 and g.other_card_cd>0,"independent cooldown")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and k.owner<0 and not k.relay,"retry clears lamp")

func rig(mask,sub,card,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.advance()
	g.wave=1
	previous_road()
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

func weapons():
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]:
		var sub=(mask+1)%4
		rig(mask,sub,g.WIND)
		if not reach("run"): return
		frames(44)
		g.hero=f.p+Vector2.RIGHT*76
		aim(f.p)
		g.attack_cd=0
		frames(1)
		g.attack_cd=INF
		g.manual=false
		key(KEY_Q)
		frames(16)
		check(k.flying and k.owner==mask and k.partner==sub and g.current()==sub,"manual attack and swap "+str(mask))
		var e=body(g.CENTER)
		g.hero=f.lamps[1]
		frames(64)
		check(k.relay and k.links==1 and e.hp<500,"relay contact "+str(mask))
		if sub==g.CROW: check(e.ice>0,"reserve freeze")

func builds():
	for form in [g.growth.FOCUSED,g.growth.WIDE]:
		rig(g.FOX,g.CROW,g.WIND,form)
		if not reach("run"): return
		frames(66)
		g.hero=f.p+Vector2.UP*80
		var thief=f.foe
		g.request_card()
		var d=k.start.direction_to(k.goal)
		var e=body(k.start.lerp(k.goal,0.5)+d.orthogonal()*64)
		frames(65)
		check(not k.relay and k.owner==g.FOX and thief.hp<thief.maxhp,"near wind")
		check((k.hits==1 and e.hp<500) if form==g.growth.WIDE else k.hits==0,"sweep width")

func return_strike():
	rig(g.CROW,g.FOX,g.WIND)
	if not reach("run"): return
	frames(30)
	var thief=f.foe
	g.hero=f.p+Vector2.RIGHT*60
	g.request_card()
	g.hero=f.lamps[1]
	frames(55)
	var before=thief.hp
	frames(10)
	check(before>0 and thief.hp<before and k.relay and k.links==0 and "回击" in k.notice,"empty lane hits thief")

func bait():
	rig(g.STAG,g.WOLF,g.BAIT)
	g.hero=f.p+Vector2.RIGHT*44
	aim(f.path[0].lerp(f.path[1],0.38))
	check(k.can_cast(g),"bait on route")
	g.request_card()
	g.manual=false
	key(KEY_Q)
	if not reach("safe"): return
	check(k.flying and k.owner==g.STAG and k.partner==g.WOLF,"bait preserves caster")
	frames(65)
	check(g.zones.any(func(z): return z.k=="wall" and z.mask==g.WOLF),"wolf fire path")

func refuge():
	rig(g.CROW,g.FOX,g.WIND)
	if not reach("run"): return
	frames(46)
	await snap("wm125_lock")
	frames(39,Vector2.RIGHT)
	frames(154)
	check(g.hp==8 and f.hits==0 and f.lit(g.hero) and not k.flying,"dodge without recovering light")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/wm125-"+DisplayServer.get_name()+".dat"
	f=g.market
	k=g.lamplight
	await natural()
	g.save_path=""
	weapons()
	builds()
	return_strike()
	bait()
	await refuge()
	print("wind market play failures: ",errors)
	quit(int(errors>0))
