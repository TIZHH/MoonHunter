extends "res://tests/night_creatures.gd"

func _lit_bomb():
	var e=_start("bomb",70)
	e.hp=200.0
	e.maxhp=e.hp
	return e

func _delay_once():
	var r=species.by_id.bomb
	var e=_lit_bomb()
	for i in 12: g.update_enemy(e,DT,null)
	var before=e.windup
	shoot()
	check(e.frost>0 and e.windup==before,"ice arrow only slows movement")
	g.entry(g.CROW,g.hero,Vector2.RIGHT,g.hero,1.0,-1)
	check(e.windup==before and not e.get("fuse_spent",false),"secondary ring cannot spend the delay")
	key(KEY_E)
	check(is_equal_approx(e.windup,before+r.fuse_delay) and is_equal_approx(e.get("fuse_span",0.0),e.windup),"E adds time to the live countdown")
	check(is_equal_approx(e.get("fuse_delay",0.0),r.fuse_delay) and e.get("fuse_spent",false),"one extension per beast")
	g.update_enemy(e,DT,null)
	var remaining=e.windup
	g.card_cd=0.0
	key(KEY_E)
	check(e.windup==remaining,"second E cannot reset the clock")
	g.night.add_gold(g)
	g.update_enemy(e,before,null)
	g.night.resolve(g)
	check(e.windup>0 and g.hp==8 and g.mode=="fight" and g.night.gold==1,"hold reward past original detonation")
	check(not g.night.hammer.can_raise(g),"no hammer during the extension")
	_resolve(e)
	check(g.hp==7 and g.kills==0 and g.night.recap.event.is_empty(),"expiry still hurts and earns no counter")
	g.elapsed+=2.0
	g.night.resolve(g)
	check(g.mode=="growth" and g.night.gold==1,"release pending reward after detonation")

func _cancel_delay():
	_reset()
	var early=_spawn("bomb",70)
	key(KEY_E)
	g.update_enemy(early,DT,null)
	check(early.windup==species.by_id.bomb.windup and not early.has("fuse_spent"),"no stored delay from an early E")
	var e=_lit_bomb()
	key(KEY_E)
	g.interrupt_attack(e,g.MINT)
	check(e.windup==0 and e.get("fuse_delay",0)==0 and e.get("fuse_span",0)==0,"clear cancelled warning")
	e.cd=0.0
	g.update_enemy(e,DT,null)
	g.card_cd=0.0
	key(KEY_E)
	check(e.windup==species.by_id.bomb.windup and e.get("fuse_spent",false),"same beast cannot regain a delay")
	e=_lit_bomb()
	e.hp=1.0
	key(KEY_E)
	check(e.hp<=0 and not e.get("fuse_spent",false) and g.night.recap.event.is_empty(),"lethal ring cannot earn a delay")

func _panther_room():
	var r=species.by_id.bomb
	for room in [r.fuse_min*0.5,(r.fuse_min+r.fuse_delay)*0.5]:
		var e=_lit_bomb()
		var before=e.windup
		g.night.director.next_panther=g.elapsed+before+r.fuse_margin+room
		key(KEY_E)
		var extra=room if room>=r.fuse_min else 0.0
		check(is_equal_approx(e.windup,before+extra) and is_equal_approx(e.get("fuse_delay",0.0),extra),"reserve panther warning gap")

func _counter_owner():
	for shell in [false,true]:
		var e=_lit_bomb()
		key(KEY_E)
		key(KEY_Q)
		var runner=dummy(100)
		var armor=_spawn("beetle",125) if shell else null
		var health=e.hp
		var damage=species.by_id.bomb.damage*g.power
		g.damage(e,health,true,g.current())
		check(g.hp==8 and runner.hp==200-damage,"normal blast damage, once")
		var extra=minf(armor.maxhp,damage) if shell else 0.0
		check(is_equal_approx(g.dealt[g.WOLF],health+damage+extra),"finishing mask owns the blast")
		check(g.night.recap.event==("shell" if shell else "frost_fuse"),"shell takes recap priority")

func _fuse_cases():
	_delay_once()
	_cancel_delay()
	_panther_room()
	_counter_owner()

func _shot(id):
	await snap("n153_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n153_"+id)

func _live(action,upgrade=false):
	arena(g.CROW,g.WOLF)
	g.elapsed=431.54
	g.night.director.resume(g)
	g.invul=0
	g.attack_cd=0
	if upgrade:
		f.stats[0]=3
		f.stats[1]=2
		g.night.level=6
		g.power=f.power()
		g.other_power=g.power
	var bomb=null
	var at=-1
	var counter=action=="counter"
	for i in 500:
		if bomb!=null and bomb.windup>0 and at<0: at=i
		if at>=0 and counter:
			if i==at+12:
				if not upgrade: await _shot("red")
				key(KEY_E)
				check(bomb.has("fuse_delay"),"delay first bomb in formation")
			if i==at+22 and not upgrade: await _shot("blue")
			if i==at+36:
				key(KEY_Q)
				check(g.current()==g.WOLF and bomb.hp>0,"time to change mask")
				if not upgrade: await _shot("wolf")
		var evade=action=="dodge" and at>=0 and i>=at+20 and i<at+42
		frames(1,Vector2.UP if evade else Vector2.ZERO)
		if bomb==null:
			for e in g.enemies:
				if e.get("bomb_intro",false): bomb=e
		if g.mode!="fight" or (bomb!=null and bomb.hp<=0): break
	check(at>=0 and bomb.hp<=0 and g.mode=="fight","real first pack resolves")
	if counter:
		check(g.hp==8 and g.night.recap.event=="frost_fuse" and g.kills>=3,"counter hits both runners")
		if not upgrade:
			frames(3)
			await _shot("win")
	else:
		check(g.hp==(7 if action=="stand" else 8) and g.kills==0,"hostile blast "+action)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_fuse_cases()
	await _live("stand")
	await _live("dodge")
	await _live("counter")
	g.subtle=true
	await _live("counter",true)
	print("night frost fuse failures: ",errors)
	quit(int(errors>0))
