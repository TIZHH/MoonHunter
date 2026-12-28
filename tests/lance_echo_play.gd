extends "res://tests/ferry_play.gd"

func skip_to_camp():
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.99
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_menu","reached camp")

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_roads==[g.LANCE,g.WIRE] and g.boss.pattern==0,"restart with the same route")
	check(f.members.is_empty() and not f.active and not f.echo and f.breaks==0,"no stale echo")
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.cd=0
	frames(1)
	check(f.active and f.echo and f.phase=="track","restored keeper uses the formation")

func play():
	key(KEY_ENTER)
	for i in 2: g.free_build.advance()
	g.wave=2
	g.hunt_seed=6701
	g.growth.take(g.CROW,4)
	var back=InputEventKey.new()
	back.keycode=KEY_G
	back.shift_pressed=true
	back.pressed=true
	for i in range(g.free_build.rules.roads[2].size()-5): g._input(back)
	check(g.free_road_name()=="断锋隘","picker")
	key(KEY_ENTER)
	skip_to_camp()
	key(KEY_ENTER)
	skip_to_camp()
	check(g.lance_selected and not g.queen and g.bell_itinerary()==[g.LANCE,g.WIRE],"two road imprints in order")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen unaffected")
	key(KEY_G)
	await snap("echo_menu")
	key(KEY_ENTER)
	check(g.wave==4 and g.boss!=null and g.bell_roads==[g.LANCE,g.WIRE] and not g.save_failed,"keeper")
	# Play through both ordinary boss moves with the regular pack and attack clocks.
	for i in 560:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.echo and f.phase=="track" and f.members.size()==3,"natural third attack")
	if f.members.is_empty(): return
	print("first echo at ",g.elapsed," s, hp ",g.hp," keeper ",g.boss.hp)
	await snap("echo_track")
	g.manual=true
	g.cursor=f.members.back().p
	for i in 105:
		if f.breaks>0: break
		frames(1)
	check(f.breaks==1 and g.bell_kind==0 and g.boss.weak>0 and g.next_bell()==g.WIRE,"aimed counter, queued wire")
	g.manual=false
	frames(4)
	await snap("echo_break")
	frames(90)
	check(f.notice_left<=0 and not f.active,"counter notice cleared")
	restart()
	g.subtle=true
	frames(74)
	check(f.phase=="lock" and f.left>1.0,"clock advanced exactly once")
	await snap("echo_lock")
	frames(25,Vector2.DOWN)
	frames(61)
	check(f.phase=="rush" and g.hp==8,"clear the red strip")
	await snap("echo_dodge")
	frames(118)
	check(g.hp==8 and g.boss.pattern==3 and g.next_bell()==g.WIRE,"clean sidestep")
	restart()
	g.subtle=false
	if f.members.is_empty(): return
	frames(24,-f.dir)
	key(KEY_E)
	key(KEY_Q)
	frames(4)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"switch after casting")
	check(f.owner==g.CROW and f.breaks==1 and g.bond.ready and g.boss.weak>0,"wind to resonance")
	await snap("echo_wind")
	g.walking=g.hero.direction_to(g.boss.p)
	key(KEY_SPACE)
	frames(13,g.walking)
	check(g.resonance_uses==1 and f.breaks==1 and g.other_card_cd>0,"single followup")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/lance-echo-play.dat"
	f=g.lance
	await play()
	print("lance echo play failures: ",errors)
	quit(int(errors>0))
