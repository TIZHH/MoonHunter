extends "res://tests/tide_sail_play.gd"

func reach(phase,limit=180):
	for i in limit:
		if f.phase==phase: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+phase+" got "+f.phase+" at "+str(g.elapsed))
	return false

func start_reed():
	g.new_hunt()
	g.hunt_seed=8600
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare hunt")
	for t in g.free_build.rules.rewards[0]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","first act choice")
		key(KEY_1)
	finish_act()
	check(g.reed_selected and g.free_road_name()=="镜苇滩","default reeds")
	await snap("rr_camp")
	key(KEY_Q)
	await snap("rr_camp_fox")
	key(KEY_Q)
	key(KEY_ENTER)
	check(g.next_card()==g.WIND and f.active and g.glint.active,"first main with real reflection")

func natural():
	await start_reed()
	if not reach("track"): return
	frames(14)
	await snap("rr_track")
	if not reach("lock"): return
	var expected=g.reed_cast_point()
	check(f.can_route(g,g.WIND,expected),"can cast wind at opening position")
	await snap("rr_lock")
	key(KEY_E)
	print("wind at ",g.elapsed," via ",f.via," pivot ",f.pivot," hp ",g.hp)
	check(f.routed and f.claimed and f.owner==g.CROW and f.via.is_equal_approx(expected),"E matches preview")
	frames(10)
	await snap("rr_wind")
	if not reach("fly"): return
	frames(26)
	await snap("rr_fly")
	if not reach("return"): return
	frames(4)
	await snap("rr_turn")
	frames(13)
	await snap("rr_pierce")
	if not reach("rest"): return
	print("natural hits ",f.route_hits," counters ",f.counters," archer alive ",f.foe!=null," hp ",g.hp)
	check(f.passed and f.counters==1 and f.captures==1 and not f.hit,"one real return")
	check(f.escorted and f.route_hits>=2,"natural return pierces the escort")
	await snap("rr_rest")
	frames(37)
	await snap("rr_glint")

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.phase=="idle" and not f.routed and f.route_hits==0 and g.glint.uses==0,"no route on reload")
	g.next_spawn=INF
	g.attack_cd=INF
	g.enemies.clear()
	reach("lock")

func dummy(pos):
	var e=g.spawn(0,pos)
	e.speed=0
	e.hp=300
	e.maxhp=300
	return e

func ice():
	restart()
	if not reach("fly"): return
	var group=[]
	for pos in [Vector2(125,94),Vector2(-30,170),Vector2(-150,28)]:
		group.append(dummy(g.hero+pos))
	frames(21)
	await snap("rr_aim")
	key(KEY_E)
	g.attack_cd=INF
	for e in group: check(e.ice>0 and e.p.distance_to(f.via)<27,"gather then freeze")
	await snap("rr_frost")
	key(KEY_Q)
	g.attack_cd=INF
	check(g.other_card_cd>0 and g.card_cd<=0 and f.owner==g.CROW,"swap retains route and cooldown")
	if not reach("return"): return
	frames(8)
	await snap("rr_ice")
	if not reach("rest"): return
	check(f.route_hits==3 and f.shattered==3 and f.owner==g.CROW and f.foe.hp==f.rules.hp-f.rules.backlash,"all three pierced and one backlash")
	var expected=300-g.Book.technique(g.CROW,g.WIND).damage-f.rules.route.damage-f.rules.route.shatter
	for e in group: check(e.hp==expected and e.ice<=0,"shatter once per enemy")
	check(g.glint.ready and g.glint.owner==g.CROW,"reserve follows Q before contact")
	await snap("rr_broken")
	g.attack_cd=0
	frames(2)
	check(g.glint.uses==1 and g.glint.hit,"fox attack launches crow reflection")
	await snap("rr_pair")

func throwing():
	g.subtle=true
	restart()
	key(KEY_Q)
	g.attack_cd=INF
	g.manual=true
	g.cursor=g.hero-Vector2.RIGHT*165
	frames(1)
	check(not f.can_route(g,g.THROW,g.reed_cast_point()),"same side is not a redirect")
	await snap("rr_same")
	g.cursor=g.hero+Vector2(460,200)
	frames(1)
	var point=g.reed_cast_point()
	check(f.can_route(g,g.THROW,point) and point.distance_to(g.cursor)>100,"projected throw crosses mirror")
	var victim=dummy(point)
	await snap("rr_cross")
	g.request_card()
	g.attack_cd=INF
	check(f.routed and f.route_card==g.THROW and f.via==point and f.owner==g.FOX and victim.hp<victim.maxhp,"throw and redirect together")
	g.manual=false
	frames(9)
	await snap("rr_throw")
	if not reach("return"): return
	frames(8)
	await snap("rr_throw_leg")
	if not reach("rest"): return
	check(f.route_hits==1 and g.hp==8 and g.parries==0,"pass through throw point just once")
	await snap("rr_throw_end")

func parry():
	restart()
	key(KEY_Q)
	g.attack_cd=INF
	if not reach("fly"): return
	frames(20)
	# Throw to the near bank directly on the incoming arrow. The original
	# fox parry still works if the actual landing never crosses the mirror.
	g.manual=true
	g.cursor=f.p
	var point=g.reed_cast_point()
	check(not f.can_route(g,g.THROW,point),"same bank keeps original parry")
	await snap("rr_guard")
	g.request_card()
	check(f.phase=="return" and not f.routed and g.parries==1,"fox parry still available")
	g.manual=false

func original():
	restart()
	g.walking=Vector2.RIGHT
	key(KEY_SPACE)
	frames(12,Vector2.RIGHT)
	check(f.claimed and not f.routed and f.captures==1,"normal dash claim")
	key(KEY_E)
	if not reach("rest",240): return
	check(not f.routed and f.counters==1 and g.hp==8,"already claimed arrow stays straight")
	restart()
	frames(45,Vector2.UP)
	if not reach("rest",240): return
	check(not f.claimed and f.counters==0 and g.hp==8,"no E sidestep")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/reed-route-"+DisplayServer.get_name()+".dat"
	f=g.reed
	await natural()
	await ice()
	await throwing()
	await parry()
	await original()
	print("reed route play failures: ",errors)
	quit(int(errors>0))
