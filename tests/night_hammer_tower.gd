extends "res://tests/night_hammer_shell.gd"

func _tower_lock(preplaced=false):
	arena(g.STAG,g.CROW)
	g.invul=0
	var h=g.night.hammer
	check(h.shock_at==-INF and h.shock_shell==null and g.zones.is_empty(),"fresh hunt clears tower arcs")
	if preplaced:
		key(KEY_E)
		key(KEY_Q)
		check(g.current()==g.CROW and g.zones.front().night_tower,"switch after placing the tower")
	g.night.director._elite(g)
	var guard=g.enemies.front()
	guard.p=g.hero+Vector2.RIGHT*150
	guard.cd=0
	g.update_enemy(guard,DT,null)
	check(guard.windup>0 and guard.slam==g.hero,"hammer locks before discharge")
	return guard

func _tower_edge():
	var guard=_tower_lock()
	var h=g.night.hammer
	var z=g.night.thunder.cast(g,g.hero+Vector2.UP*g.SLAM_RADIUS,1.0)
	check(is_same(h.tower(g,guard),z),"tower centre on the rim counts")
	z.p.y-=1
	check(h.tower(g,guard)==null,"one pixel outside")
	z.p.y+=1
	z.t=guard.windup
	check(h.tower(g,guard)==null,"no cue if the tower expires at impact")
	z.t=ceilf(guard.windup/DT)*DT-0.001
	check(h.tower(g,guard)==null,"the last partial frame still consumes a full tick")
	z.t+=DT
	check(is_same(h.tower(g,guard),z) and h.shock_at==-INF,"preview is read only")
	g.hero+=Vector2.DOWN*160
	g.update_enemy(guard,guard.windup+DT,null)
	check(h.shock_at==g.elapsed and h.shock_from==z.p and h.shock_shell==null,"real rim strike")
	check(g.hp==8 and g.night.recap.event=="hammer_tower","survive and record a tower counter")

func _tower_misses():
	for mode in ["none","outside","expired","ordinary","interrupt","practice","plain"]:
		var guard=_tower_lock()
		var h=g.night.hammer
		if mode=="ordinary": g.zone("post",g.hero,5.0)
		elif mode!="none":
			var z=g.night.thunder.cast(g,g.hero,1.0)
			check(is_same(h.tower(g,guard),z),"valid before "+mode)
			match mode:
				"outside": z.p.x+=g.SLAM_RADIUS+1
				"expired": z.t=0
				"interrupt": g.interrupt_attack(guard,g.MINT)
				"practice":
					g.night.active=false
					guard.practice_hammer=true
				"plain": guard.erase("night_elite")
		check(h.tower(g,guard)==null,"no tower cue "+mode)
		var hp=guard.hp
		g.update_enemy(guard,g.SLAM_WINDUP+DT,null)
		check(guard.hp==hp and h.shock_at==-INF and g.night.recap.event.is_empty(),"no discharge "+mode)

# Advance only the hammer so an ordinary tower volley cannot mask a double hit.
func _tower_chain():
	var guard=_tower_lock()
	var h=g.night.hammer
	var r=g.night.thunder.rules.hammer
	var far=g.night.thunder.cast(g,g.hero+Vector2.LEFT*80,1.0)
	var near=g.night.thunder.cast(g,g.hero+Vector2.RIGHT*12,0.5)
	near.cd=0.4
	var life=near.t
	var old=_beetle(100)
	old.shell_until=g.elapsed+1
	var rear=_beetle(-72)
	var front=_beetle(64)
	var hp=guard.hp
	var scale=near.mult*g.power
	check(is_same(h.tower(g,guard),near),"choose nearest even when placed last")
	g.hero+=Vector2.UP*160
	g.update_enemy(guard,guard.windup+DT,null)
	check(h.shock_from==near.p and h.shock_guard==guard.p and h.shock_shell==front.p,"jump only to the nearest newly exposed shell")
	check(front.shell_until>g.elapsed and rear.shell_until>g.elapsed,"both shields break")
	check(old.hp==old.maxhp and rear.hp==rear.maxhp,"skip old crack and limit to one jump")
	check(is_equal_approx(hp-guard.hp,r.damage*scale) and is_equal_approx(front.maxhp-front.hp,r.jump*scale),"one scaled counter and one jump")
	check(g.night.recap.event=="hammer_tower","counter takes credit over the shield alone")
	check(near.t==life and near.cd==0.4 and far.cd==0,"normal tower clocks unchanged")
	var dealt=g.dealt[g.STAG]
	h.discharge(g,guard)
	check(g.dealt[g.STAG]==dealt and h.tower(g,guard)==null,"spent strike cannot discharge twice")

func _tower_lethal():
	var guard=_tower_lock(true)
	var old=_beetle(56)
	old.shell_until=g.elapsed+1
	guard.hp=1.0
	g.update_enemy(guard,guard.windup+DT,null)
	check(g.hp==7 and g.last_hit=="重甲落锤" and guard.hp<=0,"lethal return does not cancel incoming damage")
	check(g.dealt[g.STAG]==1 and g.dealt[g.CROW]==0,"tower retains credit after Q without overkill")
	check(g.night.hammer.shock_shell==null and old.hp==old.maxhp,"old opening cannot carry a jump")

func _site():
	var guard=_tower_lock()
	var t=g.night.thunder
	g.hero.x+=g.SLAM_RADIUS-5
	var z=t.cast(g,guard.slam+Vector2.RIGHT*(g.SLAM_RADIUS+10),1.0)
	check(t.hammer_site(g,guard)==null,"no cast hint when refreshing outside")
	z.p.x-=18
	check(t.hammer_site(g,guard)==z.p,"merge inside the circle")
	g.hero=guard.slam+Vector2.DOWN*160
	f.mains[g.hand]=g.THROW
	f.equip(g)
	g.manual=true
	g.cursor=guard.slam
	check(t.hammer_site(g,guard)==guard.slam,"throw from safety")
	g.request_card()
	check(g.night.hammer.tower(g,guard).p==guard.slam,"throw matches preview")
	g.manual=false

func _photo(id):
	await snap("n169_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n169_"+id)

func _live_tower(branch):
	var reserve=branch=="reserve"
	arena(g.CROW if reserve else g.STAG,g.STAG if reserve else g.CROW)
	g.elapsed=394.99
	g.subtle=branch=="low"
	if g.subtle: g.hero=Vector2(1132,124)
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	var guard=null
	var lock=-1
	var side=0
	var wait=0 if branch=="swap" else 13
	for i in 355:
		frames(1,Vector2.DOWN*side if lock>=0 and i-lock>wait and i-lock<=wait+39 else Vector2.ZERO)
		if g.mode in ["night_stat","growth","night_skill"]: key(KEY_1)
		if guard==null:
			for e in g.enemies:
				if e.has("shell_guard"): guard=e
		if guard==null: continue
		if guard.windup>0 and lock<0:
			lock=i
			side=g.night_art.hammer_exit(g,guard)
			if reserve: key(KEY_Q)
		if lock>=0 and i-lock==wait:
			check(g.night.thunder.hammer_site(g,guard)==g.hero and g.in_slam(guard.slam),"ready to plant "+branch)
			if branch=="main": await _photo("prompt")
			key(KEY_E)
			if branch=="swap": key(KEY_Q)
			check(g.night.hammer.tower(g,guard)!=null,"live tower "+branch)
		if lock>=0 and i-lock==wait+28 and branch=="main": await _photo("tower")
		if guard.pattern>0: break
	var h=g.night.hammer
	check(lock>=0 and h.shock_at==g.elapsed and h.shock_shell!=null,"live two hit arc "+branch)
	check(g.hp==8 and g.night.recap.event=="hammer_tower","safe counter "+branch)
	print("tower ",branch," at ",snapped(g.elapsed,0.01)," hp ",g.hp)
	if branch in ["main","low"]:
		frames(14)
		await _photo("shock" if branch=="main" else "low")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_tower_edge()
	_tower_misses()
	_tower_chain()
	_tower_lethal()
	_site()
	for branch in ["main","reserve","swap","low"]: await _live_tower(branch)
	print("night hammer tower failures: ",errors)
	quit(int(errors>0))
