extends "res://tests/ferry_play.gd"

func keeper(bridge=false):
	g.new_hunt()
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[1]=2 if bridge else 3
	g.free_build.roads[2]=5
	g.free_build.roads[3]=2
	g.growth.take(g.CROW,4)
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0

func start_echo():
	keeper()
	check(g.bell_roads==[g.LANCE] and g.next_bell()==g.LANCE,"lance is the keeper's first echo")
	g.step(DT)
	var ok=g.bell_kind==g.LANCE and f.echo and f.phase=="track" and f.members.size()==3
	check(ok,"third attack begins a single formation")
	return ok

func counter():
	if not start_echo(): return
	var hp=g.boss.hp
	# The keeper is above the horizontal shot. Only the backlash should
	# damage it, even though all three riders are hit by the same arrow.
	g.attack(g.CROW,g.hero,-f.dir,0,1.0,-1,false,true)
	key(KEY_Q)
	for i in 55:
		g.step(DT)
		if g.bell_kind==0: break
	check(g.boss.hp==hp-f.rules.echo_damage and g.boss.weak>=f.rules.echo_weak-2*DT,"single backlash and weakness")
	# The second pierced rider also receives the partner's transverse cut.
	var cut=g.crow_links.rule(g.FOX,g.crow_links.FOCUSED)
	check(g.current()==g.FOX and f.owner==g.CROW and g.dealt[g.CROW]>f.rules.echo_damage,"arrow and backlash keep original owner")
	check(g.crow_links.counters==1 and is_equal_approx(g.dealt[g.FOX],cut.damage*g.power),"only one partner cut belongs to fox")
	check(f.members.is_empty() and g.kills==0,"echo riders retire without free kills")
	check(g.bell_kind==0 and g.boss.windup==0 and g.boss.pattern==3 and g.boss.cd>0,"break finishes third attack once")
	frames(30)
	check(g.boss.hp==hp-f.rules.echo_damage and g.boss.pattern==3,"no repeated backlash or extra turn")

func unbroken(dodge):
	if not start_echo(): return
	var hp=g.hp
	var boss_hp=g.boss.hp
	var saw_rush=false
	var overlap=false
	for i in 330:
		if f.phase=="lock" and dodge and g.hero.y<g.CENTER.y+f.rules.width+45:
			g.walking=Vector2.DOWN
		else: g.walking=Vector2.ZERO
		# Bypass hurt immunity so a second rider cannot hide duplicate damage.
		g.invul=0
		g.step(DT)
		if f.phase=="rush":
			saw_rush=true
			if g.bell_kind!=g.LANCE or g.boss.pattern!=2 or g.boss.charge>0: overlap=true
		if g.bell_kind==0: break
	g.walking=Vector2.ZERO
	check(saw_rush and not overlap,"keeper waits until riders leave")
	check(f.members.is_empty() and g.bell_kind==0 and g.boss.pattern==3 and g.boss.cd>0,"one cooldown after the full pass")
	check(g.boss.hp==boss_hp and g.boss.weak<=0,"no backlash for unbroken formation")
	check(g.hp==hp if dodge else g.hp==hp-1,"sidestep is safe" if dodge else "entire charge hits only once")

func clear_on_death():
	if not start_echo(): return
	var riders=f.members.duplicate()
	g.damage(g.boss,g.boss.hp+1,false,g.CROW)
	g.step(DT)
	check(g.mode=="free_result" and g.win,"keeper defeat still ends the hunt")
	check(f.members.is_empty() and f.phase=="idle" and g.bell_kind==0,"cancel echo on keeper death")
	check(riders.all(func(e):return e.hp<=0 or e not in g.enemies),"no live riders after victory")
	check(g.kills==1,"retiring formation does not grant kills")

func lethal_counter():
	if not start_echo(): return
	g.boss.hp=f.rules.echo_damage
	g.chill(f.members[0],3,g.FOX)
	frames(1)
	check(g.mode=="free_result" and g.win and g.kills==1,"lethal backlash completes hunt without rider kills")
	check(g.final_hits[g.FOX]==1 and g.bell_kind==0 and not f.active,"counter credit retained")

func itinerary():
	keeper(true)
	check(g.bell_roads==[1,g.LANCE],"bridge before the pass")
	g.step(DT)
	check(g.bell_kind==1 and g.next_bell()==g.LANCE and f.members.is_empty(),"third attack still follows route order")

func crowded():
	keeper()
	for i in range(g.MOB_LIMIT-g.enemies.size()):
		g.spawn(0,g.FIELD.position+Vector2(35*(i%12),35*int(i/12)))
	g.update_enemy(g.boss,DT,null)
	check(g.bell_kind==0 and f.members.is_empty() and not g.boss.rays.is_empty(),"no room for riders falls back to radial shot")
	for i in 60: g.update_enemy(g.boss,DT,null)
	check(g.boss.pattern==3 and g.boss.charge==0 and not g.shots.is_empty(),"fallback fires normally without charging")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.lance
	itinerary()
	counter()
	unbroken(true)
	unbroken(false)
	clear_on_death()
	lethal_counter()
	crowded()
	print("lance echo failures: ",errors)
	quit(1 if errors else 0)
