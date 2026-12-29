extends "res://tests/night_creatures.gd"

var sweep

func _capture(id):
	await snap("n140_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n140_"+id)

func _edges():
	var e=_start("mantis",128)
	var r=species.by_id.mantis
	var rim=g.spawn(0,e.p+e.dir*r.reach)
	var near=g.spawn(0,e.p+e.dir.rotated(r.angle)*90)
	near.bound_until=g.elapsed+3.0
	var outside=[g.spawn(0,e.p+e.dir*(r.reach+1)),g.spawn(0,e.p+e.dir.rotated(-r.angle-0.01)*90),
		g.spawn(0,e.p-e.dir),g.spawn(1,e.p+e.dir*30),_spawn("beetle",80)]
	var preview=sweep.targets(g,e)
	check(preview.size()==2 and rim in preview and near in preview,"use centers for both radius and angle")
	g.hero=e.p-e.dir*30
	_resolve(e)
	check(g.hp==8 and rim.push!=Vector2.ZERO and near.push!=Vector2.ZERO,"behind the locked fan")
	check(near.bound_until>=g.elapsed+3.0,"do not shorten an existing stun")
	for foe in outside: check(foe.push==Vector2.ZERO,"no push outside the fan or on special enemies")

func _limit():
	var e=_start("mantis",128)
	var runners=[]
	for i in 6: runners.append(g.spawn(0,e.p+e.dir*(145-i*20)))
	var preview=sweep.targets(g,e)
	check(preview.size()==4 and runners[1] not in preview and runners[5] in preview,"nearest four, not spawn order")
	# An early marker must not reserve a slot for a dead or escaping runner.
	runners[5].hp=0
	runners[4].p=e.p-e.dir*30
	g.hero=e.p-e.dir*80
	_resolve(e)
	for i in 6:
		check((runners[i].push!=Vector2.ZERO)==(i<4),"resample at impact "+str(i))
	check(g.kills==0 and g.dealt[g.CROW]==0,"no kill or damage credit")

func _denied():
	for mode in ["front","center","dash","interrupt","empty"]:
		var e=_start("mantis",128)
		var target=dummy(45)
		if mode=="center": g.hero=e.p
		if mode=="dash": g.invul=1
		if mode=="empty":
			g.hero=e.p-e.dir*40
			target.p=g.hero
		if mode=="interrupt":
			g.hero=e.p-e.dir*40
			g.interrupt_attack(e,g.MINT)
			check(e.windup==0 and not sweep.defer_choices(g),"cancel the warning immediately")
		_resolve(e)
		check(g.hp==(7 if mode in ["front","center"] else 8),"hunter contact "+mode)
		check(target.push==Vector2.ZERO and g.night.recap.event.is_empty() and not sweep.defer_choices(g),"no opening "+mode)

func _bait():
	_reset()
	var e=_spawn("mantis",100)
	var bait=g.zone("bait",e.p+Vector2.UP*118,2)
	bait.caught=0
	g.update_enemy(e,DT,g.live_decoy().p)
	check(e.lured and e.dir==Vector2.UP and e.windup>0,"lure locks a different angle")
	var target=g.spawn(0,e.p+Vector2(20,-80))
	bait.t=0
	_resolve(e)
	check(g.hp==8 and target.push.x>0 and target.push.y==0,"locked decoy survives expiry")

func _wall_edge():
	_reset()
	g.hero.y=g.FIELD.position.y+20
	var e=_spawn("mantis",128)
	g.update_enemy(e,DT,null)
	var target=dummy(40,-19)
	g.hero=e.p-e.dir*60
	var side=sweep.side(g,e,target)
	_resolve(e)
	check(side.y>0 and target.push.y>0,"open toward free space at the top boundary")

func _opening(subtle):
	var e=_start("mantis",128)
	g.subtle=subtle
	var top=dummy(50,-26)
	var bottom=dummy(36,28)
	g.chill(top,1,g.CROW)
	var factor=top.slow_factor
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="fight" and sweep.defer_choices(g),"hold the pending choice through windup")
	g.hero+=Vector2.DOWN*134
	for i in 33: g.update_enemy(e,DT,null)
	await _capture("subtle" if subtle else "ready")
	_resolve(e)
	check(g.hp==8 and g.night.recap.event=="sweep","sidestep opens a lane")
	check(top.push.y<0 and bottom.push.y>0 and top.push.x==0 and bottom.push.x==0,"split across the axis")
	check(top.get("bound_until",0)>g.elapsed and bottom.get("bound_until",0)>g.elapsed,"briefly unable to chase")
	check(top.hp==200 and bottom.hp==200 and top.frost>0 and top.slow_factor==factor,"keep health and crow slow")
	g.night.resolve(g)
	check(g.mode=="fight" and sweep.defer_choices(g),"show result before picking")
	frames(8)
	check(top.p.y<g.CENTER.y-26 and bottom.p.y>g.CENTER.y+28,"actual separation during recovery")
	check(g.effects.filter(func(fx):return fx.k=="sweep_aside").size()==2,"one trail per runner")
	if not subtle: await _capture("open")
	frames(35)
	check(g.mode=="growth" and g.night.gold==1,"one delayed choice resumes")
	g.subtle=false

func _sites():
	for corner in [g.FIELD.position,g.FIELD.end]:
		_reset()
		g.hero=corner
		g.elapsed=609.97
		g.night.director.resume(g)
		g.elapsed=g.next_spawn
		g.night.director.pack(g)
		check(g.enemies.size()==3 and g.enemies.front().has("mantis_intro"),"debut by the wall")
		for foe in g.enemies:
			check(g.bound(foe.p)==foe.p and foe.p.distance_to(g.hero)>=245,"safe entry")

func _debut(crowd,grown=false):
	_reset()
	if grown:
		level_to(8)
		check(g.growth.take(g.CROW,1) and g.growth.take(g.CROW,2),"two crow passives")
	g.elapsed=608.55 if crowd else 609.97
	g.night.director.resume(g)
	g.attack_cd=0
	frames(87 if crowd else 1)
	var group=g.enemies.filter(func(foe): return foe.get("mantis_intro",false))
	check(group.size()==1,"one scheduled mantis")
	if group.is_empty(): return
	var e=group.front()
	check(g.enemies.size()==(7 if crowd else 3),"reuse scheduled slots")
	var forward=Vector2.RIGHT*signf(e.p.x-g.hero.x)
	if crowd: check((g.enemies.front().p-g.hero).dot(forward)<0,"open away from previous pack")
	for i in 210:
		if e.windup>0 or e.hp<=0 or g.mode!="fight": break
		frames(1)
	check(e.windup>0,"windup at debut with automatic fire")
	if e.windup<=0: return
	if not crowd and not grown: await _capture("lock")
	frames(32,Vector2.UP)
	frames(8)
	check(not sweep.targets(g,e).is_empty(),"runners reach the fan during windup")
	if not crowd and not grown: await _capture("step")
	for i in 60:
		if e.windup<=0 or g.mode!="fight": break
		frames(1)
	print("sweep ",g.elapsed," hp ",g.hp," crowd ",crowd," recap ",g.night.recap.event)
	check(g.hp==8 and g.night.recap.event=="sweep","sidestep in live pack")
	frames(8)
	if not grown: await _capture("crowd" if crowd else "hit")
	frames(45,(forward+Vector2.DOWN).normalized())
	frames(14,forward)
	print("through ",g.elapsed," hp ",g.hp," delta ",g.hero-e.p," hit ",g.last_hit," mode ",g.mode)
	if not grown: await _capture("route" if crowd else "through")
	check(g.hp==8 and (g.hero-e.p).dot(forward)>0,"walk through the opening")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	sweep=species.sweep
	_edges()
	_limit()
	_denied()
	_bait()
	_wall_edge()
	await _opening(false)
	await _opening(true)
	_sites()
	await _debut(false)
	await _debut(true)
	await _debut(true,true)
	print("night sweep failures: ",errors)
	quit(int(errors>0))
