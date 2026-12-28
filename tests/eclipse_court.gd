extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.camp_action("free_road",9-g.free_build.rules.roads[0].size())
	check(g.eclipse_selected and g.free_build.roads[0]==9 and g.free_road_name()=="月蚀庭","reverse route from glade")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.glade.active and not g.tomb.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare opening in court only")
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early sweep")

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func start():
	setup()
	frames(1)
	var ready=f.phase=="warn" and f.index==1 and f.foe!=null and f.statues.size()==2
	check(ready and f.foe.has("moonlit") and f.foe.p==f.p and f.dir==Vector2.RIGHT,"first warning from west")
	if ready: g.enemies.assign([f.foe])
	return ready

func geometry():
	if not start(): return
	var stone=f.statues[0]
	var behind=stone+f.dir*150
	var side=f.dir.orthogonal()
	check(f.cover(g,stone)==stone and f.cover(g,stone-f.dir)==null,"only the lee side of the statue is safe")
	check(f.cover(g,behind+side*f.rules.radius)==stone and f.cover(g,behind+side*(f.rules.radius+1))==null,"statue shadow includes its edge")
	var occluder=g.spawn(0,behind-f.dir*40)
	check(f.cover(g,behind)==stone,"statue takes priority over a nearer enemy")
	occluder.hp=0
	check(f.cover(g,g.hero)==null,"caster cannot shade its own lane")
	var far=g.spawn(0,g.hero-f.dir*620)
	check(f.cover(g,g.hero)==null,"offstage spawn cannot shade the whole field")
	far.p=g.hero-f.dir*185
	var near=g.spawn(0,g.hero-f.dir*80)
	check(f.cover(g,g.hero)==near.p,"closest enemy between light and hunter wins")
	near.p=g.hero+f.dir
	check(f.cover(g,g.hero)==far.p,"enemy behind hunter cannot shade")
	far.hp=0
	check(f.cover(g,g.hero)==null,"dead enemy casts no shadow")
	near.p=g.hero-f.dir*80+side*f.rules.mob
	check(f.cover(g,g.hero)==near.p,"ordinary shadow includes the rim")
	near.p+=side
	check(f.cover(g,g.hero)==null,"one pixel beyond ordinary shade")
	g.chill(near,3,g.CROW)
	near.p=g.hero-f.dir*80+side*f.rules.ice
	check(f.cover(g,g.hero)==near.p,"ice enlarges the live shadow")
	near.p+=side
	check(f.cover(g,g.hero)==null,"one pixel beyond frozen shade")

func crossing(dodge):
	if not start(): return
	advance(f.left)
	advance(f.left*0.44)
	check(f.phase=="sweep" and not f.checked and g.hp==8,"front has not reached center yet")
	if dodge:
		g.walking=Vector2.LEFT
		g.do_dash()
		g.invul=0
	frames(9,Vector2.LEFT)
	var hits=0 if dodge else 1
	check(g.hero.x<f.front.x and f.checked and not f.sheltered and f.hits==hits and g.hp==8-hits,"walking into the light versus dashing through")
	g.invul=0
	g.hero=f.front+Vector2.RIGHT*70
	advance(DT)
	advance(f.left)
	check(f.phase=="rest" and f.hits==hits and g.hp==8-hits,"recrossing cannot spend a second hit")

func shelter(statue):
	if not start(): return
	var source
	if statue:
		source=f.statues[0]
		var move=Vector2.DOWN*signf(source.y-g.hero.y)
		frames(roundi(absf(source.y-g.hero.y)/(g.hunter.walk_speed*DT)),move)
	else:
		source=g.hero-f.dir*90
		var e=g.spawn(0,source)
		e.hp=500
		e.maxhp=500
	check(f.cover(g,g.hero)==source,"shadow forecast at actual hunter position")
	advance(f.left)
	advance(f.left*0.7)
	check(f.checked and f.sheltered and f.blocker==source and f.hits==0 and g.hp==8,"crossing remembers the actual blocker")
	g.hero=g.CENTER
	advance(f.left)
	check(f.blocker==source and g.hp==8,"leaving shade after crossing is safe")

func crossing_point():
	if not start(): return
	var stone=f.statues[0]
	g.hero=Vector2(g.FIELD.get_center().x,stone.y-90)
	advance(f.left)
	check(f.cover(g,g.hero)==null,"start of a long step is exposed")
	g.hero.y+=180
	check(f.cover(g,g.hero)==null,"end of the same step is exposed")
	advance(f.left)
	check(f.sheltered and f.blocker==stone and g.hp==8,"only the exact crossing point lies in shade")

func directions():
	setup()
	var axes=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
	for i in axes.size():
		g.hero=g.CENTER
		g.invul=0
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.index==i+1 and f.phase=="warn" and f.dir==axes[i] and not f.checked and f.hits==0,"fresh cardinal warning")
		g.enemies.assign([f.foe])
		check((g.hero-f.p).dot(f.dir)>0 and f.cover(g,g.hero)==null,"lamp is upstream of an open center lane")
		for stone in f.statues:
			check(f.cover(g,stone+f.dir*80)==stone and f.cover(g,stone-f.dir)==null,"each shadow rotates with the source")
		advance(f.left)
		var first=f.front
		advance(f.left*0.75)
		check((f.front-first).dot(f.dir)>0 and f.checked and f.hits==1 and g.hp==7-i,"long swept frame catches the center once")
		advance(f.left)
		advance(f.left)
		check(f.phase=="idle" and f.foe==null and g.kills==0,"natural lamp exit gives no credit")
	check(f.index==4 and g.elapsed<30,"four sweeps before camp")

func cleanup():
	for during_sweep in [false,true]:
		if not start(): return
		if during_sweep:
			advance(f.left)
			advance(f.left*0.4)
		g.damage(f.foe,f.foe.hp+1,false,g.CROW)
		check(f.phase=="idle" and f.foe==null and f.statues.is_empty() and g.kills==1,"caster death immediately cancels light")
		advance(1.0)
		check(g.hp==8 and not f.checked,"no posthumous crossing")
	if not start(): return
	advance(f.left)
	advance(f.left*0.7)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.foe==null and not f.checked and f.hits==0,"retry resets sweep")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	check(f.index==1 and f.phase=="warn" and f.dir==Vector2.RIGHT,"retry starts west again")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.foe==null and f.statues.is_empty() and f.blocker==null,"camp has no leftover caster or shadow")
	g.launch_wave()
	check(g.wave==1 and not f.active and f.foe==null and f.phase=="idle" and f.cover(g,g.hero)==null,"no light or shelter in the next act")

func crystal_limit():
	if not start(): return
	for i in 5:
		var e=g.spawn(0,g.hero+Vector2.LEFT*(100+65*i))
		g.chill(e,3)
		g.damage(e,e.hp,false,g.CROW)
	check(f.crystals.size()==f.rules.crystals,"frozen kills share one cap")
	check(f.cover(g,g.hero)!=null,"shattered cover remains")
	f.interrupt(g)
	check(f.crystals.is_empty(),"interrupt releases cover")
	g.start_wave()
	check(f.crystals.is_empty(),"no frozen cover carried by retry")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.eclipse
	geometry()
	crossing(false)
	crossing(true)
	shelter(true)
	shelter(false)
	crossing_point()
	directions()
	cleanup()
	crystal_limit()
	print("eclipse court failures: ",errors)
	quit(1 if errors else 0)
