extends "res://tests/ferry_play.gd"

var echo

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=9 if mixed else 3
	build.roads[2]=9 if mixed else 2
	build.roads[3]=9
	build.roads[4]=int(queen)
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(g.dock_selected and not f.active and not echo.active,"no free-running striker in final wave")

func rotation():
	setup(true)
	check(g.bell_roads==[g.GALE,g.ALLEY,g.DOCK],"dock follows gale and alley")
	g.bell_index=2
	g.boss.pattern=8
	g.step(DT)
	check(g.bell_kind==g.DOCK and g.next_bell()==g.GALE,"last echo wraps to first route")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active and not echo.active,"queen has no dock echo")

func wait_for(state):
	for i in 240:
		if f.phase==state: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func begin_echo(side):
	g.hero=g.CENTER
	g.boss.p=g.CENTER+Vector2.RIGHT*20
	g.step(DT)
	check(g.bell_kind==g.DOCK and f.active and echo.active and is_same(f.foe,g.boss),"keeper borrows the dock")
	check(f.phase=="step" and not g.chimes.ready(g),"no turn during relocation")
	var before=f.left
	frames(4)
	check(is_equal_approx(before-f.left,4*DT),"one clock during step")
	if not wait_for("warn"): return false
	check(g.hp==8 and g.boss.p==f.p and f.p==g.CENTER+Vector2(320*side,0),"point-blank start and safe relocation")
	var offset=Vector2(side*104,-58)
	check(f.bells==[g.CENTER+offset,g.CENTER-offset] and g.chimes.ready(g),"mirrored bells in distance order")
	check(f.target==g.CENTER and g.chimes.fired==[false,false],"fresh initial aim")
	return true

func wait_sound(i):
	for frame in 165:
		if g.chimes.fired[i]:
			var distance=f.p.distance_to(f.bells[i])
			check(f.phase=="ring" and f.radius>=distance-0.001 and f.radius<=distance+echo.speed*DT+0.001,"sound on exact ring crossing")
			check(g.chimes.flashes[i]>0 and echo.speed==echo.rules.speed,"unturned bell flashes without slowing ring")
			return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"missing bell "+str(i))
	return false

func clear_state():
	check(not f.active and not echo.active and g.bell_kind==0 and f.phase=="idle","echo retired")
	check(f.foe==null and f.radius==0 and not f.rung,"keeper detached and ring removed")
	check(not g.chimes.spent and g.chimes.fired==[false,false] and g.chimes.flashes==[0.0,0.0],"both bell states cleared")

func retreat():
	setup()
	check(g.bell_roads==[g.DOCK] and g.next_bell()==g.DOCK,"dock alone occupies third attack")
	for side in [1,-1]:
		var previous=f.index
		var hp=g.boss.hp
		var pattern=2 if side==1 else 5
		g.boss.pattern=pattern
		g.boss.cd=0
		if not begin_echo(side): return
		check(f.index==previous+1,"new round on the other side")
		var initial=g.chimes.dir.duplicate()
		# Retreat beyond the maximum radius before the first bell sounds.
		frames(110,Vector2.LEFT*side)
		check(f.phase=="ring" and f.target==g.CENTER and g.chimes.dir==initial,"movement cannot retarget early")
		if not wait_sound(0): return
		var locked=g.hero
		var aim=f.bells[1].direction_to(locked)
		check(g.chimes.fired==[true,false] and not f.rung and not g.chimes.spent,"near bell only")
		check(not g.chimes.available(g,0) and g.chimes.available(g,1),"only the unsounded bell remains turnable")
		check(f.target==locked and g.chimes.dir[0]==initial[0] and g.chimes.dir[1].is_equal_approx(aim),"only the far bell reacquires")
		if side==1: frames(28,Vector2.UP)
		if not wait_sound(1): return
		check(f.target==locked and g.chimes.dir[1].is_equal_approx(aim),"far shot keeps its second lock")
		check(f.rung and g.chimes.spent and not g.chimes.duet and g.chimes.fired==[true,true],"both bells resolved once")
		check(g.hp==(8 if side==1 else 7) and not f.hit,"sidestep avoids far shot while staying put takes one hit")
		if not wait_for("rest"): return
		check(f.hits==0 and not f.hit,"walking clear avoids entire main ring")
		if not wait_for("idle"): return
		clear_state()
		check(g.boss.hp==hp and hp>0 and g.boss.pattern==pattern+1 and g.boss.cd>0,"no free return damage or extra pattern")

func cleanup():
	for outcome in ["restart","keeper","hunter"]:
		setup()
		if not begin_echo(1): return
		# Avoid the first beam but stay inside the advancing ring.
		g.hero=g.CENTER+Vector2.UP*150
		if not wait_sound(0): return
		check(g.hp==8 and not f.hit,"unhurt before main ring")
		var keeper=g.boss
		var hp=keeper.hp
		if outcome=="restart":
			frames(27)
			check(f.hit and f.hits==1 and g.hp==7 and not f.rung,"main ring hits between bells")
			g.invul=0
			frames(4)
			check(f.hits==1 and g.hp==7,"main ring cannot repeat damage")
			g.start_wave()
			check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.DOCK,"restart detaches living keeper and resets queue")
		elif outcome=="keeper":
			g.damage(keeper,hp+1,false,g.CROW)
			g.step(DT)
			check(g.win and g.kills==1,"one lethal interruption")
		else:
			g.hp=1
			frames(60)
			check(g.mode=="free_result" and not g.win and g.hp==0,"lethal wave ends hunt")
		clear_state()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.dock
	echo=g.bell_dock
	rotation()
	retreat()
	cleanup()
	print("bell dock failures: ",errors)
	quit(1 if errors else 0)
