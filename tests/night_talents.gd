extends "res://tests/night_paths.gd"

func offers():
	var n=g.night
	var openings=[]
	for pair in n.PAIRS:
		arena(pair[0],pair[1])
		g.hunt_seed=13000+pair[0]*10+pair[1]
		var seen_aid=false
		for i in 2:
			var choices=n.draft.choices(g)
			check(choices.size()==3 and choices[0]!=choices[1] and choices[0][0]!=choices[2][0],"two masks, three different options")
			if choices[2][1] in [5,11]: seen_aid=true
			check(choices[2][1] in [5,11] or [g.current(),11] not in choices,"at least two usable now")
			if i==0:
				openings.append(choices)
				check(g.growth.take(choices[0][0],choices[0][1]),"can spend first star")
		check(seen_aid,"early reserve option")
		var first=openings.back()[2]
		arena(pair[0],pair[1])
		g.hunt_seed=13000+pair[0]*10+pair[1]
		check(n.draft.choices(g)==openings.back(),"same opening on seeded retry")
		check(g.growth.take(pair[1],first[1]),"first star on reserve passive")
		level_to(5)
		var second=n.draft.choices(g)
		check(second.size()==3 and second[0][0]==pair[0],"three slots including lead")
		check(second.any(func(o):return o[0]==pair[1] and g.growth.is_shape(o[1])),"reserve form on second star")
		if first[1] in [5,11]:
			check(second[1][0]==pair[0],"two lead slots when support already offered")
		else:
			check(second[0][1]!=11,"usable lead option alongside reserve form")
			check(second.any(func(o):return o[0]==pair[1] and o[1] in [5,11]),"reserve aid alongside form")
		check(second==n.draft.choices(g),"same second star on redraw")
	print("first three deals ",openings.slice(0,3))
	arena(g.CROW,g.WOLF)
	var original=n.draft.choices(g)
	g.hunt_seed+=1
	check(n.draft.choices(g)!=original,"new run changes gold")
	level_to(12)
	study(g.CROW,[1,3,5,9,11])
	study(g.WOLF,[1,3])
	var partial=n.draft.choices(g)
	check(partial.any(func(o):return o[0]==g.WOLF and not g.growth.is_shape(o[1])),"room for reserve passive")
	study(g.WOLF,[5,9,11])
	var seen={}
	for mask in g.pair: seen[mask]=[]
	for turn in 4:
		n.add_gold(g)
		n.resolve(g)
		var row=f.offers.duplicate(true)
		check(row.size()==3 and row[0]!=row[1] and row[1][0]!=row[2][0],"distinct forms for both masks")
		for o in row:
			check(g.growth.is_shape(o[1]),"only forms remain")
			if o[1] not in seen[o[0]]: seen[o[0]].append(o[1])
		key(KEY_R)
		key(KEY_R)
		check(g.mode=="growth" and f.offers==row,"opening E picker preserves forms")
		if turn<3:
			key(KEY_R)
			key(KEY_1)
	for mask in g.pair: check(seen[mask].size()==4,"all four forms rotate into view")
	key(KEY_1)
	n.add_gold(g)
	n.resolve(g)
	check(f.offers.size()==3 and f.offers.all(func(o):return o[0]==g.WOLF),"last mask fills three slots")
	check(f.offers[0]!=f.offers[1] and f.offers[1]!=f.offers[2] and f.offers[0]!=f.offers[2],"no repeated form")
	key(KEY_2)
	n.add_gold(g)
	n.resolve(g)
	check(g.mode=="night_skill","no invalid draw when done")

func hawk():
	arena(g.CROW,g.WOLF)
	study(g.CROW,[8,9,10])
	study(g.WOLF,[5,11])
	var line=[dummy(260),dummy(316),dummy(375),dummy(443)]
	key(KEY_E)
	shoot()
	check(is_equal_approx(line[0].hp,200-16*1.4-3) and line[0].burn>0,"long range with wolf assist")
	check(line[2].hp<200 and line[3].hp==200 and g.night.paths.piercing==1,"two extra pierces")
	check(g.night.paths.arrows.size()==1,"aid creates one refracted arrow")
	var hp=line[1].hp
	for i in 12: g.night.paths.tick(g,DT)
	check(line[1].hp==hp-13 and g.bond.count==1,"refracted arrow is independent")
	shoot()
	line[0].burn=0
	hp=line[1].hp
	shoot()
	check(line[0].burn>0 and line[1].hp==hp and g.bond.count==3,"third round reserve burn without aid")
	await snap("n130_hawk")

func sword():
	arena(g.FOX,g.STAG)
	study(g.FOX,[8,9,10])
	study(g.STAG,[5,11])
	var e=dummy(170)
	var side=dummy(170,95)
	key(KEY_E)
	var hp=e.hp
	shoot()
	var first=hp-e.hp
	check(first>0 and g.growth.active.size()==1,"long blade and assisted sword")
	hp=e.hp
	shoot()
	check(is_equal_approx(hp-e.hp,first-g.bond.rules.night_reserve[g.STAG].damage+8),"consecutive blade bonus")
	hp=e.hp
	shoot()
	check(e.hp==hp,"long reach ends")
	e.p=g.hero+Vector2(78,0)
	side.p=e.p+Vector2(0,125)
	hp=side.hp
	shoot()
	check(side.hp==hp-9 and g.bond.count==3,"third attack arcs to another foe")
	arena(g.FOX,g.STAG)
	study(g.FOX,[2,3])
	shoot()
	var dummy_fox=dummy(54)
	shoot()
	check(dummy_fox.hp<200 and g.growth.active.size()==1 and g.growth.active.front().back,"return blade needs no outgoing blade")

func powder():
	arena(g.WOLF,g.FOX)
	study(g.WOLF,[8,9,10])
	study(g.FOX,[5,11])
	var e=dummy(75)
	var side=dummy(75,88)
	var far=dummy(75,-126)
	key(KEY_E)
	# Isolate the first-hit blast from the existing fire-wall ricochets.
	g.zones.clear()
	g.dash_cd=1
	shoot()
	check(e.hp<200-30-16 and is_equal_approx(e.push.length(),g.growth.card(g.WOLF,8).push),"close spread and knockback")
	check(is_equal_approx(g.dash_cd,0.6),"near reserve proc once per volley")
	check(side.hp==184 and side.burn>0 and far.hp==200 and far.burn>0,"one blast, then fire spreads on aid")
	var hp=side.hp
	shoot()
	check(side.hp==hp and not g.night.paths.ignition,"blast spent")

func posts():
	arena(g.STAG,g.CROW)
	study(g.STAG,[8,9,10])
	study(g.CROW,[5,11])
	var e=dummy(190)
	var alarm=dummy(-179)
	alarm.windup=0.35
	key(KEY_E)
	# E reads the desktop pointer. Aim the following staff shots at this exact dummy.
	g.cursor=e.p
	check(e.push.x<0 and e.p.x+e.push.x>=g.hero.x+99 and alarm.push==Vector2.ZERO,"pull respects telegraphs and center")
	var z=g.zones.front()
	z.t=6.0
	z.cd=0.4
	shoot()
	check(is_equal_approx(e.hp,200-14*1.65-5) and is_equal_approx(z.t,7.5) and z.cd==0.0,"isolated target and tower charge")
	e.frost=0
	var near=dummy(212)
	var hp=e.hp
	shoot()
	check(e.frost>0 and e.hp==hp-14 and near.hp==194,"reserve slow, no solo bonus when crowded")
	await snap("n130_posts")

func preview():
	if DisplayServer.get_name()=="headless": return
	arena(g.CROW,g.STAG)
	g.night.add_gold(g)
	g.night.resolve(g)
	for pair in [[g.CROW,g.STAG],[g.FOX,g.WOLF]]:
		g.pair=pair
		for i in range(8,12):
			f.offers=[[pair[0],i],[pair[0],8+(i-7)%4],[pair[1],i]]
			await snap("n130_options_%d_%d"%[pair[0],i])
	key(KEY_V)
	key(KEY_Q)
	await snap("n130_reserved")
	key(KEY_ESCAPE)
	g.night.stat_offers=[8,9,1]
	g.night.pending=1
	g.mode="night_stat"
	await snap("n130_projectiles")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	offers()
	await hawk()
	sword()
	powder()
	await posts()
	await preview()
	print("night talents failures: ",errors)
	quit(int(errors>0))
