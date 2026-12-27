extends "res://tests/tide_sail_play.gd"

func wait_state(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		frames(1)
	check(false,"missing "+state+" got "+f.phase+" at "+str(g.elapsed)+" "+f.notice)
	return false

func play():
	g.new_hunt()
	g.hunt_seed=9407
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 2:
		for moment in g.free_build.rules.rewards[act]:
			g.elapsed=moment-0.001
			frames(1)
			check(g.mode=="growth","growth before mirror")
			key(KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[2].size()-7): previous_road()
	check(g.free_road_name()=="照影台" and g.imprint_selected,"reverse picker")
	await snap("im_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.imprint_selected,"camp restored")
	key(KEY_ENTER)
	check(f.active and not g.save_failed and g.wave==2,"imprint launched")
	if not wait_state("record"): return
	g.manual=true
	g.cursor=f.foe.p
	frames(54)
	await snap("im_track")
	if not wait_state("lock"): return
	check(f.sampled and f.manual and f.shape.form==0 and f.partner==g.FOX,"sampled triple arrows")
	g.manual=false
	key(KEY_Q)
	check(g.current()==g.FOX and f.shape.mask==g.CROW,"switch retains imprint")
	frames(6)
	await snap("im_lock")
	frames(32,Vector2.UP)
	await snap("im_clear")
	if not wait_state("flash"): return
	check(f.counter and f.counters==1,"dodge triggers partner")
	print("natural strike ",f.hits," enemies, ",f.notice," hp ",g.hp)
	await snap("im_strike")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.phase=="idle" and f.index==0 and f.counters==0,"retry clears imprint")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	var hp=g.hp
	if not wait_state("record") or not wait_state("flash"): return
	check(not f.counter and hp==g.hp+1,"staying in the imprint takes damage")

func try_form(mask,form):
	g.new_hunt()
	g.pair=[mask,g.CROW if mask!=g.CROW else g.FOX]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=7
	if form>=0: g.growth.take(mask,form)
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.elapsed=1.999
	g.attack_cd=INF
	frames(1)
	if not wait_state("record"): return
	g.cursor=f.foe.p
	g.manual=true
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	if not wait_state("lock"): return
	check(f.manual and f.shape.form==form and f.shape.mask==mask,"sample "+str([mask,form]))
	frames(10)
	await snap("im_"+str(mask)+"_"+str(form))
	frames(54,Vector2.UP)
	if not wait_state("flash"): return
	check(f.counter and g.hp==8,"walking dodge "+str([mask,form]))

func wind():
	g.new_hunt()
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=7
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.elapsed=1.999
	g.attack_cd=INF
	g.subtle=true
	frames(1)
	if not wait_state("lock"): return
	var anchor=f.shape.origin
	check(not g.wind_on_imprint(),"no change while in danger")
	frames(31,Vector2.UP)
	frames(21)
	var e=g.spawn(0,g.hero+Vector2.LEFT*104)
	e.hp=500
	e.maxhp=500
	e.speed=0
	check(not f.shape.contains(e.p,e.r) and g.wind_center()==anchor,"safe wind preview")
	await snap("im_wind")
	key(KEY_E)
	check(e.p.distance_to(anchor)<=27 and g.card_cd>0,"E pulls to shadow")
	check(f.phase=="lock" and f.shape.origin==anchor,"E cannot change sample")
	await snap("im_pull")
	if not wait_state("flash"): return
	check(f.counter and f.hits==2 and not g.wind_on_imprint(),"wind feeds a second victim")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/imprint-"+DisplayServer.get_name()+".dat"
	f=g.imprint
	await play()
	g.save_path=""
	for mask in 4:
		for form in [-1,0,4]:
			await try_form(mask,form)
	await wind()
	print("imprint play failures: ",errors)
	quit(int(errors>0))
