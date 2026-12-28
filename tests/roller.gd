extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	for i in 2: g.free_build.advance()
	g.wave=2
	g.camp_action("free_road",8-g.free_build.rules.roads[2].size())
	check(g.free_build.roads[2]==8 and g.roller_selected,"reverse from star reaches the canyon")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	check(f.active and not g.star.active and not g.imprint.active and g.stage.id==0,"roller is the only encounter")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0,"no advance warning before first event")

func start():
	setup()
	frames(1)
	var ready=f.phase=="track" and f.index==1
	check(ready and f.p==f.origin and f.hits==0,"first roller arrives above the hunter")
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func sidestep():
	if not start(): return
	frames(14,Vector2.RIGHT)
	check(f.origin.x==g.hero.x and f.wall.x==g.hero.x,"vertical warning follows horizontal walking")
	advance(f.left-DT)
	check(f.phase=="track" and g.hp==8,"full tracking window")
	advance(f.left)
	var origin=f.origin
	var wall=f.wall
	check(f.phase=="lock" and not f.lured and wall.y==g.FIELD.end.y-111,"bottom wall and locked lane")
	frames(22,Vector2.LEFT)
	check(f.phase=="lock" and f.origin==origin and f.wall==wall,"walking after lock leaves direction unchanged")
	frames(ceili((f.left+f.rules.charge)/DT)+2)
	check(f.phase=="stun" and f.p==wall and f.hits==0 and g.hp==8,"normal sidestep avoids a whole charge")
	g.hero=wall
	g.invul=0
	advance(f.left-DT)
	check(f.phase=="stun" and g.hp==8,"resting roller is harmless")
	advance(f.left)
	check(f.phase=="idle" and g.kills==0,"unclaimed roller retires without kill credit")

func bait():
	if not start(): return
	var z=g.zone("bait",g.hero+Vector2.LEFT*178,3.0)
	z.caught=0
	advance(f.left)
	check(f.lured and f.phase=="lock" and f.origin.x==z.p.x,"last decoy position selects the lane")
	var end=f.wall
	g.zones.clear()
	advance(f.left)
	check(f.phase=="charge" and f.wall==end and f.p==f.origin,"expired bait cannot retarget the charge")
	advance(f.left)
	check(f.p==end and f.hits==0 and g.hp==8,"charge passes the original hunter position safely")

func collision(offset):
	if not start(): return
	advance(f.left)
	g.hero.x+=f.rules.radius+g.PLAYER_RADIUS+offset
	advance(f.left)
	check(f.phase=="charge" and g.hp==8,"no body contact before rolling")
	for i in 45:
		if f.phase!="charge": break
		g.invul=0
		advance(DT)
	var expected=1 if offset<=0 else 0
	check(f.phase=="stun" and f.hits==expected and g.hp==8-expected,"one hit at or inside the tangent, none beyond")

func sweep():
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left)
	check(f.hits==1 and g.hp==7 and f.p==f.wall,"whole charge in a single step still detects the hunter")
	advance(f.left)
	g.elapsed=f.rules.events[1]-DT*0.5
	advance(DT)
	check(f.index==2 and f.hits==0,"next roller forgets the last collision")
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left*0.25)
	g.walking=Vector2.UP
	g.do_dash()
	g.invul=0
	frames(ceili(f.left/DT)+1)
	check(f.phase=="stun" and g.hero.y<f.origin.y+f.rules.radius and f.hits==0 and g.hp==8,"dash through the roller without relying on invulnerability")

func corners():
	setup()
	var room=f.arena(g)
	check(room==g.FIELD.grow(-111),"wall clearance includes the roller radius")
	var low=room.position
	var high=room.end
	var gap=f.rules.corner
	var starts=[low+Vector2.RIGHT*gap,low+Vector2.DOWN*gap,high+Vector2.UP*gap,high+Vector2.LEFT*gap]
	var ends=[Vector2(low.x+gap,high.y),Vector2(high.x,low.y+gap),Vector2(low.x,high.y-gap),Vector2(high.x-gap,low.y)]
	for i in starts.size():
		g.hero=g.FIELD.position if i<2 else g.FIELD.end
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.index==i+1 and f.phase=="track" and f.hits==0,"next event starts once and clears the hit counter")
		advance(f.left)
		check(f.origin==starts[i] and f.wall==ends[i],"opposite walls and corner margin for event "+str(i+1))
		advance(f.left)
		advance(f.left)
		check(f.p==ends[i] and f.phase=="stun" and g.hp==8,"corner outside the wall stays safe")
		advance(f.left)
	advance(0.1)
	check(f.phase=="idle" and f.index==4,"only four scheduled rollers")

func cleanup():
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left*0.25)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and not f.lured and f.hits==0,"restart clears in-flight charge")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	advance(f.left)
	advance(f.left)
	advance(f.left)
	check(f.index==1 and f.phase=="stun" and f.hits==1,"first event on retry can hit normally")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.hits==0 and f.index==0 and not f.lured,"act four discards the stunned roller")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.roller
	sidestep()
	bait()
	collision(-20)
	collision(0)
	collision(1)
	sweep()
	corners()
	cleanup()
	print("roller failures: ",errors)
	quit(1 if errors else 0)
