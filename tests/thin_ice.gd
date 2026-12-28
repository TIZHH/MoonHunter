extends "res://tests/ferry_play.gd"

func setup(bait=false):
	g.new_hunt()
	g.pair=[g.CROW,g.WOLF]
	for i in 3: g.free_build.advance()
	g.free_build.roads[3]=6
	g.wave=3
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.quarry.active and not g.wire.active and g.stage.id==0,"lake only")
	g.elapsed=f.rules.events[0]-DT*0.5
	frames(1)
	check(f.phase=="track" and f.index==1 and f.foe==null,"no hittable body underwater")
	var at=g.hero
	if bait:
		at+=Vector2.LEFT*185
		var z=g.zone("bait",at,2)
		z.mask=g.WOLF
		z.caught=0
	for i in 110:
		if f.phase=="lock": break
		g.step(DT)
	check(f.phase=="lock" and f.foe.ice_beast and f.foe.p==at and f.p==at,"beast appears at lock")
	g.zones.clear()
	return f.foe

func target(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

# Isolate collapse damage from later burn, crowd movement and contact hits.
func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func timeout_case(delta):
	var beast=setup()
	g.hero=f.p+Vector2.RIGHT*(f.radius+delta)
	var edge=target(f.p)
	edge.p.y+=f.radius+edge.r
	var outside=target(edge.p+Vector2.DOWN)
	advance(f.left-DT)
	check(f.phase=="lock" and f.p==beast.p and f.impacts==0,"full warning at fixed position")
	advance(DT)
	check(f.reason=="timeout" and f.counters==0 and f.impacts==1,"natural collapse")
	check(g.hp==(7 if delta==0 else 8),"player center on edge vs one pixel outside")
	check(edge.maxhp-edge.hp==f.rules.damage and outside.hp==outside.maxhp,"enemy radius counts")
	check(beast.maxhp-beast.hp==f.rules.backlash and f.hits==1,"separate beast damage")
	g.invul=0
	advance(DT)
	check(f.impacts==1 and f.hits==1 and g.hp==(7 if delta==0 else 8),"no second pulse")

func arrow(controlled):
	g.manual=controlled
	g.cursor=f.p
	g.attack(g.CROW,g.hero,g.hero.direction_to(f.p),0,1.0,-1,false,controlled)
	for i in 24: g.update_shots(DT)
	g.manual=false

func aimed():
	var beast=setup()
	g.hero=f.p+Vector2.LEFT*f.radius
	arrow(true)
	check(beast.hp<beast.maxhp and not f.pending,"manual arrow inside cannot break ice")
	g.hero.x-=1
	arrow(false)
	check(not f.pending and f.phase=="lock","auto fire outside still waits")
	beast=setup()
	g.hero=f.p+Vector2.LEFT*(f.radius+1)
	arrow(true)
	check(f.pending and f.impacts==0,"manual outside hit queues collapse")
	key(KEY_Q)
	var hp=beast.hp
	var credit=g.dealt[g.CROW]
	var row=[]
	for i in range(10,0,-1): row.push_front(target(f.p+Vector2.RIGHT*i*12))
	advance(DT)
	check(f.reason=="manual" and f.owner==g.CROW and f.counters==1 and g.current()==g.WOLF,"queued ownership survives swap")
	check(f.hits==f.rules.limit and hp-beast.hp==f.rules.backlash,"beast outside target limit")
	for i in row.size(): check(row[i].maxhp-row[i].hp==(f.rules.damage if i<f.rules.limit else 0),"closest targets once")
	check(g.dealt[g.CROW]-credit==f.hits*f.rules.damage+f.rules.backlash and g.hp==8,"one credited collapse")

func wall():
	setup()
	key(KEY_Q)
	var edge=f.p+Vector2.RIGHT*(f.radius+g.crossing.wall_half_width)
	g.hero=edge+Vector2.RIGHT
	g.entry(g.WOLF,f.p,Vector2.RIGHT,f.p,1.0,g.THROW)
	advance(DT)
	check(f.phase=="lock","secondary wall cannot melt ice")
	g.entry(g.WOLF,g.hero,Vector2.RIGHT,g.hero,1.0,g.THROW,-1,false,true)
	var z=g.zones.back()
	advance(DT)
	check(f.phase=="lock" and z.lake_wall,"one pixel beyond wall thickness")
	z.p=edge
	z.t=0
	advance(DT)
	check(f.phase=="lock","expired wall cannot trigger")
	g.entry(g.WOLF,edge,Vector2.RIGHT,edge,1.0,g.THROW,-1,false,true)
	g.hero=f.p
	advance(DT)
	check(f.phase=="lock","wall waits for hunter to leave")
	g.hero=edge
	advance(DT)
	check(f.reason=="wall" and f.counters==1 and f.owner==g.WOLF and g.hp==8,"tangent real wall melts once")

func freeze():
	var beast=setup(true)
	check(f.lured,"bait determines locked point")
	var before=f.left
	var near=target(f.p+Vector2.LEFT*60)
	var row=[]
	for i in range(7,0,-1): row.push_front(target(f.p+Vector2.RIGHT*(150+i*10)))
	g.chill(beast,2)
	check(not f.extended and f.left==before,"partial chill keeps deadline")
	g.chill(beast,1)
	check(f.extended and is_equal_approx(f.left,before+f.rules.extension),"first freeze buys time")
	check(near.p==f.p+Vector2.LEFT*60 and row.filter(func(e):return not f.outside(e.p)).size()==f.rules.pull_limit and f.outside(row.back().p),"pull closest outsiders only")
	frames(130)
	check(beast.ice<=0 and beast.immune<=0 and f.phase=="lock","first freeze expires before extended deadline")
	var extended=f.left
	g.chill(beast,3)
	check(f.left==extended,"second freeze cannot extend again")
	advance(extended)
	check(f.reason=="timeout" and f.owner==g.CROW and g.hp==8,"freeze owns delayed collapse over bait")

func melee_and_staff():
	for mask in [g.FOX,g.STAG]:
		var beast=setup()
		g.pair[0]=mask
		g.hero=f.p+Vector2.RIGHT*(f.radius+5)
		g.cursor=f.p
		g.attack(mask,g.hero,Vector2.LEFT,0,1.0,-1,false,false)
		check(beast.hp<beast.maxhp and not f.pending,"auto swing keeps timing")
		g.manual=true
		g.attack(mask,g.hero,Vector2.LEFT,1,1.0,-1,false,true)
		g.manual=false
		check(f.pending and not g.aimed_swing,"aimed swing queues once")
		advance(DT)
		check(f.impacts==1 and f.owner==mask and f.reason=="manual","blade or staff shatters ice")

func cleanup():
	var beast=setup()
	g.hero=f.p+Vector2.DOWN*(f.radius+1)
	f.contact(g,beast,g.CROW)
	g.hero=f.p
	g.damage(beast,999,false,g.WOLF)
	check(f.reason=="kill" and f.owner==g.WOLF and f.impacts==1 and g.kills==1 and g.hp==8,"kill supersedes pending shot safely")
	frames(90)
	check(f.phase=="idle" and f.foe==null and f.impacts==1 and g.kills==1,"retire without duplicate collapse")
	g.elapsed=f.rules.events[1]-DT*0.5
	frames(1)
	check(f.phase=="track" and f.index==2 and not f.extended and not f.pending,"fresh second event")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.impacts==0 and f.foe==null and not f.pending,"boss clears lake")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.lake
	timeout_case(0)
	timeout_case(1)
	aimed()
	wall()
	freeze()
	melee_and_staff()
	cleanup()
	print("thin ice failures: ",errors)
	quit(1 if errors else 0)
