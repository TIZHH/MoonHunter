extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=4 if mixed else 0
	build.roads[2]=5 if mixed else 2
	build.roads[3]=5
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0

func wait_for(phase):
	for i in 240:
		if f.phase==phase: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func start():
	setup()
	check(g.bell_roads==[g.QUARRY] and not g.quarry.active,"only the echo, no live golem")
	g.step(DT)
	check(f.phase=="track" and f.active and g.bell_kind==g.QUARRY and g.enemies.size()==1,"third attack tracks")
	return wait_for("lock")

func sidestep():
	if not start(): return false
	g.hero+=Vector2.RIGHT*110
	if not wait_for("cover"): return false
	check(g.hp==8 and not f.hit_player and f.p.y>g.CENTER.y,"locked stone passes original position")
	return true

func counter(swap):
	if not sidestep(): return
	var middle=f.safe_start.lerp(f.safe_end,0.5)
	var edge=middle+Vector2.RIGHT*f.rules.safe_width
	check(f.covered(edge) and not f.covered(edge+Vector2.RIGHT),"exact cover width")
	check(not f.covered(f.safe_start-f.dir) and not f.covered(f.safe_end+f.dir),"flat cover ends")
	check(f.covered(middle) and not f.danger(middle),"safe lane overrides fire")
	if swap: key(KEY_Q)
	var reserve=g.pair[1-g.hand]
	g.hero=middle
	var hp=g.boss.hp
	if not wait_for("return"): return
	check(f.charged and f.owner==reserve and f.counters==1 and g.hp==8,"reserve sampled when volley fires")
	key(KEY_Q)
	check(g.current()==reserve and not f.cast(g,g.THROW,f.p,g.current()),"return cannot be reclaimed")
	if not wait_for("idle"): return
	var arrow=g.post_shot.rules[reserve]
	var total=f.rules.charged_damage+arrow.damage
	check(hp-g.boss.hp==total and g.dealt[reserve]==total,"one charged hit and one reserve arrow before weakness")
	if reserve==g.CROW: check(g.boss.frost==arrow.layers,"crow follow-up applies two frost layers")
	check(g.boss.weak>=f.rules.weak-DT and g.bond.count==0,"weakness after impact without borrowing")
	check(g.bell_kind==0 and g.boss.pattern==3 and g.boss.cd>0 and g.boss.windup==0,"one turn and recovery")

func elemental(reserve):
	if not sidestep(): return
	g.pair[1]=reserve
	g.hero=f.safe_start.lerp(f.safe_end,0.5)
	if not wait_for("return"): return
	var first=g.spawn(0,g.boss.p+Vector2.RIGHT*80)
	var next=g.spawn(0,g.boss.p+Vector2.RIGHT*170)
	for foe in [first,next]:
		foe.speed=0
		foe.hp=300
	if reserve==g.STAG: g.boss.frost=1
	if not wait_for("idle"): return
	check(f.owner==reserve and g.boss.weak>0,"reserve follow-up before exposure")
	if reserve==g.WOLF: check(g.boss.burn>0 and first.burn>0 and next.burn<=0,"wolf ignition in blast only")
	else: check(first.frost==1 and next.frost==1,"stag carries cold down the line")

func early(throwing):
	if not start(): return
	var card=g.THROW if throwing else g.WIND
	var reach=f.rules.throw_radius if throwing else g.WIND_REACH
	var point=f.p+Vector2.DOWN*reach
	if not throwing: g.hero=point
	check(not f.can_cast(g,card,point+Vector2.DOWN) and not f.cast(g,g.BAIT,f.p,g.CROW),"range and card gates")
	var hp=g.boss.hp
	check(f.can_cast(g,card,point) and f.cast(g,card,point,g.CROW),"early return at range boundary")
	key(KEY_Q)
	check(f.phase=="return" and not f.charged and f.owner==g.CROW and f.counters==1,"active mask owns uncharged stone")
	if not wait_for("idle"): return
	check(hp-g.boss.hp==f.rules.damage and g.dealt[g.CROW]==f.rules.damage and g.dealt[g.FOX]==0,"early release keeps owner")
	check(g.boss.weak<=0 and g.hp==8 and g.boss.pattern==3 and g.shots.is_empty(),"interrupt skips volley and weakness")

func exposed():
	if not start(): return
	for i in 180:
		if f.phase=="cover": break
		g.invul=0
		g.step(DT)
	check(f.phase=="cover" and g.hp==7 and f.hit_player,"standing still costs one roll hit")
	check(f.rays.size()==5 and f.source.distance_to(f.rays[2])<f.source.distance_to(f.p),"center ray stops at stone")
	for end in f.rays:
		check(f.danger(f.source.lerp(end,0.6)),"live ray before cover")
	var span=Vector2.RIGHT*(f.radius+12)
	g.projectile(f.p-span,2*span/DT)
	g.update_shots(DT)
	check(f.blocked==1 and g.shots.is_empty(),"cover blocks ordinary fire")
	g.hero=f.source.lerp(f.rays[0],0.7)
	g.invul=0
	if not wait_for("idle"): return
	check(g.hp==6 and f.counters==0 and g.shots.is_empty(),"instant volley hurts once on exposed ray")

func corners():
	for corner in [g.FIELD.position,g.FIELD.end]:
		setup()
		g.boss.p=corner.move_toward(g.CENTER,60)
		g.hero=corner.move_toward(g.CENTER,180)
		var bait=g.zone("bait",corner,2.0)
		bait.caught=0
		g.step(DT)
		if not wait_for("lock"): return
		check(f.lured,"decoy attracts the warning")
		var path=f.dir
		g.zones.clear()
		if not wait_for("cover"): return
		var safe=f.safe_start.lerp(f.safe_end,0.5)
		check(path==f.dir and safe==g.bound(safe) and f.covered(safe) and not f.danger(safe),"corner fallback leaves reachable cover")
		check(f.p.distance_to(f.source)>f.radius,"nonzero path near wall")

func rotation():
	setup(true)
	check(g.bell_roads==[g.SAIL,g.LANCE,g.QUARRY],"mine follows sail and riders")
	g.bell_index=2
	g.boss.pattern=8
	g.step(DT)
	check(g.bell_kind==g.QUARRY and g.next_bell()==g.SAIL,"last echo wraps to first")
	f.cast(g,g.WIND,g.hero,g.CROW)
	if not wait_for("idle"): return
	g.boss.pattern=11
	g.boss.cd=0
	g.step(DT)
	check(g.bell_kind==g.SAIL and not f.active and g.next_bell()==g.LANCE,"following echo starts normally")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen excludes road echoes")

func deaths():
	if not sidestep(): return
	g.damage(g.boss,g.boss.hp+1,false,g.CROW)
	g.step(DT)
	check(g.mode=="free_result" and g.win and not f.active and g.bell_kind==0,"keeper death cancels volley")
	if not sidestep(): return
	g.boss.hp=f.rules.charged_damage
	g.hero=f.safe_start.lerp(f.safe_end,0.5)
	var witness=g.spawn(0,g.boss.p.lerp(f.p,0.5))
	witness.speed=0
	if not wait_for("return") or not wait_for("idle"): return
	check(g.win and g.kills==1 and g.final_hits[g.FOX]==1 and g.bell_kind==0,"lethal reserve counter resolves once")
	check(witness.hp==witness.maxhp,"lethal stone does not redirect an extra arrow")
	if not sidestep(): return
	g.hp=1
	g.hero=f.source.lerp(f.rays[0],0.7)
	if not wait_for("idle"): return
	check(g.mode=="free_result" and not g.win and g.hp==0 and not f.active and g.bell_kind==0,"player death clears echo")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bell_quarry
	counter(false)
	counter(true)
	elemental(g.WOLF)
	elemental(g.STAG)
	early(false)
	early(true)
	exposed()
	corners()
	rotation()
	deaths()
	print("bell quarry failures: ",errors)
	quit(1 if errors else 0)
