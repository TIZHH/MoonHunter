extends "res://tests/tide_sail_play.gd"

var s

func reach(state):
	for i in 195:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func camp():
	g.new_hunt()
	g.hunt_seed=9909
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth through act four")
			key(KEY_1)
		finish_act()
		if act==1:
			key(KEY_G)
			key(KEY_G)
			check(g.free_road_name()=="荆棘围城","no earlier echo")
		if act==2:
			for i in range(g.free_build.rules.roads[3].size()-7): previous_road()
			check(g.well_selected and g.free_road_name()=="引星井","fourth act")
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[g.WELL],"well is the first echo")
	await snap("bw99_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen unchanged")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[g.WELL],"resumed final camp")
	key(KEY_ENTER)
	check(g.bell_roads==[g.WELL] and not g.well.active,"no stage four enemies")

func natural():
	await camp()
	for i in 550:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.WELL,"third move")
	if not f.active: return
	frames(25,Vector2.DOWN)
	await snap("bw99_track")
	if not reach("lock"): return
	print("natural lock ",g.elapsed," hp ",g.hp," center ",f.p," from ",f.source," toward ",f.dir)
	frames(5,f.dir)
	await snap("bw99_lock")
	frames(27,f.dir)
	if not reach("rain"): return
	frames(15)
	await snap("bw99_rain")
	for i in 95:
		if f.captured==3 and f.can_gather(g): break
		frames(1)
	print("rain ",f.phase," damage ",f.hits," cores ",f.stored," hp ",g.hp," hero ",g.hero)
	check(f.captured==3 and f.hits==0 and f.can_gather(g),"well catches center")
	await snap("bw99_gust")
	key(KEY_E)
	check(g.card_cd>0 and g.other_card_cd<=0 and f.captured==5 and s.sent==0,"gather then normal E")
	frames(6)
	await snap("bw99_five")
	if not reach("open"): return
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	check(f.stored==5 and s.sent==0 and s.preview(g),"five in sight")
	await snap("bw99_open")
	for i in 60:
		if s.sent>0: break
		frames(1)
	print("first attack ",s.sent," left ",f.stored," boss ",g.boss.hp)
	check(s.sent==2 and f.stored==3 and s.flights.size()==2,"wide pair")
	if s.sent==0: return
	g.manual=false
	frames(9)
	await snap("bw99_pair")
	key(KEY_Q)
	check(g.current()==g.FOX and g.other_card_cd>0 and g.card_cd<=0 and f.stored==3,"Q is only a swap")
	key(KEY_E)
	check(s.sent==5 and f.stored==0 and g.card_cd>0 and g.other_card_cd>0,"independent E salvo")
	frames(14)
	await snap("bw99_salvo")
	if not reach("idle"): return
	print("counter ",g.elapsed," hp ",g.hp," boss ",g.boss.hp," hits ",s.hits," weak ",g.boss.weak)
	check(s.hits==5 and g.boss.weak>0 and g.boss.pattern==3 and s.flights.is_empty(),"star break then normal move")
	check(g.boss.cd>0 and s.pool.size()==5 and s.pool.all(func(a):return a.seen.is_empty()),"cooldown and pool reset")
	await snap("bw99_break")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.bell_roads==[g.WELL] and s.hits==0 and not f.active,"retry clears stars")

func rig(mask,form):
	g.new_hunt()
	g.pair=[mask,(mask+1)%4]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[2]=2
	build.roads[3]=7
	if form>=0: check(g.growth.take(mask,form),"equip form")
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	if not reach("lock"): return false
	frames(32,f.dir)
	if not reach("open"): return false
	check(f.stored==3,"three natural stars")
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	return true

func shape(mask,form):
	if not rig(mask,form): return
	var who=str([mask,form])
	check(s.preview(g),"crosshair "+who)
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if mask in [g.CROW,g.WOLF]:
		check(s.sent==0,"shot has not arrived")
		key(KEY_Q)
		g.attack_cd=INF
	frames(9)
	var count=2 if form==g.growth.WIDE else 1
	check(s.sent==count and f.stored==3-count and s.flights.all(func(a):return a.owner==mask),"ownership "+who)
	g.manual=false
	frames(21)
	check(s.hits==count and g.boss.weak<=0 and s.flights.is_empty(),"one volley only "+who)
	f.left=DT
	key(KEY_E)
	frames(3)
	check(f.phase=="resolve" and s.sent==3,"last tick E remains in flight")
	frames(30)
	check(g.bell_kind==0 and s.hits==3 and g.boss.weak>0 and g.boss.pattern==3,"one break "+who)

func focus():
	if not rig(g.CROW,g.growth.FOCUSED): return
	var edge=f.p+Vector2.RIGHT*(f.rules.radius+g.SHOT_RADIUS)
	var near=edge+Vector2.RIGHT
	check(g.sling.crosses(f.p,f.rules.radius,edge+Vector2.UP*50,edge+Vector2.DOWN*50,g.SHOT_RADIUS),"blue rim is inclusive")
	check(not g.sling.crosses(f.p,f.rules.radius,near+Vector2.UP*50,near+Vector2.DOWN*50,g.SHOT_RADIUS),"outside the blue rim")
	g.cursor=g.hero+Vector2.RIGHT*150
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	frames(8)
	check(not s.preview(g) and s.sent==0,"true miss while aiming")
	g.cursor=f.p
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	for i in 12:
		if s.sent>0: break
		frames(1)
	var pack=[]
	for d in [55,105,153]:
		var e=g.spawn(0,f.p+Vector2.UP*d)
		e.hp=500
		e.maxhp=500
		e.speed=0
		pack.append(e)
	key(KEY_Q)
	g.attack_cd=INF
	frames(11)
	await snap("bw99_focus")
	frames(13)
	check(s.hits==1 and s.last_owner==g.CROW and s.pierced==2,"pierces two once then hits keeper")
	check(s.pool.all(func(a):return a.seen.is_empty()),"no carried references after recycle")
	g.manual=false
	key(KEY_E)
	check(s.flights.size()==2,"two pending returns")
	var keeper=g.boss
	var hp=keeper.hp
	g.activate("title")
	check(g.bell_kind==0 and not f.active and s.flights.is_empty() and keeper.hp==hp,"title clears pending flight safely")

func lethal():
	if not rig(g.FOX,g.growth.WIDE): return
	g.manual=false
	key(KEY_E)
	var keeper=g.boss
	keeper.hp=1
	frames(34)
	check(g.mode=="free_result" and g.win and g.kills==1,"lethal flight awards one victory")
	check(not f.active and s.flights.is_empty() and f.foe==null and g.bell_kind==0,"no stranded projectiles")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-well-"+DisplayServer.get_name()+".dat"
	f=g.bell_well
	s=g.return_stars
	await natural()
	g.save_path=""
	g.subtle=true
	for mask in 4:
		for form in [-1,g.growth.WIDE,g.growth.FOCUSED]: shape(mask,form)
	await focus()
	lethal()
	print("bell well play failures: ",errors)
	quit(int(errors>0))
