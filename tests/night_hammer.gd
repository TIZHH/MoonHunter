extends "res://tests/night_weapons.gd"

func _guard():
	arena(g.CROW,g.WOLF)
	g.night.director._elite(g)
	var guard=g.enemies.front()
	check(guard.k==3 and guard.get("night_elite",false) and guard.has("slam"),"first elite is a hammer guard")
	guard.p=g.hero+Vector2.RIGHT*150
	guard.cd=0
	g.tick_effects(1.0)
	return guard

func _lock(guard):
	g.update_enemy(guard,DT,null)
	check(guard.slam==g.hero and guard.windup==g.SLAM_WINDUP and guard.pattern==0,"lock player position once")

func _opening(low):
	var guard=_guard()
	g.subtle=low
	g.shake_on=false
	var id=str(int(low))
	var point=g.hero
	var slow=dummy(-66,-32)
	g.chill(slow,1)
	var edge=dummy(-g.SLAM_RADIUS-1)
	var group=[slow,dummy(42,-56),dummy(-48,53),dummy(61,35),edge]
	var outside=dummy(0,-g.SLAM_RADIUS)
	var loot=g.night.loot.snapshot()
	var hp=g.hp
	_lock(guard)
	# Cross the boundary in both directions during windup.
	edge.p+=Vector2.RIGHT
	outside.p+=Vector2.UP
	g.hero+=Vector2.DOWN*160
	g.update_enemy(guard,g.SLAM_WINDUP-12*DT,null)
	await snap("n134_lock_"+id)
	g.update_enemy(guard,11*DT,null)
	check(guard.slam==point and guard.windup>0 and group.all(func(e): return e.push==Vector2.ZERO),"no early push or retarget")
	var before=group.duplicate(true)
	g.update_enemy(guard,2*DT,null)
	check(guard.pattern==1 and guard.windup<=0 and guard.slam==point and g.hp==hp,"sidestep leaves the hammer at its lock")
	check(slow.frost>0 and slow.push!=Vector2.ZERO,"slowed pursuer receives push "+id)
	check(edge.push!=Vector2.ZERO,"pursuer enters at 106 during windup "+id)
	check(outside.push==Vector2.ZERO,"pursuer center leaves at 107 despite overlapping sprite "+id)
	check(group.all(func(e): return e.push!=Vector2.ZERO),"all pursuers in the lock receive push "+id)
	for i in group.size():
		before[i].push=group[i].push
		check(group[i]==before[i],"impact preserves pursuer health, position and status "+str(i))
	check(g.night.loot.snapshot()==loot and g.drops.is_empty(),"hammer creates no loot")
	await snap("n134_impact_"+id)
	for frame in 10:
		for e in group: g.update_enemy(e,DT,null)
		g.tick_effects(DT)
	for i in group.size():
		check(group[i].p!=before[i].p,"stationary pursuer moves on update "+id+"/"+str(i))
	await snap("n134_open_"+id)
	# A fresh target distinguishes a second hit from the first push decaying.
	g.hero=point
	var fresh=dummy(-60)
	guard.cd=0
	g.update_enemy(guard,DT,null)
	g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
	check(guard.pattern==1 and guard.windup<=0 and fresh.push==Vector2.ZERO and g.hp==hp,"spent hammer cannot strike twice")

func _targets():
	var guard=_guard()
	var excluded={}
	for kind in range(1,g.BOSS+1): excluded[str(kind)]=g.spawn(kind,g.hero+Vector2.LEFT*70)
	for label in ["elite","cat","winding","charging","dead"]:
		excluded[label]=dummy(-65)
	excluded.elite.night_elite=true
	excluded.cat.panther=true
	excluded.winding.windup=1
	excluded.charging.charge=1
	excluded.dead.hp=0
	var before=excluded.duplicate(true)
	var center=dummy(0)
	_lock(guard)
	g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
	check(center.push!=Vector2.ZERO,"pursuer at exact impact center receives push")
	for name in excluded:
		check(excluded[name]==before[name],"hammer ignores target "+name)

func _player():
	check(g.SLAM_RADIUS==106,"original hammer radius")
	for mode in ["inside","edge","outside","invulnerable","dash"]:
		var guard=_guard()
		var e=dummy(-70)
		var hp=g.hp
		_lock(guard)
		if mode=="edge": g.hero.y+=g.SLAM_RADIUS
		if mode=="outside": g.hero.y+=g.SLAM_RADIUS+1
		if mode=="invulnerable": g.invul=1
		if mode=="dash": g.do_dash()
		var hit=mode in ["inside","edge"]
		check(g.in_slam(guard.slam)==(mode!="outside"),"warning radius "+mode)
		g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
		check(g.hp==hp-int(hit) and (not hit or g.last_hit=="重甲落锤"),"player damage "+mode)
		check(e.push!=Vector2.ZERO,"push independent of player damage "+mode)

func _exceptions():
	for mode in ["plain","uncrowned","inactive","other_kind","killed","interrupted"]:
		var guard=_guard()
		if mode=="plain": guard.erase("night_elite")
		if mode=="uncrowned": guard.night_elite=false
		if mode=="inactive": g.night.active=false
		var e=dummy(-60)
		var hp=g.hp
		_lock(guard)
		# Keep the same lock and crown to isolate the caster kind at impact.
		if mode=="other_kind": guard.k=2
		if mode=="killed": g.damage(guard,guard.hp+1)
		if mode=="interrupted": g.pull(guard.p,guard.p,60)
		g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
		check(e.push==Vector2.ZERO,"no push when "+mode)
		if mode!="other_kind":
			check(g.hp==hp-int(mode in ["plain","uncrowned","inactive"]),"original strike outcome "+mode)
		if mode=="interrupted": check(guard.pattern==1 and guard.windup<=0,"interruption spends the cast")

func _timing():
	var guard=_guard()
	g.elapsed=43.4
	g.night.director.resume(g)
	g.update_enemy(guard,DT,null)
	check(guard.windup<=0 and g.night.director.next_panther==44,"delay before the 44 second panther")
	g.elapsed=44.0
	g.night.director.tick(g,DT)
	check(g.glade.phase=="flank" and g.night.director.next_panther==64,"panther keeps its slot")
	for phase in ["flank","track","lock","rush"]:
		g.glade.phase=phase
		g.update_enemy(guard,DT,null)
		check(guard.windup<=0 and guard.pattern==0,"hold hammer during "+phase)
	g.glade.phase="rest"
	_lock(guard)
	g.glade.phase="track"
	g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
	check(guard.pattern==1,"never pause a countdown after lock")

func _escort():
	var positions=[]
	for trial in 2:
		arena(g.CROW,g.WOLF)
		g.elapsed=35
		var d=g.night.director
		d.resume(g)
		var state=g.encounter_rng.state
		d.tick(g,DT)
		var guard=g.enemies.front()
		guard.p=g.hero+Vector2.RIGHT*390
		g.elapsed=g.next_spawn
		d.pack(g)
		check(g.enemies.size()==4 and not guard.has("escort_due"),"only scheduled escort, no extra spawns")
		var wing=[]
		for i in range(1,g.enemies.size()):
			var runner=g.enemies[i]
			wing.append(runner.p)
			check(runner.k==0 and runner.p.distance_to(g.hero)>=d._layout.rules.safe,"safe runner entry")
			check(runner.p.x>g.hero.x and runner.p.y<g.hero.y,"guard and escorts leave a clear exit")
		check(state==g.encounter_rng.state,"formation preserves encounter stream")
		if trial==0: positions=wing
		else: check(wing==positions,"replay the same formation")
	var guard=_guard()
	var e=dummy(-65)
	_lock(guard)
	g.hero+=Vector2.LEFT*165
	g.update_enemy(guard,1,null)
	for frame in 20:
		g.update_enemy(e,DT,null)
		check(g.hp==8,"do not fling a pursuer into the sidestep")
	check(e.p.distance_to(g.hero)>80,"keep the exit open")

func _lesson():
	g.new_hunt(true)
	g.subtle=false
	var saved=g.checkpoint.duplicate(true)
	key(KEY_R)
	var room=g.trial_room
	key(KEY_TAB)
	check(room.hammer_drill and room.trainer!=null,"switch practice lesson")
	if room.trainer==null: return
	for move in [Vector2.ZERO,Vector2.UP,Vector2.DOWN]:
		key(KEY_R)
		check(room.elapsed==0 and room.night.hammer.landed<0 and room.enemies.size()==4,"restart drill")
		for i in 300:
			room.step(DT)
			if room.trainer.windup>0: break
		check(room.trainer.windup>0 and room.in_slam(room.trainer.slam),"practice locks starting position")
		if move==Vector2.ZERO:
			check(room.combo==0 and room.shots.is_empty(),"quiet opening before the first hammer")
			room.queue_redraw()
			await snap("n134_lesson")
		room.walking=move
		for i in 58: room.step(DT)
		room.walking=Vector2.ZERO
		check(room.night.hammer.landed>0 and room.night.hammer.scattered,"practice hits actual runners")
		check(room.hp==8 and room.night.hammer.caught==(move==Vector2.ZERO),"walk out without dash or damage")
		if move!=Vector2.DOWN:
			room.queue_redraw()
			await snap("n134_stay" if move==Vector2.ZERO else "n134_dodge")
		for i in 14: room.step(DT)
		check(room.combo>0,"resume auto attack on landing")
	key(KEY_R)
	room.manual=true
	room.cursor=room.hero+Vector2.LEFT*180
	for i in 5: room.step(DT)
	check(room.combo>0 and room.night.hammer.landed<0,"manual attack before the first hammer")
	room.manual=false
	key(KEY_TAB)
	check(room.pincer_drill and room.trainer==null,"switch from hammer to pincer")
	key(KEY_TAB)
	check(room.crossfire_drill and room.trainer!=null,"switch into the escort lesson")
	key(KEY_TAB)
	check(room.clash_drill and room.trainer==null,"switch to clash")
	key(KEY_TAB)
	check(room.swap_drill and room.trainer==null and room.night.hammer.landed<0,"switch back without stale hammer")
	key(KEY_ESCAPE)
	check(g.trial_room==null and g.mode=="free_menu" and g.checkpoint==saved,"no practice progress in save")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await _opening(false)
	await _opening(true)
	_targets()
	_player()
	_exceptions()
	_timing()
	_escort()
	await _lesson()
	print("night hammer failures: ",errors)
	quit(int(errors>0))
