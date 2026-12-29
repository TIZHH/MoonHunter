extends "res://tests/night_weapons.gd"

func _arrow(offset=80,marked=true):
	g.projectile(g.hero+Vector2.RIGHT*offset,Vector2.LEFT*205)
	var b=g.shots.back()
	if marked: b.ember_owner=g.FOX
	return b

# Keep all targets outside the slash. Reverse their spawn order so an
# unsorted sweep would spend the last hit on the wrong enemy.
func _pierce():
	arena(g.FOX,g.CROW)
	var arrows=g.night.fox_return
	var last=dummy(455)
	var row=[dummy(375),dummy(290),dummy(205)]
	var b=_arrow()
	key(KEY_E)
	check(g.shots.is_empty() and arrows.active.size()==1,"replace one enemy arrow")
	if arrows.active.is_empty(): return
	var shot=arrows.active.front()
	check(shot.origin==b.p and shot.dir==Vector2.RIGHT and arrows.hits==0,"reverse from the actual contact point")
	key(KEY_Q)
	g.update_shots(125.0/arrows.rules.speed)
	check(arrows.hits==1 and row[2].hp<row[2].maxhp and row[1].hp==row[1].maxhp,"front runner first")
	var damage=row[2].maxhp-row[2].hp
	g.update_shots(DT)
	check(arrows.hits==1 and row[2].hp==row[2].maxhp-damage,"one hit during overlap")
	g.update_shots(0.6)
	check(arrows.active.is_empty() and arrows.hits==3 and last.hp==last.maxhp,"three nearest targets in travel order")
	check(row[0].hp<row[0].maxhp and row[1].hp<row[1].maxhp,"sweep across distant targets")
	check(g.current()==g.CROW and g.dealt[g.FOX]>0 and g.dealt[g.CROW]==0,"return belongs to the fox after Q")
	check(g.night.recap.event=="fox_return","record a real return hit")
	check(shot.hits.is_empty() and arrows.pool.size()<=arrows.rules.cap,"pool releases its targets")

func _miss():
	arena(g.FOX,g.CROW)
	var arrows=g.night.fox_return
	var moving=dummy(300)
	var shooter=g.spawn(2,g.hero+Vector2.RIGHT*420)
	_arrow()
	key(KEY_E)
	moving.p.y+=100
	g.damage(shooter,shooter.hp*2,false,g.CROW)
	g.update_shots(arrows.rules.range/arrows.rules.speed+DT)
	check(arrows.active.is_empty() and arrows.hits==0 and moving.hp==moving.maxhp,"no homing after the shooter dies")
	check(g.night.recap.event!="fox_return","a miss earns no highlight")
	for i in 4: _arrow(64+8*i)
	g.card_cd=0
	key(KEY_E)
	check(g.shots.is_empty() and arrows.active.size()==3,"one cast reflects at most three")
	arena(g.FOX,g.CROW)
	check(arrows.active.is_empty() and arrows.hits==0 and arrows.pool.size()==3,"clear live arrows on restart")

func _timing():
	arena(g.FOX,g.CROW)
	g.invul=0
	_arrow(190)
	key(KEY_E)
	g.update_shots(1.0)
	check(g.hp==7 and g.night.fox_return.active.is_empty(),"early slash leaves the arrow dangerous")
	for passive in [false,true]:
		arena(g.FOX,g.CROW)
		var target=dummy(275)
		_arrow(80,passive)
		if passive: g.deflect(g.hero,1.0)
		else: key(KEY_E)
		check(target.hp<target.maxhp and g.shots.is_empty() and g.night.fox_return.active.is_empty(),"unmarked bullets and passive parries keep their instant hit")

func _photo(id):
	await snap("n163_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n163_"+id)

func _live(route):
	arena(g.FOX,g.CROW)
	var lane=route<2
	g.elapsed=159.96 if lane else 210.63
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	g.subtle=route==1
	var suffix=["","_low","_cut","_early"][route]
	var first=-1
	var cast=-1
	var shooter=null
	var arrows=g.night.fox_return
	for i in 225:
		if first<0:
			for b in g.shots:
				if b.has("ember_owner") and b.p.distance_to(g.hero)<=136: first=i
		if (route==3 and i==120) or (route!=3 and first>0 and i==first+9):
			cast=i
			await _photo("ready"+suffix)
			key(KEY_E)
		if route==1 and i==cast+6 and cast>=0: key(KEY_Q)
		frames(1)
		if g.mode in ["night_stat","growth"]: key(KEY_1)
		if i==0:
			shooter=g.enemies.back()
			check(shooter.k==2 and (not lane or shooter.has("fox_lane")),"scheduled archer "+suffix)
		if lane and i==20: await _photo("lane"+suffix)
		if cast>0 and i==cast+7: await _photo("flight"+suffix)
		if cast>0 and i==cast+22: await _photo("hit"+suffix)
	if lane: check(arrows.hits==3,"return through both runners "+suffix)
	else: check(g.night.creatures.heal_cut.by_arrow,"arrow cuts healing first "+suffix)
	if route==1: check(g.current()==g.CROW,"switch during return")
	if route==3: check(g.hp==7 and arrows.hits==0 and shooter.hp==shooter.maxhp,"too early to block")
	else: check(g.hp==8 and shooter.hp<shooter.maxhp and arrows.hits>0,"hit the archer without taking damage "+suffix)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_pierce()
	_miss()
	_timing()
	for route in 4: await _live(route)
	print("night fox return failures: ",errors)
	quit(int(errors>0))
