extends "res://tests/ferry_play.gd"

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.counters==0,"retry restarts the same court")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=2.49
	frames(60)
	check(f.phase=="lock" and f.foe!=null,"fresh lock")

func play():
	key(KEY_ENTER)
	var build=g.free_build
	for i in 3: build.advance()
	g.wave=3
	g.hunt_seed=6801
	g.growth.take(g.CROW,4)
	key(KEY_W)
	key(KEY_Q)
	key(KEY_F)
	key(KEY_Q)
	var back=InputEventKey.new()
	back.keycode=KEY_G
	back.shift_pressed=true
	back.pressed=true
	for i in range(build.rules.roads[3].size()-4): g._input(back)
	check(g.free_road_name()=="藏锋庭" and g.guard_selected and build.roads[3]==4,"new court picker")
	check(build.returns[1] and build.links[0]==g.SHADE,"fox return and crow shade")
	await snap("guard_menu")
	key(KEY_ENTER)
	check(f.active and not g.save_failed and g.raid.is_empty(),"new route starts")
	frames(155)
	if not f.foe:
		check(false,"missing first guard")
		return
	var shield=f.foe
	await snap("guard_track")
	g.manual=true
	g.cursor=shield.p
	frames(70)
	print("first lock, energy ",f.energy," foes ",g.enemies.size()," hero ",g.hp)
	check(f.energy>0 and f.phase=="lock","natural arrow charges front")
	await snap("guard_lock")
	# Move just close enough for the stored shade and hunter to straddle the shield.
	frames(22,-shield.dir)
	g.manual=false
	key(KEY_E)
	g.attack_cd=INF
	g.walking=-shield.dir
	key(KEY_SPACE)
	frames(10,g.walking)
	print("pincer ",f.notice," spent ",f.spent," hits ",f.hits," owner ",f.owner)
	check(f.counters==1 and f.owner==g.CROW and f.spent>0,"shade pincer releases energy")
	await snap("guard_sweep")
	restart()
	g.subtle=true
	var hp=g.hp
	frames(50,Vector2.DOWN)
	await snap("guard_low")
	frames(93)
	check(g.hp==hp and f.phase=="idle" and f.counters==0,"walk out with no skill")
	restart()
	g.subtle=false
	shield=f.foe
	g.attack(g.CROW,g.hero,-shield.dir,0,1.0,-1,false,true)
	frames(17)
	check(f.energy>0,"arrow primes return")
	frames(10,-shield.dir)
	key(KEY_Q)
	g.manual=true
	g.cursor=g.hero-shield.dir*310
	g.request_card()
	g.attack_cd=INF
	g.manual=false
	check(f.phase=="lock" and g.blade.phase=="aim" and g.card_cd>0,"landing beyond fox slash did not break early")
	frames(30)
	check(g.guard_art.return_aligned(g),"blade is on course")
	var remaining=f.left
	f.left=g.blade.left-0.01
	check(not g.guard_art.return_aligned(g),"do not suggest a late blade")
	f.left=remaining
	var dest=g.blade.dest
	g.blade.dest=g.blade.p+Vector2.UP*150
	check(not g.guard_art.return_aligned(g),"a missed blade gives no cue")
	g.blade.dest=dest
	await snap("guard_blade")
	frames(44)
	check(f.counters==1 and f.owner==g.FOX and f.spent>0 and g.blade.hits>0,"return sweep reaches the rear")
	g.elapsed=11.49
	frames(1)
	check(f.phase=="track" and f.index==2 and f.energy==0,"second guard starts clean")
	frames(60)
	await snap("guard_other")
	frames(91)
	var before=f.left
	check(g.mode=="growth","growth during shield")
	frames(5)
	key(KEY_1)
	check(g.mode=="fight" and is_equal_approx(f.left,before),"shield clock paused")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.99
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==4 and not f.active and not f.foe and f.energy==0 and not g.bell_roads.has(g.WIRE),"no court actors or false wire on keeper")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/guard-play-"+DisplayServer.get_name()+".dat"
	f=g.guard
	await play()
	print("mirror guard play failures: ",errors)
	quit(int(errors>0))
