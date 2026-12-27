extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.STAG]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=8
	build.roads[2]=7 if mixed else 2
	build.roads[3]=7 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.invul=20
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(g.river_selected and not g.river.active and not f.active,"river remembered without a second archer")

func wait_for(phase):
	for i in 200:
		if f.phase==phase: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func rounds():
	return g.shots.filter(func(b):return b.t>0 and b.get("river_event",-1)==f.index)

func rain(target,keeper):
	setup()
	g.boss.p=keeper
	g.hero=target
	check(g.bell_roads==[g.RIVER] and g.next_bell()==g.RIVER,"river alone fills third attack")
	g.step(DT)
	check(f.phase=="track" and is_same(f.foe,g.boss) and g.bell_kind==g.RIVER,"third attack starts river echo")
	if not wait_for("lock"): return false
	check(f.p==target and f.rays.size()==7 and rounds().is_empty(),"seven telegraphs before rain")
	check(g.bound(f.start)==f.start and g.bound(f.end_pos)==f.end_pos and f.start!=f.end_pos,"boat route inside arena")
	if not wait_for("rain"): return false
	var fan=rounds()
	check(fan.size()==7 and f.captured==0 and g.lantern.stock==0,"seven real shots and an empty boat")
	return fan.size()==7

func volley(target,keeper,remove_center=false):
	if not rain(target,keeper): return
	var expected=2 if remove_center else 3
	var fan=rounds()
	if remove_center:
		# Remove a real projectile, rather than lowering the counter by hand.
		check(fan[3].river_lane==3,"remove the middle lane")
		g.shots.erase(fan[3])
	var hp=g.boss.hp
	var count=0
	for i in 180:
		if f.phase!="rain": break
		g.step(DT)
		if f.captured==count: continue
		check(f.captured==count+1,"center shots board one at a time")
		count=f.captured
		var lane=2 if count==1 else (3 if count==2 and not remove_center else 4)
		check(fan[lane].t<=0 and fan[lane] not in g.shots,"capture consumes lane "+str(lane))
		if count<3:
			check(g.lantern.stock==count and g.lantern.releases==0 and g.boss.hp==hp,"no early automatic counter")
		else:
			check(g.lantern.stock==0 and g.lantern.releases==1 and g.lantern.returned==3,"third shot spends exactly three arrows")
			check(g.boss.hp<hp and g.boss.weak>0,"full boat hurts and exposes the keeper")
	check(f.phase=="open" and count==expected,"captured %d of %d, target %s"%[count,expected,target])
	if remove_center:
		check(g.lantern.stock==2 and g.boss.hp==hp and g.boss.weak<=0,"missing center shot leaves two for manual use")
	else:
		check(g.lantern.stock==0 and g.lantern.releases==1,"no extra release from a flank")
	var remaining=g.boss.hp
	if not wait_for("idle"): return
	check(g.boss.hp==remaining and g.boss.pattern==3 and g.bell_kind==0,"exactly one pattern and no repeat hit")
	check(not f.active and f.foe==null and rounds().is_empty() and g.lantern.stock==0,"unused stock and fan expire")
	if remove_center:
		var old=f.index
		g.boss.pattern=5
		g.boss.cd=0
		g.step(DT)
		check(f.phase=="track" and f.index!=old and f.captured==0 and g.lantern.stock==0,"next echo starts fresh")

func rotation():
	setup(true)
	check(g.bell_roads==[g.RIVER,g.IMPRINT,g.WELL],"river precedes third and fourth act echoes")
	g.step(DT)
	check(g.bell_kind==g.RIVER and g.next_bell()==g.IMPRINT,"first scheduled echo advances the queue")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen excludes river")

func cleanup():
	for lethal in [false,true]:
		if not rain(g.CENTER,Vector2(640,156)): return
		for i in 100:
			if f.captured>0: break
			g.step(DT)
		check(g.lantern.stock==1 and not rounds().is_empty(),"cleanup during a partially loaded volley")
		var keeper=g.boss
		var hp=keeper.hp
		if lethal:
			g.damage(keeper,hp+1,false,g.CROW)
			g.step(DT)
			check(g.win and g.kills==1,"dying keeper cancels the echo")
		else:
			g.start_wave()
			check(keeper.hp==hp and g.bell_roads==[g.RIVER] and g.bell_index==0,"retry resets itinerary without a kill")
		check(g.bell_kind==0 and not f.active and f.foe==null and f.captured==0,"clear active echo and its owner")
		check(g.lantern.stock==0 and g.shots.all(func(b):return not b.has("river_event")),"clear all tagged shots and stock")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bell_river
	rotation()
	volley(g.CENTER,Vector2(640,156))
	volley(g.CENTER,Vector2(640,552))
	volley(g.CENTER,g.CENTER+Vector2.LEFT*45)
	volley(g.FIELD.position,g.FIELD.end-Vector2(50,50))
	volley(g.FIELD.end,g.FIELD.position+Vector2(50,50))
	volley(g.CENTER,Vector2(640,156),true)
	cleanup()
	print("bell river failures: ",errors)
	quit(1 if errors else 0)
