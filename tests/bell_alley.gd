extends "res://tests/ferry_play.gd"

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=8 if mixed else 0
	build.roads[2]=9
	build.roads[3]=7 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(g.alley_selected and not f.active and f.pieces.is_empty(),"no third-act wall before the keeper's turn")

func rounds():
	return g.shots.filter(func(b):return b.t>0 and b.get("alley_event",-1)==f.index)

func wait_for(phase):
	for i in 200:
		if f.phase==phase: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func start(hero,keeper):
	setup()
	g.hero=hero
	g.boss.p=keeper
	check(g.bell_roads==[g.ALLEY] and g.next_bell()==g.ALLEY,"alley is the only echo")
	g.step(DT)
	check(g.bell_kind==g.ALLEY and f.active and f.phase=="step" and is_same(f.foe,g.boss),"keeper steps back without spawning a ram")
	var before=f.left
	frames(4)
	check(is_equal_approx(before-f.left,4*DT) and f.pieces.is_empty(),"only the boss clock advances the approach")
	if not wait_for("track"): return false
	var ready=f.pieces.size()==3 and g.boss.p.is_equal_approx(f.source)
	check(ready and g.enemies.size()==1 and g.wall_echo.count==0,"three slabs rise after landing")
	return ready

func clear_state():
	check(not g.bell_alley.active and not f.active and f.phase=="idle" and f.foe==null and f.pieces.is_empty() and g.bell_kind==0,"wall and keeper reference clear together")
	check(g.wall_echo.count==0 and g.shots.all(func(b):return not b.has("alley_event")),"no stored or flying arrows")

func shelter(hero,keeper,center):
	if not start(hero,keeper): return
	for piece in f.pieces:
		check(g.bound(piece.position)==piece.position and g.bound(piece.end)==piece.end,"complete wall stays inside arena")
	check((hero.x-f.wall.x)*(f.source.x-f.wall.x)<0,"wall separates keeper from hunter")
	if not wait_for("lock"): return
	var slot=f.slot
	var stop=f.end_pos
	var fan=rounds()
	check(slot>=0 and f.broken==-1 and fan.size()==7,"seven physical shots before impact")
	var hp=g.boss.hp
	if center:
		# Ordinary incoming fire cannot increase the keeper's ammunition.
		g.projectile(f.wall,f.dir*100)
		var extra=g.shots.back()
		g.step(DT)
		check(extra.t<=0 and g.wall_echo.count==0,"wall blocks ordinary fire without storing it")
	if not wait_for("stun"): return
	check(f.broken==slot and f.gap==f.pieces[slot].get_center(),"only the targeted slab breaks")
	check(g.boss.p.is_equal_approx(stop) and g.boss.weak>0 and f.hits==0,"blocked keeper stops vulnerable")
	if center:
		check(g.wall_echo.count==5 and g.hp==8,"the center wall catches five and shields the hunter")
		check(fan.filter(func(b):return b.t<=0 and b not in g.shots).size()>=5,"intercepted arrows leave play")
	else:
		check(g.wall_echo.count>=3 and g.wall_echo.count<=7,"clamped corner wall still catches the middle arrows")
	if not wait_for("idle"): return
	clear_state()
	check(g.boss.hp==hp and g.boss.hp>0 and g.boss.pattern==3 and g.boss.cd>0,"unused opening expires without damaging or deleting the keeper")

func corner_clip():
	if not start(g.CENTER,Vector2(640,156)): return
	var corner=f.pieces[0].grow(g.SHOT_RADIUS).position
	var a=corner+Vector2(-3,2)
	var b=corner+Vector2(3,-1)
	var shot={"p":b}
	check(is_equal_approx(g.rubble.first_stop(f,a,b,g.SHOT_RADIUS),0.5),"preview clips the upper corner")
	check(g.rubble.block(g,a,shot) and shot.p.is_equal_approx(a.lerp(b,0.5)),"grazing shot stops between two clear endpoints")
	check(not g.rubble.block(g,a-Vector2(0,2),{"p":b-Vector2(0,2)}),"near miss is free")

func tracking():
	if not start(g.CENTER,Vector2(640,156)): return
	var source=f.source
	g.hero=g.CENTER+Vector2.UP*135
	g.step(DT)
	check(not f.lured and f.dir.y<0 and f.slot==0,"off-axis hunter selects the top slab")
	var bait=g.zone("bait",g.CENTER+Vector2.DOWN*135,4.0)
	bait.caught=0
	if not wait_for("lock"): return
	var stop=f.end_pos
	check(f.lured and f.dir.y>0 and f.slot==2 and f.source==source,"decoy turns the charge toward the bottom slab")
	g.zones.clear()
	g.hero=g.CENTER
	if not wait_for("charge"): return
	check(f.slot==2 and f.end_pos==stop and f.broken==-1,"fading bait does not redirect the locked attack")
	if not wait_for("stun"): return
	check(f.broken==2 and g.boss.p.is_equal_approx(stop) and f.gap==f.pieces[2].get_center(),"diagonal charge creates the predicted breach")

func miss(dodge):
	if not start(g.CENTER,Vector2(640,156)): return
	# The ray clears the upper slab but still reaches the hunter before the arena edge.
	g.hero=g.CENTER+Vector2(90,-211)
	if not wait_for("lock"): return
	check(f.slot==-1 and f.dir.y<0,"aiming beyond the top slab leaves a clear charge lane")
	# Isolate the body sweep from the seven arrows already tested above.
	g.shots.clear()
	if dodge: frames(28,Vector2.DOWN)
	if not wait_for("charge"): return
	for i in 120:
		if f.phase!="charge": break
		g.invul=0
		g.step(DT)
	var hits=0 if dodge else 1
	check(f.phase=="miss" and f.hits==hits and g.hp==8-hits,"a crossing hurts once and sidestepping avoids it")
	check(f.broken==-1 and g.boss.weak<=0 and g.wall_echo.count==0,"missing the wall grants no counter")
	if wait_for("idle"): clear_state()

func rotation():
	setup(true)
	check(g.bell_roads==[g.RIVER,g.ALLEY,g.WELL],"alley occupies the third-act slot")
	g.bell_index=1
	g.boss.pattern=5
	g.step(DT)
	check(g.bell_kind==g.ALLEY and g.next_bell()==g.WELL,"well follows alley")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen ignores the alley")

func cleanup():
	for lethal in [false,true]:
		if not start(g.CENTER,Vector2(640,156)) or not wait_for("lock"): return
		for i in 90:
			if g.wall_echo.count>0: break
			g.step(DT)
		check(g.wall_echo.count>0,"active cover has captured ammunition")
		var keeper=g.boss
		var hp=keeper.hp
		if lethal:
			g.damage(keeper,hp+1,false,g.CROW)
			g.step(DT)
			check(g.win and g.kills==1,"lethal interruption awards one boss kill")
		else:
			g.start_wave()
			check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.ALLEY,"retry resets the queue without killing the old keeper")
		clear_state()
		if not lethal:
			g.boss.pattern=2
			g.start_bell(g.boss,g.hero)
			check(f.phase=="step" and is_same(f.foe,g.boss) and g.wall_echo.count==0,"retry binds the replacement keeper")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.alley
	rotation()
	corner_clip()
	shelter(g.CENTER,Vector2(640,156),true)
	shelter(g.CENTER,g.CENTER+Vector2.RIGHT*20,true)
	shelter(g.FIELD.position,g.FIELD.end-Vector2(50,50),false)
	shelter(g.FIELD.end,g.FIELD.position+Vector2(50,50),false)
	tracking()
	miss(false)
	miss(true)
	cleanup()
	print("bell alley failures: ",errors)
	quit(1 if errors else 0)
