extends "res://tests/night_bat.gd"

func _photo(id):
	await snap("n145_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n145_"+id)

func _counter():
	var e=_start("bat",bat_rule.reach-4)
	var shell=_spawn("beetle",-74)
	species.hint=""
	g.subtle=false
	for i in 14: g.update_enemy(e,DT,null)
	check(is_same(species.bat.preview(g,e),shell),"show the shield beyond the hunter before a sidestep")
	await _photo("preview")
	g.hero.y-=72
	g.subtle=true
	_resolve(e)
	check(g.hp==8 and e.hp==e.maxhp and shell.hp==shell.maxhp and g.kills==0,"impact does not deal damage")
	check(e.p.is_equal_approx(shell.p+Vector2.RIGHT*(e.r+shell.r)) and e.get("bound_until",0)>g.elapsed,"stop at swept contact")
	check(is_equal_approx(shell.get("shell_until",0)-g.elapsed,species.by_id.beetle.opening) and g.night.recap.event=="bat_shell","normal opening, distinct recap")
	frames(6)
	await _photo("subtle")
	g.subtle=false

func _order():
	# A single long frame crosses all three bodies. Insert the far shield first.
	for mode in ["shield","hunter","tie","immune","through"]:
		var e=_start("bat",bat_rule.reach-4)
		var far=_spawn("beetle",-90)
		var x=58 if mode=="shield" else -44
		if mode=="tie": x=g.PLAYER_RADIUS-far.r
		var near=_spawn("beetle",x)
		near.dir=Vector2.RIGHT
		_launch(e)
		check(is_same(species.bat.preview(g,e),near),"first shield by distance "+mode)
		if mode in ["immune","through"]: g.invul=1
		if mode=="through": _resolve(e)
		else: g.update_enemy(e,bat_rule.duration,null)
		check(g.hp==(7 if mode in ["hunter","tie"] else 8),"first body wins "+mode)
		check((near.get("shell_until",0)>g.elapsed)==(mode=="shield") and far.get("shell_until",0)==0,"at most one opening "+mode)
		check(g.night.recap.event==("bat_shell" if mode=="shield" else ""),"no stale credit "+mode)

func _invalidated():
	for reason in ["dead","open","back","away","interrupt"]:
		var e=_start("bat",bat_rule.reach-4)
		var shell=_spawn("beetle",-30 if reason=="back" else -62)
		g.hero.y-=72
		_launch(e)
		g.update_enemy(e,DT,null)
		check(is_same(species.bat.preview(g,e),shell),"reachable during flight "+reason)
		match reason:
			"dead": shell.hp=0
			"open": shell.shell_until=g.elapsed+1.0
			"back": shell.dir=Vector2.LEFT
			"away": shell.p.y+=80
			"interrupt": g.interrupt_attack(e,g.MINT)
		var before=shell.get("shell_until",0)
		check(species.bat.preview(g,e)==null,"remove stale preview "+reason)
		_resolve(e)
		check(shell.get("shell_until",0)==before and g.night.recap.event.is_empty(),"no delayed break "+reason)

func _formation():
	var positions=[]
	for mode in ["first","cap","corner","retry"]:
		_reset()
		if mode=="corner": g.hero=g.FIELD.position
		if mode=="cap":
			_spawn("beetle",-330)
			_spawn("beetle",350)
		var before=g.enemies.size()
		g.elapsed=88.48
		var d=g.night.director
		d.resume(g)
		g.elapsed=d._due
		var state=g.encounter_rng.state
		d.pack(g)
		var pair=g.enemies.filter(func(e):return e.has("bat_pair"))
		check(g.enemies.size()==before+2 and state==g.encounter_rng.state,"two slots and no encounter roll "+mode)
		if mode in ["cap","corner"]:
			check(pair.is_empty(),"no partial formation "+mode)
			continue
		check(pair.size()==2,"paired entry "+mode)
		var points=pair.map(func(e):return [e.species,e.p])
		if mode=="first": positions=points
		else: check(positions==points,"same sites on retry")

# Start one batch before the pincer and leave auto-fire and the crowd active.
func _fight(mask,step_aside):
	arena(mask,g.WOLF if mask!=g.WOLF else g.CROW)
	g.elapsed=87.10
	g.night.director.resume(g)
	g.attack_cd=0
	if mask==g.CROW and step_aside:
		f.stats[0]=3
		f.stats[1]=2
		g.night.level=6
		g.power=f.power()
		g.other_power=g.power
	frames(87)
	var pair=g.enemies.filter(func(e):return e.has("bat_pair"))
	check(pair.size()==2,"encounter with previous pack")
	if pair.size()!=2: return
	var shield=pair[0]
	var bat=pair[1]
	for i in 180:
		if bat.windup>0: break
		frames(1)
	check(bat.windup>0 and is_same(species.bat.preview(g,bat),shield),"badge available on first warning frame")
	if bat.windup<=0: return
	frames(10)
	if mask==g.CROW and step_aside: await _photo("pair")
	frames(21,bat.dir.orthogonal() if step_aside else Vector2.ZERO)
	for i in 50:
		if bat.get("bound_until",0)>g.elapsed or bat.hp<=0: break
		frames(1)
	var opened=shield.get("shell_until",0)>g.elapsed
	print("pincer ",mask," dodge ",step_aside," time ",g.elapsed," hero ",g.hp," shield ",shield.hp," opened ",opened)
	check(opened==step_aside and shield.hp>0 and g.hp==(8 if step_aside else 7),"sidestep matters under live fire")
	if opened:
		check(g.night.recap.event=="bat_shell" and species.shell_source=="bat_shell","bat shell message and recap agree")
		frames(5)
		if mask==g.CROW: await _photo("crack")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	bat_rule=species.by_id.bat
	_order()
	_invalidated()
	await _counter()
	_formation()
	await _fight(g.CROW,false)
	await _fight(g.CROW,true)
	await _fight(g.WOLF,true)
	print("night bat shell failures: ",errors)
	quit(int(errors>0))
