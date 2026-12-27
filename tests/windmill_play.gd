extends "res://tests/tide_sail_play.gd"

func restart_mill():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.wave==0 and f.active and not g.glade.active,"restore mill")
	check(f.phase=="idle" and f.lit==[true,true] and f.waves==0 and f.foe==null,"restore clears old wave")
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func play():
	key(KEY_ENTER)
	g.hunt_seed=7601
	for i in range(g.free_build.rules.roads[0].size()-3): previous_road()
	check(g.free_road_name()=="风车岭" and g.free_build.roads[0]==3,"first act reverse selection")
	await snap("mill_menu")
	key(KEY_ENTER)
	check(f.active and not g.ferry.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	frames(38)
	await snap("mill_open")
	frames(ceili(f.rules.events[0]/DT)-38)
	check(f.foe!=null and f.kite_phase=="track","natural kite")
	await snap("mill_track")
	frames(58,Vector2.LEFT)
	check(f.phase=="wave" and f.owner==g.FOX and not f.lit[0] and g.free_build.casts==0,"walking activates reserve")
	frames(12)
	await snap("mill_slash")
	frames(35)
	print("natural wind at ",g.elapsed," hits ",f.hits," counters ",f.counters," hp ",g.hp)
	check(f.counters==1 and f.waves==1 and f.phase=="idle","wind grounds the kite")
	await snap("mill_down")
	key(KEY_Q)
	check(f.waves==1 and g.current()==g.FOX,"Q only swaps")
	key(KEY_E)
	check(f.waves==2 and f.owner==g.CROW and g.card_cd>0 and g.other_card_cd<=0,"dark mill and skill")
	frames(22)
	await snap("mill_frost")
	frames(35)
	frames(113,Vector2.RIGHT)
	check(f.waves==3 and f.owner==g.CROW and f.phase=="wave" and not f.lit[1],"walk across for return")
	frames(49)
	check(f.lit[0] and f.waves==3,"arrival relights opposite end")
	restart_mill()
	frames(59,Vector2.RIGHT)
	frames(35)
	check(f.counters==1 and f.kite_phase=="down","immediate walk still intercepts first kite")
	restart_mill()
	g.subtle=true
	frames(ceili(f.rules.events[0]/DT)+3)
	for i in 150:
		if f.kite_phase=="lock": break
		frames(1)
	check(f.kite_phase=="lock","telegraph")
	await snap("mill_lock")
	frames(32,Vector2.DOWN)
	frames(16)
	check(g.hp==8 and f.counters==0,"dodge in low effects")
	await snap("mill_evade")
	frames(41)
	check(g.hp==8,"volley passes safely")
	restart_mill()
	g.elapsed=8.0
	frames(58,Vector2.RIGHT)
	frames(4)
	check(g.mode=="growth" and f.phase=="wave","draft interrupts wind")
	var frozen=f.hits
	frames(60)
	check(f.phase=="wave" and f.hits==frozen,"draft paused the wave")
	key(KEY_1)
	frames(51)
	check(g.mode=="fight" and f.waves==1 and f.phase=="idle","resumes without repeat")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==1 and not f.active and f.foe==null and f.waves==0,"second act clears wave")

func show_pair(tabs,sub,name):
	g.new_hunt()
	for i in range(g.free_build.rules.roads[0].size()-3): previous_road()
	for i in tabs: key(KEY_TAB)
	key(KEY_ENTER)
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	for delta in [Vector2(-106,0),Vector2(6,-97),Vector2(70,0),Vector2(136,14)]:
		var e=g.spawn(0,g.CENTER+delta)
		e.hp=130
		e.maxhp=130
		e.speed=0
	frames(58,Vector2.RIGHT)
	frames(16)
	check(f.phase=="wave" and f.owner==sub and f.hits>0,"alternate reserve "+name)
	await snap("mill_"+name)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/mill-"+DisplayServer.get_name()+".dat"
	f=g.mill
	await play()
	g.subtle=false
	await show_pair(1,g.WOLF,"fire")
	await show_pair(2,g.STAG,"spark")
	print("windmill play failures: ",errors)
	quit(int(errors>0))
