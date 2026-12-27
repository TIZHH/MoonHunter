extends "res://tests/ferry_play.gd"

const FILE="res://.build/growth-trial-boundary.dat"
var saved
var before

func snapshot():
	var build=g.free_build
	return [g.mode,g.wave,g.elapsed,g.survived,g.hunt_seed,g.hero,g.hp,g.hand,g.pair,g.kills,
		g.attack_cd,g.card_cd,g.other_card_cd,g.mask_cd,g.enemies,g.shots,g.zones,g.dealt,
		g.deck,g.other_deck,g.growth.owned,build.stats,build.mains,build.links,build.returns,
		build.wind,build.casts,build.picks,build.offers,build.focus,build.roads,
		g.encounter_rng.state,g.visual_rng.state,g.checkpoint,g.best,g.best_win,
		g.config.encode_to_text()].duplicate(true)

func isolated(note):
	check(snapshot()==before,"frozen parent: "+note)
	check(not g.save_failed and FileAccess.get_file_as_bytes(FILE)==saved,"unchanged checkpoint: "+note)

func prepare_draft():
	g.new_hunt()
	g.hunt_seed=6501
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 3: build.advance()
	g.wave=build.stage
	build.adjust(0,2)
	build.adjust(2,1)
	build.adjust(3,2)
	build.wind[0]=2
	build.returns[1]=true
	for mask in g.pair:
		g.growth.take(mask,1)
		g.growth.take(mask,2)
	g.launch_wave()
	saved=FileAccess.get_file_as_bytes(FILE)
	check(not saved.is_empty() and g.RunSave.read(g,FILE)==g.checkpoint,"valid fourth-act checkpoint")
	key(KEY_V)
	check(g.trial_room==null and g.mode=="fight","V only during a draft")
	g.hp=6
	g.card_cd=1.4
	g.other_card_cd=0.6
	g.hero+=Vector2.UP*48
	g.projectile(g.hero+Vector2.RIGHT*250,Vector2.LEFT*180)
	g.elapsed=build.rules.rewards[g.wave][0]
	build.draft(g)
	check(g.mode=="growth" and build.offers.size()==6,"both rows have three choices")
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(build.offers[build.focus]==[g.FOX,4] and g.current()==g.CROW,"focus reserve thrust")

func open_room():
	before=snapshot()
	key(KEY_V)
	var room=g.trial_room
	check(room!=null and g.mode=="growth","V opens trial without committing")
	if room==null: return null
	room.set_process(false)
	var candidate=g.free_build.offers[g.free_build.focus]
	check(room.offer==candidate and room.enhanced and room.current()==candidate[0],"candidate leads")
	check(room.free_build.stats==g.free_build.stats and is_equal_approx(room.power,g.power),"copy point allocation")
	for mask in g.pair:
		var i=room.pair.find(mask)
		var j=g.pair.find(mask)
		check(i>=0 and room.free_build.mains[i]==g.free_build.mains[j] and room.free_build.links[i]==g.free_build.links[j],"copy main and link by mask")
	var expected=g.growth.owned.duplicate(true)
	expected[candidate[0]].append(candidate[1])
	check(room.growth.owned==expected,"preview adds exactly one card")
	check(not is_same(room.encounter_rng,g.encounter_rng) and not is_same(room.growth,g.growth),"independent encounter and growth")
	isolated("opening")
	return room

func roster(room):
	return room.enemies.map(func(e):return [e.k,e.p,e.hp])

func close_room(code):
	key(code)
	check(g.trial_room==null and g.mode=="growth","back at draft")
	isolated("leaving trial")

func compare_reserve():
	var room=open_room()
	if room==null: return
	var targets=roster(room)
	check(not targets.is_empty() and room.weapon(g.FOX).get("focused",false),"enhanced targets ready")
	key(KEY_1)
	key(KEY_ENTER)
	check(g.mode=="growth" and g.trial_room!=null,"trial cannot accept a draft")
	if g.trial_room==null: return
	key(KEY_E)
	check(room.blade.phase=="aim" and room.elements_tool.fire_time>0 and room.card_cd>0,"reserve throw, blade and fire")
	key(KEY_Q)
	key(KEY_E)
	check(roster(room)!=targets,"wind displaces training targets")
	check(room.current()==g.CROW and room.wind_evo.kind==2 and not room.delayed.is_empty(),"swap to dragon and echo")
	var hero=room.hero
	room.walking=Vector2.RIGHT
	room.step(DT)
	room.walking=Vector2.ZERO
	check(room.hero!=hero and room.elapsed>0,"move inside trial")
	var elapsed=room.elapsed
	room.impact_time=0
	for i in 3: g._process(DT)
	check(room.elapsed>elapsed,"parent forwards frames")
	isolated("casting and moving")
	key(KEY_TAB)
	room=g.trial_room
	check(not room.enhanced and room.growth.owned==g.growth.owned,"Tab compares against original build")
	check(room.current()==g.FOX and not room.weapon(g.FOX).get("focused",false),"original fox profile")
	check(roster(room)==targets and room.card_cd<=0 and room.delayed.is_empty(),"compare on identical fresh targets")
	key(KEY_E)
	room.step(DT)
	key(KEY_R)
	room=g.trial_room
	check(not room.enhanced and room.card_cd<=0 and room.elapsed==0 and roster(room)==targets,"reset keeps comparison side")
	key(KEY_TAB)
	room=g.trial_room
	check(room.enhanced and room.weapon(g.FOX).get("focused",false),"return to enhanced build")
	close_room(KEY_ESCAPE)

func reenter():
	key(KEY_UP)
	key(KEY_RIGHT)
	var build=g.free_build
	check(build.offers[build.focus]==[g.CROW,3],"focus another unlocked passive")
	var room=open_room()
	if room==null: return
	check(room.current()==g.CROW and room.growth.owned[g.CROW]==[1,2,3],"new trial uses new offer")
	close_room(KEY_V)
	key(KEY_ENTER)
	check(g.mode=="fight" and build.offers.is_empty() and g.trial_room==null,"accept after leaving trial")
	check(g.growth.owned[g.CROW]==[1,2,3] and g.growth.owned[g.FOX]==[1,2],"only accepted card persists")
	check(g.hp==6 and g.card_cd==1.4 and g.other_card_cd==0.6,"resume with original health and cooldowns")

func opening_volley():
	for mask in [g.WOLF,g.STAG]:
		g.new_hunt()
		g.pair=[mask,g.FOX]
		g.launch_wave()
		g.elapsed=9
		g.free_build.draft(g)
		if mask==g.STAG: key(KEY_RIGHT)
		key(KEY_V)
		var room=g.trial_room
		for i in 32: room.step(DT)
		if mask==g.WOLF:
			check(room.opening_count()<room.opening_hits.size(),"count shotgun targets once")
		else:
			check(room.opening_count()==4,"beam counts only four direct targets")
		key(KEY_ESCAPE)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=FILE
	g.sound_on=false
	g.guide=false
	prepare_draft()
	compare_reserve()
	if g.mode=="growth" and g.trial_room==null: reenter()
	opening_volley()
	print("growth trial failures: ",errors)
	quit(1 if errors else 0)
