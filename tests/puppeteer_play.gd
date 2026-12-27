extends "res://tests/tide_sail_play.gd"

func route(mask,picks):
	g.new_hunt()
	g.hunt_seed=8000
	if mask==g.STAG:
		key(KEY_TAB)
		key(KEY_TAB)
	if mask==g.WOLF: key(KEY_TAB)
	if mask!=g.CROW: key(KEY_Q)
	key(KEY_ENTER)
	check(g.current()==mask and g.deck.is_empty() and g.other_deck.is_empty(),"bare pair")
	for i in 2:
		g.elapsed=[8.99,20.99][i]
		frames(1)
		var pick=g.free_build.offers.find([mask,picks[i]])
		check(g.mode=="growth" and pick>=0,"first act growth")
		key(KEY_1+pick)
	finish_act()
	for i in 3: key(KEY_G)
	check(g.free_road_name()=="暗影突袭" and g.puppet_selected,"original road")
	if mask==g.CROW: await snap("pp_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.puppet_selected,"resume camp")
	key(KEY_ENTER)
	check(f.active and not g.twin.active and not g.reed.active and g.stage.id==0,"formation active")

func empty_opening():
	g.manual=false
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(123)
	check(f.phase=="bind" and f.guards.size()==3 and f.foe!=null,"full formation")

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.phase=="idle" and f.counters==0 and f.index==0,"new formation after retry")
	empty_opening()

func aim():
	g.cursor=f.foe.p
	g.manual=true
	g.attack_cd=0
	frames(1)

func opening():
	await route(g.CROW,[4,1])
	frames(123)
	check(f.foe!=null,"normal encounter")
	await snap("pp_first")
	g.cursor=f.foe.p
	g.manual=true
	for i in 76:
		if f.counters>0: break
		frames(1)
	print("opening ",g.elapsed," ",f.hint," hp ",g.hp)
	check(f.counters==1 and f.owner==g.CROW,"first counter with live pack")
	await snap("pp_first_hit")
	restart()
	aim()
	frames(11)
	await snap("pp_line")
	key(KEY_Q)
	g.manual=false
	g.attack_cd=INF
	frames(14)
	check(g.current()==g.FOX and f.counters==1 and f.owner==g.CROW and f.hint.begins_with("贯穿"),"arrow remembers attacker")
	await snap("pp_sever")
	restart()
	frames(41,Vector2.RIGHT)
	check(f.phase=="bind" and g.hero.distance_to(f.foe.p)<g.WIND_REACH,"in wind reach")
	key(KEY_E)
	check(g.card_cd>0 and f.counters==1 and f.hint.begins_with("聚风"),"E before the frost ring")
	key(KEY_Q)
	frames(6)
	check(g.card_cd<=0 and g.other_card_cd>0 and f.owner==g.CROW,"separate cooldowns")
	await snap("pp_wind")

func ice():
	await route(g.CROW,[1,2])
	empty_opening()
	aim()
	frames(33)
	check(f.phase=="bind" and f.guards[0].ice>0,"second hit drops protection")
	await snap("pp_frost")
	for i in 38:
		if f.counters>0: break
		frames(1)
	check(f.counters==1 and f.hint.begins_with("冻杀") and g.growth.active.size()>=4,"frozen guard bursts and scatters")
	print("ice ",g.elapsed," ",f.hint," shards ",g.growth.active.size()," kills ",g.kills)
	g.attack_cd=INF
	g.manual=false
	frames(3)
	await snap("pp_break")
	frames(58)
	check(g.growth.active.is_empty() and f.counters==1,"no recursive ice or stale shards")
	g.elapsed=7.99
	frames(1)
	check(not g.raid.is_empty() and g.raid_index==1,"raid clock retained")
	await snap("pp_raid")

func other_forms():
	for mask in [g.FOX,g.WOLF,g.STAG]:
		await route(mask,[4,1])
		empty_opening()
		if mask==g.FOX: frames(19,Vector2.RIGHT)
		if mask==g.WOLF:
			# Without stepping past the front soldier a three-hit slug
			# stops short, but the reserve crow can freeze a soldier instead.
			frames(36,Vector2.RIGHT)
			aim()
			g.manual=false
			g.attack_cd=INF
			frames(29)
			check(f.counters==1 and f.hint.begins_with("冻杀"),"crow support breaks the row with a frozen kill")
			restart()
			frames(50,Vector2.RIGHT)
		aim()
		g.manual=false
		g.attack_cd=INF
		frames(29)
		print("mask ",mask," ",f.hint)
		check(f.counters==1 and f.owner==mask and f.hint.begins_with("贯穿"),"piercing attack "+str(mask))
		await snap("pp_mask"+str(mask))

func failure():
	restart()
	g.damage(f.guards[0],999,false,g.STAG)
	var guard=f.guards[0]
	frames(164)
	check(guard.hp==1 and f.counters==0,"thread holds")
	await snap("pp_saved")
	frames(42)
	check(f.phase=="idle" and guard.hp>1 and not guard.has("paper_guard"),"release to pursuit")
	check(guard.has("paper_actor") and not g.fixed_caster(guard),"paper retains its skin and can pursue")
	await snap("pp_march")
	for t in [8.99,20.99]:
		g.elapsed=t
		frames(1)
		key(KEY_1)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.foe==null and f.guards.is_empty(),"formation retired")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/pp-"+DisplayServer.get_name()+".dat"
	f=g.puppet
	await opening()
	await ice()
	g.subtle=true
	await other_forms()
	await failure()
	print("puppeteer play failures: ",errors)
	quit(int(errors>0))
