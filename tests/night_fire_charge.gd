extends "res://tests/night_weapons.gd"

# Move only the charger. A regular wall pulse would set enemies alight
# independently, hiding mistakes in the order of contacts inside one step.
func _wall(point,dir=Vector2.RIGHT):
	key(KEY_E)
	var z=g.zones.filter(func(item): return item.k=="wall").front()
	check(z.get("charge_wall",false),"active wolf E arms the wall")
	z.p=point
	z.axis=dir.orthogonal()*90
	return z

func _rush(point,dir=Vector2.RIGHT):
	var e=g.spawn(1,point)
	e.hp=200.0
	e.maxhp=e.hp
	g.start_warning(e,dir)
	g.update_enemy(e,e.windup,null)
	return e

func _order():
	for fine in [false,true]:
		arena(g.WOLF,g.STAG)
		var start=g.hero+Vector2.UP*110
		_wall(start+Vector2.RIGHT*90)
		var e=_rush(start)
		var before=dummy(34,-110)
		var special=dummy(115,-110)
		special.species="bat"
		var wisp=dummy(120,-110)
		wisp.wisp=true
		var lit=dummy(128,-110)
		g.ignite(lit,0,g.CROW,false)
		var far=dummy(280,-110)
		var near=[dummy(232,-110),dummy(188,-110),dummy(144,-110)]
		for i in 40:
			if e.charge<=0: break
			g.update_enemy(e,DT if fine else 0.6,null)
		check(g.night.fire_charge.hits==3 and g.night.fire_charge.fired_at==g.elapsed,"three contacts per rush")
		check(before.burn==0 and special.burn==0 and far.burn==0,"skip earlier overlap, special and fourth runner")
		check(wisp.burn==0 and lit.fire_owner==g.CROW,"skip the grass spirit and already lit enemies")
		for target in near:
			check(target.burn>0 and target.fire_owner==g.WOLF and target.hp==target.maxhp,"distance order, burn without direct damage")
		check(e.charge==0 and not e.has("fire_origin"),"clear the trail on arrival")

func _switch():
	arena(g.WOLF,g.STAG)
	var start=g.hero+Vector2.UP*110
	var z=_wall(start+Vector2.RIGHT*90)
	var e=_rush(start)
	var target=dummy(178,-110)
	g.update_enemy(e,0.15,null)
	check(e.has("fire_origin") and e.burn>0 and g.night.fire_charge.hits==0,"carrier alone is not a transfer")
	key(KEY_Q)
	g.zones.erase(z)
	g.update_enemy(e,0.15,null)
	check(g.current()==g.STAG and target.burn>0 and target.fire_owner==g.WOLF,"keep fire after Q and wall expiry")
	target.burn=0
	g.update_enemy(e,DT,null)
	check(target.burn==0 and g.night.fire_charge.hits==1,"overlap cannot refresh the same target")
	g.interrupt_attack(e,g.MINT)
	check(not e.has("fire_origin") and e.charge==0,"interruption clears the trail")

func _excluded():
	for mode in ["none","passive","elite","dead"]:
		arena(g.WOLF,g.STAG)
		var start=g.hero+Vector2.UP*110
		if mode=="passive":
			g.entry(g.WOLF,start,Vector2.RIGHT,start,1.0,-1)
			var z=g.zones.back()
			check(z.k=="wall" and not z.get("charge_wall",false),"reserve wall cannot arm a charge")
			z.p=start+Vector2.RIGHT*90
		elif mode!="none": _wall(start+Vector2.RIGHT*90)
		var e=_rush(start)
		var target=dummy(178,-110)
		if mode=="elite": e.night_elite=true
		if mode=="dead":
			g.update_enemy(e,0.15,null)
			g.damage(e,e.hp*2,false,g.WOLF)
		g.update_enemy(e,0.6,null)
		check(target.burn==0 and g.night.fire_charge.hits==0,"no transfer "+mode)

func _wire():
	for wall_first in [false,true]:
		arena(g.WOLF,g.STAG)
		var net=g.grass_wire
		check(net.charge(g,0),"arm a wire")
		var middle=(net.a+net.b)*0.5
		var dir=net.a.direction_to(net.b).orthogonal()
		g.hero=middle+dir*125
		_wall(middle+dir*(-142 if wall_first else 50),dir)
		var e=_rush(middle-dir*210,dir)
		var front=g.spawn(0,middle-dir*74)
		var back=g.spawn(0,middle+dir*72)
		g.update_enemy(e,0.6,null)
		check(net.counters==1 and e.charge==0 and not e.has("fire_origin"),"wire stops the trail")
		check((front.burn>0)==wall_first and back.burn==0 and g.night.fire_charge.hits==int(wall_first),"cut off the sweep at the real wire contact")

func _aim():
	arena(g.WOLF,g.CROW)
	var e=g.spawn(1,g.hero+Vector2.RIGHT*246)
	g.start_warning(e,Vector2.LEFT)
	var fire=g.night.fire_charge
	check(g.fire_wall(g.hero,Vector2.UP,-1,true)[0]==g.hero+Vector2.RIGHT*fire.rules.offset,"intercept the red line")
	g.manual=true
	check(g.fire_wall(g.hero,Vector2.UP,-1,true)==g.fire_wall(g.hero,Vector2.UP,-1,false),"respect manual aim")
	g.manual=false
	check(g.fire_wall(g.hero,Vector2.UP,g.THROW,true)==g.fire_wall(g.hero,Vector2.UP,g.THROW,false),"leave modified moves alone")
	g.hero.y+=105
	check(fire.incoming(g)==null,"don't steer after a sidestep")

func _photo(id):
	await snap("n161_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n161_"+id)

func _live(branch):
	g.new_hunt(true)
	g.hunt_seed=12802
	key(KEY_ENTER)
	g.subtle=branch==1
	var suffix="_low" if g.subtle else ""
	var fire=g.night.fire_charge
	var hot=-1
	var tag=-1
	var first=null
	var cast=527 if branch==0 else 533
	for i in 598:
		if i==cast-2: key(KEY_Q)
		if i==cast and branch!=2:
			check(fire.prompt(g),"wall is ready during the first warning")
			key(KEY_E)
		var move=Vector2.ZERO
		if (i>=351 and i<368) or (i>=544 and i<566): move=Vector2.UP
		frames(1,move)
		if g.mode=="night_stat": key(KEY_1)
		if g.mode!="fight": break
		if first==null: first=fire.incoming(g)
		if first!=null and first.has("fire_origin") and hot<0: hot=i
		if fire.hits>0 and tag<0: tag=i
		if branch==2: continue
		if i==cast-1: await _photo("aim"+suffix)
		if i==hot+8 and hot>=0: await _photo("trail"+suffix)
		if i==tag+4 and tag>=0: await _photo("ember"+suffix)
	check(g.hp==8 and first!=null and not first.has("fire_origin"),"dodge the full rush")
	if branch==2:
		check(hot==-1 and fire.hits==0 and fire.fired_at==-INF,"no wall, no transfer")
	else:
		check(hot>cast and tag>hot and fire.hits==1,"a real charge burns a new runner")
		check(g.night.recap.event=="fire_charge","real transfer earns highlight")
	print("opening ",branch," health ",g.hp," wall ",hot," transfer ",tag," hits ",fire.hits)
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_order()
	_switch()
	_excluded()
	_wire()
	_aim()
	for branch in 3: await _live(branch)
	print("night fire charge failures: ",errors)
	quit(int(errors>0))
