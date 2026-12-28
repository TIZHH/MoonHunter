extends "res://tests/ferry_play.gd"

func previous_road():
	var k=InputEventKey.new()
	k.keycode=KEY_G
	k.shift_pressed=true
	k.pressed=true
	g._input(k)

func finish_act():
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_menu" and not g.save_failed,"act transition saves")

func camp():
	g.new_hunt()
	g.hunt_seed=7300
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for time in [9,21]:
		g.elapsed=time-0.001
		frames(1)
		check(g.mode=="growth","growth before harbor")
		key(KEY_1)
	finish_act()
	check(g.wave==1 and g.reed_selected,"default reeds")
	for i in range(g.free_build.rules.roads[1].size()-4): previous_road()
	check(g.free_road_name()=="潮帆港" and g.free_build.roads[1]==4 and g.sail_selected,"port selection")
	await snap("sail_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.sail_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and not g.cave.active and not g.reed.active and not g.save_failed,"harbor launched")

func retry():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.owner<0 and f.counters==0,"reload clears encounter")
	g.next_spawn=INF
	g.enemies.clear()
	g.attack_cd=INF

func reach_cover():
	var frames_to_cover=roundi(absf(f.gate.y-g.hero.y)/(DT*g.hunter.walk_speed*g.free_build.speed()))
	frames(frames_to_cover,Vector2.DOWN*signf(f.gate.y-g.hero.y))
	check(f.covered(g.hero) and not f.danger(g.hero),"walk into shelter")

func playable():
	frames(150)
	check(f.phase in ["track","lock"] and g.raid.is_empty(),"live harbor")
	await snap("sail_track")
	frames(34)
	print("first lock ",f.phase," hero ",g.hero," protected ",f.gate," archer hp ",f.foe.hp if f.foe else 0)
	check(f.phase=="lock" and f.danger(g.hero),"center under fire")
	await snap("sail_lock")
	reach_cover()
	await snap("sail_safe")
	key(KEY_E)
	check(f.owner==g.FOX and g.free_build.casts==1 and g.card_cd>0,"E braces and casts main")
	key(KEY_Q)
	check(f.owner==g.FOX and g.other_card_cd>0 and g.card_cd==0,"switch keeps original reserve")
	frames(6)
	await snap("sail_brace")
	frames(53)
	print("first volley ",f.shots," counters ",f.counters," phase ",f.phase)
	check(f.counters==1 and f.owner==g.FOX,"first active return")
	await snap("sail_return")
	frames(78)
	print("live salvos ",f.shots," returned ",f.counters," kills ",g.kills)
	check(f.phase=="idle" and f.counters>=1,"live resolution")

func late():
	retry()
	g.subtle=true
	frames(182)
	reach_cover()
	key(KEY_Q)
	frames(62)
	check(f.shots==1 and f.owner<0 and g.hp==8,"passive shelter")
	key(KEY_E)
	check(f.owner==g.CROW,"late brace")
	frames(37)
	check(f.shots==2 and f.counters==1 and f.foe.frost==2,"second salvo frost")
	await snap("sail_low")
	frames(38)
	check(f.shots==3 and f.counters==2 and f.phase=="idle" and g.hp==8,"last two reflected")
	await snap("sail_end")
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","port draft")
	key(KEY_1)
	g.elapsed=11.49
	frames(65)
	check(f.index==2 and f.owner<0 and f.gate.y<g.hero.y,"second approach changes cover")
	await snap("sail_opposite")
	g.damage(f.foe,1000,false,g.FOX)
	frames(80)
	check(f.phase=="idle" and f.shots==0,"preemptive kill")
	g.elapsed=20.999
	frames(1)
	key(KEY_1)
	frames(48)
	check(f.index==3 and f.phase=="track","last archer")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.foe==null and f.counters==0,"no carry-over")

func freeze_and_fold():
	retry()
	g.subtle=false
	frames(121)
	frames(36,Vector2.UP)
	check(f.phase=="track" and absf(f.source.y-g.hero.y)<1,"bow tracks a moving lane")
	var anchor=f.gate
	var wait=f.left+f.rules.lock
	g.chill(f.foe,3,g.CROW)
	frames(1)
	check(f.phase=="lock" and f.gate==anchor and is_equal_approx(f.left,wait-DT),"freeze pins early")
	await snap("sail_pin")
	reach_cover()
	key(KEY_E)
	frames(2)
	check(f.owner==g.FOX and f.gate==anchor,"early window active")

func evade():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	for i in range(g.free_build.rules.roads[1].size()-4): previous_road()
	key(KEY_ENTER)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	frames(181)
	frames(49,Vector2.UP)
	check(not f.covered(g.hero) and not f.danger(g.hero),"exit lane")
	frames(108)
	check(f.shots==3 and g.hp==8 and f.counters==0,"evade without skills")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/sail-"+DisplayServer.get_name()+".dat"
	f=g.sail
	await camp()
	await playable()
	await freeze_and_fold()
	await late()
	evade()
	print("tide sail play failures: ",errors)
	quit(int(errors>0))
