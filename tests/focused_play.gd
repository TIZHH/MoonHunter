extends "res://tests/ferry_play.gd"

func next_pick(time):
	g.elapsed=time
	g.impact_time=0
	frames(1)
	check(g.mode=="growth","draft at %d"%time)

func show_attack(name):
	g.enemies.clear()
	g.effects.clear()
	g.shots.clear()
	g.attack_cd=0
	g.next_spawn=INF
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*390
	g.combo=2
	g.impact_time=0
	for x in [96,187,277,355]:
		var e=g.spawn(0,g.hero+Vector2.RIGHT*x)
		e.hp=400
		e.maxhp=400
		e.speed=0
	frames([16,4,22,4][g.current()])
	check(g.weapon(g.current()).get("focused",false),"active form "+name)
	await snap("focus_"+name)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.clock_time=0.71
	f=g.free_build
	g.save_path="res://.build/focused-play.dat"
	key(KEY_ENTER)
	key(KEY_ENTER)
	g.invul=100
	frames(545)
	check(g.mode=="growth" and f.offers==[[0,0],[0,4],[0,1],[1,0],[1,4],[1,1]],"first draft")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	check(f.focus==4,"second row")
	key(KEY_UP)
	await snap("focus_first")
	key(KEY_ENTER)
	check(g.growth.owned[0]==[4],"enter accepts arrow")
	await show_attack("arrow")
	next_pick(21)
	key(KEY_DOWN)
	check(f.offers.size()==4 and f.focus==2,"center on uneven rows")
	await snap("focus_second")
	key(KEY_6)
	check(g.mode=="growth","unavailable hotkey")
	if DisplayServer.get_name()=="headless":
		key(KEY_ENTER)
	else:
		var b=InputEventMouseButton.new()
		b.button_index=MOUSE_BUTTON_LEFT
		b.pressed=true
		for entry in g.buttons:
			if entry[1]=="growth_take" and entry[2]==2: b.position=entry[0].get_center()
		g._input(b)
		b.pressed=false
		g._input(b)
	check(g.growth.owned[1]==[4],"take thrust")
	key(KEY_Q)
	await show_attack("fox")
	g.new_hunt()
	for i in 5: key(KEY_TAB)
	key(KEY_ENTER)
	g.invul=100
	next_pick(9)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	await snap("focus_duo")
	key(KEY_5)
	check(g.growth.owned[3]==[4],"fifth key")
	key(KEY_Q)
	await show_attack("stag")
	next_pick(21)
	key(KEY_3)
	check(g.growth.owned[2]==[4],"take fire round")
	g.mask_cd=0
	key(KEY_Q)
	await show_attack("wolf")
	g.new_hunt()
	key(KEY_ENTER)
	next_pick(9)
	key(KEY_6)
	check(g.growth.owned[1]==[1],"sixth key selects chain")
	print("focused play failures: ",errors)
	quit(1 if errors else 0)
