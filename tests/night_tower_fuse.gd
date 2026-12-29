extends "res://tests/night_frost_fuse.gd"

func _tower_bomb(x,partner):
	arena(g.STAG,partner)
	g.hero=g.CENTER
	g.invul=0
	g.night.director.next_panther=INF
	return _spawn("bomb",x)

func _seek_tower():
	var e=_tower_bomb(210,g.FOX)
	var far=g.night.thunder.cast(g,e.p+Vector2.DOWN*180,1.0)
	var near=g.night.thunder.cast(g,e.p+Vector2.UP*120,1.0)
	g.update_enemy(e,DT,null)
	check(e.get("tower_target")==near.p and e.dir.y<0,"nearer tower wins regardless of placement order")
	near.t=0
	g.update_enemy(e,DT,null)
	check(e.get("tower_target")==far.p and e.dir.y>0,"expired post releases the chase")
	var bait=g.zone("bait",e.p+Vector2.RIGHT*190,2.0)
	bait.mask=g.FOX
	g.update_enemy(e,DT,bait.p)
	check(not e.has("tower_target") and e.dir.x>0,"decoy overrides a closer tower")
	far.t=0
	bait.t=0
	g.zone("post",e.p+Vector2.UP*55,2.0)
	g.update_enemy(e,DT,null)
	check(not e.has("tower_target") and e.windup==0 and e.dir.x<0,"ordinary post cannot lure")
	e=_tower_bomb(180,g.WOLF)
	g.night.thunder.cast(g,e.p+Vector2.RIGHT*180,1.0)
	g.update_enemy(e,DT,null)
	check(not e.has("tower_target") and e.dir.x<0,"ties favor the player")
	var reach=species.by_id.bomb.tower_reach
	for extra in [0,1]:
		e=_tower_bomb(reach+20,g.WOLF)
		g.night.thunder.cast(g,e.p+Vector2.RIGHT*(reach+extra),1.0)
		g.update_enemy(e,DT,null)
		check(e.has("tower_target")==(extra==0),"tower acquisition boundary")

func _tower_warning(partner):
	var e=_tower_bomb(150,partner)
	var post=g.night.thunder.cast(g,e.p+Vector2.UP*70,1.0)
	g.update_enemy(e,DT,null)
	check(e.get("tower_fuse",false) and e.windup==species.by_id.bomb.windup and e.lock==post.p,"lock once with normal fuse")
	post.t=0
	return e

func _tower_lock():
	var e=_tower_warning(g.WOLF)
	var origin=e.p
	var lock=e.lock
	key(KEY_Q)
	g.manual=true
	g.cursor=g.hero+Vector2.DOWN*100
	g.choose_aim()
	check(g.aim==Vector2.DOWN and g.current()==g.WOLF,"manual aim survives handoff")
	g.manual=false
	g.update_enemy(e,DT,null)
	check(e.p==origin and e.lock==lock and e.get("tower_fuse",false),"expired tower and mask change cannot move warning")
	_resolve(e)
	check(g.hp==8 and g.kills==0 and g.night.recap.event=="tower_fuse","safe expiry gives credit without a kill")
	check(species.fuse==null and not e.has("tower_target") and not e.get("tower_fuse",false),"resolved warning releases target")
	e=_tower_warning(g.WOLF)
	g.hero=e.p+Vector2.LEFT*species.by_id.bomb.radius
	_resolve(e)
	check(g.hp==7 and g.night.recap.event.is_empty(),"red boundary still hurts and earns no credit")
	e=_tower_warning(g.WOLF)
	g.interrupt_attack(e,g.MINT)
	check(species.fuse==null and not e.has("tower_target") and not e.get("tower_fuse",false),"cancel clears lure")
	g.hero=e.p+Vector2.LEFT*60
	e.cd=0
	g.update_enemy(e,DT,null)
	g.hero=g.CENTER
	_resolve(e)
	check(e.hp<=0 and g.hp==8 and g.night.recap.event.is_empty(),"later ordinary warning cannot inherit credit")

func _wall_tower():
	var e=_tower_bomb(200,g.WOLF)
	e.p.y=g.FIELD.position.y
	var post=g.night.thunder.cast(g,e.p+Vector2(135,-80),1.0)
	for i in 60:
		g.update_enemy(e,DT,null)
		if e.windup>0: break
	check(e.get("tower_fuse",false) and e.p.y==g.FIELD.position.y and e.lock==post.p,"chase a clamped wall placement")

func _tower_counter():
	var alone=_tower_warning(g.WOLF)
	g.damage(alone,alone.hp,true,g.current())
	check(g.night.recap.event.is_empty(),"no credit for a counter without victims")
	for partner in [g.WOLF,g.CROW]:
		var e=_tower_warning(partner)
		key(KEY_Q)
		if partner==g.CROW:
			key(KEY_E)
			check(e.has("fuse_delay"),"frost ring extends tower warning")
		var runner=dummy(175)
		var damage=species.by_id.bomb.damage*g.power
		g.damage(e,e.hp,true,g.current())
		check(g.hp==8 and species.tower_counter and runner.hp==200-damage,"tower adds no blast damage")
		check(is_equal_approx(g.dealt[partner],e.maxhp+damage) and g.dealt[g.STAG]==0,"finisher owns all damage")
		check(g.night.recap.event==("frost_fuse" if partner==g.CROW else "tower_fuse"),"frost counter takes precedence")

func _tower_photo(id):
	await snap("n154_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n154_"+id)

# Replay the same retreat with the preceding pack, real E and ordinary fire.
func _live_tower(action):
	arena(g.STAG,g.CROW)
	g.subtle=action=="frost"
	g.elapsed=431.54
	g.night.director.resume(g)
	g.invul=0
	g.attack_cd=0
	var bomb=null
	var at=-1
	var red=-1
	var site=g.hero
	var point=Vector2.ZERO
	var distance=0.0
	var diverted=action!="walk"
	var photo=action=="tower"
	for i in 500:
		if at>=0 and i==at+17 and diverted:
			if photo: await _tower_photo("ready")
			key(KEY_E)
			check(g.night.thunder._near_tower(g,site,1)!=null,"place tower underfoot")
		if at>=0 and i==at+46 and diverted:
			check(bomb.get("tower_target")==site and bomb.windup<=0,"tower pulls the first bomb away")
			await _tower_photo("arc_"+action)
		if bomb!=null and bomb.windup>0 and red<0:
			red=i
			point=bomb.p
			distance=point.distance_to(g.hero)
			check(bomb.get("tower_fuse",false)==diverted,"lock to the expected target")
			check((distance>species.by_id.bomb.radius)==diverted,"tower changes the actual danger area")
		if red>=0: check(bomb.p==point,"warning must stay anchored "+action)
		if red>=0 and i==red+8:
			if photo: await _tower_photo("lock")
			if action=="frost":
				key(KEY_Q)
				await _tower_photo("swap")
				key(KEY_E)
				check(g.current()==g.CROW and bomb.has("fuse_delay"),"extend a diverted bomb from outside the circle")
		if red>=0 and i==red+25 and action=="frost": await _tower_photo("ice")
		var retreat=at>=0 and i>=at+17 and i<at+53
		frames(1,Vector2.UP if retreat else Vector2.ZERO)
		if bomb==null:
			for foe in g.enemies:
				if foe.get("bomb_intro",false):
					bomb=foe
					at=i+1
		if g.mode!="fight" or (bomb!=null and bomb.hp<=0): break
	# Crowd separation can still move the dead dictionary after detonation.
	# Check the actual blast effect, anchored at the damage center.
	var blast=g.effects.filter(func(fx): return fx.k=="ring" and fx.r==species.by_id.bomb.radius)
	check(red>=0 and bomb.hp<=0 and g.mode=="fight","finish the first encounter "+action)
	check(blast.size()==1 and blast[0].p==point,"resolve at the locked site "+action)
	check(g.hp==(8 if diverted else 7),"same retreat with and without the tower")
	if action=="frost":
		check(g.night.recap.event=="frost_fuse" and g.kills>=3,"frost counter catches the escort")
	elif diverted:
		check(g.night.recap.event=="tower_fuse" and not species.tower_counter and g.kills==1,"induced expiry pays no bounty")
	else:
		check(g.last_hit=="火囊兽" and g.night.recap.event!="tower_fuse","no tower, no credit")
	print("tower ",action," blast ",point.round()," distance ",snappedf(distance,0.1)," hp ",g.hp," kills ",g.kills)
	if diverted:
		frames(3)
		await _tower_photo("end_"+action)
	return point

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_seek_tower()
	_tower_lock()
	_wall_tower()
	_tower_counter()
	var original=await _live_tower("walk")
	var moved=await _live_tower("tower")
	check(original.distance_to(moved)>60,"first explosion follows the post instead of the retreat")
	await _live_tower("frost")
	print("night tower fuse failures: ",errors)
	quit(int(errors>0))
