extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=320):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func aim(p):
	g.manual=true
	g.cursor=p
	g.choose_aim()

func camp():
	g.new_hunt()
	g.hunt_seed=12201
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
			previous_road()
			check(g.powder_selected and g.free_road_name()=="火药库","powder route")
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[g.POWDER,g.WIRE],"first keeper echo")
	await snap("bp122_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen excludes echo")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[g.POWDER,g.WIRE],"resume final camp")
	key(KEY_ENTER)
	check(g.bell_roads==[g.POWDER,g.WIRE] and not g.powder.active,"no rats in final arena")

func natural():
	await camp()
	for i in 580:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		if g.card_cd<=0 and g.shots.any(func(b):return b.mask<0 and b.p.distance_to(g.hero)<146): key(KEY_E)
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.POWDER,"third move")
	if not f.active: return
	if not reach("warn"): return
	await snap("bp122_warn")
	if not reach("fan"): return
	frames(42)
	await snap("bp122_fan")
	if not reach("burn"): return
	print("natural hero ",g.hero," barrel ",f.p," hp ",g.hp," boss ",g.boss.hp)
	aim(f.p)
	check(k.preview(g),"manual arrow ready")
	await snap("bp122_burn")
	if not reach("frozen"): return
	frames(40)
	check(f.phase=="frozen" and k.chilled and k.owner<0,"multi-shot freezes once")
	await snap("bp122_frozen")
	key(KEY_Q)
	aim(f.p)
	check(k.preview(g) and g.current()==g.FOX,"fox in reach after swap")
	if not reach("roll"): return
	g.manual=false
	frames(12)
	check(k.shattered and k.owner==g.FOX and k.partner==g.CROW,"swap breaks ice")
	await snap("bp122_roll")
	if not reach("rest"): return
	check(f.broken and g.boss.weak>2 and g.hp==8 and f.hits==0,"first counter clean")
	frames(7)
	await snap("bp122_blast")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and k.owner<0,"resumes attack cycle")
	g.boss.pattern=5
	g.boss.cd=0
	frames(1)
	check(g.bell_kind==g.WIRE and f.rays.is_empty() and f.phase=="idle","next wire starts without fire")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.POWDER and not f.active,"retry clears echo")

func rig(main=-1,mask=0,sub=1,form=-1):
	g.new_hunt()
	for i in 4: g.free_build.advance()
	g.wave=4
	g.pair=[mask,sub]
	g.free_build.roads[2]=g.free_build.rules.roads[2].find("powder")
	check(g.free_build.select(0,false,main),"main selected")
	if form>=0: check(g.growth.take(mask,form),"shape")
	key(KEY_ENTER)
	g.attack_cd=INF
	g.manual=false
	g.next_spawn=INF
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	return reach("burn")

func body(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func attacks():
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]:
		if not rig(-1,mask,(mask+1)%4): return
		aim(f.p)
		g.attack_cd=0
		if mask==g.CROW:
			if not reach("frozen"): return
			check(k.owner<0,"first arrow freezes")
		if not reach("roll"): return
		if mask==g.CROW: check(f.used_ice and k.owner==g.CROW,"holding left still returns the barrel")
		g.manual=false
		key(KEY_Q)
		if not reach("rest"): return
		check(k.owner==mask and g.current()==k.partner and not k.shattered and f.broken,"manual single-mask kick "+str(mask))
		var before=g.boss.hp
		k.blast(g)
		check(g.boss.hp==before,"no repeat")
	if not rig(): return
	g.subtle=true
	g.attack_cd=0
	frames(60,Vector2.LEFT)
	await snap("bp122_evade")
	if not reach("rest"): return
	check(not f.broken and k.owner<0 and g.hp==8,"walk away with auto attacks")
	g.subtle=false

func ice_combo():
	if not rig(): return
	for i in [1,2,3]: check(g.growth.take(g.CROW,i),"ice upgrades")
	aim(f.p)
	g.attack_cd=0
	if not reach("frozen"): return
	g.manual=false
	g.attack_cd=INF
	frames(5)
	key(KEY_Q)
	aim(f.p)
	g.attack_cd=0
	if not reach("roll"): return
	g.manual=false
	g.attack_cd=INF
	var other=body(f.start+Vector2(0,140))
	if not reach("rest"): return
	check(k.shattered and g.growth.active.size()==4 and k.notice.contains("碎晶四射") and g.kills==0,"frozen barrel releases four crystals without a kill")
	frames(8)
	await snap("bp122_crystal")
	frames(90)
	check(other.hp<500-k.rules.splash and g.growth.active.is_empty(),"crystals hit a second target and return to pool")
	if not rig(): return
	aim(f.p)
	g.attack_cd=0
	if not reach("frozen"): return
	g.manual=false
	frames(2)
	aim(f.p)
	check(reach("roll",32) and k.owner==g.CROW,"release and aim again to bypass hold time")

func cards():
	if not rig(g.WIND): return
	var mob=body(f.start+Vector2(-190,0))
	check(k.can_cast(g),"wind ready")
	g.request_card()
	g.attack_cd=INF
	if not reach("rest"): return
	check(k.pulled>0 and k.hits>0 and mob.hp<500,"wind pulls into blast")
	await snap("bp122_wind")
	if not rig(g.FUSE,g.FOX,g.STAG): return
	aim(f.start)
	g.request_card()
	g.attack_cd=INF
	g.manual=false
	key(KEY_Q)
	check(g.boss.mark>0 and g.other_card_cd>0 and g.card_cd<=0,"mark with independent E")
	if not reach("rest"): return
	check(k.detonated and g.boss.mark<=0 and k.owner==g.FOX,"mark detonates on return after swap")
	await snap("bp122_fuse")
	for shape in [g.growth.WIDE,g.growth.FOCUSED]:
		if not rig(g.THROW,g.WOLF,g.STAG,shape): return
		aim(g.hero+Vector2.LEFT*280)
		check(not k.can_cast(g),"throw misses")
		aim(f.p)
		check(k.can_cast(g),"aimed throw")
		g.request_card()
		g.attack_cd=INF
		g.manual=false
		body(f.start+Vector2(-176,0))
		var before=g.boss.hp
		if not reach("rest"): return
		print("shape ",shape," loss ",before-g.boss.hp," splash ",k.hits)
		check(k.owner==g.WOLF and k.hits==int(shape==g.growth.WIDE),"wide reaches side")
		check(before-g.boss.hp>=(k.rules.hit+(k.rules.focused if shape==g.growth.FOCUSED else 0))*1.25-0.01,"focused impact")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bp122-"+DisplayServer.get_name()+".dat"
	f=g.bell_powder
	k=g.kick
	await natural()
	g.save_path=""
	await attacks()
	await cards()
	await ice_combo()
	print("powder echo play failures: ",errors)
	quit(int(errors>0))
