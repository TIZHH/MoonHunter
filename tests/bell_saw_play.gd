extends "res://tests/tide_sail_play.gd"

var k
var echo

func reach(state):
	for i in 320:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func camp():
	g.new_hunt()
	g.hunt_seed=11901
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth through act four")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act==1:
			key(KEY_G)
			key(KEY_G)
			check(g.free_road_name()=="荆棘围城","no earlier echo")
		if act==2:
			for i in range(g.free_build.rules.roads[3].size()-10): previous_road()
			check(g.saw_selected and g.free_road_name()=="旋刃长廊","fourth act")
			await snap("bs119_hall")
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[g.SAW],"saw is the first echo")
	await snap("bs119_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen unchanged")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[g.SAW],"resumed final camp")
	key(KEY_ENTER)
	check(g.bell_roads==[g.SAW] and not g.saw.active,"no stage four enemies")

func natural():
	await camp()
	for i in 550:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		# Reflect the preceding fan before preparing to catch the saw.
		if g.card_cd<=0 and g.shots.any(func(b):return b.mask<0 and b.p.distance_to(g.hero)<146): key(KEY_E)
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.SAW,"third move")
	if not f.active: return
	frames(14)
	await snap("bs119_step")
	if not reach("warn"): return
	await snap("bs119_warn")
	var goal=f.wall+f.wall.direction_to(f.start)*98+Vector2.RIGHT*signf(g.CENTER.x-f.wall.x)*100
	for i in 110:
		if g.hero.distance_to(goal)<5: break
		frames(1,g.hero.direction_to(goal))
	if not reach("stick"): return
	frames(12)
	g.cursor=f.p
	g.manual=true
	g.choose_aim()
	print("natural hunter ",g.hero," wall ",f.wall," hp ",g.hp," boss ",g.boss.hp)
	check(k.preview(g),"manual wall shot ready")
	await snap("bs119_aim")
	if not reach("returning"): return
	g.manual=false
	key(KEY_Q)
	frames(13)
	check(k.owner==g.CROW and k.partner==g.FOX and g.current()==g.FOX and f.hits==0,"swap during captured return")
	await snap("bs119_return")
	if not reach("rest"): return
	check(echo.broken and not echo.fired and g.boss.weak>2 and g.hp==8,"natural break without damage")
	frames(10)
	await snap("bs119_rest")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==g.SAW,"attack cycle")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.SAW and not f.active and k.owner<0,"retry resets echo")

func setup_kit():
	for press in 2: key(KEY_D)
	key(KEY_Q)
	for press in 2: key(KEY_D)
	key(KEY_Q)
	check(g.free_build.mains==[g.BAIT,g.FUSE],"choose bait and fuse")

func hall():
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	for i in range(g.free_build.rules.roads[3].size()-10): previous_road()
	setup_kit()
	await snap("bs119_kit")
	key(KEY_ENTER)
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=1.999
	frames(1)
	g.enemies.assign([f.foe])
	if not reach("out"): return
	key(KEY_E)
	g.attack_cd=INF
	var thrower=f.foe
	key(KEY_Q)
	g.manual=true
	g.cursor=thrower.p
	g.choose_aim()
	g.request_card()
	g.manual=false
	g.attack_cd=INF
	check(thrower.mark>0 and k.owner<0,"mark before decoy takes blade")
	if not reach("returning"): return
	check(k.owner==g.CROW and k.partner==g.FOX and k.method=="蝉蜕","decoy after swap")
	await snap("bs119_hall_fuse")
	if not reach("rest"): return
	check(thrower.mark<=0 and thrower.hp<thrower.maxhp-160 and f.hits==0,"hall detonation")
	check(g.kills==int(thrower.hp<=0),"lethal fuse cannot credit an extra kill")

func rig(kit=false,shield=false):
	g.new_hunt()
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[2]=2
	g.free_build.roads[3]=g.free_build.rules.roads[3].find("saw")
	if kit: setup_kit()
	if shield: key(KEY_F)
	key(KEY_ENTER)
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	return reach("warn")

func combo():
	if not rig(true): return
	if not reach("out"): return
	key(KEY_E)
	g.attack_cd=INF
	var bait=g.live_decoy()
	check(bait!=null and bait.caught==0,"decoy enters on blade path")
	if bait==null: return
	frames(12,Vector2.LEFT)
	await snap("bs119_bait")
	if not reach("returning"): return
	check(k.owner==g.CROW and k.method=="蝉蜕" and bait.caught==1,"one capture consumes one charge")
	key(KEY_Q)
	check(g.other_card_cd>0 and g.card_cd<=0 and g.current()==g.FOX,"second E remains ready")
	g.manual=true
	g.cursor=g.boss.p
	g.choose_aim()
	g.request_card()
	g.manual=false
	g.attack_cd=INF
	check(g.boss.mark>0 and g.boss.fuse_owner==g.FOX,"mark on the returning path")
	var before=g.dealt.duplicate()
	frames(8)
	await snap("bs119_fuse")
	for i in 48:
		if echo.broken: break
		frames(1)
	print("blade and fuse damage ",g.dealt[g.CROW]-before[g.CROW]," / ",g.dealt[g.FOX]-before[g.FOX])
	check(echo.broken and g.boss.mark==0 and g.hp==8,"return cuts the fuse before its timer")
	check(g.dealt[g.CROW]>before[g.CROW] and g.dealt[g.FOX]>before[g.FOX]+k.rules.slash,"detonation credited to second mask")
	await snap("bs119_boom")
	if not rig(true): return
	if not reach("out"): return
	key(KEY_E)
	var full=g.live_decoy()
	full.caught=g.decoy.capacity
	frames(40,Vector2.LEFT)
	check(k.owner<0 and full.caught==g.decoy.capacity,"full decoy cannot take another blade")

func evade():
	if not rig(): return
	g.subtle=true
	frames(34,Vector2.LEFT)
	if not reach("back"): return
	frames(12)
	await snap("bs119_back")
	if not reach("volley"): return
	frames(6)
	check(not echo.broken and not echo.fired and f.hits==0,"miss is safe before forecast ends")
	await snap("bs119_volley")
	var goal=echo.nearest_gap(g)
	check(goal!=null,"walkable gap")
	if goal==null: return
	for i in 42:
		if goal.distance_to(g.hero)<5: break
		frames(1,g.hero.direction_to(goal))
	if not reach("rest"): return
	frames(28)
	await snap("bs119_rounds")
	frames(90)
	check(not f.active and g.boss.pattern==3 and g.hp==8,"walk between rays without a dash")
	g.subtle=false
	if not rig(false,true): return
	if not reach("out"): return
	key(KEY_E)
	if not reach("returning"): return
	check(g.wind_evo.blocked==1 and k.method=="风盾","interception before it sticks")
	if not reach("rest"): return
	check(echo.broken and not echo.fired and g.hp==8,"shield counter interrupts the spread")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bs119-"+DisplayServer.get_name()+".dat"
	f=g.saw
	k=g.saw_counter
	echo=g.bell_saw
	await natural()
	g.save_path=""
	await hall()
	await combo()
	await evade()
	print("bell saw play failures: ",errors)
	quit(int(errors>0))
