extends "res://tests/outpost.gd"

func frames(n,walk=Vector2.ZERO):
	g.walking=walk
	for i in n:
		if g.mode=="fight": g.step(DT)

func chase(cards=[]):
	camp(false)
	g.collection=cards.duplicate()
	g.deck=range(cards.size())
	g.other_deck=g.deck.duplicate()
	g.activate("continue")
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=1.51
	g.direct_wave(0)
	g.enemies.clear()
	g.hero=g.outpost.p
	if g.SILK in cards:
		frames(55)
		frames(63,g.thief.start+Vector2(90,-90)-g.hero)
	else: frames(118)
	check(g.thief.foe!=null and g.outpost.fired==2,"second bolt stolen")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.pair=[g.CROW,g.FOX]
	g.variant_index=1
	g.begin_hunt()
	g.hunt_seed=1110
	g.glint_enabled=false
	g.wisp_enabled=false
	g.lamp_enabled=false
	g.coil_enabled=false
	g.burrow_enabled=false
	g.brute_enabled=false
	g.valve_enabled=false # Reproduce the v0.42 release code.
	check(g.Ledger.encode(g.Trial.summary(g))=="J222-6CV4-8ZD" and g.next_card()==g.THROW,"published throw starter")
	var t=g.thief
	camp(false)
	g.activate("continue")
	frames(93)
	frames(63,g.outpost.p-g.hero)
	frames(41)
	await snap("thief_warning")
	frames(85)
	await snap("thief_chase")
	check(t.foe!=null and t.owner==g.CROW,"ordinary capture and chase")
	if t.foe!=null:
		g.walking=t.foe.p-g.hero
		g.do_dash()
		frames(22,g.walking)
		await snap("thief_catch")
		check(t.recovered and t.returned==1,"intercept without cards")
	chase([g.THROW,g.FUSE])
	g.manual=true
	g.cursor=t.foe.p
	await snap("thief_throw")
	g.request_card()
	frames(2)
	check(t.recovered and t.returned==1 and t.hint.contains("远投"),"throw catches without a kill")
	chase([g.ECHO,g.BAIT])
	g.switch_mask()
	g.request_card()
	await snap("thief_echo")
	var runner=t.foe
	check(t.echo and not t.recovered and g.current()==g.FOX,"echo needs a catch")
	var victim=g.spawn(0,g.outpost.p+Vector2(32,0))
	victim.hp=800
	var before=g.dealt[g.CROW]
	g.damage(runner,999)
	g.damage(runner,999)
	advance(30)
	check(t.owner==g.CROW and t.returned==2 and g.dealt[g.CROW]>before and (victim.frost>0 or victim.ice>0),"two crow shots after switch")
	chase([g.SILK,g.WIND])
	g.request_card()
	g.attack_cd=INF
	frames(46,Vector2.DOWN)
	await snap("thief_silk")
	frames(46)
	check(t.recovered and t.returned==1 and t.hint.contains("牵丝"),"line across escape path")
	chase()
	var target=g.spawn(0,t.start+Vector2(30,0))
	target.hp=1000
	for mask in 4:
		g.post_shot.fire(g,g.outpost.p,mask)
	check(t.foe!=null and t.foe.hp==t.rules.hp and t.foe.frost==0 and t.foe.burn==0,"turrets cannot catch the thief")
	frames(170)
	check(g.outpost.fired==4 and t.foe!=null,"remaining bolts stay on schedule")
	frames(140)
	check(t.escaped and t.returned==0,"escape loses one bolt")
	advance(160)
	g.hero=g.outpost.p
	advance(120)
	check(g.outpost.captured==2 and g.outpost.fired==2 and t.foe==null,"only first capture")
	g.start_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	advance(1240)
	g.hero=g.outpost.p
	advance(118)
	check(t.foe!=null and t.time_to_escape()<t.left,"third post has a shorter escape route")
	advance(200)
	check(g.outpost.phase=="idle" and t.foe!=null,"chase continues after the turret retires")
	if t.foe!=null:
		g.hero=t.foe.p
		advance(2)
		check(t.returned==1 and t.owner==g.CROW,"late recovery uses captured site")
	print("thief play failures: ",failures)
	quit(1 if failures else 0)
