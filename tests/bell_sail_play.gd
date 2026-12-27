extends "res://tests/tide_sail_play.gd"

func wait_phase(state):
	for i in 100:
		if f.phase==state: return true
		frames(1)
	check(false,"expected "+state+" got "+f.phase)
	return false

func play():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	g.hunt_seed=7401
	g.growth.take(g.CROW,4)
	for i in range(g.free_build.rules.roads[1].size()-4): previous_road()
	check(g.sail_selected,"port")
	key(KEY_ENTER)
	finish_act()
	for i in range(g.free_build.rules.roads[2].size()-5): previous_road()
	key(KEY_ENTER)
	finish_act()
	key(KEY_ENTER)
	finish_act()
	var order=[g.SAIL,g.LANCE,g.WIRE]
	check(not g.queen and g.bell_itinerary()==order,"three road imprints")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen unaffected")
	key(KEY_G)
	await snap("bs_menu")
	key(KEY_ENTER)
	check(g.wave==4 and g.boss!=null and g.bell_roads==order and not g.save_failed,"keeper")
	for i in 560:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	print("keeper echo at ",g.elapsed," hp ",g.hp," keeper ",g.boss.hp)
	check(f.phase=="track","natural third attack")
	await snap("bs_track")
	if not wait_phase("lock"): return
	reach_cover()
	await snap("bs_cover")
	key(KEY_E)
	key(KEY_Q)
	frames(6)
	check(f.pinned and f.owner==g.FOX and g.current()==g.FOX and g.other_card_cd>0 and g.card_cd<=0,"pin and switch")
	await snap("bs_pin")
	if not wait_phase("salvo"): return
	check(f.counters==1 and f.gate==f.first_gate,"held cover")
	await snap("bs_first")
	if not wait_phase("idle"): return
	check(f.counters==2 and g.boss.weak>0 and g.next_bell()==g.LANCE,"double counter, queued riders")
	await snap("bs_hit")
	frames(78)
	check(f.notice_left==0 and f.flash==0,"fade")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_roads==order and g.boss.pattern==0 and not f.pinned and f.owner<0,"fresh echo on restore")
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.cd=0
	g.subtle=true
	if not wait_phase("lock"): return
	reach_cover()
	if not wait_phase("salvo"): return
	check(not f.covered(g.hero) and f.gate==f.second_gate and g.hp==8,"cover flips")
	await snap("bs_flip")
	reach_cover()
	key(KEY_Q)
	key(KEY_E)
	check(f.owner==g.CROW and not f.pinned,"late cast")
	await snap("bs_late")
	if not wait_phase("idle"): return
	check(f.counters==1 and g.hp==8 and g.boss.weak<=0,"one return without weakness")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bs-"+DisplayServer.get_name()+".dat"
	f=g.bell_sail
	await play()
	print("bell sail play failures: ",errors)
	quit(int(errors>0))
