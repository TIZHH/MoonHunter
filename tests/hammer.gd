extends SceneTree
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func guards():
	g.begin_hunt()
	g.road_flags=0 # Original forest formation
	g.wave=2
	g.start_wave()
	g.raid=g.plan_raid(5)
	g.direct_wave(g.TELEGRAPH)
	var pair=g.enemies.filter(func(e): return e.has("slam"))
	check(pair.size()==2,"two hammer guards")
	for i in 2:
		pair[i].p=g.hero+Vector2(150 if i==0 else -150,0)
		pair[i].cd=0
	return pair

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	var pair=guards()
	var plain=g.spawn(3,g.hero+Vector2(110,0))
	plain.cd=0
	g.update_enemy(plain,0.01,null)
	check(plain.windup==0 and not plain.has("slam"),"ordinary armor unaffected")
	for e in pair: g.update_enemy(e,0.01,null)
	check(pair[0].windup==g.SLAM_WINDUP and pair[1].windup==0,"one warning at a time")
	g.update_enemy(pair[0],g.SLAM_WINDUP-0.01,null)
	check(g.hp==8,"no early hit")
	g.update_enemy(pair[0],0.02,null)
	check(g.hp==7 and g.last_hit=="重甲落锤" and pair[0].charge==0,"single damage event")
	pair[0].cd=0
	g.update_enemy(pair[0],0.01,null)
	check(pair[0].windup<=0,"single cast")
	for dist in [g.SLAM_RADIUS-1,g.SLAM_RADIUS,g.SLAM_RADIUS+1]:
		var e=guards()[0]
		g.update_enemy(e,0.01,null)
		var point=e.slam
		g.hero+=Vector2.DOWN*dist
		check(g.in_slam(point)==(dist<=g.SLAM_RADIUS),"HUD includes exact hazard boundary")
		g.update_enemy(e,1,null)
		check(e.slam==point and g.hp==(7 if dist<=g.SLAM_RADIUS else 8),"locked boundary")
	for counter in ["wind","freeze","dash","bait","kill"]:
		var e=guards()[0]
		var lure=e.p+Vector2.UP*100 if counter=="bait" else null
		g.update_enemy(e,0.01,lure)
		match counter:
			"wind": g.pull(g.hero+Vector2.RIGHT*92,g.hero)
			"freeze": g.chill(e,3)
			"dash": g.do_dash()
			"bait": check(e.slam==lure,"bait locks initial aim")
			"kill": g.damage(e,999)
		g.update_enemy(e,1,null)
		check(g.hp==8,counter+" prevents damage")
		if counter in ["wind","freeze"]: check(e.pattern==1 and e.windup<=0,"interrupted cast spent")
	print("hammer checks failed: ",errors)
	quit(1 if errors else 0)
