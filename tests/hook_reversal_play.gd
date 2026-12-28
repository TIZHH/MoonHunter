extends "res://tests/ferry_play.gd"

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.counters==0 and f.foe==null,"checkpoint restarts bridge")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(195)

func play():
	key(KEY_ENTER)
	g.free_build.advance()
	g.wave=1
	g.hunt_seed=6603
	g.growth.take(g.CROW,4)
	key(KEY_G)
	key(KEY_G)
	check(g.free_road_name()=="雾潮栈桥","road picker")
	await snap("hook_menu")
	key(KEY_ENTER)
	check(f.active and g.crab.active and not g.save_failed,"bridge")
	frames(195)
	check(f.valid() and f.in_tide(g) and g.crab.protects(g.hero),"first hook and shelter overlap")
	await snap("hook_aim")
	if not f.valid(): return
	g.cursor=f.p
	g.manual=true
	var hook=f.foe
	var knot=f.p
	for i in 54:
		frames(1)
		if f.counters>0: break
	check(f.counters==1 and f.owner==g.CROW and hook.p.distance_to(knot)<1,"manual piercing shot")
	g.attack_cd=INF
	frames(4)
	await snap("hook_tow")
	g.manual=false
	for i in 120:
		if g.elapsed>4.52: break
		frames(1)
	check(g.stage.frozen>0 and hook.ice>0 and not g.stage.struck,"tide freezes enemy, shelter protects hunter")
	await snap("hook_freeze")
	restart()
	g.subtle=true
	await snap("hook_low")
	key(KEY_E)
	check(f.counters==1 and g.card_cd>0,"real wind E")
	var before=g.card_cd
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd==0 and g.other_card_cd==before and f.counters==1,"per-mask cooldowns")
	frames(6)
	await snap("hook_wind")
	restart()
	g.subtle=false
	var dir=g.hero.direction_to(f.p)
	g.walking=dir
	key(KEY_SPACE)
	frames(10,dir)
	check(f.counters==1 and g.hp==8,"cross the knot")
	await snap("hook_dash")
	restart()
	hook=f.foe
	frames(34,Vector2.DOWN)
	frames(54)
	check(g.hp==8 and f.counters==0 and hook.windup<=0 and not f.valid(),"sidestep hook and tide")
	g.elapsed=9
	frames(1)
	check(g.mode=="growth","original reward time")
	key(KEY_1)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.foe==null,"no stale hook in next act")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/hook-reversal-play.dat"
	f=g.reversal
	await play()
	print("hook play failures: ",errors)
	quit(int(errors>0))
