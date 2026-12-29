extends "res://scripts/view.gd"

var range_rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/growth_range.json"))
var offer=[]
var enhanced=false
var showcase=false
enum Lesson { NONE, SWAP, HAMMER, PINCER, CROSSFIRE, CLASH, KING, DUET, REAVER, ARROW, WEB }
var lesson=Lesson.NONE
var swap_drill: bool:
	get: return lesson==Lesson.SWAP
var hammer_drill: bool:
	get: return lesson==Lesson.HAMMER
var pincer_drill: bool:
	get: return lesson==Lesson.PINCER
var crossfire_drill: bool:
	get: return lesson==Lesson.CROSSFIRE
var clash_drill: bool:
	get: return lesson==Lesson.CLASH
var king_drill: bool:
	get: return lesson==Lesson.KING
var duet_drill: bool:
	get: return lesson==Lesson.DUET
var reaver_drill: bool:
	get: return lesson==Lesson.REAVER
var arrow_drill: bool:
	get: return lesson==Lesson.ARROW
var web_drill: bool:
	get: return lesson==Lesson.WEB
var web_room=preload("res://scripts/night_web_drill.gd").new()
var arrow_room=preload("res://scripts/night_arrow_drill.gd").new()
var reaver_room=preload("res://scripts/night_reaver_drill.gd").new()
var duet=preload("res://scripts/night_duet.gd").new()
var book_room:
	get:
		match lesson:
			Lesson.WEB: return web_room
			Lesson.ARROW: return arrow_room
			Lesson.REAVER: return reaver_room
			Lesson.DUET: return duet
		return null
var pincer_result=0
var pincer_batch=0
var trainer=null
var drill_archer=null
var drill_beetle=null
var hammer_follow=-1
var restarts=0
var _snapshot={}
var _refill_at=INF
var _next_round=INF
var _incoming={}
var opening_hits=[]
var _opening_volley={}
var _opening=true
var _watch_swing=false

func setup(host,selection:Array,with_upgrade:bool,practice=Lesson.NONE):
	lesson=practice
	if not _snapshot.is_empty(): restarts+=1
	offer=selection.duplicate()
	enhanced=with_upgrade
	showcase=host.mode=="free_menu" and host.night.active and host.growth.is_shape(offer[1])
	# Never keep references to the parent's mutable arrays. The same snapshot
	# can also rebuild a fresh range after the normal 30-second wave timer.
	_snapshot={
		"pair":host.pair.duplicate(),
		"owned":host.growth.owned.duplicate(true),
		"stage":host.free_build.stage,
		"cycle":host.free_build.cycle,
		"ranks":host.free_build.ranks.duplicate(),
		"level":host.growth.night_level,
		"crit_meter":host.free_build.crit_meter,
		"traded":host.free_build.traded,
		"leg":host.free_build.leg,
		"stats":host.free_build.stats.duplicate(),
		"mains":host.free_build.mains.duplicate(),
		"links":host.free_build.links.duplicate(),
		"wind":host.free_build.wind.duplicate(),
		"returns":host.free_build.returns.duplicate()
	}
	_restart_range()

func _restart_range():
	pair=_snapshot.pair.duplicate()
	hunt_seed=int(range_rules.seed)
	visual_rng.seed=hunt_seed
	variant_index=Book.BARE
	road_flags=0
	free_build.begin(self)
	# Repeat-seed mode avoids begin_hunt's global randi(). No route,
	# checkpoint or pickup is imported from the paused encounter.
	begin_hunt(true,false,false)
	free_build.stage=_snapshot.stage
	free_build.cycle=_snapshot.cycle
	free_build.ranks=_snapshot.ranks.duplicate()
	free_build.crit_meter=_snapshot.crit_meter
	growth.night_level=_snapshot.level
	free_build.traded=_snapshot.traded
	free_build.leg=_snapshot.leg
	free_build.stats=_snapshot.stats.duplicate()
	free_build.mains=_snapshot.mains.duplicate()
	free_build.links=_snapshot.links.duplicate()
	free_build.wind=_snapshot.wind.duplicate()
	free_build.returns=_snapshot.returns.duplicate()
	free_build.edit=pair.find(offer[0])
	if pincer_drill:
		# Practice two independent casts without changing the menu loadout.
		free_build.mains.fill(WIND)
		free_build.ranks.fill(1)
	growth.owned=_snapshot.owned.duplicate(true)
	if enhanced:
		if showcase:
			# Preview only the shape on a clean copy. Do not grant a passive or
			# relax the prerequisites in the real hunt or gold selection.
			growth.owned[offer[0]].append(offer[1])
		else:
			growth.take(offer[0],offer[1])
	free_build.apply(self)
	free_build.picks=free_build.reward_times().size()
	# Keep the true unlock stage for E evolutions, without loading a boss.
	wave=mini(free_build.stage,3)
	hand_revision=0
	look=Vector2.RIGHT
	walking=Vector2.ZERO
	clock_time=0.0
	_opening=true
	_watch_swing=false
	opening_hits=[]
	_opening_volley={}
	buff_end=0.0
	buff_plus=false
	last_card=""
	previous_site=Vector2.ZERO
	swing_dir=Vector2.RIGHT
	dash_dir=Vector2.RIGHT
	cursor=CENTER
	start_wave()
	if free_build.edit==1: exchange_decks()
	enemies.clear()
	next_spawn=INF
	_next_round=INF
	# Include the same slow rounds on both sides of the parry comparison.
	var moon_guard=offer[0]==STAG and FOX in pair and (offer[1]==growth.WIDE or growth.WIDE in growth.owned[STAG])
	if moon_guard or (offer[0]==FOX and offer[1]==3) or 3 in growth.owned[FOX]:
		_incoming=range_rules.edge_incoming if moon_guard else range_rules.incoming
		_next_round=_incoming.first
	trainer=null
	drill_archer=null
	drill_beetle=null
	hammer_follow=-1
	pincer_batch=0
	pincer_result=0
	night.creatures.reset()
	duet.reset()
	reaver_room.reset()
	arrow_room.reset()
	web_room.reset()
	if hammer_drill or crossfire_drill: _place_hammer()
	elif pincer_drill: _pincer_pack()
	elif clash_drill: night.clash.practice(self)
	elif king_drill: night.king.begin(self)
	elif book_room!=null: book_room.begin(self)
	else: _place_targets()

# Use the real arrow contacts while keeping the hunt, drops and saves inactive.
func uses_night_arrows() -> bool:
	return arrow_drill or super.uses_night_arrows()

# Use the real snare at both landings. Only the second pounce belongs
# to the later encounter where missing on bare ground leaves a web.
func uses_night_web() -> bool:
	return web_drill or super.uses_night_web()

func can_lay_web() -> bool:
	return web_room.round_no==2 if web_drill else super.can_lay_web()

func pincer_live() -> bool:
	return pincer_drill and pincer_result==0

func pincer_ready() -> bool:
	return pincer_batch==night.director.rules.pincer.rows.size()

func _pincer_pack():
	var director=night.director
	var r=director.rules.pincer
	if pincer_ready() or elapsed+director.EPS<r.offsets[pincer_batch]-r.offsets[0]: return
	# The range has its own director and clock. Borrow the exact night
	# timestamp only for spawning, then express chevron expiry in range time.
	var now=elapsed
	var before=enemies.size()
	elapsed=r.minute*director.rules.minute+r.offsets[pincer_batch]
	night.active=true
	if pincer_batch==0: director.resume(self)
	director.pack(self)
	night.active=false
	elapsed=now
	next_spawn=INF
	for i in range(before,enemies.size()):
		enemies[i].rank_until=elapsed+r.mark
	pincer_batch+=1

func practice_finished():
	if book_room!=null: return book_room.finished()
	return pincer_result!=0 or (king_drill and night.king.finished())

func step(dt):
	if practice_finished(): return
	super.step(dt)
	if book_room!=null:
		book_room.resolve(self)
		return
	if not pincer_live() or not pincer_ready(): return
	var r=range_rules.pincer_drill
	if enemies.is_empty() or (hero.x<=r.exit_x and absf(hero.y-CENTER.y)<=r.exit_half_height):
		pincer_result=1
		play_fx("ready")

func _place_hammer():
	var r=range_rules.crossfire_drill if crossfire_drill else range_rules.hammer_drill
	trainer=spawn(3,CENTER+Vector2.RIGHT*r.guard_x)
	trainer.night_elite=true
	trainer.practice_hammer=true
	trainer.slam=Vector2.ZERO
	trainer.cd=r.delay
	trainer.speed=r.guard_speed
	trainer.r=roundi(trainer.r*night.director.rules.elite_size)
	trainer.hp=night.director.rules.elite_hp[3]
	trainer.maxhp=trainer.hp
	for offset in r.offsets:
		var runner=spawn(0,CENTER+Vector2(offset[0],offset[1]))
		runner.speed=r.speed
		runner.hp=r.hp
		runner.maxhp=r.hp
	if hammer_drill:
		# Approach opposite the runners, keeping both vertical exits open.
		# At lock the shield is just inside the rim, in front of the guard.
		trainer.hammer_lesson=true
		drill_beetle=spawn(0,CENTER+Vector2.RIGHT*r.beetle_x)
		night.creatures.assign(self,drill_beetle,"beetle",r.beetle_health,r.speed/night.creatures.by_id.beetle.speed)
		drill_beetle.hammer_beetle=true
		return
	night.director.next_panther=INF
	trainer.volley_guard=true
	drill_archer=spawn(2,CENTER+Vector2(r.archer[0],r.archer[1]))
	night.crossfire.assign(self,drill_archer,trainer)
	drill_archer.speed=0
	# Give the lantern a real patient. Its first heal should still be winding
	# up at impact so a successful return visibly severs the green line.
	var lamp=spawn(0,CENTER+Vector2(r.lantern[0],r.lantern[1]))
	night.creatures.assign(self,lamp,"lantern",1.0,0.0)
	trainer.hp-=night.creatures.by_id.lantern.maximum
	lamp.cd=r.delay+night.crossfire.rules.lead+SLAM_WINDUP-r.heal_lead

func burning_trial() -> bool:
	if free_build.ranks.is_empty(): return false
	# Base and upgraded runs read the same offer, even after switching with Tab.
	return offer[1] in [12,13] or (offer[1]==growth.FOCUSED and offer[0] in [CROW,WOLF]) or (offer[0]==CROW and offer[1]==9)

func _place_targets():
	_refill_at=INF
	var layout=range_rules.swap_drill if swap_drill else range_rules
	for offset in layout.offsets:
		var e=spawn(0,CENTER+Vector2(offset[0],offset[1]))
		e.hp=layout.hp
		e.maxhp=e.hp
		e.speed=0
		# Stay still even on contact, but retain normal DoTs, mark expiry,
		# ice, shatter, weak-point and death processing in update_enemy.
		e.bound_until=INF
	# Give the conductive wire a cold endpoint even with a fox partner.
	# Seed both versions identically, without changing target health.
	if offer[0]==STAG and offer[1]==3:
		enemies.front().frost=1
	if burning_trial():
		# The first dummy is directly east, on the same line as the next four.
		# It can be selected by auto aim or manually pierced towards the back.
		ignite(enemies.front(),0,offer[0],false)

# The first volley already records direct contacts. Follow its shared list
# while it travels, independent of later attacks or partner damage.
func attack(mask,p,dir,index,mult,element,plus,controlled,profile=null):
	# Leave the first warning visible without auto fire and aid captions.
	# Deliberate shots and skills still use normal timing.
	if (arrow_drill or web_drill) and not controlled: return 0.05
	if (hammer_drill or crossfire_drill) and not controlled and trainer.hp>0 and trainer.pattern==0: return 0.05
	if clash_drill and not controlled and night.clash.active(): return 0.05
	var first=_opening and mask==offer[0] and mult==1.0 and current()==mask
	var previous=stag_links.counters
	var start=shots.size()
	_watch_swing=first and mask in [FOX,STAG]
	var wait=super.attack(mask,p,dir,index,mult,element,plus,controlled,profile)
	_watch_swing=false
	if first and attack_fired:
		_opening=false
		if mask==FOX: _opening_volley={"linked":fox_links.armed}
		if mask==STAG: _opening_volley={"linked":stag_links.counters>previous}
		if mask in [CROW,WOLF] and shots.size()>start:
			_opening_volley=shots[start].volley
			opening_hits=_opening_volley.hits
	return wait

func hit(e,base,mask,element=-1,plus=false,origin=null,weapon_shot=false,prior_fire=null):
	if _watch_swing and weapon_swing and e.hp>0 and mask==offer[0]:
		opening_hits.append(e)
	# The tower's arc and E cannot complete the weapon follow-up for the player.
	if hammer_drill and hammer_follow<0 and (weapon_shot or weapon_swing) and is_same(e,drill_beetle):
		if e.hp>0 and not night.hammer.caught and e.get("shell_until",0)>elapsed:
			hammer_follow=mask
			fx("ring",e.p,MINT,0.26,e.r+16)
			play_fx("ready")
	super.hit(e,base,mask,element,plus,origin,weapon_shot,prior_fire)

func opening_linked() -> bool:
	return _opening_volley.get("linked",false)

func opening_peak():
	var peak=0
	for e in opening_hits: peak=maxi(peak,opening_hits.count(e))
	return peak

func opening_count():
	# A shotgun can land several pellets on one dummy.
	var total=0
	for i in opening_hits.size():
		if opening_hits.find(opening_hits[i])==i: total+=1
	return total

func direct_wave(dt):
	if book_room!=null:
		grass.tick(self,dt)
		if grass_wire.active: grass_wire.tick(self,dt)
		return
	if king_drill:
		night.king.tick(self,dt)
		return
	if hammer_drill or crossfire_drill or clash_drill: return
	if pincer_drill:
		_pincer_pack()
		return
	if enemies.is_empty():
		if _refill_at==INF: _refill_at=elapsed+range_rules.refill_delay
		if elapsed>=_refill_at: _place_targets()
	if elapsed>=_next_round:
		var r=_incoming
		_next_round=elapsed+r.interval
		var start=CENTER+Vector2.RIGHT*r.distance
		var heading=start.direction_to(hero) if start!=hero else Vector2.LEFT
		projectile(start,heading*r.speed)
		fx("ring",start,GOLD,0.2,19)

func hurt(source,towards=Vector2.ZERO):
	if book_room!=null and book_room.settling(): return
	if king_drill or book_room!=null:
		if not practice_finished(): super.hurt(source,towards)
		return
	if pincer_live() and invul<=0:
		pincer_result=-1
		play_fx("hurt")

func finish_wave():
	# The short challenge owns its result, including death and slow kiting.
	if book_room!=null: return
	restarts+=1
	_restart_range()
