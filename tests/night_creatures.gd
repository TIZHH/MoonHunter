extends "res://tests/night_weapons.gd"

var species

func _spawn(id,x):
	var e=g.spawn(0,g.hero+Vector2(x,0))
	species.assign(g,e,id,1.0,1.0)
	e.cd=0.0
	return e

func _reset():
	arena(g.CROW,g.WOLF)
	g.invul=0
	g.hero=g.CENTER
	g.night.director.next_panther=INF

func _start(id,x):
	_reset()
	var e=_spawn(id,x)
	g.update_enemy(e,DT,null)
	check(e.windup>0 and g.hp==8,"warning first "+id)
	return e

func _resolve(e):
	for i in 140:
		if e.windup<=0 and e.charge<=0: break
		g.update_enemy(e,DT,null)
	check(e.windup<=0 and e.charge<=0,"finished "+e.species)

func _approach():
	_reset()
	var e=_spawn("bat",260)
	var p=e.p
	for i in 30: g.update_enemy(e,DT,null)
	check(e.p.x<p.x and absf(e.p.y-p.y)>1,"bat flanks")
	e.p=g.hero+Vector2.RIGHT*30
	for i in 10: g.update_enemy(e,DT,null)
	check(e.windup>0 and g.hp==8,"no silent bat contact")
	_resolve(e)
	check(g.hp==7 and g.last_hit=="暮翼蝠","bat dive")
	_reset()
	e=_spawn("beetle",150)
	g.damage(e,10,true,g.CROW,g.hero)
	check(is_equal_approx(e.maxhp-e.hp,4.8),"front shell")
	var before=e.hp
	g.damage(e,10,true,g.CROW,e.p+Vector2.RIGHT)
	g.damage(e,10,false,g.WOLF)
	check(is_equal_approx(before-e.hp,20.0),"back and burn bypass")
	check(not g.night.hammer.in_blast(g,e.p,e),"not an ordinary runner")
	g.hero=e.p+Vector2.RIGHT*90
	g.update_enemy(e,DT,null)
	check(e.dir.x<0,"shell turns gradually")

func _support():
	_reset()
	var e=_spawn("lantern",180)
	var ally=dummy(90)
	ally.hp=100
	g.update_enemy(e,DT,null)
	check(e.windup>0 and is_same(ally,e.patient),"wounded companion selected")
	_resolve(e)
	check(ally.hp==125 and g.hp==8,"bounded heal")
	e.cd=0
	g.update_enemy(e,DT,null)
	ally.hp=0
	g.update_enemy(e,DT,null)
	check(ally.hp==0 and e.windup==0 and not e.has("patient"),"cannot revive")
	e=_start("moth",250)
	_resolve(e)
	check(g.shots.size()==2 and g.shots[0].v.y*g.shots[1].v.y<0,"two diverging shots")
	for i in 92: g.update_shots(DT)
	check(g.hp==8,"safe gap")

func _fuse():
	var e=_start("bomb",70)
	_resolve(e)
	check(g.hp==7 and g.kills==0 and e.hp==0,"explosion and no free loot")
	e=_start("bomb",70)
	var other=_spawn("bomb",85)
	var targets=[]
	for i in 5: targets.append(dummy(80+i*12))
	g.damage(e,100,true,g.WOLF)
	g.damage(e,100,true,g.WOLF)
	check(g.hp==8 and other.hp==other.maxhp and g.kills==1,"friendly blast never chains")
	for i in 5: check(targets[i].hp==(146 if i<4 else 200),"closest four, once")
	check(is_equal_approx(g.dealt[g.WOLF],40+54*4),"credit killing mask")
	e=_start("bomb",70)
	var safe=dummy(90)
	g.interrupt_attack(e,g.MINT)
	g.damage(e,100)
	check(safe.hp==200,"cancelled fuse")

func _dodge():
	var e=_start("spider",260)
	while e.windup>0: g.update_enemy(e,DT,null)
	check(e.charge>0 and g.hp==8,"flight safe")
	check(not g.night.hammer.can_raise(g),"hammer waits for landing")
	g.hero.y+=67
	_resolve(e)
	check(g.hp==8 and e.p==e.lock,"jump locked")
	check(g.night.hammer.can_raise(g),"hammer can resume")
	e=_start("spider",260)
	g.hero.y+=66
	_resolve(e)
	check(g.hp==7,"landing edge")
	e=_start("mantis",128)
	g.hero=e.p+Vector2.RIGHT*50
	_resolve(e)
	check(g.hp==8 and e.bound_until>g.elapsed,"flank through slash")
	e=_start("mantis",128)
	_resolve(e)
	check(g.hp==7,"slash connects")
	for distance in [0,58,59,154,155]:
		e=_start("oracle",325)
		g.hero.y+=distance
		_resolve(e)
		check(g.hp==(7 if distance in [59,154] else 8),"ring "+str(distance))
	e=_start("oracle",360)
	var second=_spawn("bomb",70)
	g.update_enemy(second,DT,null)
	check(second.windup==0,"one new danger at a time")
	g.interrupt_attack(e,g.MINT)
	g.glade.phase="lock"
	g.update_enemy(second,DT,null)
	check(second.windup==0,"yield to panther")
	g.glade.phase="idle"
	g.update_enemy(second,DT,null)
	g.invul=1
	_resolve(second)
	check(g.hp==8,"dash invulnerability")

func _schedule():
	_reset()
	var d=g.night.director
	var first={}
	var counts={}
	var packs=0
	g.elapsed=0
	d.resume(g)
	while d._due<1200:
		g.elapsed=d._due
		g.enemies.clear()
		var state=g.encounter_rng.state
		d.pack(g)
		check(g.encounter_rng.state==state,"pack does not consume encounter rolls")
		packs+=1
		for e in g.enemies:
			if not e.has("species"): continue
			var id=e.species
			counts[id]=counts.get(id,0)+1
			if not first.has(id): first[id]=snapped(g.elapsed,0.1)
			check(g.elapsed>=species.by_id[id].start and e.p.distance_to(g.hero)>=245 and not e.has("night_elite"),"safe debut "+id)
		if packs>1000: check(false,"schedule stuck");break
	print("first ",first," counts ",counts)
	check(first.size()==10 and counts.get("mouse",0)==1,"all ten species, one mouse per night")
	for id in first: check(first[id]-species.by_id[id].start<=3,"timely debut "+id)
	g.enemies.clear()
	for id in ["bat","bat","beetle","spider","moth","mantis","oracle"]: _spawn(id,250)
	check(species.choose(g,0,8,17.6,20.0)=="","cannot add beyond live cap")
	g.enemies.clear()
	for i in 3: _spawn("bat",250)
	check(species.choose(g,0,8,17.6,20.0)=="","cannot exceed bat cap")
	g.enemies.clear()
	for minute in [1,5,12,19]:
		var results=[]
		for retry in 2:
			g.elapsed=minute*60
			d.resume(g)
			g.enemies.clear()
			g.elapsed=d._due
			d.pack(g)
			results.append(g.enemies.map(func(e):return [e.p,e.k,e.get("species",""),e.hp,e.speed]))
		check(results[0]==results[1],"reproducible minute "+str(minute))

func _gallery():
	g.new_hunt(true)
	var before=g.checkpoint.duplicate(true)
	await snap("n135_ready")
	key(KEY_B)
	check(g.mode=="creatures" and species.rows.size()==15,"field guide")
	key(KEY_LEFT)
	key(KEY_RIGHT)
	check(g.creature_index==5,"arrow keys")
	for i in [5,6,12,13,14]:
		g.activate("creature_pick",i)
		await snap("n135_book_"+str(i))
	key(KEY_ESCAPE)
	check(g.mode=="free_menu" and before==g.checkpoint,"back without saving")
	if DisplayServer.get_name()=="headless": return
	for id in ["spider","lantern","moth","bomb","mantis","oracle"]:
		_reset()
		g.subtle=id in ["bomb","oracle"]
		var e=_spawn(id,mini(300,species.by_id[id].reach-10))
		if id=="lantern": dummy(110,-96).hp=60
		for i in 21: g.update_enemy(e,DT,null)
		await snap("n135_"+id)
		if g.mode=="pause":
			key(KEY_ESCAPE)
			await snap("n135_"+id)
		check(g.mode=="fight","visible warning "+id)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_approach()
	_support()
	_fuse()
	_dodge()
	_schedule()
	await _gallery()
	print("night creatures failures: ",errors)
	quit(int(errors>0))
