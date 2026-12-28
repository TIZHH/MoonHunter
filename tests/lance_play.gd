extends "res://tests/ferry_play.gd"

func clear_field():
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.hero=g.CENTER
	g.manual=false

func until_phase(phase):
	for i in 180:
		if f.phase==phase: return true
		frames(1)
	check(false,"missing phase "+phase)
	return false

func play():
	var build=g.free_build
	f=g.lance
	key(KEY_ENTER)
	for i in 2: build.advance()
	g.wave=2
	g.hunt_seed=6403
	g.growth.take(g.CROW,4)
	g.growth.take(g.FOX,0)
	var back=InputEventKey.new()
	back.keycode=KEY_G
	back.shift_pressed=true
	back.pressed=true
	for i in range(build.rules.roads[2].size()-5): g._input(back)
	check(g.free_road_name()=="断锋隘" and build.roads[2]==5,"reverse road picker")
	await snap("lance_menu")
	key(KEY_ENTER)
	check(f.active and g.raid.is_empty() and not g.save_failed,"new road")
	frames(181)
	check(f.phase=="track" and f.members.size()==3,"natural start")
	await snap("lance_track")
	if f.members.is_empty(): return
	g.manual=true
	g.cursor=f.members[2].p
	for i in 70:
		frames(1)
		if f.breaks: break
	check(f.breaks==1,"aim into the column")
	await snap("lance_break")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.breaks==0 and g.weapon(g.CROW).focused,"restart saved wave")
	clear_field()
	g.subtle=true
	g.elapsed=2.99
	if not until_phase("lock"): return
	frames(18)
	await snap("lance_lock")
	var hp=g.hp
	frames(26,Vector2.UP)
	if not until_phase("rush"): return
	frames(20)
	await snap("lance_dodge")
	if not until_phase("idle"): return
	check(g.hp==hp and not f.breaks,"no skill sidestep")
	g.subtle=false
	g.hero=g.CENTER
	g.elapsed=11.99
	frames(124)
	check(g.mode=="growth" and f.phase=="lock","draft interrupts the second charge")
	var saved_time=f.left
	frames(10)
	check(f.left==saved_time,"charge clock paused")
	key(KEY_1)
	check(g.mode=="fight" and f.phase=="lock","return from draft")
	if f.members.is_empty(): return
	g.hero=f.members[0].p+f.dir*155
	key(KEY_E)
	check(g.card_cd>0 and f.breaks==1 and f.phase=="idle","wind breaks on live E")
	frames(6)
	await snap("lance_wind")
	var cooldown=g.card_cd
	g.walking=-f.dir
	key(KEY_SPACE)
	frames(12,-f.dir)
	check(g.resonance_uses==1 and not g.bond.ready and g.card_cd>0 and g.card_cd<cooldown,"wind into resonance")
	await snap("lance_follow")
	frames(100)
	check(g.delayed.is_empty() and f.breaks==1,"echo never grants a second break")
	clear_field()
	g.elapsed=21.99
	frames(1)
	if f.members.is_empty(): return
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd==0 and g.other_card_cd>0,"swap without casting")
	g.hero=f.members[1].p+Vector2.DOWN*85
	g.attack_cd=0
	frames(1)
	check(f.breaks==2 and f.phase=="idle","full moon catches the column from the side")
	frames(7)
	await snap("lance_wide")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.99
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==3 and not f.active and f.members.is_empty(),"next wave has no riders")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/lance-play.dat"
	await play()
	print("lance play failures: ",errors)
	quit(int(errors>0))
