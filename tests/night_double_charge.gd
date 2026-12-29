extends "res://tests/night_weapons.gd"

func _pack(scenario="open"):
	arena(g.CROW,g.WOLF)
	var d=g.night.director
	var row=d.rules.minutes[0]
	var rule=d.rules.double_charge
	var batch=int(rule.donor if scenario=="donor" else rule.batch)
	g.elapsed=d._pack_at(row,batch)
	d.resume(g)
	match scenario:
		"decoy": g.zone("bait",g.hero+Vector2.UP*96,0.5)
		"wall": g.hero.x=g.FIELD.end.x-32
		"blocked":
			dummy(0,64)
			dummy(0,-64)
		"survivor": g.spawn(1,g.hero+Vector2.RIGHT*360)
		"panther": g.glade.phase="lock"
	var before=g.enemies.size()
	var state=g.encounter_rng.state
	d.pack(g)
	check(state==g.encounter_rng.state and g.next_spawn==d._pack_at(row,batch+1),"preserve rolls and next arrival "+scenario)
	return g.enemies.slice(before)

func _schedule():
	for scenario in ["wall","blocked","survivor","panther","donor"]:
		var pack=_pack(scenario)
		var count=0
		for e in pack:
			check(not e.has("duo_order") and not e.has("duo_at"),"no partial pair "+scenario)
			if e.k==1: count+=1
		check(count<=1 and not pack.is_empty(),"ordinary fallback "+scenario)
		if scenario=="donor": check(count==0 and pack.size()==2,"move one charge without dropping a body")
	var first=_pack()
	var second=_pack()
	check(first.size()==3 and first==second,"same seed restores both runners and the escort")
	check(first[0].k==1 and first[1].k==1 and first[2].k==0,"two ordinary charges in three slots")

func _aim():
	var pack=_pack()
	var a=pack[0]
	var b=pack[1]
	var start=b.p
	var axis=a.dir
	check(a.duo_order==1 and b.duo_order==2 and g.night.double_order(g)==1,"first warning only")
	check(a.windup>0 and a.windup<b.duo_at-g.elapsed and is_equal_approx(b.duo_at-g.elapsed,g.night.director.rules.double_charge.delay),"distinct lock times")
	g.hero+=Vector2.UP*72
	g.elapsed=b.duo_at-DT
	g.update_enemy(a,a.windup,null)
	g.update_enemy(b,DT,null)
	check(a.charge>0 and a.dir==axis and b.p==start and b.windup==0,"no early retarget or drift")
	g.elapsed=b.duo_at
	g.update_enemy(b,DT,null)
	var aimed=start.direction_to(g.hero)
	check(b.windup>0 and b.dir.is_equal_approx(aimed) and g.night.double_order(g)==2,"second aims at new position")
	g.hero+=Vector2.DOWN*96
	g.update_enemy(b,DT,null)
	check(b.dir.is_equal_approx(aimed),"sidestep after second lock")
	g.update_enemy(a,0.6,null)
	g.update_enemy(b,b.windup,null)
	check(not a.has("duo_order") and b.charge>0 and g.night.double_order(g)==2,"second charge owns remaining warning")
	g.update_enemy(b,0.6,null)
	check(g.night.double_order(g)==0 and not b.has("duo_at"),"normal recovery ends the pair")

func _decoy():
	var pack=_pack("decoy")
	var a=pack[0]
	var b=pack[1]
	check(a.lured and a.dir.is_equal_approx(a.p.direction_to(g.live_decoy().p)),"first aims at active decoy")
	g.elapsed=b.duo_at
	g.update_enemy(b,DT,null)
	check(not b.lured and b.dir.is_equal_approx(b.p.direction_to(g.hero)),"second ignores expired lure")
	pack=_pack()
	a=pack[0]
	b=pack[1]
	var bait=g.hero+Vector2.DOWN*96
	g.elapsed=b.duo_at
	g.update_enemy(b,DT,bait)
	check(not a.lured and b.lured and b.dir.is_equal_approx(b.p.direction_to(bait)),"new decoy turns only the second charge")

func _cancel():
	for i in 2:
		var pack=_pack()
		var victim=pack[i]
		var other=pack[1-i]
		g.night.add_xp(g,g.night.need())
		g.damage(victim,victim.hp*2,false,g.CROW)
		g.night.resolve(g)
		check(victim.hp<=0 and g.night.double_order(g)==(3 if i==0 else 1),"survivor keeps its own schedule")
		check(g.mode=="fight" and g.night.pending==1,"hold the pick until both threats end")
		g.interrupt_attack(other,g.MINT)
		g.night.resolve(g)
		check(not other.has("duo_order") and other.windup<=0 and g.night.double_order(g)==0,"interrupt waiting or aiming runner alone")
		check(g.mode=="night_stat","release the earned choice")

func _photo(id):
	await snap("n160_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n160_"+id)

# Seek to the scheduled pack. Keep the normal attacks, health, contact
# damage and live clock for the full encounter and the next arrival.
func _live(route):
	arena(g.STAG if route==2 else g.CROW,g.WOLF)
	var d=g.night.director
	g.elapsed=d._pack_at(d.rules.minutes[0],int(d.rules.double_charge.batch))-DT*0.9
	d.resume(g)
	g.attack_cd=0
	g.invul=0
	g.subtle=route==2
	var stages=[]
	for i in 154:
		var move=Vector2.ZERO
		if route==1 and i>=10 and i<28: move=Vector2.UP
		if route!=0 and i>=78 and i<106: move=Vector2.DOWN
		g.manual=route==2 and i<30
		if g.manual: g.cursor=g.glade.patches[0]
		if route==2 and i==48: key(KEY_Q)
		frames(1,move)
		if g.mode=="night_stat": key(KEY_1)
		var current=g.night.double_order(g)
		if stages.is_empty() or stages.back()!=current: stages.append(current)
		if i==35 and route==1: await _photo("first")
		if i==82 and route==1: await _photo("second")
		if i==43 and route==2: await _photo("wire")
		if i==69 and route==2: await _photo("stop")
	check(stages.front()==1 and 2 in stages and stages.back()==0,"two separate warnings")
	check(g.hp==(6 if route==0 else 8),"standing still takes two hits, walking or wire avoids both")
	check(g.grass_wire.counters==int(route==2),"one wire spent after Q")
	if route==2: check(g.current()==g.WOLF,"wire still protects the new mask")
	print("route ",route," stages ",stages," health ",g.hp," stops ",g.grass_wire.counters)
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_schedule()
	_aim()
	_decoy()
	_cancel()
	for route in 3: await _live(route)
	print("night double charge failures: ",errors)
	quit(int(errors>0))
