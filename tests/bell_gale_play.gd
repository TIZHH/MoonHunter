extends "res://tests/tide_sail_play.gd"

var k
var r

func reach(state,limit=220):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" at "+str(g.elapsed)+" got "+f.phase)
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=11101
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","draft through act four")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act==0:
			for i in range(g.free_build.rules.roads[1].size()-9): previous_road()
			check(g.gale_selected and g.free_road_name()=="逆风峡","pass")
		if act<3: key(KEY_ENTER)
	var route=[g.GALE,g.STAR,g.WIRE]
	check(g.bell_itinerary()==route,"pass before stars and wire")
	await snap("bg111_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen ignores echoes")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==route,"camp saved")
	key(KEY_ENTER)
	check(g.bell_roads==route and not f.active,"no independent falcon")
	for i in 580:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.GALE,"natural third move")
	if not f.active: return
	frames(13)
	await snap("bg111_step")
	if not reach("warn"): return
	frames(30)
	await snap("bg111_warn")
	if not reach("blow"): return
	frames(15)
	aim()
	await snap("bg111_aim")
	if not reach("reverse",65): return
	g.manual=false
	print("first reflection ",k.reflected," hp ",g.hp," at ",g.elapsed)
	check(k.owner==g.CROW and k.partner==g.FOX and k.form==g.growth.FOCUSED,"opening pair")
	check(f.shots==1 and k.reflected==5,"first volley turned")
	key(KEY_Q)
	frames(3)
	await snap("bg111_return")
	frames(38)
	check(r.hits>=4 and r.broken and not r.shattered,"early break")
	await snap("bg111_weak")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==g.STAR and f.shots==1,"skip second volley and advance")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.GALE and not f.active and r.hits==0 and k.arrows.is_empty(),"retry clears counter")

func aim():
	g.manual=true
	var at=k.guide_point(g)
	g.cursor=at if at!=null else f.source
	g.choose_aim()
	check(k.preview(g),"aim "+str(g.current()))

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[1]=9
	if form>=0: check(g.growth.take(mask,form),"shape unlocked")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	return reach("blow")

func late():
	if not rig(g.CROW,g.FOX,g.growth.FOCUSED): return
	frames(52,Vector2.UP)
	await snap("bg111_dual")
	for i in 100:
		if f.shots>=2: break
		frames(1)
	frames(8)
	await snap("bg111_late")
	check(k.can_cast(g) and g.next_card()==g.WIND,"gust ready")
	key(KEY_E)
	check(k.reflected>=8 and g.card_cd>0 and f.phase=="reverse","late gust")
	key(KEY_Q)
	check(g.card_cd<=0 and g.other_card_cd>0,"independent cooldown")
	frames(15)
	await snap("bg111_cross")
	frames(35)
	print("late reflection ",k.reflected," hits ",r.hits," weak ",g.boss.weak," hp ",g.hp)
	check(r.hits>=8 and r.broken and r.shattered and g.boss.weak>2.2 and g.hp==8,"double break")
	await snap("bg111_break")

func partners():
	for mask in 4:
		var sub=(mask+1)%4
		if not rig(mask,sub): return
		frames(16)
		aim()
		g.attack_cd=0
		frames(1)
		g.manual=false
		key(KEY_Q)
		g.attack_cd=INF
		if not reach("reverse",50): continue
		check(k.owner==mask and k.partner==sub and g.current()==sub,"launch pair "+str(mask))
		check(g.card_cd<=0 and g.other_card_cd<=0,"free hand aim")
		frames(40)
		check(r.broken and r.hits==5,"physical impacts "+str(mask))

func mixed():
	if not rig(g.FOX,g.STAG): return
	frames(22)
	# Two ordinary missiles in the band can be returned but never
	# substitute for keeper feathers in the break count.
	var count=0
	for b in g.shots:
		if b.get("bell_gale",false) and count<2:
			b.t=0
			count+=1
	for i in 2: g.projectile(f.band.get_center(),Vector2.UP*100)
	aim()
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF
	frames(40)
	check(k.reflected==5 and k.hits==5 and r.hits==3 and not r.broken,"foreign arrows do not break the keeper")
	if not rig(g.FOX,g.STAG): return
	frames(25)
	g.boss.hp=1
	aim()
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF
	frames(35)
	check(g.win and g.kills==1 and not f.active and k.arrows.is_empty() and r.hits==0,"return kill retires live flights")

func skills():
	for mask in [g.FOX,g.STAG]:
		if not rig(mask,g.WOLF): return
		g.deck=[g.THROW]
		g.manual=true
		g.cursor=f.source if mask==g.FOX else f.band.get_center()
		check(k.can_cast(g),"aimed throw")
		g.request_card()
		check(f.phase=="reverse" and k.owner==mask and (k.relay!=null)==(mask==g.STAG),"blade or post")
	if not rig(g.CROW,g.FOX): return
	frames(36)
	key(KEY_E)
	check(k.arrows.size()==5,"five projectiles in flight")
	for b in k.arrows: b.v=Vector2.UP*k.rules.speed
	g.attack_cd=INF
	frames(40)
	check(r.hits==0 and not r.broken,"no payout for misses")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bg111-"+DisplayServer.get_name()+".dat"
	f=g.gale
	k=g.drift
	r=g.gale_echo
	await natural()
	g.save_path=""
	await late()
	partners()
	mixed()
	skills()
	print("bell gale play failures: ",errors)
	quit(int(errors>0))
