extends "res://tests/ferry_play.gd"

func setup(bait=false):
	g.new_hunt()
	if bait: g.pair=[g.FOX,g.WOLF]
	var build=g.free_build
	for i in 3: build.advance()
	g.wave=build.stage
	build.roads[3]=4
	if bait: build.select(0,false,g.BAIT)
	g.launch_wave()
	check(f.active and not g.pendulum.active and not g.wire.active and g.stage.id==0,"mirror court only")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=2.49
	frames(1)
	check(f.phase=="track" and f.foe!=null and f.foe.has("mirror_guard"),"first shield tracks")
	return f.foe

func lock():
	for i in 90:
		if f.phase=="lock": return true
		g.step(DT)
	check(false,"mirror guard did not lock")
	return false

func target(pos):
	var e=g.spawn(0,pos)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func front(e):
	var hp=e.hp
	g.hit(e,10,g.CROW,-1,false,e.p+e.dir*90)
	check(is_equal_approx(hp-e.hp,10*g.power*f.rules.front_multiplier),"shield reduces frontal hit")

func reflect():
	var e=setup()
	if not lock(): return
	var facing=e.dir
	front(e)
	check(f.energy==1,"one contact, one charge")
	var hp=e.hp
	g.hero=e.p-facing*100
	g.damage(e,7,false,g.CROW)
	g.hit(e,5,g.CROW,-1,false,e.p+facing.orthogonal()*80)
	check(f.energy==1 and f.counters==0 and is_equal_approx(hp-e.hp,7+5*g.power),"indirect and side hits bypass without charging")
	for i in 4: front(e)
	check(f.energy==3 and f.energy==f.rules.cap,"front charge cap")
	# Spawn far to near. Keep every target off the arrow's own path.
	var row=[]
	for i in range(7,-1,-1):
		var ray=facing.rotated(0.55 if i%2 else -0.55)
		row.push_front(target(e.p+ray*(100+i*21)))
	var side=target(e.p+facing.orthogonal()*145)
	var distant=target(e.p+facing.rotated(0.35)*(f.rules.reach+50))
	var credit=g.dealt.duplicate()
	hp=e.hp
	g.attack(g.CROW,g.hero,facing,0,1.0,-1,false,true)
	key(KEY_Q)
	for i in 15:
		g.update_shots(DT)
		if f.counters: break
	check(g.current()==g.FOX and f.owner==g.CROW and f.counters==1,"in-flight rear arrow keeps caster")
	check(f.energy==0 and f.spent==3 and f.hits==6 and e.weak>0,"one empowered counter")
	var damage=f.rules.damage*3
	for i in row.size():
		check(is_equal_approx(row[i].maxhp-row[i].hp,damage if i<6 else 0.0),"nearest six in cone")
	check(side.hp==side.maxhp and distant.hp==distant.maxhp,"no side or distant targets")
	check(g.dealt[g.FOX]==credit[g.FOX] and is_equal_approx(g.dealt[g.CROW]-credit[g.CROW],6*damage+hp-e.hp),"fan damage belongs to breaker")
	g.hit(e,1,g.FOX,-1,false,g.hero)
	check(f.counters==1 and f.foe==null and f.phase=="idle","shield is spent")

func empty_shield():
	var e=setup()
	if not lock(): return
	var witness=target(e.p+e.dir*88)
	g.hit(e,4,g.FOX,-1,false,e.p-e.dir*(f.rules.back_depth-1))
	check(f.foe!=null and f.energy==0,"grazing the back is not a break")
	g.hit(e,4,g.FOX,-1,false,e.p-e.dir*f.rules.back_depth)
	check(f.counters==1 and e.weak>0 and f.spent==0 and witness.hp==witness.maxhp,"empty shield breaks without fan damage")

func avoid(method):
	var e=setup()
	if not lock(): return
	var facing=e.dir
	var hp=g.hp
	for i in 3: front(e)
	if method=="walk":
		frames(48,Vector2.DOWN)
		check(e.dir==facing and absf(facing.angle_to(g.hero-e.p))>f.rules.half_angle,"sidestep exits locked fan")
	if method=="dash":
		frames(maxi(0,floori(f.left/DT)-3))
		g.walking=-facing
		g.do_dash()
		g.walking=Vector2.ZERO
	# Clear normal hurt immunity to expose a repeated strike.
	for i in 165:
		if f.phase=="idle": break
		if method=="stay": g.invul=0
		g.step(DT)
	check(g.hp==hp-(1 if method=="stay" else 0),"unbroken shield "+method)
	check(f.phase=="idle" and f.counters==0 and f.energy==0,"one discharge, no counter")

func decoy():
	var e=setup(true)
	g.hero+=Vector2.UP*135
	var origin=g.hero
	key(KEY_E)
	g.attack_cd=INF
	g.hero=g.CENTER+Vector2.DOWN*135
	if not lock(): return
	check(f.lured and e.dir.is_equal_approx(e.p.direction_to(origin)),"bait redirects shield")
	frames(ceili(f.left/DT)+2)
	check(g.hp==8 and f.counters==0,"outside decoy fan")

func cleanup():
	var e=setup()
	if not lock(): return
	var hp=g.hp
	front(e)
	g.damage(e,999,false,g.CROW)
	check(f.foe==null and f.phase=="idle" and f.energy==0,"death clears warning and energy")
	frames(155)
	check(g.hp==hp and f.counters==0,"no strike after death")
	e=setup()
	front(e)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.foe==null and f.energy==0 and f.counters==0,"next act resets guard")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.guard
	reflect()
	empty_shield()
	for method in ["stay","walk","dash"]: avoid(method)
	decoy()
	cleanup()
	print("mirror guard failures: ",errors)
	quit(1 if errors else 0)
