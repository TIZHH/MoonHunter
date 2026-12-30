extends SceneTree

var g
var failures=0

func check(ok,reason):
	if ok: return
	failures+=1
	print("FAIL ",reason)

func _initialize():
	call_deferred("run")

func shield():
	g.begin_run(0,172)
	var beetle=null
	for e in g.enemies:
		if e.get("species","")=="beetle": beetle=e
	check(beetle!=null and g.enemies.size()==6,"shield replaces a runner")
	if beetle==null: return
	var axis=beetle.p.direction_to(g.hero)
	check(beetle.dir.is_equal_approx(axis) and beetle.r>g.enemies[0].r,"shield starts facing hunter")
	g.enemies.clear()
	g.enemies.append(beetle)
	g.firearm.profile.crit=0
	g.manual=false
	g.choose_aim()
	var before=beetle.hp
	g.firearm.shoot(g,false)
	g.firearm.tick(g,0.5)
	var front=before-beetle.hp
	check(is_equal_approx(front,g.firearm.profile.damage*g.night.creatures.by_id.beetle.factor),"front blocks part of automatic shot")
	g.hero=beetle.p-axis*115
	g.cursor=beetle.p
	g.manual=true
	g.choose_aim()
	before=beetle.hp
	g.firearm.shoot(g,true)
	g.firearm.tick(g,0.5)
	check(is_equal_approx(before-beetle.hp,g.firearm.profile.damage),"mouse shot from behind bypasses shell")
	g.update_enemy(beetle,0.1,null)
	check(absf(axis.angle_to(beetle.dir))<0.2,"turn leaves time to flank")

func opening_arrow():
	g.begin_run(0,172)
	var archer=null
	for e in g.enemies:
		if e.k==2: archer=e
	check(archer!=null,"archer on opening flank")
	if archer==null: return
	var dt=1.0/60.0
	for i in 120:
		g.step(dt)
		if archer.windup>0: break
	check(archer.windup>0.5 and g.shots.is_empty(),"red arrow line before release")
	var axis=archer.dir
	g.queue_redraw()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if OS.get_environment("SOLO_CAPTURE")=="1":
			root.get_texture().get_image().save_png("res://.build/solo-foes.png")
	g.walking=Vector2.UP
	for i in 40: g.step(dt)
	check(g.shots.size()==1 and g.shots[0].v.normalized().is_equal_approx(axis),"sidestep leaves arrow on its locked line")

func first_minute():
	g.begin_run(1,172)
	var d=g.night.director
	var packs=0
	var count=0
	var roles={}
	var sample=[]
	var at=0.0
	while g.next_spawn<60 and packs<40:
		g.enemies.clear()
		g.elapsed=g.next_spawn
		d.pack(g)
		for e in g.enemies:
			roles[d._role(e)]=e.hp
			check(e.hp==e.maxhp,"health ceiling follows role")
		if packs==4:
			at=g.elapsed
			for e in g.enemies: sample.append([e.k,e.p,e.hp])
		packs+=1
		count+=g.enemies.size()
	check(packs==26 and count<48,"same schedule with fewer runners")
	check(roles.has_all(["runner","charger","armor","bat","archer","beetle"]),"distinct early threats")
	if roles.has_all(["runner","charger","armor"]):
		check(roles.armor>roles.charger and roles.charger>roles.runner,"durability varies by silhouette")
	g.enemies.clear()
	g.elapsed=at
	d.resume(g)
	d.pack(g)
	var resumed=[]
	for e in g.enemies: resumed.append([e.k,e.p,e.hp])
	check(not sample.is_empty() and resumed==sample,"same formation after resuming the clock")
	check(d._role({})=="" and d._role({"k":g.BOSS})=="","unrelated enemies ignored")
	print("solo first minute packs ",packs,", bodies ",count)

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	shield()
	await opening_arrow()
	first_minute()
	g.queue_free()
	await process_frame
	print("solo enemies failures: ",failures)
	quit(int(failures>0))
