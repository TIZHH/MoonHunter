extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	for i in 2: g.free_build.advance()
	g.wave=2
	g.camp_action("free_road",10-g.free_build.rules.roads[2].size())
	check(g.powder_selected and g.free_build.roads[2]==10 and g.free_road_name()=="火药库","reverse route from steppe to store")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.star.active and not g.alley.active and not g.hunt.active(),"only the powder store runs")
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early warning")

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func start():
	setup()
	frames(1)
	var ready=f.phase=="warn" and f.index==1 and f.foe!=null
	check(ready and f.foe.has("fire_rat") and f.foe.p==f.start,"first rat appears at warning")
	if not ready: return false
	g.enemies.assign([f.foe])
	check(f.start==g.CENTER+Vector2.RIGHT*f.rules.distance and f.barrels[1]==g.CENTER,"rat and final barrel flank the first keg")
	check(f.barrels[0]==f.start.lerp(g.hero,0.5) and f.spark==f.start and not f.claim(g),"unlit fuse starts at rat and cannot be claimed")
	return true

func natural(overlap=false):
	if not start(): return
	var rat=f.foe
	if overlap: g.hero=f.barrels[0].lerp(f.barrels[1],0.5)
	var first=int(overlap)
	frames(roundi(f.rules.warn/DT))
	check(f.phase=="burn" and f.slot==0 and f.spark==f.start,"first fuse ignites")
	var segment=roundi(f.rules.burn/DT)
	frames(segment-1)
	check(f.blast_slot==-1 and f.hits==0 and g.hp==8,"no damage before reaching the barrel")
	frames(1)
	check(f.phase=="burn" and f.slot==1 and f.blast_slot==0 and f.flash>0 and g.hp==8-first,"first blast only reaches the overlapping position")
	frames(segment)
	check(f.phase=="rest" and f.slot==2 and f.blast_slot==1 and f.hits==first+1 and g.hp==7-first,"second blast punishes standing still")
	g.invul=0
	frames(1)
	check(f.hits==first+1 and g.hp==7-first and not f.claim(g),"flash cannot hit twice or be claimed")
	frames(ceili(f.rules.rest/DT))
	check(f.phase=="idle" and f.foe==null and rat.hp<=0 and g.kills==0,"rat retires without kill credit")

func boundary():
	if not start(): return
	advance(f.left+f.rules.burn*0.5)
	check(f.spark.is_equal_approx(f.start.lerp(f.barrels[0],0.5)),"warning overshoot advances first spark")
	g.hero=f.barrels[0]+Vector2.UP*f.rules.radius
	advance(f.left+f.rules.burn*0.5)
	check(g.hp==7 and f.hits==1 and f.slot==1,"first rim counts and only first barrel detonates")
	check(f.spark.is_equal_approx(f.barrels[0].lerp(f.barrels[1],0.5)),"overshoot advances second spark")
	g.hero=f.barrels[1]+Vector2.UP*(f.rules.radius+1)
	g.invul=0
	advance(f.left)
	check(g.hp==7 and f.hits==1 and f.phase=="rest","one pixel past the second rim is safe")
	if not start(): return
	advance(f.left)
	g.hero=f.barrels[0]
	g.dash=0.1
	g.invul=0
	advance(f.left)
	check(g.hp==8 and f.hits==0 and f.slot==1,"dash alone avoids the first blast")
	g.dash=0
	g.hero=f.barrels[1]
	advance(f.left)
	check(g.hp==7 and f.hits==1,"dash does not disarm the next barrel")

func interruption():
	for stage in 3:
		if not start(): return
		for i in stage: advance(f.left)
		advance(f.left-DT)
		var blasted=f.blast_slot
		g.damage(f.foe,f.foe.hp+1,false,g.CROW)
		check(f.foe==null and f.phase=="idle" and not f.claim(g) and g.kills==1,"kill during warning or either fuse extinguishes immediately")
		advance(1.0)
		check(f.blast_slot==blasted and f.flash==0 and g.hp==8,"no delayed explosion after kill")
	if not start(): return
	advance(f.left+f.rules.burn*0.5)
	var point=f.spark
	check(f.claim(g) and not f.claim(g),"claim once while burning")
	g.damage(f.foe,f.foe.hp+1,false,g.CROW)
	advance(f.left*0.5)
	check(f.phase=="claimed" and f.foe==null and f.spark==point and f.slot==0,"claim survives rat death without moving the fuse")
	advance(f.left)
	check(f.phase=="idle" and f.blast_slot==-1 and f.hits==0,"no hostile blast after claim")

func corners():
	setup()
	var room=g.FIELD.grow(-f.rules.inset)
	for i in f.rules.events.size():
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-0.5*DT
		advance(DT)
		check(f.phase=="warn" and f.index==i+1 and f.hits==0 and f.blast_slot==-1,"fresh warning for each pair")
		for p in [f.start,f.barrels[0],f.barrels[1]]:
			check(p==p.clamp(room.position,room.end),"inset barrels even in the corner")
		g.hero=g.CENTER
		advance(f.left+2*f.rules.burn)
		check(f.phase=="rest" and f.slot==2 and f.blast_slot==1 and g.hp==8,"one long tick completes both fuses without following the hunter")
		advance(f.left)
		g.enemies.clear()
	check(f.phase=="idle" and f.index==4 and g.elapsed<30,"fourth pair retires before camp")

func cleanup():
	if not start(): return
	advance(f.left+f.rules.burn)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.foe==null and f.index==0 and f.slot==0 and f.blast_slot==-1 and f.flash==0,"retry clears burning joint and blast")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	advance(f.left)
	check(f.claim(g),"claim available again on retry")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.spark==Vector2.ZERO,"camp discards the claimed fuse")
	g.launch_wave()
	check(g.wave==3 and not f.active and f.index==0 and not f.claim(g),"no powder in act four")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.powder
	natural()
	natural(true)
	boundary()
	interruption()
	corners()
	cleanup()
	print("powder store failures: ",errors)
	quit(1 if errors else 0)
