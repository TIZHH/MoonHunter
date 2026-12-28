extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	g.camp_action("free_road",10-g.free_build.rules.roads[3].size())
	check(g.free_build.roads[3]==10 and g.saw_selected and g.free_road_name()=="旋刃长廊","reverse route from wire to saw hall")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.dock.active and not g.wire.active and g.stage.id==0,"isolated fourth act")
	check(f.index==0 and f.phase=="idle" and f.foe==null,"no early blade")

func start():
	setup()
	frames(1)
	var ready=f.index==1 and f.phase=="warn" and f.foe!=null
	check(ready and f.foe.has("sawyer") and f.foe.p==f.start and f.p==f.start,"sawyer holds the first blade")
	if not ready: return false
	g.enemies.assign([f.foe])
	var room=g.FIELD.grow(-f.rules.radius)
	check(f.start==Vector2(g.hero.x,room.position.y) and f.wall==Vector2(g.hero.x,room.end.y),"first vertical lane has blade clearance")
	check(not f.turn(g) and f.hits==0,"warning cannot be stolen")
	return true

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func two_passes():
	if not start(): return
	var thrower=f.foe
	advance(f.left)
	check(f.phase=="out" and g.hp==8,"no hit during warning")
	advance(f.left*0.5)
	check(f.hit and f.hits==1 and g.hp==7,"outgoing sweep crosses hunter")
	g.invul=0
	advance(f.left)
	check(f.phase=="stick" and f.p==f.wall and f.foe.p==f.start and g.hp==7,"no repeat on outward pass")
	g.hero=f.wall
	advance(f.left*0.5)
	check(f.p==f.wall and f.hits==1 and g.hp==7,"stuck blade cannot hurt")
	check(f.goal==f.start+Vector2.RIGHT*f.rules.shift and f.foe.p.is_equal_approx(f.start.lerp(f.goal,0.5)),"thrower slides sideways while blade sticks")
	g.hero=f.wall.lerp(f.goal,0.5)
	advance(f.left)
	check(f.phase=="back" and f.foe.p==f.goal and not f.hit,"return targets the moved thrower and rearms")
	advance(f.left*0.5)
	check(f.hit and f.hits==2 and g.hp==6,"one independent hit on the diagonal")
	g.invul=0
	advance(f.left)
	check(f.phase=="rest" and f.p==f.goal and f.hits==2 and g.hp==6,"no repeat on the return")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and thrower.hp<=0 and g.kills==0,"ordinary retirement grants no kill")

func tangent(offset):
	if not start(): return
	g.hero.x-=f.rules.radius+g.PLAYER_RADIUS+offset
	advance(f.left)
	advance(f.left)
	var hits=1 if offset==0 else 0
	check(f.phase=="stick" and f.hits==hits and g.hp==8-hits,"swept tangent counts, one pixel outside misses")

func dash():
	if not start(): return
	advance(f.left)
	advance(f.left/3.0)
	g.walking=Vector2.UP
	g.do_dash()
	g.invul=0
	frames(6,Vector2.UP)
	check(f.phase=="out" and g.hero.y<f.p.y and f.hit and f.hits==0 and g.hp==8,"cross blade during dash with no invulnerability")
	frames(ceili(f.left/DT)+1)
	check(f.phase=="stick" and g.hp==8,"dash crossing cannot deal delayed damage")

func cancel():
	for phase in ["warn","out","stick","back"]:
		if not start(): return
		g.hero=g.CENTER+Vector2.LEFT*350
		for i in 3:
			if f.phase==phase: break
			advance(f.left)
		check(f.phase==phase,"reach "+phase+" before interruption")
		g.damage(f.foe,f.foe.hp+1,false,g.CROW)
		check(f.phase=="idle" and f.foe==null and not f.turn(g) and g.kills==1,"killing thrower cancels hostile blade")
		advance(0.5)
		check(f.phase=="idle" and g.hp==8 and f.hits==0,"no orphaned strike")
	# A captured blade has already committed to the thrower's actual position.
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left*0.5)
	var point=f.foe.p
	check(f.turn(g) and f.phase=="returning" and f.goal==point,"capture locks the partial slide")
	g.damage(f.foe,f.foe.hp+1,false,g.CROW)
	check(f.phase=="returning" and f.foe==null and f.goal==point and not f.turn(g),"captured path survives a kill without rearming")

func corners():
	setup()
	var room=g.FIELD.grow(-f.rules.radius)
	for i in f.rules.events.size():
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.phase=="warn" and f.index==i+1 and f.hits==0,"fresh warning each round")
		for point in [f.start,f.wall,f.goal]:
			check(point==point.clamp(room.position,room.end),"blade fits at each end of the lane")
		check(f.start!=f.wall and f.start!=f.goal,"wall and slide remain distinct near edges")
		g.hero=g.CENTER
		for state in ["out","stick","back","rest","idle"]:
			advance(f.left)
			check(f.phase==state,"corner route reaches "+state)
		g.enemies.clear()
	check(f.index==4 and g.elapsed<30 and g.hp==8,"walking away from edge lanes avoids all four pairs")

func cleanup():
	if not start(): return
	advance(f.left)
	advance(f.left)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and f.hits==0,"retry clears stuck blade")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	advance(f.left)
	check(f.phase=="out" and f.index==1,"retry starts a fresh outward pass")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.p==Vector2.ZERO,"no moving blade in camp")
	g.launch_wave()
	check(g.wave==4 and not f.active and f.index==0 and f.foe==null and not f.turn(g),"keeper inherits no moving blade")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.saw
	two_passes()
	tangent(0)
	tangent(1)
	dash()
	cancel()
	corners()
	cleanup()
	print("saw hall failures: ",errors)
	quit(1 if errors else 0)
