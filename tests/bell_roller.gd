extends "res://tests/ferry_play.gd"

var rock

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=4 if mixed else 0
	build.roads[2]=8
	build.roads[3]=7 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(not f.active and not rock.armed and not rock.broken,"no free-running stage-three roller at the keeper")

func start():
	setup()
	check(g.bell_roads==[g.ROLLER] and g.next_bell()==g.ROLLER,"roller is the only visited echo")
	g.step(DT)
	var ready=g.bell_kind==g.ROLLER and f.active and f.phase=="track"
	check(ready and f.dir==Vector2.DOWN and g.boss.rays.is_empty(),"third attack summons the first roller instead of a ring")
	return ready

func advance():
	g.tick_bell(g.boss,f.left)

func dodge():
	advance()
	check(f.phase=="lock" and not rock.armed,"no core before wall impact")
	g.hero=g.bound(g.hero+f.dir.orthogonal()*105)
	advance()
	check(f.phase=="charge" and not rock.armed,"locked charge cannot counter early")
	advance()
	var ready=f.phase=="stun" and rock.armed and not rock.broken
	check(ready and f.hits==0 and g.hp==8 and g.enemies.size()==1,"wall impact arms one core without adding canyon guards")
	return ready

func finished(pattern):
	check(g.bell_kind==0 and not f.active and f.phase=="idle" and not rock.armed,"charge and core retired together")
	check(g.boss.pattern==pattern and g.boss.windup==0 and g.boss.charge==0 and g.boss.cd>0,"one pattern consumed with normal recovery")

func timeout():
	if not start(): return
	var hp=g.boss.hp
	var before=f.left
	frames(5)
	check(is_equal_approx(before-f.left,5*DT),"only boss update advances the echo")
	if not dodge(): return
	g.tick_bell(g.boss,f.left-DT)
	check(rock.armed and g.boss.pattern==2 and g.bell_kind==g.ROLLER,"counter window stays live until timeout")
	advance()
	finished(3)
	check(g.boss.hp==hp and g.boss.weak<=0 and not rock.broken and g.shots.is_empty(),"unused roller deals no damage or extra volley")
	g.elapsed=18.0
	g.step(DT)
	check(not f.active and g.bell_kind==0,"act-three event clock stays disabled")

func launch():
	g.cursor=rock.guide
	check(rock.preview(g),"recommended rebound predicts a break")
	g.bank.launch(g,true)
	var moving=f.phase=="return" and rock.armed
	check(moving,"counter remains armed during the outbound segment")
	return moving

func rebound():
	if not start() or not dodge(): return
	var hp=g.boss.hp
	check(not rock.sweep(g,f.p,rock.core,0,g.current(),g.power,g.bank.width(g)),"a direct pass through the core is insufficient")
	check(rock.armed and not rock.broken and g.boss.hp==hp,"direct pass leaves the opportunity intact")
	if not launch(): return
	key(KEY_Q)
	var exposed=false
	for i in 90:
		if not f.active: break
		g.step(DT)
		if rock.broken and not exposed:
			exposed=true
			check(not rock.armed and is_equal_approx(g.boss.weak,rock.rules.weak),"weakness starts on the first reflected core hit")
	finished(3)
	check(g.current()==g.FOX and exposed and rock.broken and rock.owner==g.CROW,"swapping after launch preserves the original mask")
	check(hp-g.boss.hp==rock.rules.damage and g.dealt[g.CROW]==rock.rules.damage and g.boss.weak>0,"one rebound and subsequent weakness")
	check(not rock.sweep(g,f.p,rock.core,1,g.FOX,g.power,f.rules.radius) and g.boss.hp==hp-rock.rules.damage,"spent core cannot break twice")
	g.boss.weak=0
	for i in 4:
		g.hero=g.CENTER
		g.boss.pattern=5+i*3
		g.start_bell(g.boss,g.hero)
		var direction=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN][i]
		check(f.dir==direction and not rock.broken and not rock.armed,"each repeat uses the next wall and clears the last break")
		if not dodge(): return
		advance()
		finished(6+i*3)
	check(g.boss.hp==hp-rock.rules.damage,"unclaimed repeats never replay damage")

func rotation():
	setup(true)
	check(g.bell_roads==[g.SAIL,g.ROLLER,g.WELL],"third-act echo sits between sail and well")
	g.bell_index=1
	g.boss.pattern=5
	g.step(DT)
	check(g.bell_kind==g.ROLLER and g.next_bell()==g.WELL,"well follows roller")
	if not dodge(): return
	advance()
	finished(6)
	g.boss.pattern=8
	g.boss.cd=0
	g.step(DT)
	check(g.bell_kind==g.WELL and g.next_bell()==g.SAIL and not f.active,"following echo starts and wraps normally")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen ignores the canyon")

func deaths():
	if not start(): return
	g.hp=1
	advance()
	advance()
	frames(45)
	check(g.mode=="free_result" and not g.win and g.hp==0 and not f.active and not rock.armed and g.bell_kind==0,"lethal charge cancels the remaining echo")
	if not start() or not dodge() or not launch(): return
	g.damage(g.boss,g.boss.hp,false,g.FOX)
	g.step(DT)
	check(g.win and g.kills==1 and g.final_hits[g.FOX]==1 and g.dealt[g.CROW]==0,"keeper killed before rebound gets no delayed hit")
	check(not f.active and not rock.armed and g.bell_kind==0,"death clears the moving roller")
	if not start() or not dodge() or not launch(): return
	g.boss.hp=rock.rules.damage
	frames(90)
	check(g.win and g.kills==1 and g.final_hits[g.CROW]==1 and g.dealt[g.CROW]==rock.rules.damage,"lethal rebound credited exactly once")
	check(not f.active and not rock.armed and g.bell_kind==0,"lethal rebound cannot leave a live core")

func restart():
	if not start() or not dodge() or not launch(): return
	var old=g.boss
	var hp=old.hp
	g.start_wave()
	check(old.hp==hp and g.bell_index==0 and g.bell_kind==0 and not f.active and not rock.armed and not rock.broken,"restart discards counter without damaging the old keeper")
	g.boss.pattern=2
	g.start_bell(g.boss,g.hero)
	check(f.active and f.phase=="track" and f.dir==Vector2.DOWN and f.hits==0,"retry starts again at the top wall")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.roller
	rock=g.bell_roller
	timeout()
	rebound()
	rotation()
	deaths()
	restart()
	print("bell roller failures: ",errors)
	quit(1 if errors else 0)
