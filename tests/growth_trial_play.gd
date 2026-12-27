extends "res://tests/ferry_play.gd"

func press_at(node,action,index=-1,button=MOUSE_BUTTON_LEFT):
	for item in node.buttons:
		if item[1]!=action or (index>=0 and item[2]!=index): continue
		var e=InputEventMouseButton.new()
		e.button_index=button
		e.position=item[0].get_center()
		e.pressed=true
		g._input(e)
		e.pressed=false
		g._input(e)
		return
	check(false,"missing button "+action)

func play():
	key(KEY_ENTER)
	key(KEY_ENTER)
	g.invul=100
	frames(545)
	check(g.mode=="growth" and g.free_build.offers.size()==6,"first natural draft")
	var at=g.elapsed
	var random_state=g.visual_rng.state
	var file=FileAccess.get_file_as_bytes(g.save_path)
	var gui=DisplayServer.get_name()!="headless"
	await snap("trial_draft")
	if gui: press_at(g,"growth_take",1,MOUSE_BUTTON_RIGHT)
	else:
		key(KEY_RIGHT)
		key(KEY_V)
	f=g.trial_room
	check(f!=null and f.enhanced and f.offer==[0,4],"right-click arrow")
	if f==null: return
	for i in 29: g._process(DT)
	check(f.opening_count()==5,"focused first volley")
	await snap("trial_arrow")
	if gui: press_at(f,"trial_toggle")
	else: key(KEY_TAB)
	check(not f.enhanced and not f.weapon(0).get("focused",false),"original bow")
	for i in 29: g._process(DT)
	check(f.opening_count()==3,"ordinary first volley")
	await snap("trial_before")
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_E)
	for i in 9: g._process(DT)
	check(f.current()==1 and f.card_cd>0 and f.other_card_cd<=0,"trial switch and cast")
	await snap("trial_swap")
	if gui: press_at(f,"trial_leave")
	else: key(KEY_ESCAPE)
	check(g.trial_room==null and g.mode=="growth" and g.free_build.focus==1,"return without selecting")
	check(g.elapsed==at and g.hand==0 and g.card_cd<=0 and g.visual_rng.state==random_state,"time, mask, cooldown and audio RNG isolated")
	check(file==FileAccess.get_file_as_bytes(g.save_path),"no writes to the real hunt")
	await snap("trial_back")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned[0]==[4],"commit once on Enter")
	g.elapsed=21
	frames(1)
	key(KEY_V)
	f=g.trial_room
	check(f!=null and f.offer==[0,1] and f.growth.owned[0]==[4,1],"second draft builds on previous pick")
	if f==null: return
	for i in 85: g._process(DT)
	await snap("trial_combo")
	key(KEY_V)
	key(KEY_DOWN)
	key(KEY_V)
	f=g.trial_room
	check(f!=null and f.current()==g.FOX and f.offer==[1,4],"reserve leads")
	if f==null: return
	for i in 6: g._process(DT)
	await snap("trial_fox")
	var restarts=f.restarts
	f.elapsed=29.999
	f.impact_time=0
	f.step(DT)
	check(f.restarts>restarts and f.mode=="fight" and f.current()==g.FOX and f.enhanced,"local replay")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.growth.owned==[[4],[4],[],[]],"exactly two upgrades accepted")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path="res://.build/growth-try-play.dat"
	await play()
	print("trial play failures: ",errors)
	quit(int(errors>0))
