extends "res://tests/night_weapons.gd"

func _begin(minute,at):
	arena(g.CROW,g.WOLF)
	g.hero=at
	g.walking=Vector2.ZERO
	g.invul=0
	g.elapsed=minute*60.0+35
	var d=g.night.director
	d.resume(g)
	var state=g.encounter_rng.state
	d.tick(g,DT)
	check(g.encounter_rng.state==state and g.enemies.size()==1,"one scheduled elite")
	return g.enemies.front()

func _pack(minute):
	var d=g.night.director
	var state=g.encounter_rng.state
	var count=g.enemies.size()
	g.elapsed=g.next_spawn
	d.pack(g)
	check(state==g.encounter_rng.state and g.next_spawn>g.elapsed,"consume the batch without shifting rolls")
	check(g.enemies.size()-count==(3 if minute==12 else 4),"same batch size")

func _layout(minute,at):
	var guard=_begin(minute,at)
	check(guard.k==3 and guard.get("volley_guard",false),"scheduled hammer")
	_pack(minute)
	var axis=at.direction_to(guard.p)
	var lamps=0
	var bows=0
	var positions=[]
	for e in g.enemies:
		check(g.FIELD.has_point(e.p) and e.p.distance_to(at)>=245,"safe even at walls")
		for p in positions: check(p.distance_to(e.p)>=44,"separated escort")
		positions.append(e.p)
		if e.k==2:
			bows+=1
			check(is_same(e.get("volley_guard"),guard) and not e.has("night_elite"),"one ordinary archer bound to guard")
		if e.get("species","")=="lantern":
			lamps+=1
			check(e.p.distance_to(guard.p)<=g.night.creatures.by_id.lantern.reach,"healing within reach")
		check((e.p-at).dot(axis)>0,"opposite side left open")
	check(bows==1 and lamps==1 and not guard.has("escort_due"),"companion pair once")
	return positions

func _limits():
	var guard=_begin(15,g.CENTER)
	var near=g.spawn(2,guard.p+Vector2.DOWN*80)
	var before=near.p
	g.spawn(2,guard.p+Vector2.DOWN*148).night_elite=true
	g.night.creatures.assign(g,dummy(-280),"lantern",1,1)
	_pack(15)
	check(g.enemies.filter(func(e):return e.k==2).size()==2,"no archer above the cap")
	check(near.p==before and is_same(near.get("volley_guard"),guard),"recruit in place")
	check(g.enemies.filter(func(e):return e.get("species","")=="lantern").size()==1,"one lantern")

	guard=_begin(15,g.CENTER)
	for i in 7: g.night.creatures.assign(g,dummy(-260),["bat","bat","moth","spider","oracle","beetle","mantis"][i],1,1)
	_pack(15)
	check(g.enemies.filter(func(e):return e.has("species")).size()==7,"respect shared species cap")

	guard=_begin(12,g.CENTER)
	var cap=g.MOB_LIMIT-int(g.night.director.rules.reserved)
	while g.enemies.size()<cap: dummy(-270)
	g.elapsed=g.next_spawn
	g.night.director.pack(g)
	check(g.enemies.size()==cap and not guard.has("escort_due") and g.next_spawn>g.elapsed,"no deferred reinforcements at cap")
	for minute in [0,3,6,9]:
		check(not _begin(minute,g.CENTER).has("volley_guard"),"earlier hammers unchanged")

func _walk(minute):
	# Run both real entry clocks. Isolate this group from later batches,
	# without weapons, skills, dash, control or spawn protection.
	var guard=_begin(minute,g.CENTER)
	var exit=g.hero.direction_to(guard.p).orthogonal()
	while guard.has("escort_due") and g.elapsed<minute*60+37: g.step(DT)
	g.next_spawn=INF
	for e in g.enemies:
		if e.k==2 and (e.p-g.hero).dot(exit)>0: exit=-exit
	for i in 240:
		if guard.windup>0: break
		g.step(DT)
	check(guard.windup>0,"guard raises hammer on approach")
	g.walking=exit
	for i in 76: g.step(DT)
	check(guard.pattern==1 and not g.night.hammer.caught,"sidestep after lock")
	check(g.hp==8 and g.hero.distance_to(g.CENTER)>200 and g.dash_cd<=0,"walk out unharmed")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	for minute in [12,15]:
		for x in [54,640,1226]:
			for y in [87,351,615]:
				var at=Vector2(x,y)
				var first=_layout(minute,at)
				check(_layout(minute,at)==first,"repeatable from absolute clock")
		_walk(minute)
	_limits()
	print("night escort failures: ",errors)
	quit(int(errors>0))
