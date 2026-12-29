extends "res://tests/night_reactions.gd"

func _lock_hammer():
	arena(g.CROW,g.WOLF)
	g.invul=0
	check(g.night.creatures.shell_source.is_empty() and g.night.recap.event.is_empty(),"new hunt clears last break")
	g.night.director._elite(g)
	var guard=g.enemies.front()
	guard.p=g.hero+Vector2.RIGHT*150
	guard.cd=0
	g.update_enemy(guard,DT,null)
	check(guard.windup>0 and guard.slam==g.hero and guard.pattern==0,"lock the first real hammer")
	return guard

func _beetle(x):
	var e=dummy(x)
	g.night.creatures.assign(g,e,"beetle",1.0,1.0)
	return e

func _front(e,expected):
	var hp=e.hp
	g.damage(e,10,true,g.CROW,e.p+e.dir*80)
	check(is_equal_approx(hp-e.hp,expected),"front hit for "+str(expected))

func _cross_boundary():
	var guard=_lock_hammer()
	var h=g.night.hammer
	var rules=g.night.creatures.by_id.beetle
	var inside=_beetle(-g.SLAM_RADIUS)
	var outside=_beetle(g.SLAM_RADIUS+1)
	var runner=dummy(0,48)
	check(h.can_break(g,guard,inside) and not h.can_break(g,guard,outside),"preview uses the centre and includes the rim")
	check(not h.can_break(g,guard,runner),"ordinary targets do not get a crack cue")
	_front(outside,10*rules.factor)
	var hp=outside.hp
	g.hero+=Vector2.UP*160
	g.update_enemy(guard,g.SLAM_WINDUP-DT,null)
	inside.p.x-=1
	outside.p.x-=1
	check(not h.can_break(g,guard,inside) and h.can_break(g,guard,outside),"cue follows crossings on the last warning frame")
	check(not outside.has("shell_until") and g.night.recap.event.is_empty(),"no early opening or credit")
	g.update_enemy(guard,2*DT,null)
	check(g.hp==8 and h.scattered and runner.push!=Vector2.ZERO,"sidestep and normal knockback coexist")
	check(not inside.has("shell_until") and outside.hp==hp and outside.push==Vector2.ZERO,"recheck both edges without direct damage or push")
	check(g.night.creatures.shell_source=="hammer_shell" and g.night.recap.event=="hammer_shell","matched opening and recap")
	var until=outside.get("shell_until",0)
	check(is_equal_approx(until-g.elapsed,rules.opening),"normal shield opening duration")
	_front(outside,10)
	g.elapsed=until+DT
	_front(outside,10*rules.factor)
	check(not h.can_break(g,guard,outside),"spent hammer cannot break a recovered shield")

func _hammer_exclusions():
	for reason in ["already_open","dead","plain","practice","interrupt"]:
		var guard=_lock_hammer()
		var shell=_beetle(-65)
		match reason:
			"already_open": shell.shell_until=g.elapsed+1.0
			"dead": shell.hp=0
			"plain": guard.erase("night_elite")
			"practice":
				g.night.active=false
				guard.practice_hammer=true
			"interrupt": g.interrupt_attack(guard,g.MINT)
		var before=shell.get("shell_until",0)
		check(not g.night.hammer.can_break(g,guard,shell),"no false cue "+reason)
		g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
		check(shell.get("shell_until",0)==before and g.night.recap.event.is_empty(),"no break or refresh "+reason)

func _stand_in_circle():
	var guard=_lock_hammer()
	var shell=_beetle(-65)
	g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
	check(shell.get("shell_until",0)>g.elapsed and not g.night.hammer.scattered,"break without a runner")
	check(g.hp==7 and g.last_hit=="重甲落锤" and g.night.hammer.caught,"breaking a shield does not protect the hunter")

func _formation():
	for blocked in [false,true]:
		arena(g.CROW,g.WOLF)
		var d=g.night.director
		g.elapsed=d.rules.hammer_shell.minute*d.rules.minute+d.rules.elite_offset
		d.resume(g)
		var state=g.encounter_rng.state
		d.tick(g,DT)
		var guard=g.enemies.front()
		if blocked:
			dummy(0,-90)
			dummy(0,90)
			state=g.encounter_rng.state
		var size=g.enemies.size()
		g.elapsed=g.next_spawn
		d.pack(g)
		var pack=g.enemies.slice(size)
		check(pack.size()==3 and not guard.has("escort_due"),"use only the normal escort budget")
		check(g.encounter_rng.state==state,"spawn stream unchanged")
		check(guard.has("shell_guard")!=blocked,"no invitation into a blocked lane")
		check(pack.filter(func(e): return e.has("hammer_beetle")).size()==int(not blocked),"one shield or ordinary fallback")
		for e in pack:
			check(e.p.distance_to(g.hero)>=d._layout.rules.safe,"spawn outside safe radius")

func _photo(id):
	await snap("n168_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n168_"+id)

func _live(branch):
	arena(g.CROW,g.WOLF)
	g.elapsed=394.0 if branch=="crowd" else 394.99
	g.night.director.resume(g)
	g.subtle=branch=="low"
	if g.subtle: g.hero=Vector2(1132,124)
	if branch=="left": g.hero.x=152
	g.attack_cd=0
	g.invul=0
	var guard=null
	var beetle=null
	var lock=-1
	var ready=0
	var exit_dir=0
	for i in 355:
		var move=Vector2.ZERO
		if branch=="miss" and i>=48 and i<124: move=Vector2(-1,-1)
		if branch=="miss" and i==65: key(KEY_SPACE)
		if lock>=0 and i-lock<39 and branch!="stay":
			move=Vector2.LEFT if branch=="miss" else Vector2.DOWN*exit_dir
		frames(1,move)
		if g.mode in ["night_stat","growth","night_skill"]: key(KEY_1)
		if beetle==null:
			for e in g.enemies:
				if e.has("shell_guard"): guard=e
				if e.has("hammer_beetle"): beetle=e
			if beetle!=null and branch=="lane": await _photo("approach")
		if guard==null or beetle==null: continue
		if guard.pattern>0: break
		if guard.windup<=0: continue
		if lock<0:
			lock=i
			exit_dir=g.night_art.hammer_exit(g,guard)
			if branch!="miss": check(exit_dir==(-1 if not g.subtle else 1),"walkable exit "+branch)
			if branch in ["lane","low","miss"]:
				await _photo("lock_"+branch)
				if DisplayServer.get_name()!="headless":
					check(g.night_art.hammer_shell_ready==(branch!="miss"),"gold preview "+branch)
			if branch=="lane":
				g.night.add_gold(g)
				g.night.resolve(g)
				check(g.mode=="fight","a pickup must not obscure the warning")
		if g.night.hammer.can_break(g,guard,beetle): ready+=1
		if branch=="lane" and i-lock==29: await _photo("exit")
	check(lock>=0 and guard!=null and guard.pattern==1,"natural strike "+branch)
	if lock<0: return
	var success=branch!="miss"
	check((ready>0)==success and (beetle.get("shell_until",0)>g.elapsed)==success,"actual break "+branch)
	check((g.night.recap.event=="hammer_shell")==success,"record only a real contact "+branch)
	check(g.hp==(7 if branch=="stay" else 8),"red circle stays dangerous "+branch)
	print("hammer ",branch," at ",snapped(g.elapsed,0.01)," gold frames ",ready," hp ",g.hp)
	if branch in ["lane","low","miss"]:
		frames(9)
		await _photo("strike_"+branch)
	if branch=="lane":
		check(g.night.hammer.scattered and g.night.gold==1,"knockback with reward waiting")
		frames(70)
		check(g.mode=="growth","receive the delayed reward")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_cross_boundary()
	_hammer_exclusions()
	_stand_in_circle()
	_formation()
	for branch in ["lane","low","left","crowd","stay","miss"]: await _live(branch)
	print("night hammer shell failures: ",errors)
	quit(int(errors>0))
