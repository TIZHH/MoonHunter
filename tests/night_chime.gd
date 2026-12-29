extends "res://tests/night_creatures.gd"

var chime

func _capture(id):
	await snap("n141_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n141_"+id)

func _caster(main,sub):
	arena(main,sub)
	g.hero=g.CENTER
	g.invul=0
	g.night.director.next_panther=INF
	# Outside tower range, so its automatic shots cannot affect the tally.
	var e=_spawn("oracle",325)
	e.hp=200.0
	e.maxhp=e.hp
	frames(1)
	check(e.windup>0 and e.lock==g.hero,"lock the center")
	return e

func _finish(e):
	for i in 90:
		if e.windup<=0 or g.mode!="fight": break
		frames(1)
	check(e.windup<=0,"ring resolved")

func _counter(e,mask):
	var amount=42*g.power
	check(is_equal_approx(e.maxhp-e.hp,amount) and is_equal_approx(g.dealt[mask],amount),"one return credited to intended mask")
	check(e.get("bound_until",0)>g.elapsed and g.night.recap.event=="chime","stop the caster and record success")
	check(g.effects.filter(func(fx): return fx.k=="chime_return").size()==1,"one trail for one spell")

func _stand():
	var e=_caster(g.CROW,g.WOLF)
	var near=dummy(325,55)
	g.night.add_gold(g)
	frames(12)
	check(g.mode=="fight" and chime.progress(e)>0 and chime.progress(e)<1,"building up while a choice waits")
	frames(38)
	check(chime.progress(e)==1 and e.hp==e.maxhp,"ready without resolving early")
	await _capture("ready")
	key(KEY_Q)
	check(g.current()==g.WOLF,"swap during the same hold")
	_finish(e)
	_counter(e,g.WOLF)
	check(g.hp==8 and near.hp==near.maxhp and g.dealt[g.CROW]==0,"only the original caster is hit")
	frames(7)
	await _capture("hit")
	check(g.mode=="fight" and g.night.gold==1 and e.hp==e.maxhp-42*g.power,"brief recovery without a second hit")
	frames(25)
	check(g.mode=="growth" and g.night.gold==1,"one choice resumes")

func _timing():
	for outside in [40,56]:
		var e=_caster(g.CROW,g.WOLF)
		frames(outside)
		g.hero=e.lock+Vector2.RIGHT*155
		frames(1)
		check(chime.progress(e)==0,"empty center clears progress")
		g.hero=e.lock+Vector2.UP*58
		_finish(e)
		if outside==40: _counter(e,g.CROW)
		else: check(e.hp==e.maxhp and g.hp==8,"late return stays safe without a counter")
	var e=_caster(g.CROW,g.WOLF)
	frames(50)
	g.interrupt_attack(e,g.MINT)
	frames(30)
	check(g.hp==8 and e.hp==e.maxhp and not g.night.defer_choices(g),"interrupt cancels charge and unblocks choices")
	e=_caster(g.CROW,g.WOLF)
	frames(40)
	g.damage(e,e.hp)
	check(chime.caster==null and chime.progress(e)==0 and not g.night.defer_choices(g),"killing a charged caster clears the warning")
	e=_caster(g.CROW,g.WOLF)
	e.hp=9
	_finish(e)
	check(g.dealt[g.CROW]==9 and g.kills==1 and chime.caster==null,"lethal counter credits one kill without overkill")
	g.night.director.resume(g)
	check(not chime.defer_choices(g) and chime.answered_at==-INF,"no old effect after restoring the schedule")

func _tower():
	for distance in [170,0,59,154]:
		var e=_caster(g.STAG,g.CROW)
		key(KEY_E)
		g.attack_cd=INF
		var tower=chime.tower(g,e)
		check(tower!=null and tower.p==e.lock,"real E leaves a tower inside")
		key(KEY_Q)
		g.hero=e.lock+Vector2.UP*distance
		frames(50)
		check(g.current()==g.CROW and chime.progress(e)==1,"tower holds after a swap")
		if distance==170:
			g.subtle=true
			await _capture("tower")
			g.subtle=false
		_finish(e)
		_counter(e,g.STAG)
		check(g.dealt[g.CROW]==0,"tower wins the tie")
		check(g.hp==(7 if distance in [59,154] else 8),"tower does not shield red zone "+str(distance))

func _handoff():
	var e=_caster(g.CROW,g.STAG)
	var post=g.night.thunder.cast(g,e.lock,1.0)
	post.t=1.0
	g.hero=e.lock+Vector2.UP*170
	frames(57)
	check(chime.progress(e)==1 and post.t>0,"tower ready before expiry")
	# The hunter arrives before the tower disappears, with less than
	# 0.45 seconds left to impact. The center is never empty.
	g.hero=e.lock
	_finish(e)
	check(chime.tower(g,e)==null and g.dealt[g.STAG]==0,"former tower cannot claim the return")
	_counter(e,g.CROW)

func _vacant():
	for mode in ["expired","rim","post","empty"]:
		var e=_caster(g.STAG,g.CROW)
		g.hero=e.lock+Vector2.LEFT*155
		if mode=="expired":
			g.night.thunder.cast(g,e.lock,1.0).t=0.8
		if mode=="rim": g.night.thunder.cast(g,e.lock+Vector2.UP*59,1.0)
		if mode=="post": g.zone("post",e.lock,2).cd=3
		_finish(e)
		check(g.hp==8 and e.hp==e.maxhp and not g.night.defer_choices(g),"no defense from "+mode)
	_reset()
	var e=_spawn("oracle",325)
	var bait=g.zone("bait",g.hero+Vector2.LEFT*100,2)
	bait.caught=0
	g.update_enemy(e,DT,g.live_decoy().p)
	check(e.lured and e.lock==bait.p,"decoy redirects the ring")
	_resolve(e)
	check(e.hp==e.maxhp and g.hp==7 and g.night.recap.event.is_empty(),"bait cannot guard the center")

func _debut(route,crowd):
	var relay=route=="relay"
	arena(g.STAG if relay else g.CROW,g.CROW if relay else g.WOLF)
	g.hero=g.CENTER
	g.invul=0
	g.elapsed=791.41 if crowd else 792.57
	g.night.director.resume(g)
	g.attack_cd=0
	frames(71 if crowd else 1)
	var group=g.enemies.filter(func(foe): return foe.get("oracle_intro",false))
	check(group.size()==1 and g.enemies.size()==(7 if crowd else 4),"oracle replaces one scheduled slot")
	if group.is_empty(): return
	var e=group.front()
	for i in 120:
		if e.windup>0 or e.hp<=0 or g.mode!="fight": break
		frames(1)
	check(e.windup>0 and e.lock==g.hero,"first ring targets the hunter")
	if e.windup<=0: return
	var origin=g.hero
	if relay:
		key(KEY_E)
		check(species.chime.tower(g,e)!=null,"place tower at live lock")
		key(KEY_Q)
		check(g.current()==g.CROW,"leave the tower while swapping")
	frames(16)
	if not crowd: await _capture("start")
	if route!="hold":
		frames(25,Vector2.UP)
		if relay: await _capture("danger")
		frames(23,Vector2.UP)
	else: frames(48)
	if relay: await _capture("relay")
	elif route=="exit": await _capture("outside")
	elif route=="hold": await _capture("crowd" if crowd else "charged")
	for i in 40:
		if e.windup<=0 or e.hp<=0 or g.mode!="fight": break
		frames(1)
	print("ring ",route," ",g.elapsed," crowd ",crowd," mode ",g.mode," hp ",g.hp," caster ",e.hp," recap ",g.night.recap.event)
	check(g.hp==8 and g.mode=="fight" and e.windup<=0,"walk or guard safely")
	check((g.night.recap.event=="chime")==(route!="exit"),"no return for leaving empty centre")
	if route!="hold": check(g.hero.distance_to(origin)>species.by_id.oracle.radius,"move beyond the band")
	if relay: check(g.dealt[g.STAG]>=species.by_id.oracle.return_damage,"tower still counters after Q")
	frames(12)
	if relay: await _capture("reply")
	elif not crowd: await _capture("return")

func _corners():
	for corner in [g.FIELD.position,g.FIELD.end]:
		_reset()
		g.hero=corner
		g.elapsed=792.57
		g.night.director.resume(g)
		g.elapsed=g.next_spawn
		g.night.director.pack(g)
		check(g.enemies.size()==4 and g.enemies.front().has("oracle_intro"),"debut near the wall")
		for foe in g.enemies:
			check(g.bound(foe.p)==foe.p and foe.p.distance_to(g.hero)>=245,"safe entry at a corner")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	chime=species.chime
	await _stand()
	_timing()
	await _tower()
	_handoff()
	_vacant()
	_corners()
	await _debut("hold",false)
	await _debut("hold",true)
	await _debut("exit",true)
	await _debut("relay",true)
	print("night chime failures: ",errors)
	quit(int(errors>0))
