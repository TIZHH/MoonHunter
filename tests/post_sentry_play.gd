extends "res://tests/tide_sail_play.gd"

var t

func post_camp():
	g.new_hunt()
	g.hunt_seed=8202
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 2:
		for time in [8.99,20.99]:
			g.elapsed=time
			frames(1)
			check(g.mode=="growth","growth before the outpost")
			key(KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	key(KEY_G)
	check(g.free_road_name()=="月弩哨关" and g.free_build.links[0]==g.ECHO,"G from the steppe")
	key(KEY_W)
	check(g.free_build.links[0]==g.SHADE,"W for shade")
	await snap("ps_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.free_build.links[0]==g.SHADE,"camp restore")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.wave==2 and f.active and t.active,"outpost launched")

func restart_post():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.sentry<0 and f.phase=="idle" and t.active and not t.attempted,"no station on resume")
	g.attack_cd=INF
	g.next_spawn=INF
	frames(92)
	g.enemies.clear()

func claim():
	frames(92)
	check(f.phase=="open","first tower")
	frames(56,f.p-g.hero)
	check(g.hero.distance_to(f.p)<f.radius,"entered from the center")
	await snap("ps_enter")
	key(KEY_E)
	key(KEY_Q)
	check(g.current()==g.FOX and g.other_card_cd>0 and g.card_cd<=0,"independent after E")
	check(f.sentry==g.FOX and f.sentry_lead==g.CROW,"locked to cast")
	frames(23,Vector2.DOWN)
	check(f.phase=="open" and not g.live_decoy() and g.hero.distance_to(f.p)>f.radius and f.occupied,"station filling alone")
	await snap("ps_leave")
	frames(21,Vector2.DOWN)
	check(f.phase=="held" and f.owner==g.CROW and f.fired==1 and g.pending_pincer()==null,"first after pincer")
	frames(25,Vector2.RIGHT)
	await snap("ps_order")
	frames(50)
	check(t.guarded and not t.recovered and t.foe==null and f.fired==2,"prevention without refund")
	await snap("ps_guard")
	frames(75)
	check(g.zones.all(func(z): return z.k!="shade") and f.sentry==g.FOX and f.fired==3,"station outlives shade")
	await snap("ps_third")
	frames(71)
	check(f.fired==4 and t.returned==0 and t.pending==0,"four shots")
	frames(39)
	check(f.phase=="idle" and f.sentry<0,"sentry leaves")
	print("normal route hp ",g.hp," kills ",g.kills," blocked ",t.guarded)

func intercept():
	g.subtle=true
	restart_post()
	frames(74,f.p-g.hero)
	frames(25)
	check(f.phase=="held" and f.fired==1 and t.start!=t.end,"unprotected preview")
	await snap("ps_warn")
	# Run ahead along the bank while the thief is still winding up.
	var dir=t.start.direction_to(t.end)
	frames(88,dir)
	check(t.foe!=null and not t.recovered and f.fired==2,"stolen without sentry")
	if t.foe==null: return
	var runner=t.foe
	var across=Vector2.DOWN*signf(t.end.y-g.hero.y)
	var anchor=g.hero
	key(KEY_E)
	g.attack_cd=INF
	frames(9,across)
	check(t.foe!=null and t.crossing(anchor,anchor+across*g.shade_rules.radius)!=null,"intercept preview")
	await snap("ps_cross")
	frames(25,across)
	check(t.recovered and t.hint.contains("夹击") and runner.p.distance_to(g.hero)>t.catch_radius,"cut lane ahead of thief")
	frames(4)
	await snap("ps_return")
	check(t.returned==1 and t.pending==0 and f.fired==2 and not t.guarded,"return once")

func late():
	restart_post()
	frames(74,f.p-g.hero)
	frames(39)
	check(t.start!=t.end,"premarked lane")
	key(KEY_E)
	check(f.sentry==g.FOX and t.start==t.end,"retracted warning")
	await snap("ps_late")
	frames(63)
	check(f.fired==2 and t.guarded and t.foe==null,"last moment defense")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==3 and not f.active and f.sentry<0 and not t.guarded,"leave the outpost")
	finish_act()
	key(KEY_ENTER)
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.cd=0
	frames(1)
	check(g.bell_post.active and g.bell_post.phase=="open","keeper's outpost still available")
	g.hero=g.bell_post.p
	key(KEY_E)
	frames(ceili(g.bell_post.rules.capture/DT)+1)
	check(g.bell_post.phase=="held" and not f.active and f.sentry<0,"keeper keeps the old capture rules")
	await snap("ps_keeper")

func relay_target(point):
	var e=g.spawn(0,point)
	e.maxhp=500
	e.hp=e.maxhp
	e.speed=0
	return e

func relay():
	g.new_hunt()
	g.pair=[g.WOLF,g.STAG]
	g.hunt_seed=8202
	for i in 2: g.free_build.advance()
	g.free_build.links[0]=g.SHADE
	g.free_build.roads[2]=1
	g.wave=2
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(92)
	g.enemies.clear()
	g.hero=f.p
	key(KEY_E)
	g.attack_cd=INF
	frames(40,Vector2.RIGHT)
	frames(144)
	check(f.fired==2 and not g.pending_pincer(),"rack after shade expires")
	# Keep the targets outside each other's blast radius but within chain reach.
	var first=relay_target(f.p+Vector2.DOWN*205)
	var second=relay_target(first.p+Vector2.RIGHT*167)
	frames(12)
	check(f.fired==3 and first.burn>0 and second.burn<=0 and first.fire_owner==g.WOLF,"wolf ignites only the primary")
	await snap("ps_fire")
	frames(70)
	check(f.fired==4 and second.burn>0 and second.fire_owner==g.STAG,"fourth bolt spreads the third bolt's fire")
	await snap("ps_chain")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/ps-"+DisplayServer.get_name()+".dat"
	f=g.outpost
	t=g.thief
	await post_camp()
	await claim()
	await intercept()
	await late()
	await relay()
	print("post sentry play failures: ",errors)
	quit(int(errors>0))
