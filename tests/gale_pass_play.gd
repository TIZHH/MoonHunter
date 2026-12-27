extends "res://tests/tide_sail_play.gd"

var k

func reach(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=11001
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","early growth")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-9): previous_road()
	check(g.gale_selected and g.free_road_name()=="逆风峡","reverse from reeds")
	await snap("gp110_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.gale_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and g.raid.is_empty() and not g.river.active,"pass in isolation")
	if not reach("warn"): return
	frames(21)
	await snap("gp110_warn")
	if not reach("blow"): return
	frames(17)
	g.manual=true
	g.cursor=f.source
	g.choose_aim()
	check(not k.preview(g),"straight at the falcon misses in crosswind")
	await snap("gp110_fan")
	var spot=k.guide_point(g)
	check(spot!=null and spot.y<f.source.y,"upwind marker")
	g.cursor=spot if spot!=null else g.hero+Vector2.RIGHT*300
	g.choose_aim()
	check(k.preview(g),"aim above to bank the arrow")
	await snap("gp110_aim")
	if not reach("reverse",50): return
	g.manual=false
	print("reversed at ",g.elapsed," hp ",g.hp," reflected ",k.reflected," owner ",k.owner)
	check(k.owner==g.CROW and k.partner==g.FOX and k.reflected==5 and k.form==g.growth.FOCUSED,"focused opening")
	frames(4)
	await snap("gp110_return")
	if not reach("idle"): return
	check(f.shots==1 and k.arrows.is_empty(),"no second fan or lingering arrows")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and k.reflected==0 and k.owner==-1,"retry")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=9
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.enemies.clear()
	g.manual=false
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=2
	g.elapsed=1.999
	frames(1)
	g.enemies.clear()
	if not reach("blow"): return
	frames(20)

func body(p):
	var e=g.spawn(0,p)
	e.speed=0
	e.hp=500
	e.maxhp=500
	return e

func shoot(aim_at):
	g.manual=true
	g.cursor=aim_at
	g.choose_aim()
	check(k.preview(g),"aim "+str(g.current()))
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF

func partners():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub,g.growth.WIDE)
		var e=body(f.source+Vector2.RIGHT*98)
		var other=body(e.p+Vector2.UP*102)
		shoot(f.source if mask==g.STAG else g.hero+Vector2.RIGHT*310)
		if mask in [g.CROW,g.WOLF]: check(f.phase=="blow","no instant activation before projectile arrives")
		key(KEY_Q)
		g.attack_cd=INF
		if not reach("reverse",40): continue
		check(k.owner==mask and k.partner==sub and g.current()==sub and k.reflected==5,"credit survives Q "+str(mask))
		check(g.shots.all(func(b):return not b.has("gale_event")),"fan removed on capture")
		frames(35)
		check(k.hits>0 and e.hp<500 and e.gale_hits<=k.rules.hits_per_target,"finite real contact")
		if sub==g.WOLF: check(e.burn>0,"fire")
		if sub==g.CROW: check(e.frost>0 or e.ice>0,"chill")
		if sub==g.STAG: check(other.hp<500,"lightning")
		check(g.card_cd<=0 and g.other_card_cd<=0,"manual costs no E")

func skills():
	rig(g.CROW,g.FOX)
	check(k.can_cast(g) and g.next_card()==g.WIND,"gust overlaps")
	key(KEY_E)
	check(f.phase=="reverse" and k.reflected==5 and g.card_cd>0,"gust before regular wind parry")
	key(KEY_Q)
	check(g.card_cd<=0 and g.other_card_cd>0,"independent cooldown")
	g.projectile(f.band.get_center()+Vector2.LEFT*42,Vector2.RIGHT*300)
	frames(1)
	check(k.reflected==6,"new enemy arrow crosses reversed wind")
	rig(g.FOX,g.STAG)
	g.deck=[g.THROW]
	g.manual=true
	g.cursor=f.source
	check(k.can_cast(g),"throw aligned")
	g.request_card()
	check(f.phase=="reverse" and k.owner==g.FOX,"thrown blade")
	rig(g.STAG,g.WOLF)
	g.deck=[g.THROW]
	g.manual=true
	g.cursor=f.band.get_center()
	check(k.can_cast(g),"post inside")
	g.request_card()
	check(f.phase=="reverse" and k.relay!=null and k.relay.is_equal_approx(f.band.get_center()),"relay at cast point")
	rig(g.STAG,g.CROW)
	var post=g.zone("post",f.band.get_center(),3.0)
	post.cd=3
	shoot(post.p)
	check(f.phase=="reverse" and k.relay!=null,"arc relays into band")
	rig(g.WOLF,g.STAG)
	g.hero=f.band.get_center()
	g.subtle=true
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*260
	g.choose_aim()
	await snap("gp110_inside")
	g.subtle=false

func aim_check():
	rig(g.CROW,g.WOLF,g.growth.FOCUSED)
	for point in [g.CENTER,g.CENTER+Vector2.LEFT*60,f.band.get_center(),g.CENTER+Vector2.DOWN*76]:
		g.hero=point
		var spot=k.guide_point(g)
		check(spot!=null,"upwind correction "+str(point))
		if spot==null: continue
		g.manual=true
		g.cursor=spot
		g.choose_aim()
		check(k.preview(g),"guided arrow is aligned")
		g.manual=false
	f.left=0.02
	check(k.guide_point(g)==null,"no unreachable target at deadline")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/gale-"+DisplayServer.get_name()+".dat"
	f=g.gale
	k=g.drift
	await natural()
	g.save_path=""
	partners()
	await skills()
	aim_check()
	print("gale pass play failures: ",errors)
	quit(int(errors>0))
