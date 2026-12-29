extends "res://tests/night_creatures.gd"

var guard
var r

func _capture(id):
	await snap("n1391_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n1391_"+id)

func _arena():
	arena(g.WOLF,g.FOX)
	g.hero=g.CENTER
	g.invul=0
	g.night.director.next_panther=INF

func _wall():
	_arena()
	key(KEY_E)
	var walls=g.zones.filter(func(z): return z.k=="wall")
	check(walls.size()==1 and walls[0].get("feather_guard",false),"wolf E arms one wall")
	return walls.front()

func _shot(origin,moth=true):
	g.projectile(origin,Vector2.LEFT*species.by_id.moth.shot_speed)
	var b=g.shots.back()
	if moth:
		b.moth_shot=true
		b.night_source=species.by_id.moth.name
	return b

func _burn():
	var wall=_wall()
	key(KEY_Q)
	check(g.current()==g.FOX,"leave the wolf wall behind")
	g.tick_effects(0.4)
	var b=_shot(g.hero+Vector2.RIGHT*220)
	var point=guard.preview(g,b)
	check(point!=null and point.x>wall.p.x and wall.feather_guard,"preview marks the incoming side without consuming the wall")
	if point==null: return
	var target=dummy(point.x-g.hero.x+24,25)
	var far=dummy(point.x-g.hero.x+r.radius+80)
	await _capture("ready")
	# Advance just the projectile to avoid mixing the regular fire wall
	# and burn ticks into the damage of this single interception.
	g.update_shots(220.0/b.v.length())
	check(g.hp==8 and g.shots.is_empty() and not wall.feather_guard and wall.t>0,"block before hunter and keep normal wall")
	check(target.burn>0 and target.fire_owner==g.WOLF and far.burn<=0 and far.hp==far.maxhp,"local burn belongs to wolf")
	check(is_equal_approx(g.dealt[g.WOLF],r.damage*g.power) and g.dealt[g.FOX]==0,"one burst credited to caster after Q")
	check(g.night.recap.event=="feather_guard","record wall interception")
	g.tick_effects(0.10)
	await _capture("burst")
	key(KEY_E)
	check(g.parries==0,"a consumed pellet cannot be reflected")
	b=_shot(g.hero+Vector2.RIGHT*220)
	check(guard.preview(g,b)==null,"spent wall has no preview")
	g.update_shots(220.0/b.v.length())
	check(g.hp==7 and g.last_hit==species.by_id.moth.name,"second pellet gets through")

func _front():
	var wall=_wall()
	g.hero=wall.p+Vector2.RIGHT*65
	g.tick_effects(0.4)
	var b=_shot(wall.p+Vector2.RIGHT*205)
	check(guard.preview(g,b)==null,"no protection on the wrong side")
	await _capture("front")
	# Both surfaces are crossed during this step. The nearer hero wins.
	g.update_shots(240.0/b.v.length())
	check(g.hp==7 and g.shots.is_empty() and wall.feather_guard,"do not block behind the hunter")
	check(g.night.recap.event.is_empty(),"no credit after taking the hit")

func _ordinary():
	var wall=_wall()
	var b=_shot(g.hero+Vector2.RIGHT*220,false)
	g.update_shots(220.0/b.v.length())
	check(g.hp==7 and wall.feather_guard,"ordinary enemy shots pass through without spending the guard")
	_arena()
	g.entry(g.WOLF,g.hero,Vector2.RIGHT,g.hero,1.0,-1)
	wall=g.zones.back()
	check(wall.k=="wall" and not wall.get("feather_guard",false),"indirect wall has no guard")
	b=_shot(g.hero+Vector2.RIGHT*220)
	check(guard.preview(g,b)==null,"no preview on indirect walls")
	g.update_shots(220.0/b.v.length())
	check(g.hp==7 and g.night.recap.event.is_empty(),"indirect wall lets moth shot pass")

func _arrival():
	var wall=_wall()
	# The later entry in the shot list reaches the wall first. Both
	# approach the wall within this step, but only one may use its charge.
	var late=_shot(g.hero+Vector2.RIGHT*220)
	var early=_shot(g.hero+Vector2(165,50))
	check(guard.preview(g,late)==null and guard.preview(g,early)!=null,"preview reserves the first arrival only")
	g.update_shots(165.0/late.v.length())
	check(not wall.feather_guard and g.shots.size()==1 and is_same(g.shots[0],late),"time of impact beats list order")
	wall=_wall()
	wall.t=0.05
	var b=_shot(g.hero+Vector2.RIGHT*220)
	check(guard.preview(g,b)==null,"no marker on a wall that expires before arrival")
	g.update_shots(220.0/b.v.length())
	check(g.hp==7 and g.night.recap.event.is_empty(),"wall expires before contact")

func _crowd():
	var wall=_wall()
	g.subtle=true
	g.power=1.25
	for i in int(r.limit)+2:
		dummy(wall.p.x-g.hero.x+30,(i-2)*6)
	var b=_shot(g.hero+Vector2.RIGHT*220)
	g.update_shots(220.0/b.v.length())
	var lit=g.enemies.filter(func(e): return e.burn>0)
	check(lit.size()==r.limit and is_equal_approx(g.dealt[g.WOLF],r.limit*r.damage*g.power),"bounded burst scales with attack")
	g.tick_effects(0.1)
	await _capture("subtle")
	g.subtle=false

func _geometry():
	var a=Vector2(-100,0)
	var b=Vector2(100,0)
	var axis=Vector2(0,50)
	check(is_equal_approx(guard.Contact.capsule(a,b,Vector2.ZERO,axis,20),0.4),"first entry, not the midline")
	check(is_equal_approx(guard.Contact.capsule(a,b,Vector2.ZERO,Vector2.ZERO,20),0.4),"zero-length wall")
	check(guard.Contact.capsule(a,a,a,axis,20)==0 and guard.Contact.capsule(b,b,a,axis,20)<0,"stationary bullet")
	check(is_equal_approx(guard.Contact.capsule(Vector2(-20,100),Vector2(-20,0),Vector2.ZERO,axis,20),0.5),"tangent to a rounded tip")
	check(guard.Contact.capsule(Vector2(-21,100),Vector2(-21,0),Vector2.ZERO,axis,20)<0,"parallel miss")
	check(is_equal_approx(guard.Contact.capsule(a.rotated(0.54),b.rotated(0.54),Vector2.ZERO,axis.rotated(0.54),20),0.4),"rotated wall")

func _overlap():
	var wall=_wall()
	var farther=g.zone("wall",wall.p+Vector2.RIGHT*86,wall.t)
	farther.axis=wall.axis
	farther.feather_guard=true
	var shot=_shot(g.hero+Vector2.RIGHT*300)
	g.update_shots(1.3)
	check(wall.feather_guard and not farther.feather_guard and shot.t<=0,"closest wall to the shooter spends its charge")
	wall=_wall()
	var bait=g.zone("bait",g.hero+Vector2.RIGHT*146,2)
	bait.caught=0
	shot=_shot(g.hero+Vector2.RIGHT*280)
	check(guard.preview(g,shot)==null,"decoy stands before the wall")
	g.update_shots(1.2)
	check(bait.caught==1 and wall.feather_guard and g.hp==8,"bait catches the pellet only once")
	bait.p=g.hero
	_shot(g.hero+Vector2.RIGHT*280)
	g.update_shots(1.2)
	check(bait.caught==1 and not wall.feather_guard and g.hp==8,"front wall takes priority over decoy")
	# Non-moth rounds still use the regular decoy path, even with a wall.
	for i in int(g.decoy.capacity):
		_shot(g.hero+Vector2.RIGHT*220,false)
		g.update_shots(220.0/species.by_id.moth.shot_speed)
	check(bait.caught==g.decoy.capacity and g.hp==7,"normal decoy capacity and overflow after a wall block")

func _aim():
	_arena()
	dummy(-120)
	_shot(g.hero+Vector2.RIGHT*220)
	key(KEY_E)
	check(g.zones.back().p.x>g.hero.x and g.aim.x<0,"basic E faces an inbound shot independently of normal aim")
	_arena()
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*200
	_shot(g.hero+Vector2.RIGHT*220)
	# The key handler normally replaces these two values with the live mouse.
	g.request_card()
	check(g.zones.back().p.x<g.hero.x,"keep manual wall direction")
	g.manual=false

func _ordinary_moth():
	_arena()
	var e=_spawn("moth",310)
	frames(1)
	key(KEY_E)
	frames(59)
	check(g.shots.filter(func(b): return b.has("moth_shot")).size()==2,"unmarked moth uses real pellets")
	check(g.shots.filter(func(b): return guard.preview(g,b)!=null).size()==1,"symmetric incoming pair shares a single interception")
	await _capture("ordinary")
	frames(61)
	check(g.shots.filter(func(b): return b.has("moth_shot")).size()==1 and g.night.recap.event=="feather_guard","one passes, one bursts")

func _pair():
	_arena()
	g.elapsed=370.46
	g.night.director.resume(g)
	frames(1)
	var east=species.wings.second
	check(east!=null,"double moths arrived")
	if east==null: return
	for i in 220:
		if east.windup>0: break
		frames(1)
	check(east.windup>0,"second shot locked")
	key(KEY_E)
	frames(62)
	var wall=g.zones.filter(func(z): return z.get("feather_guard",false)).front()
	print("wall ",wall.p if wall!=null else "spent"," hero ",g.hero," aim ",g.aim)
	check(wall!=null and wall.p.x>g.hero.x,"automatic base wall faces incoming direct pellet")
	key(KEY_Q)
	await _capture("pair")
	for i in 91:
		if guard.fired_at>0: break
		frames(1)
	check(guard.fired_at>0 and g.hp==8 and g.current()==g.FOX,"primary incoming shot blocked after switching")
	frames(5)
	await _capture("caught")
	frames(34)
	print("cross ",guard.fired_at," health ",g.hp," parries ",g.parries)
	check(g.hp==8 and g.parries==0,"no double reward or damage in the live formation")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	guard=g.night.fire_guard
	r=guard.rules
	await _burn()
	await _front()
	_ordinary()
	_arrival()
	await _crowd()
	_geometry()
	_overlap()
	_aim()
	await _ordinary_moth()
	await _pair()
	print("night fire guard failures: ",errors)
	quit(int(errors>0))
