extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[0]=8 if mixed else 0
	build.roads[1]=9 if mixed else 3
	build.roads[2]=10
	build.roads[3]=10 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	g.invul=0
	check(g.powder_selected and not g.powder.active and not f.active,"store remembered without an active rat or barrel")

func rotation():
	setup(true)
	check(g.bell_roads==[g.TOMB,g.GALE,g.POWDER,g.SAW],"third act echo between gale and blade")
	g.bell_index=2
	g.boss.pattern=8
	g.step(DT)
	check(g.bell_kind==g.POWDER and g.next_bell()==g.SAW,"third echo advances to the fourth")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen skips powder")

func wait_for(state):
	for i in 220:
		if f.phase==state: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func fan():
	setup()
	g.hero=g.CENTER
	g.boss.p=g.hero+Vector2.RIGHT*20
	g.step(DT)
	check(g.bell_roads==[g.POWDER] and g.bell_kind==g.POWDER and f.active and f.phase=="step","standalone echo on third attack")
	var before=f.left
	frames(4)
	check(is_equal_approx(before-f.left,4*DT),"one step clock")
	if not wait_for("warn"): return false
	check(g.hp==8 and g.boss.p.is_equal_approx(f.start),"safe relocation at point blank")
	check(not f.freeze(g) and not f.kick(g),"cannot act on an unlit barrel")
	if not wait_for("fan"): return false
	check(f.rays.size()==3 and f.sparks.size()==3 and f.rays[1]==f.barrel,"middle spark aims at the barrel")
	return f.rays.size()==3 and f.sparks.size()==3

func cleared():
	check(g.bell_kind==0 and not f.active and f.phase=="idle" and not f.broken,"echo released")
	check(f.rays.is_empty() and f.sparks.is_empty(),"no fan projectiles retained")
	check(not f.used_ice and f.burn_left==0 and f.hits==0,"no next-round fuse, ice or damage")

func wings():
	for side in [0,2]:
		if not fan(): return
		g.hero=f.start.lerp(f.rays[side],0.72)
		frames(12)
		check(f.sparks[1]==f.spark and f.spark!=f.barrel,"three moving sparks before ignition")
		if not wait_for("burn"): return
		check(f.hit and f.hits==1 and g.hp==7,"one contact on wing "+str(side))
		g.hero=f.p
		if not wait_for("rest"): return
		check(f.hits==2 and g.hp==6 and not f.broken,"explosion separate from the wing hit")
		frames(12)
		check(g.hp==6 and f.hits==2,"no repeat blast")

func blast():
	for mode in ["edge","outside","dash"]:
		if not fan(): return
		g.hero=f.barrel
		if not wait_for("burn"): return
		check(g.hp==8 and f.hits==0,"middle spark lights the barrel without damage")
		var hp=g.boss.hp
		if mode=="dash":
			frames(maxi(0,ceili(f.left/DT)-2))
			g.walking=Vector2.LEFT
			g.do_dash()
			g.walking=Vector2.ZERO
			g.invul=0
		else:
			g.hero=f.p+Vector2.LEFT*(f.rules.radius+int(mode=="outside"))
		if not wait_for("rest"): return
		check(f.hits==int(mode=="edge") and g.hp==8-f.hits,"blast boundary "+mode)
		if not wait_for("idle"): return
		cleared()
		check(g.boss.hp==hp and g.boss.pattern==3 and g.boss.cd>0,"unanswered blast consumes one attack")

func freeze_timer():
	if not fan() or not wait_for("burn"): return
	frames(34)
	var remaining=f.left
	check(f.freeze(g) and f.phase=="frozen" and f.used_ice,"freeze mid-fuse")
	frames(45)
	check(f.phase=="frozen" and is_equal_approx(f.burn_left,remaining) and not f.freeze(g),"frozen fuse cannot tick or refreeze")
	if not wait_for("burn"): return
	check(absf(f.left-remaining)<=DT+0.001 and not f.freeze(g),"thaw resumes only the unused fuse")
	if not wait_for("rest"): return
	check(g.hp==7 and f.hits==1,"one blast after thaw")

func interruptions():
	for outcome in ["retry","keeper","hunter","title"]:
		if not fan() or not wait_for("burn"): return
		var keeper=g.boss
		var hp=keeper.hp
		check(f.freeze(g),"interrupt during freeze")
		match outcome:
			"retry":
				check(f.kick(g) and not f.kick(g),"frozen barrel can roll only once")
				frames(8)
				check(f.phase=="roll" and f.p.is_equal_approx(f.barrel.lerp(f.start,f.progress)) and f.burn_left==0,"rolling pauses no residual fuse")
				g.start_wave()
				check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.POWDER,"restart preserves route and resets queue")
			"keeper":
				g.damage(keeper,hp+1,false,g.CROW)
				g.step(DT)
				check(g.win and g.kills==1,"keeper death cancels powder")
			"hunter":
				g.hp=1
				g.hero=f.p
				frames(280)
				check(g.mode=="free_result" and not g.win and g.hp==0 and keeper.hp==hp,"lethal blast ends run")
			"title":
				key(KEY_ESCAPE)
				key(KEY_T)
				check(g.mode=="title" and keeper.hp==hp,"exit leaves keeper alive")
		cleared()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bell_powder
	rotation()
	wings()
	blast()
	freeze_timer()
	interruptions()
	print("bell powder failures: ",errors)
	quit(1 if errors else 0)
