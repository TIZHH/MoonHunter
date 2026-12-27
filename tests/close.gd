extends SceneTree
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,desc):
	if not ok:
		errors+=1
		printerr("FAIL ",desc)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.pair=[g.WOLF,g.FOX]
	g.begin_hunt()
	g.enemies.clear()
	var p=g.hero
	var e=g.spawn(3,p+Vector2(500,0))
	check(g.attack(g.WOLF,p,Vector2.RIGHT,0,1,-1,false,false)<0.1 and g.shots.is_empty(),"no automatic dry fire")
	g.attack(g.WOLF,p,Vector2.RIGHT,0,1,-1,false,true)
	check(g.shots.size()==5,"manual fire")
	for i in 4: g.projectile(p+Vector2(88,i*9),Vector2.LEFT*205)
	g.projectile(p+Vector2(140,0),Vector2.LEFT*205)
	g.deflect(p,1)
	check(g.parries==4 and g.shots.size()==6,"enemy bullets only")
	check(e.hp==e.maxhp-48,"three counter limit")
	g.collection=[g.THROW,g.SHADE]
	g.manual=true
	g.cursor=p+Vector2(300,0)
	g.projectile(p+Vector2(300,90),Vector2.UP*155)
	g.projectile(p+Vector2(41,0),Vector2.LEFT*155)
	g.switch_mask()
	check(g.parries==5 and g.shots.size()==7,"thrown blade parries at destination")
	g.shots.clear()
	g.enemies.clear()
	e=g.spawn(3,p+Vector2(75,0))
	g.attack(g.WOLF,p,Vector2.RIGHT,0,1,-1,false,false)
	for i in 10: g.update_shots(1.0/60)
	check(e.burn>0 and e.push.x>0 and e.hp==e.maxhp-5*g.weapon(g.WOLF).damage,"all five pellets before push")
	g.shots.clear()
	g.enemies.clear()
	for i in range(-1,2): g.spawn(0,p+Vector2(300,40*i))
	g.attack(g.WOLF,p,Vector2.RIGHT,0,1,g.ICE,false,false)
	for i in 35: g.update_shots(1.0/60)
	check(g.enemies.any(func(m):return m.push.x>0),"three separate hits produce one shockwave")
	check(g.enemies.all(func(m):return m.burn==0),"split hits do not ignite")
	print("close-range checks failed: ",errors)
	quit(1 if errors else 0)
