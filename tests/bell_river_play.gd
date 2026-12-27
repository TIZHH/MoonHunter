extends "res://tests/tide_sail_play.gd"

var l
var r

func reach(phase):
	for i in 200:
		if f.phase==phase: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+phase+" got "+f.phase+" at "+str(g.elapsed))
	return false

func catch_one():
	for i in 80:
		if l.stock>0: return true
		frames(1)
	check(false,"boat did not load")
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=10601
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth through act four")
			key(KEY_1)
		finish_act()
		if act==0:
			for i in range(g.free_build.rules.roads[1].size()-8): previous_road()
			check(g.river_selected and g.free_road_name()=="浮灯河","second act")
		if act<3: key(KEY_ENTER)
	var route=[g.RIVER,g.STAR,g.WIRE]
	check(g.bell_itinerary()==route,"river leads the route")
	await snap("br106_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen ignores route")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==route,"river camp saved")
	key(KEY_ENTER)
	check(not g.river.active and g.bell_roads==route,"boss only")
	for i in 550:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.RIVER,"third move")
	if not f.active: return
	frames(25,Vector2.DOWN)
	await snap("br106_track")
	if not reach("lock"): return
	print("lock ",g.elapsed," hero ",g.hero," projected ",f.source," boss ",g.boss.p)
	check(g.boss.p.distance_to(Geometry2D.get_closest_point_to_segment(g.boss.p,f.start,f.end_pos))>=f.rules.clearance,"natural boat clears boss silhouette")
	await snap("br106_lock")
	var hp=g.hp
	if not reach("rain"): return
	frames(19)
	await snap("br106_fan")
	if not catch_one(): return
	frames(5)
	await snap("br106_one")
	for i in 95:
		if r.broken: break
		frames(1)
	print("natural ",f.captured," hp ",hp," -> ",g.hp," boss ",g.boss.hp," weak ",g.boss.weak)
	check(f.captured==3 and r.broken and g.boss.weak>0 and hp==g.hp,"three catches from the original lane")
	check(g.card_cd<=0 and g.other_card_cd<=0 and l.returned==3,"auto costs no E")
	frames(4)
	await snap("br106_full")
	frames(16,-f.dir)
	await snap("br106_gap")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==g.STAR and l.stock==0,"next attack after echo")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and not f.active and g.next_bell()==g.RIVER and g.bell_index==0 and l.releases==0,"retry")

func rig(mask,sub,form=-1,card=0,place_bait=false):
	g.new_hunt()
	g.pair=[mask,sub]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=8
	build.roads[2]=2
	build.roads[3]=2
	build.select(0,false,card)
	if form>=0: check(g.growth.take(mask,form),"equip form")
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	g.boss.p=Vector2(640,148)
	g.hero=Vector2(640,447)
	g.manual=false
	if place_bait:
		if not reach("lock"): return false
		frames(42,Vector2(-0.41,-1))
		key(KEY_E)
		g.attack_cd=INF
		check(g.live_decoy()!=null and not f.lured,"late bait cannot change lock")
		frames(42,Vector2(0.41,1))
	if not reach("rain"): return false
	return catch_one()

func aim():
	g.manual=true
	g.cursor=f.boat
	g.choose_aim()

func shape(mask,form):
	if not rig(mask,(mask+1)%4,form): return
	aim()
	var who=str([mask,form])
	check(l.aimed(g),"aim "+who)
	if mask==g.CROW and form==g.growth.WIDE: await snap("br106_aim")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if mask in [g.CROW,g.WOLF]:
		check(l.releases==0,"requires contact "+who)
		key(KEY_Q)
		g.attack_cd=INF
	g.manual=false
	frames(15)
	check(l.releases==1 and l.owner==mask and l.partner<0 and l.returned==1,"manual volley "+who)
	if form==g.growth.WIDE:
		check(r.cleared==2 and not r.focused,"two flank shots "+who)
	elif form==g.growth.FOCUSED:
		check(r.focused and g.boss.weak>0 and not r.broken,"early piercing "+who)
	if not reach("open"): return
	check(f.captured==3 and l.stock==2 and not r.broken,"early shot keeps remaining captures "+who)
	key(KEY_E)
	check(g.card_cd>0 and g.other_card_cd<=0 and l.releases==2 and l.returned==3 and l.stock==0,"E spends two together "+who)

func skill(sub):
	if not rig((sub+1)%4,sub,-1,g.THROW if sub in [g.STAG,g.CROW] else g.WIND): return
	if sub==g.FOX: g.projectile(g.hero+Vector2(85,0),Vector2.LEFT*40)
	var before=g.parries
	var shatters=g.combo_hits[g.FOX]
	key(KEY_E)
	check(l.stock==0 and l.partner==sub and l.releases==1 and g.free_build.casts==1,"E plus reserve "+str(sub))
	match sub:
		g.CROW:
			print("frost ",r.cleared," immune ",g.boss.immune," ice ",g.boss.ice," shatters ",g.combo_hits[g.FOX]-shatters)
			check(r.cleared==2 and g.boss.immune>0,"frost shatters two")
			check(g.combo_hits[g.FOX]>shatters and g.boss.ice<=0,"fox throw breaks the applied frost")
		g.FOX: check(g.parries>before,"deflect at hunter")
		g.WOLF: check(g.zones.any(func(z):return z.k=="wall" and z.mask==g.WOLF),"boat fire path")
		g.STAG: check(r.arcs==1 and g.dealt[g.STAG]>0,"one live relay")
	frames(4)
	if sub==g.STAG: await snap("br106_arc")

func decoy():
	if not rig(g.CROW,g.FOX,-1,g.BAIT,true): return
	var bait=g.live_decoy()
	print("decoy ",bait.caught if bait!=null else -1," remaining ",f.incoming(g)," caught ",f.captured)
	check(bait!=null and bait.caught>0 and f.incoming(g)+f.captured==2,"bait steals one central shot")
	if not reach("open"): return
	check(l.stock==2 and f.captured==2 and not r.broken,"two survive until dock")
	await snap("br106_bait")
	key(KEY_Q)
	key(KEY_E)
	check(l.returned==2 and l.stock==0 and l.partner==g.CROW and g.card_cd>0 and g.other_card_cd>0,"two independent E costs")

func swap():
	if not rig(g.STAG,g.CROW): return
	g.subtle=true
	key(KEY_Q)
	g.attack_cd=INF
	frames(64)
	print("swapped ",l.owner," ",l.partner," arcs ",r.arcs)
	check(r.broken and l.owner==g.CROW and l.partner==g.STAG and r.arcs==3,"catch-time reserve")
	await snap("br106_swap")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bell-river106-"+DisplayServer.get_name()+".dat"
	f=g.bell_river
	l=g.lantern
	r=g.river_echo
	await natural()
	g.save_path=""
	for mask in 4:
		for form in [g.growth.WIDE,g.growth.FOCUSED]: await shape(mask,form)
		await skill(mask)
	await decoy()
	await swap()
	print("bell river play failures: ",errors)
	quit(int(errors>0))
