extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	g.camp_action("free_road",9-g.free_build.rules.roads[3].size())
	check(g.free_build.roads[3]==9 and g.dock_selected,"reverse from wire reaches the dock")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	check(f.active and not g.wire.active and not g.maw.active and g.stage.id==0,"dock alone in act four")
	check(f.bells.size()==2 and f.bells[0]==g.CENTER+Vector2.UP*f.rules.bell_offset and f.bells[1]==g.CENTER+Vector2.DOWN*f.rules.bell_offset,"both bells exist before the first striker")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early striker")

func start():
	setup()
	frames(1)
	var ready=f.phase=="warn" and f.index==1 and f.foe!=null
	check(ready and f.foe.has("bell_striker") and f.foe.p==f.p and f.p.x>g.hero.x,"first striker on right bank")
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func reach_radius(distance):
	var t=f.duration*distance/f.rules.radius
	advance(t-(f.duration-f.left))

func crossing():
	if not start(): return
	advance(f.left-DT)
	check(f.phase=="warn" and f.radius==0 and not f.hit and not f.rung,"no contact during warning")
	advance(f.left)
	check(f.phase=="ring" and f.radius==0,"wave starts at the striker")
	var contact=f.p.distance_to(g.hero)-f.rules.width-g.PLAYER_RADIUS
	reach_radius(contact-1)
	check(g.hp==8 and not f.hit and not f.rung,"one pixel ahead of the leading edge")
	reach_radius(contact+1)
	check(f.hit and f.hits==1 and g.hp==7 and not f.rung,"outer rim hits once before reaching the bells")
	g.invul=0
	advance(DT)
	check(g.hp==7 and f.hits==1,"staying on the rim cannot damage twice")
	g.hero+=Vector2.RIGHT*120
	var reach=f.p.distance_to(f.bells[0])
	reach_radius(reach-1)
	check(not f.rung and not g.chimes.spent,"no secondary pulse before bell centers")
	reach_radius(reach+1)
	check(f.rung and g.chimes.spent and not g.chimes.duet and f.phase=="ring","untuned bells pulse without ending the main wave")
	g.hero=f.p+Vector2.LEFT*500
	g.invul=0
	advance(f.left)
	check(f.phase=="rest" and f.radius==0 and g.hp==7 and f.hits==1,"recrossing the same ring is safe")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"natural retreat gives no kill")

func walk_away():
	if not start(): return
	var target=f.target
	frames(94,Vector2.LEFT)
	check(f.target==target and f.p.distance_to(g.hero)>f.rules.radius+f.rules.width+g.PLAYER_RADIUS,"walking during warning clears the full radius")
	for i in 210:
		if f.phase=="rest": break
		g.step(DT)
	check(f.phase=="rest" and not f.hit and f.rung and g.hp==8 and g.dash_cd<=0,"walking alone evades the ring and both bell lines")

func outer_edge(extra):
	if not start(): return
	g.hero=f.p+Vector2.LEFT*(f.rules.radius+f.rules.width+g.PLAYER_RADIUS+extra)
	advance(f.left)
	advance(f.left)
	var hits=1 if extra==0 else 0
	check(f.phase=="rest" and f.rung and f.hits==hits and g.hp==8-hits,"long sweep includes the outer tangent but not one pixel beyond")

func dash_through():
	if not start(): return
	advance(f.left)
	reach_radius(f.p.distance_to(g.hero)-75)
	g.walking=g.hero.direction_to(f.p)
	g.do_dash()
	g.invul=0
	frames(8,Vector2.RIGHT)
	check(g.hero.distance_to(f.p)<f.radius and f.hit and f.hits==0 and g.hp==8,"dash crosses the expanding rim without relying on invulnerability")
	for i in 60:
		if f.rung: break
		g.step(DT)
	check(g.dash<=0 and f.rung and g.hp==8,"no delayed ring damage after landing clear of the bells")
	g.hero=f.p+Vector2.LEFT*f.radius
	g.invul=0
	advance(DT)
	check(f.hits==0 and g.hp==8,"a dodged pulse stays spent")

func schedule():
	setup()
	for i in 4:
		g.elapsed=f.rules.events[i]-DT*0.5
		g.hero=g.CENTER
		advance(DT)
		var side=Vector2.RIGHT if i%2==0 else Vector2.LEFT
		check(f.index==i+1 and f.phase=="warn" and f.p==g.CENTER+side*f.rules.offset,"strikers alternate between banks")
		check(not f.hit and not f.rung and not g.chimes.spent and g.chimes.owner==[-1,-1],"fresh warning restores both bells")
		g.hero=g.CENTER-side*390
		advance(f.left)
		advance(f.left)
		check(f.phase=="rest" and f.rung and not f.hit,"a long step still reaches the two bells")
		advance(f.left)
		check(f.phase=="idle" and f.foe==null and g.kills==0,"each striker departs before the next")
	check(g.elapsed<30 and f.index==4,"four complete waves before camp")

func cancel(during_ring):
	if not start(): return
	if during_ring:
		advance(f.left)
		advance(f.left*0.4)
		check(f.phase=="ring" and f.radius>0 and not f.hit,"interrupt a live wave")
	var striker=f.foe
	g.damage(striker,9999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and f.radius==0 and not striker.has("bell_striker"),"kill removes striker and cancels the ring")
	frames(190)
	check(g.hp==8 and g.kills==1 and not f.rung and not g.chimes.spent,"no posthumous strike or duplicate kill")

func cleanup():
	if not start(): return
	for i in 2:
		var striker=f.foe
		advance(f.left)
		advance(f.left*0.4)
		g.start_wave()
		check(f.active and f.phase=="idle" and f.index==0 and f.foe==null and f.radius==0,"retry clears active ring")
		check(not striker.has("bell_striker") and not f.hit and not f.rung and not g.chimes.spent,"old body and bell state released")
		g.enemies.clear()
		g.elapsed=f.rules.events[0]-DT*0.5
		advance(DT)
		check(f.phase=="warn" and f.index==1 and f.p.x>g.hero.x and f.foe!=null,"each retry starts on right bank")
	advance(f.left)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.radius==0 and f.index==0,"keeper act does not inherit dock hazards")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.dock
	crossing()
	walk_away()
	outer_edge(0)
	outer_edge(1)
	dash_through()
	schedule()
	cancel(false)
	cancel(true)
	cleanup()
	print("sunken dock failures: ",errors)
	quit(1 if errors else 0)
