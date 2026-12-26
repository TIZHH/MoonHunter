extends SceneTree
var g
var errors=0
const DT=1.0/60

func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		errors+=1
		printerr("FAIL ",message)

func incoming(kind):
	g.begin_hunt()
	g.enemies.clear()
	g.attack_cd=99
	g.next_spawn=99
	var e=g.spawn(kind,g.hero+Vector2(196,0))
	e.cd=0
	g.start_warning(e,Vector2.LEFT)
	e.windup=0.005
	return e

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for kind in [1,2]:
		var e=incoming(kind)
		g.pull(g.hero+Vector2(0,86),g.hero)
		g.update_enemy(e,DT,null)
		check(g.shots.is_empty() and e.charge<=0 and e.windup<=0 and e.rays.is_empty(),"no immediate attack from relocated enemy "+str(kind))
		for i in 60:
			g.update_enemy(e,DT,null)
			if e.windup>0: break
		check(e.windup>=0.57 and e.dir.dot(e.p.direction_to(g.hero))>0.99,"reacquire player with full warning")
		e=incoming(kind)
		g.chill(e,3)
		check(e.windup<=0 and e.rays.is_empty(),"freeze removes old telegraph")
		for i in 92: g.update_enemy(e,DT,null)
		check(e.ice<=0 and e.charge<=0 and g.shots.is_empty(),"no surprise strike on thaw")
		e=incoming(kind)
		e.windup=0.25
		g.zone("wind",g.hero+Vector2(115,0),1.5)
		var flashes=0
		for i in 88:
			g.step(DT)
			if e.windup>0 or e.charge>0 or not g.shots.is_empty(): flashes+=1
		check(flashes==0 and e.charge<=0 and g.shots.is_empty(),"wind field avoids warning flicker")
	var runner=incoming(1)
	g.update_enemy(runner,DT,null)
	check(runner.charge>0,"charge launched")
	g.pull(g.hero+Vector2(86,0),g.hero)
	check(runner.charge<=0 and runner.cd>3,"cancel active charge without resetting cooldown")
	runner=incoming(1)
	g.update_enemy(runner,DT,null)
	g.chill(runner,2)
	check(runner.charge>0,"partial frost does not interrupt")
	g.chill(runner,1)
	check(runner.charge<=0,"freeze interrupts active charge")
	var boss=incoming(g.BOSS)
	var origin=boss.p
	g.pull(g.hero,g.hero)
	g.chill(boss,3)
	g.update_enemy(boss,DT,null)
	check(boss.charge>0 and boss.weak>0 and boss.p==origin,"boss warning and position preserved")
	print("interruption failures: ",errors)
	quit(1 if errors else 0)
