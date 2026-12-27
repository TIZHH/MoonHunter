extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=2 if mixed else 0
	build.roads[2]=7
	build.roads[3]=1 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(not f.active and f.phase=="idle" and f.foe==null,"no scheduled stage-three scribe")

func begin():
	g.start_warning(g.boss,g.boss.p.direction_to(g.hero))
	var ok=g.bell_kind==g.IMPRINT and f.echo and f.phase=="step" and is_same(f.foe,g.boss)
	check(ok and g.enemies.size()==1 and g.boss.rays.is_empty(),"keeper itself starts mirror step instead of a ring")
	return ok

func advance():
	g.tick_bell(g.boss,f.left)

func record():
	setup()
	if not begin(): return false
	check(not f.record(g,g.CROW,g.hero,Vector2.RIGHT,-1,true),"no sampling during step")
	frames(4)
	check(is_equal_approx(f.left,f.rules.step-4*DT),"one shared echo tick per combat frame")
	advance()
	check(f.phase=="record" and f.source.is_equal_approx(f.landing) and g.boss.p.is_equal_approx(f.landing),"record after landing")
	return f.phase=="record"

func placement():
	for corner in [g.FIELD.position,g.FIELD.end,Vector2(g.FIELD.position.x,g.FIELD.end.y),Vector2(g.FIELD.end.x,g.FIELD.position.y)]:
		setup()
		g.hero=corner
		g.boss.p=corner.move_toward(g.CENTER,42)
		if not begin(): return
		var goal=f.landing
		var room=g.FIELD.grow(-g.boss.r)
		check(goal.is_equal_approx(goal.clamp(room.position,room.end)),"body stays inside arena")
		check(is_equal_approx(goal.distance_to(corner),f.rules.step_distance),"corner keeps intended reach")
		g.hero=g.CENTER
		advance()
		check(g.boss.p.is_equal_approx(goal) and f.phase=="record","step cannot retarget mid-flight")

func counter():
	if not record(): return
	var keeper=g.boss
	var hp=keeper.hp
	var dir=g.hero.direction_to(keeper.p)
	check(f.record(g,g.CROW,g.hero,dir,4,true),"record directed arrow")
	key(KEY_Q)
	advance()
	check(f.phase=="lock" and f.shape.mask==g.CROW and f.partner==g.FOX and g.current()==g.FOX,"swap preserves recorded pair")
	g.hero+=dir.orthogonal()*125
	g.tick_bell(keeper,f.left-DT)
	check(keeper.hp==hp and keeper.pattern==2 and f.phase=="lock","no early damage or extra pattern")
	g.tick_bell(keeper,DT)
	var bolt=g.post_shot.rules[g.FOX].damage
	check(f.phase=="flash" and f.counter and f.hits==1 and g.hp==8,"safe imprint hits keeper")
	check(hp-keeper.hp==f.rules.damage+bolt and g.dealt[g.CROW]==f.rules.damage and g.dealt[g.FOX]==bolt,"separate imprint and arrow credit")
	check(keeper.weak==f.rules.weak and g.bond.count==0,"weakness after arrow, no attack callbacks")
	hp=keeper.hp
	advance()
	check(g.bell_kind==0 and keeper.pattern==3 and keeper.windup==0 and keeper.cd>0 and keeper.charge==0,"one turn with recovery")
	check(is_same(g.boss,keeper) and keeper.hp==hp and f.foe==null and g.kills==0,"retiring echo keeps the living keeper")
	keeper.pattern=5
	keeper.cd=0
	keeper.weak=0
	g.hero=g.CENTER
	if not begin(): return
	check(not f.sampled and not f.manual and not f.counter and f.hits==0,"next echo starts clean")
	advance()
	advance()
	check(f.phase=="lock" and f.shape.mask==g.FOX,"fallback uses current mask")
	advance()
	advance()
	check(keeper.pattern==6 and g.bell_kind==0 and keeper.hp==hp-f.rules.damage,"repeated cast neither deletes nor restores boss")

func unsafe():
	if not record(): return
	var hp=g.boss.hp
	advance()
	advance()
	check(f.phase=="flash" and not f.counter and g.hp==7 and g.last_hit==f.rules.echo_source,"remaining at origin costs one life")
	check(hp-g.boss.hp==f.rules.damage and g.boss.weak<=0 and g.dealt[g.FOX]==0,"shared hit grants no counter or weakness")
	g.invul=0
	advance()
	check(g.hp==7 and g.boss.pattern==3 and g.shots.is_empty(),"no damage or ring during flash")

func rotation():
	setup(true)
	check(g.bell_roads==[1,g.IMPRINT,2],"imprint sits between bridge and forge")
	g.bell_index=1
	g.boss.pattern=5
	if not begin(): return
	check(g.next_bell()==2,"forge follows imprint")
	for i in 4: advance()
	g.boss.pattern=8
	g.start_warning(g.boss,Vector2.DOWN)
	check(g.bell_kind==2 and g.bell_forge.active and g.next_bell()==1 and f.foe==null,"following echo works and wraps around")
	setup(true,true)
	g.start_warning(g.boss,Vector2.DOWN)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen ignores route echoes")

func cleanup():
	if not record(): return
	var keeper=g.boss
	var hp=keeper.hp
	advance()
	key(KEY_ESCAPE)
	check(g.mode=="pause" and f.phase=="lock","pause keeps the locked warning")
	key(KEY_T)
	check(g.mode=="title" and keeper.hp==hp and not f.echo and f.foe==null and g.bell_kind==0,"title releases the keeper without damage")
	if not record(): return
	keeper=g.boss
	hp=keeper.hp
	advance()
	g.start_wave()
	check(keeper.hp==hp and f.phase=="idle" and not f.echo and f.foe==null and g.bell_kind==0,"restart drops the lock without killing the old boss")
	if not record(): return
	g.damage(g.boss,g.boss.hp,false,g.CROW)
	g.step(DT)
	check(g.win and g.kills==1 and g.bell_kind==0 and f.phase=="idle" and f.foe==null,"death while recording removes the echo")
	if not record(): return
	advance()
	var dir=f.shape.dir
	var witness=g.spawn(0,g.hero+dir*75)
	witness.hp=500
	g.hero+=dir.orthogonal()*115
	g.boss.hp=f.rules.damage
	advance()
	check(g.kills==1 and g.final_hits[g.CROW]==1 and witness.hp==500-f.rules.damage,"lethal imprint still hits mobs without redirecting reserve bolt")
	g.step(DT)
	check(g.win and g.bell_kind==0 and f.foe==null and g.dealt[g.FOX]==0,"lethal counter finishes run once")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.imprint
	placement()
	counter()
	unsafe()
	rotation()
	cleanup()
	print("bell imprint failures: ",errors)
	quit(1 if errors else 0)
