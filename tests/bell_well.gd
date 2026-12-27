extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=4 if mixed else 0
	build.roads[2]=7 if mixed else 2
	build.roads[3]=7
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(not g.well.active and not f.active and f.phase=="idle","boss act has no stage-four caster")

func wait_for(phase):
	for i in 240:
		if f.phase==phase: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func start():
	setup()
	check(g.bell_roads==[g.WELL] and g.next_bell()==g.WELL,"well alone fills third attack")
	g.step(DT)
	var ready=f.active and f.phase=="track" and g.bell_kind==g.WELL and is_same(f.foe,g.boss)
	check(ready and g.boss.rays.is_empty() and g.enemies.size()==1,"keeper starts the echo instead of a ring")
	return ready

func rounds():
	return g.shots.filter(func(b):return b.get("well_event",-1)==f.index and b.t>0)

func rain():
	if not start() or not wait_for("lock"): return false
	var point=f.p
	check(not f.can_gather(g) and f.gather(g)==0,"no early gather during warning")
	frames(29,Vector2.DOWN)
	if not wait_for("rain"): return false
	check(f.p==point and f.hits==0 and g.hp==8,"walk out of the locked core")
	check(rounds().size()==5 and f.stored==0 and f.captured==0,"one five-shot fan")
	return true

func tracking():
	if not start(): return
	g.hero+=Vector2.LEFT*64
	g.step(DT)
	check(f.p==g.hero and not f.lured,"tracks the moving hunter")
	var point=g.CENTER+Vector2.RIGHT*175
	var z=g.zone("bait",point,4.0)
	z.caught=0
	z.mask=g.FOX
	g.tick_bell(g.boss,f.left)
	check(f.phase=="lock" and f.lured and f.p==point,"decoy takes over tracking")
	g.zones.clear()
	g.tick_bell(g.boss,f.left-DT)
	check(f.phase=="lock" and f.p==point and rounds().is_empty(),"expired bait does not retarget or fire early")
	g.tick_bell(g.boss,f.left)
	check(f.phase=="rain" and f.p==point and g.hp==8,"locked bait keeps the hunter safe")

func core(offset):
	if not start(): return
	g.tick_bell(g.boss,f.left)
	g.hero=f.p+Vector2.DOWN*(f.rules.core+offset)
	g.invul=0
	g.tick_bell(g.boss,f.left)
	var hit=1 if offset==0 else 0
	check(f.phase=="rain" and f.hits==hit and g.hp==8-hit,"red core includes boundary only")
	g.invul=0
	g.hero=f.p
	g.tick_bell(g.boss,DT)
	check(f.hits==hit and g.hp==8-hit,"red pulse cannot repeat")

func natural():
	if not rain(): return
	var shots=rounds()
	if not wait_for("open"): return
	check(f.stored==3 and f.captured==3 and g.hp==8,"center rays fall in, two flank shots escape")
	check(rounds().is_empty() and not f.can_gather(g) and f.gather(g)==0,"rain ends before counter window")
	check(shots.all(func(b):return b.t<=0 or b not in g.shots),"expired projectiles leave play")
	var hp=g.boss.hp
	if not wait_for("idle"): return
	check(g.boss.hp==hp and g.boss.pattern==3 and g.boss.cd>0 and g.bell_kind==0,"unused well costs one pattern without attacking")
	var old=f.index
	g.boss.pattern=5
	g.boss.cd=0
	g.step(DT)
	check(f.phase=="track" and f.index!=old and f.stored==0 and f.captured==0,"new cast has a fresh event and no carried ammunition")

func gather():
	if not rain(): return
	for i in 110:
		if f.captured==3 and f.can_gather(g): break
		g.step(DT)
	var missed=rounds()
	check(f.captured==3 and missed.size()==2 and g.next_card()==g.WIND,"two live flanks available for wind")
	g.hero=f.p+Vector2.DOWN*(f.rules.reach+1)
	check(not f.can_gather(g) and f.gather(g)==0,"one pixel beyond casting reach")
	g.hero.y-=1
	check(f.can_gather(g),"gather at exact reach")
	g.request_card()
	g.attack_cd=INF
	check(g.card_cd>0 and f.stored==f.rules.capacity and f.captured==5,"real wind banks both flanks first")
	check(missed.all(func(b):return b.t<=0) and not f.can_gather(g) and f.gather(g)==0,"captured rounds spent once")
	if not wait_for("open"): return
	check(f.stored==5 and f.captured==5,"gather does not discharge upon opening")

func crossing():
	if not rain(): return
	var start_pos=f.p+Vector2(-160,f.rules.radius)
	var shot={"mask":-1,"well_event":f.index,"v":Vector2.RIGHT,"p":start_pos+Vector2.RIGHT*320,"t":1.0}
	for field in ["mask","well_event","t"]:
		var invalid=shot.duplicate()
		invalid[field]=g.CROW if field=="mask" else (f.index-1 if field=="well_event" else 0)
		check(not f.block(g,invalid,start_pos),"ignore invalid "+field)
	shot.p.y+=1
	check(not f.block(g,shot,start_pos+Vector2.DOWN),"outside swept radius")
	shot.p.y-=1
	check(f.block(g,shot,start_pos) and shot.t==0,"tangent swept segment captured")
	check(not f.block(g,shot,start_pos) and f.captured==1 and f.stored==1,"cannot re-bank a single shot")
	var fan=rounds()
	for b in fan: b.p=f.p+Vector2.LEFT*(f.rules.gather+1)
	check(not f.can_gather(g) and f.gather(g)==0,"outside wind's projectile radius")
	for b in fan: b.p+=Vector2.RIGHT
	check(f.gather(g)==4 and f.stored==5 and rounds().size()==1,"exact gather edge respects remaining capacity")

func flank():
	if not rain(): return
	g.hero=f.source+f.source.direction_to(f.rays.front())*230
	g.invul=0
	if not wait_for("open"): return
	check(g.hp==7 and f.hits==0 and f.captured==3,"a missed side shot hurts without counting as core damage")

func rotation():
	setup(true)
	check(g.bell_roads==[g.SAIL,g.IMPRINT,g.WELL],"well follows earlier acts")
	g.bell_index=2
	g.boss.pattern=8
	g.step(DT)
	check(g.bell_kind==g.WELL and g.next_bell()==g.SAIL,"last echo wraps to first")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen excludes well")

func cleanup():
	if not rain(): return
	var keeper=g.boss
	var hp=keeper.hp
	g.start_wave()
	check(not f.active and f.foe==null and f.stored==0 and g.shots.is_empty() and keeper.hp==hp,"restart clears rain without killing the keeper")
	if not rain(): return
	g.damage(g.boss,g.boss.hp+1,false,g.CROW)
	g.step(DT)
	check(g.win and g.kills==1 and g.bell_kind==0 and not f.active and f.foe==null and rounds().is_empty(),"death removes the fan immediately")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bell_well
	tracking()
	core(0)
	core(1)
	natural()
	gather()
	crossing()
	flank()
	rotation()
	cleanup()
	print("bell well failures: ",errors)
	quit(1 if errors else 0)
