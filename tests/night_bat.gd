extends "res://tests/night_creatures.gd"

var bat_rule

func _capture(id):
	await snap("n144_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n144_"+id)

func _launch(e):
	for i in ceili(bat_rule.windup/DT)+2:
		if e.windup<=0: break
		g.update_enemy(e,DT,null)
	check(e.charge>0 and g.hp==8,"warning ends before contact")

func _sidestep(subtle):
	var e=_start("bat",bat_rule.reach-4)
	g.subtle=subtle
	var end=e.lock
	check(e.launch==e.p and end.x<g.hero.x and is_equal_approx(end.y,g.hero.y),"lock through the hunter")
	frames(floori(bat_rule.windup*0.5/DT))
	await _capture("subtle" if subtle else "lock")
	frames(ceili(e.windup/DT),Vector2.UP)
	frames(floori(bat_rule.duration*0.5/DT))
	check(e.charge>0 and e.lock==end and e.p.y==end.y,"no tracking after a sidestep")
	if not subtle: await _capture("dive")
	_resolve(e)
	check(g.hp==8 and e.p.is_equal_approx(end),"clean miss ends at the preview")
	check(e.get("bound_until",0)>g.elapsed and e.cd>0,"exposed after a miss")
	frames(floori(bat_rule.rest*0.5/DT))
	check(e.p.is_equal_approx(end) and e.windup<=0,"still exposed halfway through recovery")
	if not subtle: await _capture("rest")
	g.subtle=false

func _contact():
	for coarse in [false,true]:
		var e=_start("bat",bat_rule.reach-4)
		_launch(e)
		# Remove damage immunity so it cannot hide a second hit on the same pass.
		for i in ceili(bat_rule.duration/DT)+2:
			if e.charge<=0: break
			g.invul=0
			g.update_enemy(e,bat_rule.duration if coarse else DT,null)
		check(e.charge<=0 and g.hp==7 and g.last_hit==bat_rule.name,"one swept hit, coarse="+str(coarse))

func _cancel():
	for flying in [false,true]:
		var e=_start("bat",bat_rule.reach-4)
		if flying: _launch(e)
		g.interrupt_attack(e,g.MINT)
		check(e.windup<=0 and e.charge<=0 and e.cd>0,"stop the warning or flight")
		frames(8)
		check(g.hp==8 and e.windup<=0 and e.charge<=0,"no delayed hit or instant relock")

func _wall():
	_reset()
	g.hero=g.FIELD.position+Vector2(2,64)
	var e=_spawn("bat",110)
	e.p.y+=60
	g.update_enemy(e,DT,null)
	check(e.windup>0 and e.lock.x>=g.FIELD.position.x and absf((e.lock-g.hero).cross(e.dir))<0.001,"wall trims overrun without turning")
	check(species.defer_choices(g),"hold pickups during the lock")
	g.damage(e,e.hp+1,true,g.CROW)
	check(not species.defer_choices(g),"early kill releases pickups")

# Enter just before the preceding pack. No disabled attacks, cleared lanes
# or changes to health after restoring the director.
func _opening(mask,dodge):
	arena(mask,g.WOLF if mask!=g.WOLF else g.CROW)
	g.elapsed=16.86
	g.night.director.resume(g)
	g.attack_cd=0
	var e=null
	for i in 300:
		frames(1)
		if e==null:
			for foe in g.enemies:
				if foe.get("bat_intro",false): e=foe
		if e!=null and e.windup>0: break
	check(e!=null and e.windup>0 and g.hp==8,"visible debut with automatic fire "+str(mask))
	if e==null or e.windup<=0: return
	frames(10)
	if mask==g.CROW: await _capture("opening")
	frames(18,e.dir.orthogonal() if dodge else Vector2.ZERO)
	for i in 50:
		if e.hp<=0 or e.get("bound_until",0)>g.elapsed: break
		frames(1)
	check(g.hp==(7 if mask==g.WOLF and not dodge else 8),"opening result "+str(mask))
	if mask==g.FOX:
		check(e.hp>0 and e.hp<e.maxhp and e.p.distance_to(e.lock)>g.PLAYER_RADIUS and e.get("bound_until",0)>g.elapsed,"real fox swing stops the dive early")
		await _capture("blade")
	if mask==g.CROW: check(e.frost>0 and e.p.is_equal_approx(e.lock),"crow slows a locked miss")

func _frost():
	var e=_start("bat",bat_rule.reach-4)
	var end=e.lock
	_launch(e)
	g.chill(e,1,g.CROW)
	g.update_enemy(e,bat_rule.duration,null)
	check(e.charge>0 and e.lock==end and e.p.x>g.hero.x,"frost postpones contact without redirecting flight")
	_resolve(e)
	check(g.hp==7 and e.p.is_equal_approx(end),"slowed dive still finishes")

func _priority():
	_reset()
	var e=_spawn("bat",bat_rule.reach-4)
	g.night.director.next_panther=g.elapsed+bat_rule.windup+bat_rule.duration*0.5
	g.update_enemy(e,DT,null)
	check(e.windup<=0,"do not fly into a scheduled panther")
	g.night.director.next_panther=INF
	g.glade.phase="lock"
	g.update_enemy(e,DT,null)
	check(e.windup<=0,"wait for an active panther")
	g.glade.phase="idle"
	var guard=g.spawn(3,g.hero+Vector2.DOWN*100)
	guard.slam=g.hero
	guard.windup=g.SLAM_WINDUP
	g.update_enemy(e,DT,null)
	check(e.windup<=0,"wait for the hammer")
	guard.windup=0
	g.update_enemy(e,DT,null)
	check(e.windup>0 and not g.night.hammer.can_raise(g),"hammer waits during lock")
	_launch(e)
	check(not g.night.hammer.can_raise(g),"hammer waits through flight")
	_resolve(e)
	check(g.night.hammer.can_raise(g),"hammer resumes in recovery")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	bat_rule=species.by_id.bat
	_contact()
	_cancel()
	_wall()
	_frost()
	_priority()
	await _sidestep(false)
	await _sidestep(true)
	await _opening(g.CROW,true)
	await _opening(g.FOX,false)
	await _opening(g.WOLF,false)
	await _opening(g.WOLF,true)
	print("night bat failures: ",errors)
	quit(int(errors>0))
