extends "res://tests/night_reactions.gd"

func remaining(group):
	var kills=0
	var hp=0.0
	for e in group:
		if e.hp<=0: kills+=1
		else: hp+=e.hp
	return "%d/%d kills, %.1f hp"%[kills,group.size(),hp]

func flank(strategy):
	arena(g.CROW,g.WOLF)
	var front=[]
	var rear=[]
	for offset in [Vector2(100,0),Vector2(120,-36),Vector2(120,36),Vector2(150,-16),Vector2(150,16)]:
		front.append(g.spawn(0,g.hero+offset))
	for y in [-20,20]:
		rear.append(g.spawn(0,g.hero+Vector2(-350,y)))
	# Apply the opening health and speed to these pursuers, then close the spawn schedule.
	g.night.director.begin(g)
	g.next_spawn=INF
	g.attack_cd=0
	key(KEY_E)
	check(front.all(func(e): return e.frost>0) and rear.all(func(e): return e.frost==0),"frost ring only slows the near flank")
	var swaps=0
	var opening=""
	for frame in 180:
		if (strategy=="timed" and frame==0) or (strategy=="blind" and g.mask_cd<=0):
			var before=g.current()
			key(KEY_Q)
			if g.current()!=before: swaps+=1
		# Both Q runs close the same distance. Only the repeated Q inputs differ.
		if strategy=="crow": g.walking=Vector2.LEFT if frame<30 else Vector2.ZERO
		else: g.walking=Vector2.RIGHT if frame<12 else Vector2.ZERO
		g.step(DT)
		if frame==23:
			var opener=g.CROW if strategy=="crow" else g.WOLF
			check(g.current()==opener and g.combo==1,strategy+" first volley")
			opening=remaining(front)
		if g.mode!="fight": break
	g.walking=Vector2.ZERO
	check(strategy!="blind" or swaps>1,"blind Q switches repeatedly")
	check(g.mode=="fight" and is_equal_approx(g.elapsed,3.0),strategy+" uninterrupted three-second flank")
	print("%s Q=%d near@0.4s [%s] near@3s [%s] far@3s [%s] player=%d"%[strategy,swaps,opening,remaining(front),remaining(rear),g.hp])

func _burst(low):
	arena(g.CROW,g.WOLF)
	g.subtle=low
	g.shake_on=false
	var fx=g.night.reactions
	var r=fx.rules.shatter
	var main=dummy(86)
	var far=dummy(86,99)
	var nearby=[dummy(86,54),dummy(86,-54),dummy(86,76),dummy(86,-76)]
	var outside=dummy(86,124)
	nearby[1].windup=1
	nearby[2].night_elite=true
	g.chill(main,1)
	check(is_same(fx.opportunity(g),main),"nearby slowed group offers Q")
	await snap("n133_mark_"+str(int(low)))
	key(KEY_Q)
	check(fx.armed and is_same(fx.opportunity(g),main),"first wolf shot armed")
	key(KEY_Q)
	check(g.current()==g.WOLF and fx.armed,"failed switch leaves primer intact")
	await snap("n133_ready_"+str(int(low)))
	g.power=1.5
	var base=g.dealt[g.WOLF]
	_swing()
	check(not fx.armed and g.shots.front().volley.has("frost_turn"),"consume on actual launch")
	_flight(13)
	check(_events("shatter").size()==1 and fx.splash_count==4,"one blast shared by spread pellets")
	for e in nearby:
		_loss(e,r.damage*1.5,"one scaled splash")
		check(e.burn<=0,"splash does not ignite")
	check(nearby[0].push!=Vector2.ZERO and nearby[1].push==Vector2.ZERO and nearby[2].push==Vector2.ZERO,"do not move telegraphs or elite")
	check(far.hp==far.maxhp and outside.hp==outside.maxhp,"nearest four only")
	check(is_equal_approx(g.dealt[g.WOLF]-base,main.maxhp-main.hp+4*r.damage*1.5) and g.bond.count==1,"credited once without extra aid")
	await snap("n133_impact_"+str(int(low)))
	g.tick_effects(1.0)
	check(_events("shatter").is_empty(),"effect expires")
	_swing()
	_flight(35)
	check(_events("shatter").is_empty(),"no repeat on next shot")

func _conditions():
	for kind in ["miss","thaw","other","late","stale","far","solo","no_swap"]:
		arena(g.CROW,g.WOLF)
		var x=280 if kind=="far" else 83
		var target=dummy(x)
		if kind!="solo": dummy(x,95)
		if kind!="late": g.chill(target,1,g.WOLF if kind=="other" else g.CROW)
		if kind=="no_swap": g.exchange_decks()
		else: key(KEY_Q)
		if kind=="stale":
			g.mask_cd=0
			key(KEY_Q)
			g.mask_cd=0
			key(KEY_Q)
		if kind=="thaw":
			g.update_enemy(target,2.0,null)
			check(target.frost==0 and not target.has("frost_turn"),"thaw clears tag")
		if kind=="late": g.chill(target,1,g.CROW)
		if kind=="miss":
			g.attack(g.WOLF,g.hero,Vector2.LEFT,0,1.0,-1,false,true)
			_flight(35)
		_swing()
		_flight(32)
		check(g.night.reactions.splash_count==0,"no blast on "+kind)
	for form in [-1,0,4,12,13]:
		arena(g.CROW,g.WOLF)
		if form>=0:
			g.growth.night_level=int(g.growth.night_rules.shape_level)
			study(g.WOLF,[5,form])
		var target=dummy(93)
		target.hp=1
		var other=dummy(93,63)
		g.chill(target,1)
		key(KEY_Q)
		_swing()
		_flight(16)
		check(target.hp<=0 and other.hp<other.maxhp and _events("shatter").size()==1,"lethal shot with form "+str(form))

func _timing():
	arena(g.CROW,g.WOLF)
	key(KEY_Q)
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(g.shots.is_empty() and g.night.reactions.armed,"no target retains the first shot")
	arena(g.CROW,g.WOLF)
	var solo=dummy(-72)
	var front=dummy(144)
	dummy(144,75)
	g.chill(solo,1)
	g.chill(front,1)
	check(is_same(g.night.reactions.opportunity(g),front),"a closer solo enemy does not hide the group")
	key(KEY_Q)
	_swing()
	g.mask_cd=0
	key(KEY_Q)
	_flight(20)
	check(g.current()==g.CROW and _events("shatter").size()==1,"in-flight shots retain their launch turn")
	arena(g.CROW,g.WOLF)
	front=dummy(110)
	dummy(110,84)
	g.chill(front,1)
	key(KEY_Q)
	g.elapsed=front.frost_until-0.05
	g.chill(front,1,g.CROW)
	_swing()
	g.elapsed+=0.1
	_flight(20)
	check(front.frost>0 and g.night.reactions.splash_count==0,"reserve slow cannot extend the original shatter opportunity")

func _drill():
	g.new_hunt(true)
	g.subtle=false
	await snap("n133_menu")
	var saved=g.checkpoint.duplicate(true)
	for pair in g.night.PAIRS:
		g.pair=pair.duplicate()
		key(KEY_R)
		var room=g.trial_room
		check(room!=null and room.swap_drill and not room.showcase,"open drill")
		if room==null: return
		var first=room.current()
		var e=room.enemies.front()
		key(KEY_E)
		for i in 4: room.step(DT)
		var before=room.elapsed
		var cd=room.card_cd
		var health=e.hp
		if pair==[g.CROW,g.WOLF]:
			room.queue_redraw()
			await snap("n133_drill")
		key(KEY_Q)
		check(first!=room.current() and room.elapsed==before and room.card_cd<=0 and room.other_card_cd==cd,"live switch preserves cooldown")
		check(is_same(room.enemies.front(),e) and e.hp==health,"Q preserves the original target")
		if pair==[g.CROW,g.WOLF]:
			for i in 36: room.step(DT)
			check(room.night.reactions.splash_count>0,"practice E Q chain")
			room.queue_redraw()
			await snap("n133_drill_hit")
		else: check(not room.night.reactions.armed,"other partners unchanged")
		key(KEY_R)
		check(room.current()==first and room.elapsed==0 and room.night.reactions.splash_count==0 and not room.night.reactions.armed,"reset practice state")
		key(KEY_ESCAPE)
		check(g.mode=="free_menu" and g.trial_room==null and g.checkpoint==saved,"leave drill without saving")
	key(KEY_V)
	check(g.trial_room.showcase and not g.trial_room.swap_drill,"weapon preview still separate")
	key(KEY_ESCAPE)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	for strategy in ["crow","timed","blind"]: flank(strategy)
	await _burst(false)
	await _burst(true)
	_conditions()
	_timing()
	await _drill()
	print("night flank failures: ",errors)
	quit(int(errors>0))
