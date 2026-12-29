extends "res://tests/night_weapons.gd"

var cut

func _beam(center):
	arena(g.CROW,g.STAG)
	g.invul=0
	g.card_cd=3.0
	g.other_card_cd=4.0
	g.hero=center+Vector2.RIGHT*100
	var lamp=g.spawn(0,center+Vector2.UP*100)
	var ally=g.spawn(0,center+Vector2.DOWN*100)
	ally.hp*=0.5
	g.night.creatures.assign(g,lamp,"lantern",2.0,1.0)
	lamp.patient=ally
	lamp.windup=2.0
	cut=g.night.creatures.heal_cut
	cut.begin(g,lamp,g.night.creatures.by_id.lantern)
	check(cut.open(g,lamp),"green link before the arrow")
	return lamp

func _arrow(origin,marked=true):
	g.projectile(origin,Vector2.RIGHT*205)
	var b=g.shots.back()
	if marked: b.ember_owner=g.CROW
	return b

# The arrow stays live after the cut, even if the hunter is hit in this step.
func _through():
	for split in [true,false]:
		var lamp=_beam(g.CENTER)
		var b=_arrow(g.CENTER+Vector2.LEFT*140)
		var point=g.arrow_cut_target(b)
		check(point is Vector2 and point.distance_to(g.CENTER)<1 and lamp.windup>0,"preview marks the link without cutting it")
		if split:
			g.update_shots(0.8)
			check(cut.by_arrow and b.t>0 and g.hp==8 and g.shots.size()==1,"continue through the bright segment")
		g.update_shots(0.6 if split else 1.4)
		check(cut.by_arrow and cut.lamp==null and not lamp.has("patient") and lamp.windup==0,"arrow cancels the channel")
		check(g.night.recap.event=="arrow_cut" and g.card_cd==3 and g.other_card_cd==4,"distinct outcome without an E refund")
		check(g.hp==7 and g.shots.is_empty(),"standing behind the beam still costs a heart")

func _blocked():
	for mode in ["hunter","bait","grass","end","unmarked"]:
		var center=g.CENTER if mode!="grass" else Vector2(920,265)
		var lamp=_beam(center)
		var start=center+Vector2.LEFT*220
		var bait=null
		match mode:
			"hunter": g.hero=center+Vector2.LEFT*95
			"bait":
				bait=g.zone("bait",center+Vector2.LEFT*95,2)
				bait.caught=0
			"end": start.y-=88
		var b=_arrow(start,mode!="unmarked")
		check(g.arrow_cut_target(b)==null,"no cue "+mode)
		g.update_shots(1.3)
		check(cut.open(g,lamp) and not cut.by_arrow and g.night.recap.event.is_empty(),"no cut "+mode)
		if mode=="hunter": check(g.hp==7 and g.shots.is_empty(),"hunter blocks before link")
		if mode=="bait": check(bait.caught==1 and g.shots.is_empty(),"bait blocks before link")
		if mode=="grass": check(g.grass.left[0]>0 and g.shots.is_empty(),"grass blocks before link")

func _downstream():
	var plant=g.glade.patches[0]
	var center=plant+Vector2.LEFT*120
	var lamp=_beam(center)
	g.hero=plant+Vector2.RIGHT*96
	var b=_arrow(center+Vector2.LEFT*140)
	lamp.windup=0.3
	check(g.arrow_cut_target(b)==null,"late shot will miss the link")
	lamp.windup=2.0
	check(g.arrow_cut_target(b)!=null and g.ember_target(b)==0,"cut before plant preview")
	g.update_shots(1.9)
	check(cut.by_arrow and g.grass.left[0]>0 and g.hp==8,"cut, then ignite the plant before the hunter")

func _already_cut():
	for tower in [false,true]:
		_beam(g.CENTER)
		var b=_arrow(g.CENTER+Vector2.LEFT*140)
		if tower: g.night.thunder.cast(g,g.CENTER,1.0)
		else: g.hero=g.CENTER
		cut.cross(g,g.hero)
		var event="tower_cut" if tower else "heal_cut"
		var cd=g.card_cd
		check(g.night.recap.event==event and g.arrow_cut_target(b)==null,"earlier cut clears cue "+event)
		g.hero=g.CENTER+Vector2.DOWN*170
		g.update_shots(1.2)
		check(not cut.by_arrow and g.card_cd==cd and g.night.recap.event==event,"no second payout "+event)

func _photo(id):
	await snap("n162_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n162_"+id)

func _scheduled():
	arena(g.CROW,g.WOLF)
	var d=g.night.director
	var r=d.rules.arrow_cut
	g.elapsed=r.minute*d.rules.minute
	d.resume(g)
	g.elapsed=d._pack_at(d.rules.minutes[int(r.minute)],int(r.batch))-DT*0.6
	d.resume(g)
	g.attack_cd=0
	g.invul=0
	cut=g.night.creatures.heal_cut

func _fallback():
	for blocked in ["wall","archer","lamp","panther"]:
		_scheduled()
		match blocked:
			"wall": g.hero.x=g.FIELD.position.x+28
			"archer": g.spawn(2,g.hero+Vector2.LEFT*300)
			"lamp": g.night.creatures.assign(g,dummy(-300),"lantern",1.0,1.0)
			"panther": g.glade.phase="lock"
		var d=g.night.director
		var state=g.encounter_rng.state
		g.elapsed=g.next_spawn
		d.pack(g)
		check(g.next_spawn>g.elapsed and state==g.encounter_rng.state,"preserve next pack "+blocked)
		for e in g.enemies:
			check(not e.has("arrow_lamp") and not e.has("arrow_archer") and not e.has("arrow_patient"),"avoid partial formation "+blocked)

func _live(route):
	_scheduled()
	g.subtle=route==3
	var suffix="_low" if g.subtle else ""
	var lamp=null
	var patient=null
	var archer=null
	var hp_start=0.0
	var locked=false
	var choice=-1
	for i in 215:
		var move=Vector2.ZERO
		if route==1 and i>=65 and i<89: move=Vector2.UP
		if route==2 and i<48: move=Vector2.UP
		if route==3 and i>=65 and i<89: move=Vector2.DOWN
		if route==3 and i==66: key(KEY_Q)
		if route==0 and i==100: g.night.add_xp(g,g.night.need())
		frames(1,move)
		if g.mode in ["night_stat","growth"]:
			if choice<0: choice=i
			key(KEY_1)
		if i==0:
			for e in g.enemies:
				if e.has("arrow_lamp"): lamp=e
				if e.has("arrow_patient"): patient=e
				if e.has("arrow_archer"): archer=e
			check(lamp!=null and patient!=null and archer!=null,"three scheduled roles")
			if lamp==null or patient==null or archer==null: return
			hp_start=patient.hp
		if i==59:
			locked=g.arrow_cut_target(archer)!=null
			check(locked==(route!=2),"preview reflects the real line")
			if route==2: await _photo("miss")
		if route==1 or route==3:
			if i==35: await _photo("wait"+suffix)
			if i==59: await _photo("lock"+suffix)
			if i==112: await _photo("fly"+suffix)
			if i==135: await _photo("break"+suffix)
	check(g.hp==(7 if route==0 else 8),"standing on the line still hurts")
	if route==0: check(choice>=190,"no upgrade prompt in front of the incoming arrow")
	if route==2:
		check(not cut.by_arrow and patient.hp>hp_start,"early movement lets the patient heal")
	else:
		check(cut.by_arrow and g.night.recap.event=="arrow_cut" and patient.hp<=hp_start,"controlled sidestep or standing still breaks the heal")
	print("route ",route," health ",g.hp," cut ",cut.cut_at," patient ",roundi(hp_start)," -> ",roundi(patient.hp))
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_through()
	_blocked()
	_downstream()
	_already_cut()
	_fallback()
	for route in 4: await _live(route)
	print("night arrow cut failures: ",errors)
	quit(int(errors>0))
