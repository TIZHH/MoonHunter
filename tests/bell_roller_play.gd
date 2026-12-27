extends "res://tests/tide_sail_play.gd"

var r

func reach(state,limit=190):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func camp():
	g.new_hunt()
	g.hunt_seed=10209
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","draft through act four")
			key(KEY_1)
		finish_act()
		if act==1:
			for i in range(g.free_build.rules.roads[2].size()-8): previous_road()
			check(g.roller_selected and g.free_road_name()=="回岩峡","canyon route")
		if act<3: key(KEY_ENTER)
	var route=[g.ROLLER,g.WIRE]
	check(g.bell_itinerary()==route,"canyon followed by wire")
	await snap("br102_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen ignores echoes")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==route,"camp saved")
	key(KEY_ENTER)
	check(g.bell_roads==route and not f.active,"no independent roller")

func natural():
	await camp()
	for i in 560:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.ROLLER,"natural third attack")
	if not f.active: return
	frames(23,Vector2.DOWN)
	await snap("br102_track")
	if not reach("lock"): return
	print("locked at ",g.elapsed," hp ",g.hp," hero ",g.hero," boss ",g.boss.p," wall ",f.wall)
	await snap("br102_lock")
	frames(26,Vector2.LEFT)
	if not reach("charge"): return
	frames(14)
	await snap("br102_charge")
	if not reach("stun"): return
	check(g.bank.near(g) and r.armed and f.hits==0,"sidestep keeps manual range")
	g.cursor=f.p+Vector2(100,-140)
	check(not r.preview(g),"unarmed line at a different angle")
	await snap("br102_open")
	var point=r.guide
	g.cursor=point+Vector2(17,16)
	check(r.preview(g) and g.bank.preview(g)[1].distance_to(point)<0.01,"assisted line predicts first bounce")
	print("core ",r.core," target ",point," path ",g.bank.preview(g))
	await snap("br102_aim")
	g.manual=true
	if not reach("return",60): return
	g.manual=false
	check(g.bank.owner==g.CROW and g.card_cd<=0,"manual attack with wide form")
	key(KEY_Q)
	check(g.current()==g.FOX and g.bank.partner==g.FOX,"reserve locked at launch")
	for i in 90:
		if g.bank.bounces>0 or not f.active: break
		frames(1)
	await snap("br102_wall")
	for i in 90:
		if r.broken or not f.active: break
		frames(1)
	check(r.broken and r.owner==g.CROW and g.boss.weak>0,"rock struck after bank with original mask")
	frames(3)
	await snap("br102_break")
	if not reach("idle"): return
	print("broken at ",g.elapsed," hp ",g.hp," boss ",g.boss.hp," weak ",g.boss.weak," ",r.notice)
	check(g.boss.pattern==3 and g.next_bell()==g.WIRE and g.bell_kind==0,"resumed cycle")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.ROLLER and not r.broken and not f.active,"retry resets core")

func rig(mask,form):
	g.new_hunt()
	g.pair=[mask,g.FOX if mask!=g.FOX else g.CROW]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[2]=8
	if form>=0: check(g.growth.take(mask,form),"shape unlocked")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	if not reach("lock"): return false
	frames(34,Vector2.RIGHT)
	return reach("stun")

func directed_skill():
	if not rig(g.CROW,g.growth.FOCUSED): return
	g.hero=g.FIELD.end-Vector2(48,72)
	check(not g.bank.near(g),"out of range")
	# Upper-left image of the core gives a route via the left and top walls.
	var room=f.arena(g)
	g.cursor=f.p.lerp(2*room.position-r.core,0.5)
	var path=g.bank.preview(g)
	check(path.size()==4 and r.breaking_bounce(g)==2 and path[1].distance_to(r.guide)>r.rules.snap,"custom double bank")
	print("second bounce route ",path)
	await snap("br102_double")
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.position=g.cursor
	e.pressed=true
	g._input(e)
	check(f.phase=="return" and g.card_cd>0 and g.other_card_cd<=0,"right-click E from outside the circle")
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"independent E cooldown")
	for i in 90:
		if g.bank.bounces==2 or not f.active: break
		frames(1)
	check(g.bank.bounces==2 and not r.broken and r.preview(g),"second reflection lines up")
	await snap("br102_second")
	if not reach("idle"): return
	check(r.broken and r.owner==g.CROW and g.boss.weak>0,"second reflection breaks the core")
	if not rig(g.FOX,-1): return
	g.cursor=f.p.lerp(2*room.position-r.core,0.5)
	check(not r.preview(g),"same angle with only one bounce misses")
	g.manual=true
	g.attack_cd=0
	frames(1)
	g.manual=false
	check(f.phase=="stun" and g.attack_cd>0,"missed aim still attacks without spending counter")
	g.request_card()
	check(f.phase=="stun" and g.card_cd>0 and r.armed,"off-axis E casts without spending roller")
	g.cursor=r.guide
	g.manual=true
	if not reach("return",50): return
	g.manual=false
	if not reach("idle"): return
	check(r.broken and r.owner==g.FOX,"correcting aim still works while E cools")

func guidance():
	if not rig(g.STAG,-1): return
	var room=f.arena(g)
	var positions=[g.FIELD.position,g.FIELD.end,g.CENTER,Vector2(g.FIELD.end.x,g.FIELD.position.y),Vector2(g.FIELD.position.x,g.FIELD.end.y)]
	var cases=0
	for side in f.rules.directions:
		f.dir=Vector2(side[0],side[1])
		for amount in [-1,0,1]:
			f.p=room.get_center()+f.dir*room.size*0.5+f.dir.orthogonal()*(room.size*0.5-Vector2.ONE*f.rules.corner)*amount
			for pos in positions:
				g.boss.p=pos
				r.arm(g)
				g.cursor=r.guide
				var path=g.bank.preview(g)
				check(path.size()==3 and r.preview(g) and path[1].distance_to(r.guide)<0.1,"wall recommendation "+str([f.p,pos,r.guide,path]))
				cases+=1
	print("edge and center guides ",cases)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-roller-"+DisplayServer.get_name()+".dat"
	f=g.roller
	r=g.bell_roller
	await natural()
	g.save_path=""
	g.subtle=true
	await directed_skill()
	if DisplayServer.get_name()=="headless": guidance()
	print("bell roller play failures: ",errors)
	quit(int(errors>0))
