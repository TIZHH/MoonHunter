extends "res://tests/ferry_play.gd"

func prepare():
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.hero=g.CENTER
	g.invul=0
	g.walking=Vector2.ZERO

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/pendulum-boundary.dat"
	key(KEY_ENTER)
	f=g.free_build
	for i in 3: f.advance()
	g.wave=3
	g.hunt_seed=6026
	g.growth.take(g.FOX,1)
	key(KEY_D)
	key(KEY_F)
	for i in 3: key(KEY_G)
	check(g.free_road_name()=="悬灯长廊" and f.returns[0],"route and blade setup")
	await snap("pendulum_road")
	key(KEY_ENTER)
	var lamp=g.pendulum
	check(lamp.active and not g.wire.active and not g.coil.active and not g.save_failed,"new road")
	frames(156)
	check(lamp.phase=="track","first track")
	await snap("pendulum_track")
	frames(44)
	check(lamp.phase=="lock","locked")
	await snap("pendulum_lock")
	g.walking=Vector2.DOWN
	key(KEY_SPACE)
	frames(11,Vector2.DOWN)
	check(lamp.counters==1 and lamp.phase=="return","dash counter")
	await snap("pendulum_return")
	frames(28)
	check(lamp.phase=="idle" and lamp.counters==1,"counter lands")
	await snap("pendulum_hit")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and lamp.active and lamp.counters==0 and f.roads[3]==3,"restore road without encounter state")
	prepare()
	g.subtle=true
	frames(198)
	frames(25,Vector2.RIGHT)
	await snap("pendulum_low")
	g.cursor=lamp.p
	g.manual=true
	g.cast_card()
	check(lamp.counters==1 and lamp.owner==g.CROW,"aimed throw intercepts at its landing")
	frames(80)
	check(lamp.counters==1,"return blade cannot trigger a second hit")
	g.subtle=false
	g.elapsed=11.98
	g.hero=g.CENTER
	g.attack_cd=INF
	g.card_cd=0
	frames(80)
	check(lamp.phase=="lock","second lock")
	g.hero=lamp.p+Vector2.RIGHT*122
	g.cursor=lamp.p+Vector2.LEFT*122
	g.manual=true
	g.cast_card()
	await snap("pendulum_blade")
	# Let the growth prompt freeze and resume the active return.
	frames(67)
	if g.mode=="growth":
		key(KEY_1)
		frames(50)
	check(lamp.counters==2,"second lamp countered by return")
	check(f.picks==1 and g.mode=="fight","growth interrupts and resumes action")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.99
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==4 and g.boss!=null and not lamp.active and lamp.foe==null,"boss starts clean")
	print("pendulum play errors ",errors)
	quit(int(errors>0))
