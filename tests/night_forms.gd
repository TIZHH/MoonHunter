extends "res://tests/night_paths.gd"

# The two prerequisites are dormant until a cast, dash or assistance. Keep
# blue stats at zero and move only the projectile/effect clock being measured.
func _form(mask,id):
	arena(mask,g.FOX if mask==g.CROW else g.CROW)
	g.night.level=int(g.growth.night_rules.shape_level)
	g.growth.night_level=g.night.level
	study(mask,[5,6,id])
	var w=g.weapon(mask)
	check(g.growth.shape_id(mask)==id and (id<12 or w.get("shape",-1)==id),"equipped "+g.growth.card(mask,id).name)
	return w

func _swing(distance=300):
	g.aim=Vector2.RIGHT
	g.cursor=g.hero+g.aim*distance
	g.attack(g.current(),g.hero,g.aim,0,1.0,-1,false,true)

func _flight(steps):
	for i in steps:
		g.update_shots(DT)
		g.tick_effects(DT)

func _loss(e,amount,where):
	check(is_equal_approx(e.maxhp-e.hp,amount),"%s expected %s, got %s"%[where,amount,e.maxhp-e.hp])

func _return_arrow():
	var w=_form(g.CROW,12)
	var front=dummy(145)
	var rear=dummy(286)
	_swing()
	_flight(ceili(w.reach/w.speed/DT))
	_loss(front,w.damage,"outbound first")
	_loss(rear,w.damage,"outbound second")
	g.hero+=Vector2.DOWN*100
	_flight(6)
	check(g.shots.size()==1 and g.shots[0].v.x<0,"return after reaching range")
	await snap("n131_return")
	_flight(36)
	_loss(front,2*w.damage,"return path stays on original line")
	_loss(rear,2*w.damage,"return can hit the same target once more")
	check(g.bond.count==1 and g.shots.is_empty(),"one round across both legs")

func _wind_arrow():
	var w=_form(g.CROW,13)
	var first=dummy(120)
	var next=dummy(120,110)
	var last=dummy(250,110)
	var spare=dummy(380,110)
	_swing()
	_flight(11)
	check(g.shots.size()==1 and g.shots[0].v.y>0,"turns to the nearby off-axis target")
	_flight(35)
	for e in [first,next,last]: _loss(e,w.damage,"wind arrow distinct contact")
	_loss(spare,0,"two retargets only")

func _twin_slash():
	var w=_form(g.FOX,12)
	var front=dummy(126)
	var rear=dummy(-80)
	var overlap=dummy(0,15)
	var side=dummy(0,-105)
	_swing()
	_loss(front,w.damage*1.35,"front blade tip")
	_loss(rear,w.damage,"back blade")
	_loss(overlap,w.damage,"point blank is shared by both blades")
	_loss(side,0,"not a full circle")
	check(g.bond.count==1,"one round for both directions")
	g.tick_effects(g.SWING_TIME*0.45)
	await snap("n131_twin")

func _moon_echo():
	var w=_form(g.FOX,13)
	var rule=g.growth.card(g.FOX,13)
	var forms=g.night.forms
	var old=dummy(125)
	var moved=dummy(75,197)
	_swing()
	var first=old.hp
	g.hero+=Vector2.DOWN*197
	forms.tick(g,rule.delay-DT)
	check(forms.echoes.size()==1 and old.hp==first,"echo waits at old origin")
	forms.tick(g,DT)
	check(forms.echoes.is_empty() and is_equal_approx(first-old.hp,w.damage*rule.echo),"echo uses base damage without tip bonus")
	_loss(moved,0,"echo does not follow player")
	check(g.bond.count==1,"echo is not a second round")

func _grenade():
	var w=_form(g.WOLF,12)
	var rule=g.growth.card(g.WOLF,12)
	var target=dummy(184)
	var nearby=[dummy(188,62),dummy(202,-55),dummy(250,35)]
	_swing()
	check(g.shots.size()==1,"single grenade")
	_flight(22)
	_loss(target,w.damage+rule.blast,"grenade direct plus splash")
	var lit=int(target.burn>0)
	for e in nearby:
		if e.burn>0:
			lit+=1
			_loss(e,rule.blast,"grenade neighbor")
		else: _loss(e,0,"blast cap excludes extra target")
	check(lit==rule.limit,"grenade includes the primary in the burn limit")

func _fire_lances():
	var w=_form(g.WOLF,13)
	var contacts=[]
	var extra=[]
	for lane in [-1,0,1]:
		var axis=Vector2.RIGHT.rotated(lane*w.spread)
		for distance in [195,325,416]:
			var at=axis*distance
			var e=dummy(at.x,at.y)
			if distance==416: extra.append(e)
			else: contacts.append(e)
	_swing()
	_flight(20)
	check(g.shots.size()==3 and g.shots.all(func(b):return b.seen.size()==1),"three independent lanes keep flying")
	await snap("n131_lances")
	_flight(20)
	for e in contacts: _loss(e,w.damage,"each pellet pierces two")
	for e in extra: _loss(e,0,"third target outside penetration budget")

func _arc_staff():
	var w=_form(g.STAG,12)
	var first=dummy(155)
	var second=dummy(155,125)
	var third=dummy(280,125)
	var side=dummy(342,125)
	_swing(155)
	for e in [first,second,third]: _loss(e,w.damage,"staff jump to distinct target")
	_loss(side,0,"last jump has no splash")

func _lightning_field():
	var w=_form(g.STAG,13)
	var rule=g.growth.card(g.STAG,13)
	var forms=g.night.forms
	var th=g.night.thunder
	var center=dummy(200)
	var side=dummy(200,56)
	_swing(200)
	_loss(center,w.damage,"field direct")
	_loss(side,th.rules.attack.splash,"field initial splash")
	check(forms.patches.size()==1,"field remains after bolt")
	for tick in 3:
		for frame in roundi(rule.interval/DT):
			g.tick_effects(DT)
			forms.tick(g,DT)
		if tick==0: await snap("n131_pool")
	forms.tick(g,rule.duration-3*rule.interval+DT)
	_loss(center,w.damage+3*rule.pulse,"three field pulses at center")
	_loss(side,th.rules.attack.splash+3*rule.pulse,"three pulses in splash zone")
	check(forms.patches.is_empty() and g.bond.count==1,"field expires without extra aid")
	# Isolate the tower art from lingering field bolts.
	g.tick_effects(1.0)
	g.enemies.clear()
	th.cast(g,g.hero+Vector2(-142,-40),1.0)
	var second=th.cast(g,g.hero+Vector2(142,-40),1.0)
	second.charged=false
	second.t=1.2
	second.cd=0.23
	await snap("n131_towers")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await _return_arrow()
	_wind_arrow()
	await _twin_slash()
	_moon_echo()
	_grenade()
	await _fire_lances()
	_arc_staff()
	await _lightning_field()
	print("night forms failures: ",errors)
	quit(int(errors>0))
