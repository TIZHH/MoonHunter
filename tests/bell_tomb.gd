extends "res://tests/ferry_play.gd"

var echo

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[0]=8
	build.roads[1]=9 if mixed else 3
	build.roads[2]=9 if mixed else 2
	build.roads[3]=9 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.invul=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(g.tomb_selected and not f.active and not echo.active,"no roaming pair before the keeper's third attack")

func rotation():
	setup(true)
	check(g.bell_roads==[g.TOMB,g.GALE,g.ALLEY,g.DOCK],"first act leads the full echo queue")
	g.step(DT)
	check(g.bell_kind==g.TOMB and g.next_bell()==g.GALE,"tomb advances to gale")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active and not echo.active,"queen never summons the pair")

func wait_for(subject,field,value,limit):
	for i in limit:
		if subject.get(field)==value: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+field+"="+str(value)+" at "+echo.phase+"/"+f.phase)
	return false

func start():
	setup()
	check(g.bell_roads==[g.TOMB],"standalone echo")
	g.step(DT)
	check(g.bell_kind==g.TOMB and echo.active and echo.phase=="step","keeper jumps before summoning")
	if not wait_for(echo,"phase","guard",60): return false
	var ready=f.active and f.phase=="pair" and null not in f.members
	check(ready and g.boss.p.is_equal_approx(echo.p),"one pair guarding the landing")
	if ready:
		for i in 2:
			var e=f.members[i]
			check(e.tomb_slot==i and e.hp==echo.rules.hp and (e.p.x-echo.p.x)*(2*i-1)>0,"one healthy beast per flank")
	return ready

func kill(e):
	g.damage(e,e.hp+1,false,g.CROW)

func cleared():
	check(not echo.active and echo.phase=="idle" and g.bell_kind==0 and not echo.broken and not echo.fired and not echo.warning,"echo retired")
	check(not f.active and f.members==[null,null] and f.phase=="idle" and not g.soul.pending,"no ghosts, beasts or pending sweep")
	check(g.shots.all(func(b):return not b.has("tomb_event")),"event rounds reclaimed")

func finish(hp):
	frames(90)
	check(echo.phase=="rest" and f.members==[null,null],"no extra first-act spawns during rest")
	if not wait_for(echo,"active",false,120): return
	cleared()
	check(g.boss.hp==hp and hp>0 and g.boss.pattern==3 and g.boss.cd>0,"one attack with no extra damage to keeper")

func discharge(hp):
	if not wait_for(echo,"warning",true,400): return
	check(not echo.broken and not echo.fired and g.shots.is_empty(),"visible warning before ring")
	if not wait_for(echo,"fired",true,100): return
	var shots=g.shots.filter(func(b):return b.has("tomb_event") and b.mask==-1 and b.t>0)
	check(shots.size()==echo.rules.count and echo.phase=="rest","single full ring at warning expiry")
	check(not f.active and f.members==[null,null],"ring retires any surviving guards immediately")
	check(g.boss.hp==hp and g.boss.weak<=0 and not echo.broken,"unsuccessful sweep cannot break guard")
	finish(hp)

func sweep(aligned,late=false):
	if not start(): return
	var hp=g.boss.hp
	if late:
		if not wait_for(echo,"warning",true,400): return
		frames(floori(echo.left/DT)-2)
		for i in 2:
			var e=f.members[i]
			e.p=echo.p+Vector2((2*i-1)*echo.rules.spread,0)
			e.speed=0
	elif not aligned:
		# Keep the same separation, but move both beasts off the keeper's row.
		var dy=150 if echo.p.y<=g.CENTER.y else -150
		for e in f.members: e.p.y+=dy
	kill(f.members[0])
	if late:
		frames(12)
		check(not echo.fired and echo.phase=="guard" and f.left>0,"late first kill extends the counter window past the volley deadline")
	check(f.phase=="down" and g.soul.aligned(g)==aligned,"preview matches the actual line")
	kill(f.members[1])
	check(f.clears==1 and g.soul.pending and g.boss.hp==hp,"wait for chained deaths before resolving")
	g.step(DT)
	check(not g.soul.pending and g.kills==2,"consume the pending sweep once")
	if not aligned:
		check(g.boss.hp==hp and not echo.broken,"a clear off the keeper's row misses")
		discharge(hp)
		return
	var total=g.soul.rules.damage*g.power+g.soul.rules.slash*g.other_power+echo.rules.damage
	check(echo.broken and echo.phase=="rest" and is_equal_approx(g.boss.hp,hp-total),"base sweep, fox slash and one break")
	check(g.boss.weak>=echo.rules.weak-DT and not echo.fired and g.shots.is_empty(),"break opens a punish window without a volley")
	check(not echo.counter(g) and echo.rays.is_empty(),"no repeat break or leftover warning rays")
	finish(hp-total)

func guard():
	if not start(): return
	var hp=g.boss.hp
	g.damage(g.boss,100,false,g.CROW)
	check(g.boss.hp==hp-100*echo.rules.guard_factor,"both guards shield the boss")
	kill(f.members[0])
	hp=g.boss.hp
	g.damage(g.boss,100,false,g.CROW)
	check(g.boss.hp==hp-100,"one down removes mitigation")
	frames(160)
	check(f.revived and not echo.protected_by_pair(g),"revival does not restore the shield")

func timeout():
	if not start(): return
	var hp=g.boss.hp
	frames(floori(echo.rules.guard/DT)-5)
	check(echo.phase=="guard" and not echo.warning and f.phase=="pair","intact pair remains through guard")
	discharge(hp)
	check(g.kills==0,"despawning both guards earns no kills")

func revival():
	if not start(): return
	var hp=g.boss.hp
	kill(f.members[1])
	frames(5)
	check(absf(f.left-(f.rules.window-5*DT))<0.001,"revive clock ticks exactly once per frame")
	if not wait_for(f,"phase","spent",170): return
	var copy=f.members[1]
	if copy==null:
		check(false,"missing revived guard")
		return
	check(f.revived and copy.get("tomb_copy",false) and copy.hp<copy.maxhp,"wounded replacement")
	kill(copy)
	frames(ceili(f.rules.window/DT)+1)
	check(f.phase=="spent" and f.members[1]==null and g.kills==1,"copy gives no kill or second life")
	kill(f.members[0])
	check(not g.soul.pending and g.kills==2 and not echo.broken,"late clear cannot counter")
	discharge(hp)

func interruptions():
	for retry in [true,false]:
		if not start(): return
		kill(f.members[0])
		var keeper=g.boss
		var hp=keeper.hp
		if retry:
			g.start_wave()
			check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.TOMB,"retry clears down timer and resets queue")
		else:
			kill(keeper)
			g.step(DT)
			check(g.win and g.kills==2,"keeper death does not credit surviving beast")
		cleared()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.tomb
	echo=g.bell_tomb
	rotation()
	guard()
	sweep(true)
	sweep(false)
	sweep(true,true)
	timeout()
	revival()
	interruptions()
	print("bell tomb failures: ",errors)
	quit(1 if errors else 0)
