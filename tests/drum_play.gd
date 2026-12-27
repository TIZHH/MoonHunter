extends "res://tests/tide_sail_play.gd"

func wait_phase(state):
	for i in 180:
		if f.phase==state: return true
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=9607
	for i in range(g.free_build.rules.roads[0].size()-5): previous_road()
	check(g.drum_selected and g.free_road_name()=="战鼓岭" and g.free_build.roads[0]==5,"drum route")
	await snap("dr_menu")
	key(KEY_ENTER)
	check(f.active and not g.glade.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare ridge")
	if not wait_phase("raise"): return
	frames(18)
	check(f.owner<0,"automatic fire cannot claim")
	await snap("dr_raise")
	g.manual=true
	g.cursor=f.source
	g.choose_aim()
	check(g.drum_aim(),"reticle at drum")
	await snap("dr_aim")
	for i in 60:
		if f.owner>=0: break
		frames(1)
	check(f.owner==g.FOX and f.counters==1,"natural arrow")
	if f.owner<0: return
	g.manual=false
	frames(8)
	await snap("dr_claim")
	var team=f.members.duplicate()
	key(KEY_E)
	check(f.phase=="flash" and g.card_cd>0 and g.other_card_cd<=0 and g.free_build.casts==1,"first E and beat")
	print("first beat ",f.notice," at ",g.elapsed," hp ",g.hp)
	check(team.any(func(e): return e.hp>0 and e.p.distance_to(f.source)<55),"fox gathers survivors")
	check(team.any(func(e): return e.hp>0 and e.ice>0),"crow E freezes gathered survivors")
	frames(4)
	await snap("dr_fox")
	key(KEY_Q)
	key(KEY_E)
	check(f.counters==1 and g.card_cd>0 and g.other_card_cd>0 and g.free_build.casts==2,"second E normal only")
	frames(52)
	check(f.phase=="idle" and f.foe==null,"recovery")
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","first draft")
	key(KEY_1)
	check(g.growth.WIDE in g.growth.owned[g.FOX],"fox wide")
	g.elapsed=10.999
	frames(1)
	check(f.index==2 and f.phase=="raise" and f.owner<0,"second beat after growth")

func evade():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.drum_selected and f.active and f.index==0 and f.owner<0,"retry before beat")
	g.enemies.clear()
	g.shots.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.subtle=true
	g.manual=false
	if not wait_phase("raise") or not wait_phase("lock"): return
	await snap("dr_lock")
	var left=f.members[0]
	var right=f.members[2]
	g.chill(left,3)
	right.ice=0.25
	check(f.will_stop(g,left) and not f.will_stop(g,right),"hide only frozen past downbeat")
	await snap("dr_ice")
	frames(36,Vector2.UP)
	await snap("dr_evade")
	if not wait_phase("rush"): return
	frames(12)
	await snap("dr_rush")
	check(left.p==left.start and right.p!=right.start,"only thawed runner rushes")
	if not wait_phase("flash"): return
	check(g.hp==8 and f.counters==0 and f.hits==0,"walk out before rush")

func strike(mask,sub,form):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.roads[0]=5
	if form>=0: g.growth.take(mask,form)
	g.launch_wave()
	g.subtle=false
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.elapsed=1.999
	frames(1)
	if f.phase!="raise":
		check(false,"controlled setup")
		return
	var team=f.members.duplicate()
	g.cursor=f.source
	g.manual=true
	g.choose_aim()
	check(g.drum_aim(),"aim "+str([mask,form]))
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	g.manual=false
	if mask in [g.CROW,g.WOLF]:
		check(f.owner<0,"projectile must reach drum")
		key(KEY_Q)
		g.attack_cd=INF
	frames(25)
	check(f.owner==sub and f.counters==1,"one real attack claims with original partner "+str([mask,sub,form]))
	if f.owner<0: return
	var extra=g.spawn(0,team.back().p+Vector2.RIGHT*66)
	extra.hp=500
	extra.maxhp=500
	extra.speed=0
	if not wait_phase("flash"): return
	check(f.counters==1 and g.free_build.casts==0 and g.card_cd<=0 and g.drum_beat.targets.is_empty(),"timer releases without E")
	match sub:
		g.CROW: check(team.all(func(e):return e.ice>0),"frozen line")
		g.FOX: check(team.all(func(e):return e.p.distance_to(f.source)<50),"pull to drum")
		g.WOLF: check(extra.burn>0 and extra.fire_owner==sub and extra.hp<500,"blast sets nearby foe alight")
		g.STAG: check(extra.hp<500 and extra.get("bound_until",0)>g.elapsed,"chain reaches outside formation")
	if form==0:
		print("shape ",g.MASKS[mask]," reserve ",f.notice)
		await snap("dr_aid"+str(sub))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/drum-"+DisplayServer.get_name()+".dat"
	f=g.drum
	await natural()
	await evade()
	g.save_path=""
	for mask in 4:
		for form in [-1,0,4]:
			await strike(mask,(mask+1)%4,form)
	print("drum play failures: ",errors)
	quit(int(errors>0))
