extends "res://tests/night_creatures.gd"

# Drive just the blade so that a second volley or a fresh invulnerability
# window cannot hide an extra hit on the return.
func _blade(wall=false):
	_reset()
	if wall: g.hero.x=g.FIELD.position.x+18
	var e=_spawn("reaver",300)
	g.update_enemy(e,DT,null)
	check(e.windup>0 and e.lock.x<g.hero.x and e.lock==g.bound(e.lock),"turn point beyond hunter, inside arena")
	var tip=e.lock
	_resolve(e)
	check(g.shots.size()==1,"release one blade")
	if g.shots.size()!=1: return null
	var b=g.shots.front()
	check(is_same(b.reaver,e) and b.stage=="out" and b.tip.is_equal_approx(tip),"follow the advertised lane")
	return b

func _to_stage(b,stage):
	for i in 240:
		if g.shots.is_empty() or b.stage==stage: break
		g.update_shots(DT)
	check(not g.shots.is_empty() and b.stage==stage,"reach "+stage)

func _finish_blade():
	for i in 300:
		if g.shots.is_empty(): break
		g.update_shots(DT)
	check(g.shots.is_empty(),"blade retired")

func _two_passes():
	var b=_blade()
	if b==null: return
	_to_stage(b,"wait")
	check(b.spent and g.hp==7 and b.p.is_equal_approx(b.tip),"outbound hit spends danger")
	g.invul=0
	_finish_blade()
	check(g.hp==7,"return cannot hit a second time")
	b=_blade()
	if b==null: return
	g.hero.y+=90
	_to_stage(b,"wait")
	check(g.hp==8 and not b.spent,"sidestep leaves the return dangerous")
	_to_stage(b,"back")
	g.hero=g.CENTER
	_finish_blade()
	check(g.hp==7,"crossing the lane too soon takes the return hit")
	b=_blade(true)
	if b==null: return
	g.hero.y+=90
	_to_stage(b,"wait")
	check(b.p.is_equal_approx(b.tip),"turn at the clipped wall")
	_finish_blade()
	check(g.hp==8,"staying off the lane avoids both passes")

func _cancel_blade():
	for reason in ["kill","parry","bait"]:
		var b=_blade()
		if b==null: return
		if reason=="bait":
			var lure=g.zone("bait",g.hero+Vector2.RIGHT*120,2.0)
			lure.caught=0
			_finish_blade()
			check(lure.caught==1 and g.hp==8,"bait spends one slot, no return")
			continue
		g.hero.y+=90
		_to_stage(b,"wait")
		if reason=="kill":
			g.damage(b.reaver,b.reaver.hp+1,true,g.CROW)
		else:
			_to_stage(b,"back")
			g.deflect(b.p,1.0)
			check(g.parries==1,"fox deflects returning blade")
		g.hero=g.CENTER
		g.update_shots(DT)
		check(g.shots.is_empty() and g.hp==8,"no stray blade after "+reason)

func _panther_gap():
	_reset()
	var e=_spawn("reaver",300)
	g.glade.phase="lock"
	g.update_enemy(e,DT,null)
	check(e.windup==0,"no simultaneous pounce and blade lock")
	g.glade.phase="idle"
	g.night.director.next_panther=g.elapsed+1.0
	g.update_enemy(e,DT,null)
	check(e.windup==0,"leave room for both passes before a pounce")

func _shot(id):
	await snap("n150_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n150_"+id)

func _encounter(route):
	arena(g.CROW,g.FOX if route=="fox" else g.WOLF)
	g.elapsed=548.93
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	g.subtle=route=="fox"
	frames(100)
	var foe=null
	for e in g.enemies:
		if e.get("species","")=="reaver": foe=e
	check(foe!=null and foe.get("reaver_intro",false),"reaver joins the regular wave")
	if foe==null: return
	for i in 60:
		if foe.windup>0: break
		frames(1)
	check(foe.windup>0 and species.defer_choices(g),"first warning holds rewards")
	frames(10)
	if route=="back": await _shot("aim")
	if route!="still": frames(28,Vector2.UP)
	for i in 160:
		if species.reaver.active() and species.reaver.blade.stage=="wait": break
		frames(1)
	var b=species.reaver.blade
	check(b!=null and b.stage=="wait","reaches the turn")
	if b==null: return
	check(species.until<=g.elapsed,"intro tip retires before the turn")
	check(absf(b.home.y-b.tip.y)>50,"thrower opens a new return angle")
	check(b.spent==(route=="still"),"outbound hit only when stationary")
	if route=="still": await _shot("spent")
	if route=="back": await _shot("turn")
	if route=="fox": key(KEY_Q)
	if route in ["back","fox"]: frames(34,Vector2.DOWN)
	var closing=false
	for i in 120:
		if not species.reaver.active(): break
		if not closing and b.stage=="back" and not b.spent and g.hero.distance_to(b.p)<100:
			closing=true
			if route=="fox":
				await _shot("guard")
				key(KEY_E)
				await _shot("parry")
			elif route=="back": await _shot("back")
		frames(1)
	check(g.mode=="fight" and not species.reaver.active(),"live encounter ends")
	check(g.hp==(7 if route in ["still","back"] else 8),"live damage "+route)
	check(g.parries==int(route=="fox"),"live parry "+route)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_two_passes()
	_cancel_blade()
	_panther_gap()
	for route in ["still","up","back","fox"]: await _encounter(route)
	g.new_hunt(true)
	key(KEY_B)
	g.activate("creature_pick",14)
	await snap("n150_book")
	print("night reaver failures: ",errors)
	quit(int(errors>0))
