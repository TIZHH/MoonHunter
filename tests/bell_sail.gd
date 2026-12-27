extends "res://tests/ferry_play.gd"

func keeper(sub,queen=false):
	g.new_hunt()
	g.pair=[g.CROW if sub==g.FOX else g.FOX,sub]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=4
	build.roads[2]=5
	build.roads[3]=0
	build.roads[4]=int(queen)
	for i in 2:
		build.select(i,false,-1)
		build.select(i,true,g.FIRE)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0

func wait_for(phase):
	for i in 180:
		if f.phase==phase: return true
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func start_echo(sub):
	keeper(sub)
	check(g.bell_roads==[g.SAIL,g.LANCE,g.WIRE] and not g.sail.active,"sail before riders and wire")
	g.step(DT)
	var began=g.bell_kind==g.SAIL and f.phase=="track" and g.next_bell()==g.LANCE
	check(began and g.enemies.size()==1 and g.boss.rays.is_empty(),"third attack starts echo without spawning an archer")
	if not began or not wait_for("lock"): return false
	frames(16,Vector2.DOWN)
	check(f.covered(g.hero) and f.gate==f.first_gate and f.shots==0,"first cover reachable after lock")
	return true

func cast():
	key(KEY_E)
	g.attack_cd=INF

func pinned(sub):
	if not start_echo(sub): return
	cast()
	check(f.pinned and f.owner==sub and g.card_cd>0,"initial E pins the sail")
	key(KEY_Q)
	if sub==g.FOX:
		cast()
		check(g.free_build.casts==2,"both hands really cast")
	check(f.owner==sub and g.current()==sub,"switch and second cast preserve first owner")
	var row=[]
	for t in [0.22,0.39,0.56,0.73]:
		var p=g.boss.p.lerp(f.gate,t)
		if sub==g.FOX: p+=g.boss.p.direction_to(f.gate).orthogonal()*56
		var e=g.spawn(0,p)
		e.hp=500
		e.maxhp=500
		e.speed=0
		row.append(e)
	var hp=g.boss.hp
	var credit=g.dealt[sub]
	if not wait_for("salvo"): return
	var damage=f.rules.masks[sub].damage
	var backlash=damage*f.rules.multiplier
	var hit=row.filter(func(e):return e.hp<e.maxhp)
	check(f.shots==1 and f.counters==1 and f.gate==f.first_gate and g.boss.weak<=0,"pinned first shot holds the sail without early weakness")
	check(f.hits==4 and hit.size()==3 and is_equal_approx(hp-g.boss.hp,backlash),"keeper and three targets once each")
	check(is_equal_approx(g.dealt[sub]-credit,backlash+3*damage),"reserve owns all four hits")
	for e in hit:
		check(is_equal_approx(e.maxhp-e.hp,damage),"no repeated target")
		if sub==g.CROW: check(e.frost==2,"frost on the return")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"burn credited to reserve")
	if sub==g.STAG: check(hit.has(row[2]),"lightning jumps away from keeper")
	if not wait_for("idle"): return
	check(g.hp==8 and f.counters==2 and f.shots==2 and g.boss.weak>=f.rules.weak-DT,"both returns earn weakness")
	check(g.bell_kind==0 and g.boss.pattern==3 and g.boss.windup==0 and g.boss.cd>0,"one turn and one recovery")
	check(g.bond.count==0 and g.kills==0,"no weapon callbacks or archer kills")

func flipped(move,late):
	if not start_echo(g.CROW): return
	if not wait_for("salvo"): return
	check(g.hp==8 and f.counters==0 and not f.pinned and f.gate==f.second_gate and not f.covered(g.hero),"unheld cover flips after first shot")
	if move:
		frames(32,Vector2.UP)
		check(f.covered(g.hero),"cross to new cover before second salvo")
	if late:
		cast()
		check(f.owner==g.CROW and not f.pinned,"late E cannot pin retroactively")
	var hp=g.boss.hp
	if not wait_for("idle"): return
	check(g.hp==(8 if move else 7),"old lane is unsafe, new lane protects")
	check(f.counters==int(late) and g.boss.weak<=0,"no double reward for a late brace")
	var damage=f.rules.masks[g.CROW].damage*f.rules.multiplier
	check(is_equal_approx(hp-g.boss.hp,damage if late else 0.0),"only one late counter")
	if not move:
		g.boss.pattern=5
		g.boss.cd=0
		g.step(DT)
		check(g.bell_kind==g.LANCE and g.next_bell()==g.WIRE and not f.active,"sixth attack advances to next visited road")

func cleanup():
	if not start_echo(g.CROW): return
	cast()
	g.damage(g.boss,g.boss.hp+1,false,g.FOX)
	g.step(DT)
	check(g.mode=="free_result" and g.win and g.kills==1,"keeper death resolves the run")
	check(g.bell_kind==0 and f.phase=="idle" and f.owner<0 and not f.pinned,"clear pinned cover on victory")
	if not start_echo(g.FOX): return
	cast()
	g.boss.hp=f.rules.masks[g.FOX].damage*f.rules.multiplier
	if not wait_for("idle"): return
	check(g.mode=="free_result" and g.win and g.final_hits[g.FOX]==1,"lethal first return credited to reserve")
	check(g.bell_kind==0 and g.kills==1,"no second salvo after lethal return")
	keeper(g.FOX,true)
	check(g.bell_roads.is_empty() and g.next_bell()==0,"queen excludes route echoes")
	g.step(DT)
	check(g.bell_kind==0 and f.phase=="idle" and f.counters==0,"queen never starts a sail")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bell_sail
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: pinned(sub)
	flipped(false,false)
	flipped(true,false)
	flipped(true,true)
	cleanup()
	print("bell sail failures: ",errors)
	quit(1 if errors else 0)
