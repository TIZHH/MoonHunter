extends "res://tests/night_weapons.gd"

var c

func _setup():
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.invul=0
	g.walking=Vector2.ZERO
	c.practice(g)

func _until_lock(game):
	for i in 110:
		game.step(DT)
		if game.night.clash.phase=="lock": break
	check(game.night.clash.phase=="lock","fixed red lane")

func _until_end(game):
	for i in 140:
		if not game.night.clash.active(): break
		game.step(DT)
	check(not game.night.clash.active(),"bounded charge")

func _main_path():
	_setup()
	_until_lock(g)
	var end=c.finish()
	check(c.aligned and c.in_path(g) and end.x<c.guard.p.x,"contact stops at armor")
	check(is_equal_approx(c.guard.p.distance_to(end),float(c.charger.r+c.guard.r)),"contact radius")
	frames(21,Vector2.UP)
	check(c.finish()==end and not c.in_path(g),"dodge does not steer a locked charge")
	g.switch_mask()
	_until_end(g)
	check(c.phase=="break" and not c.caught and g.hp==8,"walk to safety")
	check(c.guard.pattern==1 and g.night.hammer.landed<0,"spent hammer")
	var at=c.guard.p
	var runner=dummy(-118)
	check(is_same(g.auto_target(g.hero,g.WOLF),c.charger),"ranged counter turns toward broken armor")
	check(is_same(g.auto_target(g.hero,g.FOX),runner),"short blade keeps reachable target")
	g.manual=true
	g.cursor=g.hero+Vector2.DOWN*190
	g.choose_aim()
	check(g.aim==Vector2.DOWN,"manual aim overrides counter")
	g.manual=false
	runner.p=g.hero+Vector2.LEFT*60
	check(is_same(g.auto_target(g.hero,g.WOLF),runner),"immediate danger takes priority")
	runner.p=g.hero+Vector2.LEFT*136
	for e in [c.charger,c.guard]:
		check(e.windup<=0 and e.charge<=0 and e.weak>2 and e.hp==e.maxhp,"crash stuns without free damage")
		g.damage(e,20,true,g.WOLF)
	check(g.dealt[g.WOLF]==50 and g.dealt[g.CROW]==0,"one weakness multiplier, active attacker credited")
	frames(60)
	check(is_same(g.auto_target(g.hero,g.WOLF),runner),"auto aim returns to normal")
	check(c.guard.p==at and not c.hold_warnings(),"counter window remains after pressure resumes")
	frames(98)
	check(c.left<=0 and c.guard.weak<=0 and c.guard.p!=at,"armor recovers")
	g.damage(c.guard,20,true,g.CROW)
	check(g.dealt[g.CROW]==20,"weakness expired")

func _branches():
	for case in ["stay","early","interrupt","kill","lure","reward"]:
		_setup()
		if case=="early": frames(31,Vector2.UP)
		if case=="lure":
			g.zone("bait",g.hero+Vector2.DOWN*165,5)
		_until_lock(g)
		match case:
			"stay":
				_until_end(g)
				check(c.phase=="break" and c.caught and g.hp==7,"unsafe hunter takes one hit")
			"early","lure":
				check(not c.aligned and c.charger.lured==(case=="lure"),"tracking "+case)
				_until_end(g)
				check(c.phase=="miss" and c.miss_reason=="aim" and c.guard.pattern==0 and c.guard.weak<=0,"no false break "+case)
			"interrupt":
				g.interrupt_attack(c.charger,g.MINT)
				check(c.miss_reason=="interrupt" and not c.guard.has("clash_pair") and c.charger.windup==0,"interrupt cancels the pair")
			"kill":
				g.damage(c.guard,900,true,g.CROW)
				check(c.miss_reason=="kill" and not c.charger.has("clash_pair") and g.kills==1 and g.night.loot.totals[0]==1,"one kill and drop")
			"reward":
				g.night.add_xp(g,g.night.need())
				g.night.resolve(g)
				check(g.mode=="fight" and g.night.pending==1,"no prompt during lock")
				_until_end(g)
				g.night.resolve(g)
				check(g.mode=="night_stat" and c.phase=="break","offer after impact")

func _groups():
	var director=g.night.director
	for at in [1098,1128,1158,1188]:
		arena(g.CROW,g.WOLF)
		g.elapsed=at
		director.resume(g)
		director.tick(g,DT)
		check(c.active()==(at==1188),"only the last group can clash "+str(at))
		check(g.night.king.active==(at==1128),"only the second group can host the king")
		if at==1128:
			check(g.enemies.size()==1 and g.enemies[0].get("king",false),"king replaces both elites")
		else:
			check(g.enemies.size()==(3 if at>=1158 else 2),"other groups unchanged")
	var cap=int(director.rules.elite_limit)
	for occupied in [cap-1,cap]:
		arena(g.CROW,g.WOLF)
		for i in occupied: dummy(60+i*40).night_elite=true
		g.elapsed=1128
		director.resume(g)
		director.tick(g,DT)
		check(g.night.king.active==(occupied<cap) and g.enemies.size()==cap,"king needs one free elite slot")
		check(director.next_elite==1158 and director.next_panther==1144,"no delayed king or schedule shift")
	for limit in [false,true]:
		arena(g.CROW,g.WOLF)
		g.hero=g.FIELD.position if not limit else g.CENTER
		if limit:
			for i in 5: dummy(60+i*40).night_elite=true
		g.elapsed=1188
		director.resume(g)
		director.tick(g,DT)
		check(not c.active() and g.enemies.size()==(6 if limit else 3),"normal formation in corner or at cap")

func _warning_order():
	_setup()
	var bow=g.spawn(2,g.hero+Vector2(150,120))
	g.start_warning(bow,Vector2.DOWN)
	var next=g.spawn(2,g.hero+Vector2(140,-135))
	next.cd=0.18
	frames(40)
	check(bow.pattern==1 and next.windup==0 and next.cd>0,"existing arrow fires, next one waits")
	_until_lock(g)
	frames(20,Vector2.DOWN)
	_until_end(g)
	frames(37)
	check(c.phase=="break" and c.hold_warnings() and next.windup==0,"counter has breathing room")
	frames(30)
	check(next.windup>0,"attacks resume on their own clocks")

func _segment():
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.attack_cd=0
	g.invul=0
	g.elapsed=1187.75
	g.walking=Vector2.ZERO
	g.night.director.resume(g)
	var seen=false
	var locked=false
	for i in 280:
		if g.mode=="pause": key(KEY_ESCAPE)
		if g.mode!="fight": break
		g.step(DT)
		if c.phase=="track" and not seen:
			seen=true
			await snap("n1353_track")
		if c.phase=="lock" and not locked:
			locked=true
			g.walking=Vector2.UP
			await snap("n1353_lock")
		if locked and g.hero.y<g.CENTER.y-105: g.walking=Vector2.ZERO
		if c.phase=="break" and c.left<c.rules.stun-0.12:
			await snap("n1353_break")
			break
	print("last group ",c.phase," at ",g.elapsed," hp ",g.hp," caught ",c.caught)
	check(locked and c.phase=="break" and not c.caught and g.hp==8,"last group escaped on foot")
	check(g.night.recap.event=="clash","real clash recorded")
	var before=c.charger.hp+c.guard.hp
	frames(34)
	check(g.hp==8 and c.hold_warnings(),"room to attack after sidestep")
	frames(26)
	check(c.charger.hp+c.guard.hp<before,"real auto attack reaches exposed pair")
	g.elapsed=1199.99
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_result" and g.win,"survive dawn with elites alive")

func _lesson():
	g.new_hunt(true)
	var save=g.checkpoint.duplicate(true)
	key(KEY_R)
	for i in 4: key(KEY_TAB)
	var room=g.trial_room
	check(room!=null and room.clash_drill,"fifth lesson")
	if room==null: return
	for direction in [Vector2.ZERO,Vector2.UP,Vector2.DOWN]:
		key(KEY_R)
		var practice=room.night.clash
		room.subtle=direction==Vector2.DOWN
		check(practice.phase=="track" and not practice.caught,"fresh retry")
		_until_lock(room)
		room.walking=direction
		for i in 22: room.step(DT)
		room.walking=Vector2.ZERO
		if direction!=Vector2.ZERO:
			room.queue_redraw()
			await snap("n1353_low" if room.subtle else "n1353_drill")
		_until_end(room)
		check(practice.phase=="break" and practice.caught==(direction==Vector2.ZERO),"drill mirrors real collision")
		for i in 9: room.step(DT)
		if direction==Vector2.UP:
			room.queue_redraw()
			await snap("n1353_success")
		check(room.combo>0,"auto attack resumes")
	key(KEY_TAB)
	check(room.swap_drill and room.night.clash.charger==null,"leave lesson cleanly")
	key(KEY_ESCAPE)
	check(g.mode=="free_menu" and g.checkpoint==save,"does not affect save")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	c=g.night.clash
	_main_path()
	_branches()
	_groups()
	_warning_order()
	await _segment()
	await _lesson()
	print("night clash failures: ",errors)
	quit(int(errors>0))
