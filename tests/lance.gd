extends "res://tests/ferry_play.gd"

func setup(pair,focused=false,bait=false):
	g.new_hunt()
	g.pair=pair
	var build=g.free_build
	for i in 2: build.advance()
	g.wave=build.stage
	build.roads[2]=5
	if focused: check(g.growth.take(pair[0],4),"learn focused weapon")
	if bait: build.select(0,false,g.BAIT)
	g.launch_wave()
	check(g.wave==2 and f.active and not g.star.active and not g.outpost.active,"lance route only")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	build.picks=build.rules.rewards[2].size()
	g.elapsed=3.0-DT*1.5
	frames(1)
	check(f.phase=="idle" and f.members.is_empty(),"before first troop")
	frames(1)
	check(f.phase=="track" and f.index==1 and f.members.size()==3,"three riders start tracking")
	for i in f.members.size():
		var e=f.members[i]
		check(e.lancer==i and e.p.y==f.members[0].p.y,"aligned rider "+str(i))
		if i>0: check((f.members[0].p-e.p).dot(f.dir)>0,"front rider first")

func wait_for(phase):
	for i in 210:
		if f.phase==phase: return true
		g.step(DT)
	check(f.phase==phase,"expected "+phase+" got "+f.phase)
	return f.phase==phase

func broken(riders,note):
	check(f.breaks==1 and f.phase=="idle" and f.members.is_empty(),note)
	for e in riders:
		if e.hp>0:
			check(not e.has("lancer") and e.weak>0 and e.get("bound_until",0)>g.elapsed,"freed rider is vulnerable and stunned")

func single_arrow():
	setup([g.CROW,g.FOX],true)
	var riders=f.members.duplicate()
	g.dash_cd=1.8
	g.attack(g.CROW,g.hero,-f.dir,0,1.0,-1,false,true)
	check(g.shots.size()==1 and g.shots[0].weapon.focused,"fire one piercing arrow")
	for i in 45:
		g.step(DT)
		if f.breaks>0: break
	check(riders.all(func(e):return e.hp>0 and e.hp<e.maxhp and e.ice<=0),"arrow hits all three without freeze or kill")
	broken(riders,"single volley breaks formation")
	check(g.kills==0 and g.enemies.size()==3,"break does not count as three kills")
	check(g.bond.ready and g.bond.count==1 and g.dash_cd==0,"break arms one dash without reserve attacks")
	g.walking=-f.dir
	key(KEY_SPACE)
	frames(12,-f.dir)
	check(not g.bond.ready and g.resonance_uses==1 and f.breaks==1,"single pair follow-up")
	frames(8)
	check(f.breaks==1,"no repeated break")

func distinct_hits():
	setup([g.FOX,g.WOLF],true)
	if not wait_for("lock"): return
	var riders=f.members.duplicate()
	for i in [0,0,0,2,1]:
		# Aim across the line so a narrow thrust only hits one rider.
		var e=riders[i]
		g.hero=e.p+Vector2.DOWN*90
		var hp=e.hp
		g.attack(g.FOX,g.hero,Vector2.UP,0,1.0,-1,false,true)
		check(e.hp<hp and e.hp>0,"fresh nonlethal weapon contact")
		if i==0: check(f.marked==[true,false,false] and f.breaks==0,"same contact only marks once")
		if i==2: check(f.marked==[true,false,true] and f.breaks==0,"nonadjacent marks persist")
	broken(riders,"third distinct target across attacks")

func interrupts():
	setup([g.FOX,g.WOLF])
	var line=f.members.duplicate()
	g.entry(g.FOX,line[1].p,Vector2.UP,line[1].p,1.0,-1)
	check(line.all(func(e):return e.hp<e.maxhp) and f.marked==[false,false,false] and f.breaks==0,"skill area damage is not a weapon mark")
	setup([g.WOLF,g.FOX])
	var riders=f.members.duplicate()
	g.hero=riders[0].p+f.dir*190
	check(g.next_card()==g.WIND,"wind equipped")
	key(KEY_E)
	check(g.card_cd>0 and riders[0].hp>0,"actual wind, no kill")
	broken(riders,"wind scatters line")
	setup([g.CROW,g.FOX])
	riders=f.members.duplicate()
	g.chill(riders[1],2)
	check(f.breaks==0,"partial frost is not freeze")
	g.chill(riders[1],1)
	broken(riders,"freeze any rider")
	setup([g.CROW,g.FOX])
	riders=f.members.duplicate()
	g.damage(riders[2],riders[2].hp+1,false,g.CROW)
	check(g.kills==1,"only lethal strike counts as kill")
	broken(riders,"kill rear rider")

func charge():
	setup([g.CROW,g.FOX])
	if not wait_for("rush"): return
	var hp=g.hp
	for i in 160:
		if f.phase=="idle": break
		g.invul=0
		g.step(DT)
	check(g.hp==hp-1,"entire troop costs one heart even without invulnerability")
	check(f.phase=="idle" and f.members.is_empty() and g.enemies.is_empty() and g.kills==0,"riders exit without kills")
	g.hero=g.CENTER+Vector2.RIGHT*95
	g.elapsed=12.0-DT*0.5
	frames(1)
	check(f.index==2 and f.dir==Vector2.RIGHT and f.marked==[false,false,false],"next wave from far side")
	if not wait_for("lock"): return
	var y=f.members[0].p.y
	frames(27,Vector2.DOWN)
	check(absf(g.hero.y-y)>f.rules.width and f.members[0].p.y==y,"sidestep clears fixed warning")
	if not wait_for("idle"): return
	check(g.hp==hp-1 and f.breaks==0,"sidestep avoids damage without breaking")
	g.elapsed=22.0-DT*0.5
	frames(1)
	check(f.index==3 and f.members.size()==3,"last troop")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.members.is_empty() and f.index==0,"wave transition clears formation")
	check(f.marked==[false,false,false] and f.notice_left<=0 and f.breaks==0,"no stale progress")

func bait_lock():
	setup([g.CROW,g.FOX],false,true)
	g.hero+=Vector2.UP*110
	var point=g.hero
	key(KEY_E)
	g.attack_cd=INF
	g.hero=g.CENTER
	if not wait_for("lock"): return
	check(f.lured and absf(f.members[0].p.y-point.y)<1,"bait redirects the charge")
	if not wait_for("idle"): return
	check(g.hp==8,"decoy draws riders away from hunter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.lance
	single_arrow()
	distinct_hits()
	interrupts()
	charge()
	bait_lock()
	print("lance failures: ",errors)
	quit(1 if errors else 0)
