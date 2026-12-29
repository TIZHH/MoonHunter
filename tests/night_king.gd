extends "res://tests/ferry_play.gd"

var room
var king

func _capture(id):
	room.queue_redraw()
	await snap("n136_"+id)

func _until(phase,limit=300):
	for i in limit:
		if king.phase==phase: return true
		if king.phase in ["lost","won"]: break
		room.step(DT)
	check(king.phase==phase,"expected "+phase+", got "+king.phase+" at "+str(room.elapsed))
	return king.phase==phase

func _retry():
	key(KEY_R)
	check(room.king_drill and king.active and room.elapsed==0,"R starts a new duel")
	check(room.hp==king.rules.hearts and king.foe.hp==king.foe.maxhp,"full life on retry")
	check(room.current()==g.pair[f.edit] and room.card_cd==0 and room.other_card_cd==0,"fresh starter and skills")
	check(room.enemies.size()==1 and room.glade.traps==0 and room.shots.is_empty(),"clear old damage, traps and projectiles")

func _standing():
	# No ice or fire on the grass. The straight line through the centre
	# should miss both patches, exposing the stationary hunter to both hits.
	room.attack_cd=INF
	var hp=king.foe.hp
	room.damage(king.foe,20,true,room.current())
	check(is_equal_approx(hp-king.foe.hp,20*king.rules.armor),"opening armor mitigates attacks")
	if not _until("hammer"): return
	check(room.hero.distance_to(king.slam)<king.rules.radius,"opening slam can hit the initial position")
	if not _until("track"): return
	check(room.hp==king.rules.hearts-1,"standing still costs one heart on impact")
	if not _until("lock"): return
	check(not room.glade.aligned,"unbaited pounce misses grass")
	await _capture("miss")
	if not _until("rest"): return
	check(room.hp==king.rules.hearts-2 and room.glade.traps==0,"unblocked pounce hits once")

func _counter(melee=false):
	_retry()
	if not _until("hammer"): return
	var slam=king.slam
	var life=room.hp
	var start=room.hero
	room.walking=Vector2.UP
	for i in 40:
		room.step(DT)
		if start.y-room.hero.y>=130: break
	room.walking=Vector2.ZERO
	check(king.slam==slam and room.hero.distance_to(slam)>king.rules.radius,"walk out of locked hammer")
	if not melee: await _capture("hammer")
	if not _until("track"): return
	check(room.hp==life,"walk avoids hammer without a dash")
	var grass=room.glade
	if not melee: await _capture("track")
	# Follow the same guide shown to the player, stop as soon as the
	# target turns gold and sidestep only after the red lane is fixed.
	for i in 180:
		if king.phase!="track": break
		room.walking=Vector2.ZERO
		if not grass.aligned and grass.guide_index>=0:
			room.walking=room.hero.direction_to(grass.guide)
		room.step(DT)
	room.walking=Vector2.ZERO
	check(king.phase=="lock" and grass.aligned and grass.patch_index>=0,"walking can line up grass")
	if king.phase!="lock": return
	var point=grass.end
	room.walking=Vector2.DOWN
	for i in 15: room.step(DT)
	room.walking=Vector2.ZERO
	check(grass.end==point,"side step cannot steer a locked pounce")
	if not melee:
		await _capture("lock")
		key(KEY_E)
		var cooldown=room.card_cd
		key(KEY_Q)
		check(cooldown>0 and room.current()==g.WOLF and room.other_card_cd==cooldown and room.card_cd<=0,"switch preserves E")
		key(KEY_E)
		check(room.card_cd>0 and room.other_card_cd>0,"both skills available")
	if not _until("stun"): return
	var before=king.foe.hp
	check(grass.traps==1 and room.hp==life and king.foe.weak>0,"one grass counter and a safe opening")
	if melee:
		for i in 90:
			room.walking=room.hero.direction_to(king.foe.p)
			room.step(DT)
			if room.combo>0: break
		room.walking=Vector2.ZERO
		check(king.phase=="stun" and room.combo>0 and king.foe.hp<before,"fox can close in and swing during opening")
		await _capture("blade")
		return
	check(room.card_cd<=0 and room.other_card_cd>0,"only the active mask recovers E on grass impact")
	for i in 9: room.step(DT)
	await _capture("stun")
	for i in 47: room.step(DT)
	check(king.phase=="stun" and king.foe.hp<before and room.combo>0,"automatic fire connects during recovery")
	print("king counter ",room.elapsed," hp ",room.hp," traps ",grass.traps," damage ",before-king.foe.hp)
	# Finish a full health duel by returning to the middle between pounces.
	# The two attacks come from alternating sides and share the same patches.
	for i in 3000:
		if king.finished(): break
		var target=room.hero
		match king.phase:
			"approach":
				target=room.CENTER
			"hammer","track":
				target=room.CENTER+Vector2.UP*(130 if king.foe.p.x>room.CENTER.x else -130)
			"stun":
				target=king.foe.p
				if room.card_cd<=0: key(KEY_E)
				elif room.other_card_cd<=0 and room.mask_cd<=0: key(KEY_Q)
		room.walking=room.hero.direction_to(target) if target.distance_to(room.hero)>4 else Vector2.ZERO
		room.step(DT)
	print("full duel ",king.phase," elapsed ",room.elapsed," hp ",room.hp," traps ",grass.traps)
	check(king.phase=="won" and grass.traps>=2 and room.kills==1,"full duel with repeatable counters")
	await _capture("won")
	check(room.hp>0 and room.king_drill,"victory remains in practice")

func _loss():
	_retry()
	var foe=king.foe
	var count=room.restarts
	room.elapsed=29.99
	for i in 3: room.step(DT)
	check(room.elapsed>30 and room.restarts==count and is_same(foe,king.foe),"duel outlives the old range timer")
	_retry()
	if not _until("lost",1800): return
	print("stationary loss at ",room.elapsed," remaining enemy hp ",king.foe.hp)
	check(room.hp==0 and king.foe.hp>0,"standing still cannot win on auto fire")
	await _capture("lost")
	var end=room.elapsed
	room.advance(DT)
	check(king.phase=="lost" and room.elapsed==end,"defeat waits for retry")
	_retry()

func _wire():
	for i in g.night.PAIRS.size():
		if g.STAG in g.pair: break
		key(KEY_TAB)
	if g.pair[f.edit]!=g.STAG: key(KEY_Q)
	key(KEY_T)
	room=g.trial_room
	king=room.night.king
	room.manual=true
	room.cursor=room.glade.patches[0]
	if not _until("lock"): return
	check(room.grass_wire.active and room.glade.wire_trip,"aim the staff at grass to intercept across the middle")
	room.walking=Vector2.DOWN
	if not _until("stun"): return
	check(room.grass_wire.counters==1 and room.glade.traps==1 and king.foe.weak>2,"wire breaks armor once")
	await _capture("wire")
	_retry()
	check(room.grass_wire.left==0 and room.grass_wire.counters==0,"no stale wire on retry")
	key(KEY_ESCAPE)

func _duel():
	g.new_hunt(true)
	var save=g.checkpoint.duplicate(true)
	var pair=g.pair.duplicate()
	var owned=g.growth.owned.duplicate(true)
	var rng=g.encounter_rng.state
	await snap("n136_menu")
	key(KEY_T)
	room=g.trial_room
	check(room!=null and room.king_drill,"T opens the isolated boss arena")
	if room==null: return
	king=room.night.king
	check(room.pair==pair and room.current()==g.CROW and room.deck.is_empty(),"default masks enter without cards")
	await _standing()
	await _counter()
	await _loss()
	key(KEY_ESCAPE)
	check(g.mode=="free_menu" and g.trial_room==null and g.checkpoint==save,"return without changing the save")
	check(g.pair==pair and g.growth.owned==owned and g.encounter_rng.state==rng and not g.night.king.active,"host progress and random stream untouched")
	for i in g.night.PAIRS.size():
		if g.FOX in g.pair: break
		key(KEY_TAB)
	if g.pair[f.edit]!=g.FOX: key(KEY_Q)
	key(KEY_T)
	check(g.trial_room!=null and g.trial_room.current()==g.FOX,"respect selected starter")
	room=g.trial_room
	if room==null: return
	king=room.night.king
	room.subtle=true
	await _counter(true)
	key(KEY_V)
	key(KEY_R)
	check(g.trial_room!=null and g.trial_room.swap_drill and not g.trial_room.night.king.active,"ordinary drill uses the clean room")
	key(KEY_ESCAPE)
	_wire()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await _duel()
	print("night king failures: ",errors)
	quit(int(errors>0))
