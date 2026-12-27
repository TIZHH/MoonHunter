extends "res://tests/ferry_play.gd"

func setup(main,sub):
	g.new_hunt()
	g.pair=[main,sub]
	var build=g.free_build
	for i in 2: build.advance()
	g.wave=build.stage
	build.roads[2]=6
	g.launch_wave()
	check(f.active and not g.star.active and not g.lance.active and not g.outpost.active,"cart road only")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.hero=g.CENTER+Vector2.DOWN*150
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.foe==null,"no early cart")
	frames(1)
	check(f.phase=="delivery" and f.foe!=null and f.foe.has("fire_cart") and f.dir==Vector2.RIGHT,"first delivery")

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func reverse(sub):
	setup(g.CROW if sub==g.FOX else g.FOX,sub)
	g.hero=g.CENTER
	for i in 150:
		if f.blocking(g.hero): break
		g.step(DT)
	check(f.blocking(g.hero) and not f.blocking(f.p-f.dir*60),"only the front can stop the cart")
	var stopped=f.p
	frames(12)
	check(f.p==stopped and f.hold>0 and f.phase=="delivery","standing in front pauses delivery")
	frames(18)
	check(f.phase=="return" and f.counters==1 and f.dir==Vector2.LEFT and f.owner==sub,"hold reverses one cart")
	check(g.kills==0 and f.foe==null,"nonlethal capture")
	# Replace the escort with durable stationary targets. Step only the cart
	# during the return to isolate impact damage from later burn ticks.
	g.enemies.clear()
	key(KEY_Q)
	var row=[]
	var side=[]
	for i in 8:
		var p=f.p+f.dir*(60+i*44)
		if sub==g.FOX: p+=Vector2.UP*62
		if sub==g.STAG and i%2:
			p=row.back().p+Vector2.DOWN*70
			side.append(target(p))
			row.append(side.back())
		else: row.append(target(p))
	var outside=target(f.p+Vector2.UP*200)
	var before=g.dealt[sub]
	for i in 60:
		if f.phase=="idle": break
		f.tick(g,DT)
	var hit=row.filter(func(e):return e.hp<e.maxhp)
	var r=f.rules.masks[sub]
	check(f.phase=="idle" and f.hits==f.rules.limit and hit.size()==f.hits,"shared six-target limit")
	check(f.owner==sub and g.current()==sub and is_equal_approx(g.dealt[sub]-before,f.hits*r.damage),"reserve retains credit after switching")
	for e in hit:
		check(is_equal_approx(e.maxhp-e.hp,r.damage),"one impact per target")
		if sub==g.CROW: check(e.frost==2,"two frost layers")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"wolf lights the return")
	if sub==g.STAG: check(side.filter(func(e):return e.hp<e.maxhp).size()==3,"three jumps share the impact budget")
	check(outside.hp==outside.maxhp and f.misses==0 and g.bond.count==0,"no stray damage or weapon callbacks")

func shots():
	setup(g.CROW,g.FOX)
	frames(24)
	g.hero=f.p+Vector2.DOWN*150
	for i in 3:
		g.attack(g.CROW,g.hero,Vector2.UP,0,1.0,-1,false,true)
		if i==2: key(KEY_Q)
		for j in 16: g.update_shots(DT)
		check(f.marks==i+1,"one mark per arrow")
	frames(1)
	check(f.phase=="return" and f.owner==g.CROW and f.counters==1,"last contact after switching selects current reserve")
	setup(g.WOLF,g.STAG)
	frames(24)
	g.hero=f.p+Vector2.DOWN*70
	for mult in [0.5,1.0]:
		g.attack(g.WOLF,g.hero,Vector2.UP,0,mult,-1,false,true)
		for j in 12: g.update_shots(DT)
		check(f.marks==(0 if mult<1 else f.rules.marks),"shade ignored, real pellets count separately")
	frames(1)
	check(f.counters==1 and f.owner==g.STAG and g.kills==0,"one volley cannot take the cart twice")

func capture():
	setup(g.FOX,g.WOLF)
	frames(24)
	g.hero=f.p+Vector2.DOWN*170
	key(KEY_E)
	g.attack_cd=INF
	frames(1)
	check(g.card_cd>0 and f.phase=="return" and f.owner==g.WOLF and g.kills==0,"real wind captures outside blade reach")
	setup(g.FOX,g.CROW)
	frames(24)
	g.damage(f.foe,999,false,g.FOX)
	frames(1)
	check(f.phase=="return" and f.owner==g.CROW and f.counters==1 and g.kills==1,"only lethal capture awards a kill")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.owner<0 and f.counters==0,"wave clears active return")

func freeze():
	setup(g.CROW,g.FOX)
	frames(48)
	var paused=f.p
	g.chill(f.foe,3)
	frames(15)
	check(f.p==paused and f.hold==0 and f.marks==0,"freezing stops the wheels without a free capture")
	g.hero=f.p+f.dir*65
	frames(31)
	check(f.phase=="return" and f.counters==1,"can block a frozen cart")

func delivery():
	setup(g.FOX,g.WOLF)
	frames(100)
	var escort=g.enemies.filter(func(e):return e.has("cart_escort"))
	check(escort.size()==2 and escort.all(func(e):return g.fixed_caster(e)),"two escorts follow before delivery")
	for i in 360:
		if f.phase=="idle": break
		g.step(DT)
	check(f.phase=="idle" and f.misses==1 and f.counters==0 and f.foe==null,"unopposed delivery succeeds")
	check(g.enemies.size()==escort.size()+2 and g.kills==0,"delivery adds two pursuers beyond the escort")
	check(escort.all(func(e):return e in g.enemies) and g.enemies.all(func(e):return e.k==0 and not e.has("cart_escort") and not g.fixed_caster(e)),"escort and reinforcements can all chase")
	frames(10)
	check(g.enemies.size()==4 and f.misses==1,"no duplicate reinforcement")
	g.elapsed=f.rules.events[1]-DT*0.5
	frames(1)
	check(f.index==2 and f.phase=="delivery" and f.owner<0 and f.marks==0 and f.hold==0,"next cart starts fresh")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.cart
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: reverse(sub)
	shots()
	capture()
	freeze()
	delivery()
	print("fire cart failures: ",errors)
	quit(1 if errors else 0)
