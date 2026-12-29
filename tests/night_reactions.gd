extends "res://tests/night_forms.gd"

func _events(kind):
	return g.effects.filter(func(x): return x.k==kind)

func _arrow_fire():
	var w=_form(g.CROW,4)
	# Reverse spawn order, including two contacts within a single 60Hz step.
	var last=dummy(365)
	var next=dummy(236)
	var first=dummy(96)
	g.ignite(first)
	_swing()
	_flight(10)
	check(g.shots.front().has("ember_source") and next.burn==0,"arrow carries an ember in flight")
	await snap("n131_ember")
	_flight(8)
	_loss(first,w.damage,"source sees no fire bonus")
	_loss(next,w.damage+g.night.reactions.rules.carry.bonus+g.crow_links.rule(g.FOX,4).damage,"carried fire plus the fox cross-cut")
	check(next.burn>0 and _events("carry_fire").size()==1,"one visible transfer")
	check(g.night.recap.event=="carry","real fire transfer recorded")
	await snap("n131_transfer")
	_flight(50)
	_loss(last,w.damage,"spent fire does not propagate on its own")
	check(last.burn==0 and g.bond.count==1,"no extra round")
	arena(g.CROW,g.WOLF)
	study(g.CROW,[9])
	study(g.WOLF,[5])
	first=dummy(210)
	next=dummy(305)
	key(KEY_E)
	shoot()
	check(first.burn>0 and next.burn>0 and g.bond.count==1,"E calls the wolf and the same piercing arrow carries the fire")
	_form(g.CROW,4)
	next=dummy(165)
	first=dummy(98)
	g.ignite(first)
	first.hp=1
	f.stats[9]=75
	_swing()
	_flight(1)
	check(first.hp<=0 and next.burn>0,"fast arrow visits the burning front target first, even on a kill")

func _arc_relay():
	_form(g.STAG,12)
	var a=dummy(136)
	var b=dummy(234,-86)
	var c=dummy(368,-12)
	var outside=dummy(433,122)
	g.ignite(a)
	_swing(136)
	check(b.burn>0 and c.burn>0 and outside.burn==0,"chain carries fire along its existing path only")
	check(_events("arc_fire").size()==2 and g.bond.count==1,"arc visuals and one attack")
	check(g.night.recap.event=="relay","fire relay recorded")
	g.tick_effects(0.065)
	await snap("n131_relay")
	arena(g.WOLF,g.STAG)
	study(g.STAG,[11])
	var hit=dummy(90)
	var other=dummy(95,115)
	for i in 3: shoot()
	check(other.burn>0 and g.bond.count==3 and _events("arc_fire").size()==1,"reserve arc from a burning pellet target")
	g.bond.count=3
	other.burn=0
	shoot()
	check(other.burn>0 and g.bond.ready,"fourth-round lightning assist also carries fire")

func _crit():
	arena(g.STAG,g.WOLF)
	var a=dummy(160)
	var b=dummy(293)
	var c=dummy(146,-82)
	var d=dummy(222,73)
	g.ignite(a)
	f.stats[4]=1
	f.crit_meter=95
	_swing(160)
	_loss(a,28,"staff critical direct")
	check(_events("critical").size()==1 and _events("critical").front().r==2 and f.crit_meter==0,"true multiplier on screen")
	check(_events("flare").size()==1 and _events("arc_fire").size()==1,"burning critical and bonus lightning")
	check(g.night.recap.event=="storm","critical relay takes priority over flare")
	check(_events("chain_label").size()==1 and _events("chain_label").front().text=="雷火暴击","one caption below the critical")
	check(c.burn>0 and d.burn>0 and b.burn<=0 and g.bond.count==1,"no recursive arcs or relays")
	g.tick_effects(0.055)
	await snap("n131_crit")
	g.subtle=true
	await snap("n131_subtle")
	g.subtle=false
	g.tick_effects(1)
	check(_events("critical").is_empty() and _events("flare").is_empty(),"pooled effects expire")
	arena(g.WOLF,g.FOX)
	var target=dummy(274)
	f.stats[4]=40
	shoot()
	check(_events("critical").size()==1 and _events("critical").front().r==3,"triple crit")
	check(_events("flare").is_empty() and target.burn>0,"a clean target cannot self-detonate on its first hit")
	g.elapsed+=0.7
	g.tick_effects(0.7)
	shoot()
	check(_events("flare").size()==1,"second shot ignites a flare")
	g.tick_effects(0.045)
	await snap("n131_triple")

func _cards():
	for pair in [[g.CROW,g.FOX],[g.WOLF,g.STAG]]:
		arena(pair[0],pair[1])
		g.night.level=12
		g.growth.night_level=12
		for mask in pair: study(mask,[5,6])
		g.night.add_gold(g)
		g.night.resolve(g)
		for i in 2:
			var mask=pair[i]
			f.offers=[[mask,12],[mask,13],[pair[1-i],13]]
			f.focus=0
			await snap("n131_pick_"+str(mask))
			key(KEY_V)
			var trial=g.trial_room
			check(trial!=null and trial.enemies.front().burn>0 and trial.growth.shape_id(mask)==12,"shape in range with burning dummy")
			trial.step(DT)
			await snap("n131_trial_"+str(mask))
			key(KEY_TAB)
			check(trial.growth.shape_id(mask)<0 and trial.enemies.front().burn>0,"matched original comparison")
			key(KEY_ESCAPE)
			check(g.growth.shape_id(mask)<0 and g.mode=="growth","preview spends nothing")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await _arrow_fire()
	await _arc_relay()
	await _crit()
	await _cards()
	print("night reactions failures: ",errors)
	quit(int(errors>0))
