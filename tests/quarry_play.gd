extends "res://tests/tide_sail_play.gd"

func quarry_camp():
	g.new_hunt()
	g.hunt_seed=8304
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","early growth")
			key(KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-5): previous_road()
	check(g.quarry_selected and g.free_build.roads[3]==5 and g.free_road_name()=="碎月矿场","quarry picker")
	await snap("qy_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.quarry_selected,"camp resume")
	key(KEY_ENTER)
	check(g.wave==3 and f.active and not g.guard.active and not g.wire.active and g.raid.is_empty(),"mine only")

func reset_mine():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.index==0 and f.counters==0 and f.foe==null and f.phase=="idle","restart mine")
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.manual=false
	g.attack_cd=INF

func reach(state,n=200):
	for i in n:
		if f.phase==state: return true
		frames(1)
	check(false,"wanted "+state+" got "+f.phase)
	return false

func freeze():
	await quarry_camp()
	if not reach("track"): return
	g.manual=true
	g.cursor=f.source
	frames(10)
	await snap("qy_track")
	# The hunter fires normally through the opening pack.
	for i in 135:
		if f.counters: break
		frames(1)
	print("normal volley ",g.elapsed," s, hp ",g.hp," counters ",f.counters," kills ",g.kills)
	check(f.counters==1 and f.owner==g.CROW and g.free_build.casts==0,"bow alone turns the boulder")
	await snap("qy_frost")
	frames(8)
	check(f.phase=="return" and f.duration>=f.rules.min_return_time,"readable short return")
	frames(20)
	check(f.impact_left>0,"impact survives lethal followup")
	check(f.foe!=null or not f.notice.contains("易伤"),"no stale weakness after a follow-up kill")
	await snap("qy_shatter")

func wind():
	reset_mine()
	if not reach("lock",260): return
	frames(25,Vector2.DOWN)
	await snap("qy_lock")
	if not reach("roll"): return
	frames(33)
	check(f.can_cast(g,g.WIND,g.hero) and not f.hit_player,"sidestep and approach from flank")
	await snap("qy_roll")
	var e=g.spawn(0,f.source+f.dir*105)
	e.hp=500
	e.maxhp=500
	e.speed=0
	var giant=f.foe
	key(KEY_E)
	key(KEY_Q)
	g.attack_cd=INF
	check(f.phase=="return" and f.owner==g.CROW and g.current()==g.FOX and g.other_card_cd>0 and g.card_cd<=0,"counter and switch")
	frames(10)
	await snap("qy_return")
	if not reach("rest",80): return
	check(f.counters==1 and f.owner==g.CROW and e.hp<500 and f.hits>=1,"crush en route")
	check(giant.weak>0 and giant.hp<giant.maxhp and g.hp==8,"giant vulnerable, no self hit")
	frames(6)
	await snap("qy_hit")
	frames(32)
	check(f.counters==1,"echo never launches again")

func cover():
	g.subtle=true
	reset_mine()
	if not reach("lock",260): return
	frames(25,Vector2.DOWN)
	if not reach("cover"): return
	check(g.hp==8 and f.blocked==0,"clear lane")
	g.projectile(f.p+Vector2.LEFT*80,Vector2.RIGHT*335)
	frames(14)
	check(f.blocked==1 and g.shots.is_empty(),"cover eats enemy shot")
	key(KEY_Q)
	g.manual=true
	g.cursor=f.p
	await snap("qy_cover")
	g.request_card()
	g.attack_cd=INF
	check(f.phase=="return" and f.owner==g.FOX,"throw at stopped rock")
	frames(30)
	await snap("qy_throw")
	if not reach("rest",100): return
	check(f.counters==1 and f.owner==g.FOX and g.hp==8,"return from cover")
	reset_mine()
	if not reach("cover",420): return
	check(g.hp==7 and f.hit_player and g.last_hit==f.rules.source,"one hurt passing through")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==4 and not f.active and f.foe==null and f.counters==0 and g.bell_roads==[g.STAR,g.QUARRY],"mine follows star without residual rock")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/quarry-"+DisplayServer.get_name()+".dat"
	f=g.quarry
	await freeze()
	await wind()
	await cover()
	print("quarry play failures: ",errors)
	quit(int(errors>0))
