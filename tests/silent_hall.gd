extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",11-g.free_build.rules.roads[1].size())
	check(g.silent_selected and g.free_build.roads[1]==11 and g.free_road_name()=="静音回廊","reverse route from reeds")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.reed.active and not g.marsh.active and g.stage.id==0,"hall only in second act")
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early hound")

func start():
	setup()
	frames(1)
	var ready=f.phase=="listen" and f.index==1 and f.foe!=null
	check(ready and f.foe.has("blind_hound") and f.p==f.start and f.start.x>g.hero.x,"first hound listens on the right")
	check(f.noise==g.hero and f.method=="脚步" and not f.skill and f.steps==0,"listen begins at the hunter")
	if ready: g.enemies.assign([f.foe])
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func footsteps():
	if not start(): return
	var initial=g.hero
	var stride=f.rules.stride
	g.hero.x+=stride-1
	advance(DT)
	check(f.noise==initial and f.steps==stride-1,"one pixel short of a footstep")
	g.hero.x-=1
	advance(DT)
	check(f.noise==g.hero and f.steps==0,"distance travelled counts even after reversing")
	var turn=g.hero
	g.hero.y+=2*stride+7
	advance(DT)
	check(f.noise==turn+Vector2.DOWN*2*stride and is_equal_approx(f.steps,7),"large step records exact last crossing and remainder")
	var at=f.noise
	frames(12)
	check(f.noise==at and f.steps==7,"standing still emits no fresh sound")
	if not start(): return
	g.walking=Vector2.LEFT
	g.do_dash()
	frames(8,Vector2.LEFT)
	check(f.noise.is_equal_approx(initial+Vector2.LEFT*stride) and f.steps>0,"actual dash contributes to the listening distance")

func lock_and_evade():
	if not start(): return
	var mark=f.noise
	advance(f.left)
	var goal=f.goal
	check(f.phase=="lock" and not f.wall and goal.is_equal_approx(f.project(g,mark)),"straight pounce locks with overshoot")
	check(is_equal_approx((goal-mark).dot(f.start.direction_to(mark)),f.rules.overshoot),"hound continues past the last sound")
	frames(32,Vector2.UP)
	check(not f.lure(g,g.hero,"远投") and f.noise==mark and f.goal==goal,"footsteps and skills cannot redirect after lock")
	advance(f.left)
	check(f.phase=="pounce" and f.p==f.start and g.hp==8,"no contact before takeoff")
	advance(f.left)
	check(f.phase=="rest" and f.p.is_equal_approx(goal) and f.hits==0 and g.hp==8,"sidestep avoids the full path")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"normal retreat grants no kill")

func wall():
	if not start(): return
	var corner=g.FIELD.position
	var cut=f.project(g,corner)
	var room=g.FIELD.grow(-f.rules.radius)
	check(cut==cut.clamp(room.position,room.end) and absf((cut-f.start).cross(f.start.direction_to(corner)))<0.001,"diagonal wall clip preserves the pounce axis")
	check(is_equal_approx(f.project(g,f.start).distance_to(f.start),f.rules.overshoot),"sound on the hound still gives a finite pounce")
	var sound=Vector2(g.FIELD.position.x,g.hero.y)
	var goal=f.project(g,sound)
	check(f.lure(g,sound,"远投") and f.skill and f.method=="远投","skill replaces footsteps")
	frames(35,Vector2.UP)
	check(f.noise==sound and f.method=="远投","skill survives another full stride")
	advance(f.left)
	check(f.wall and f.goal.is_equal_approx(goal) and is_equal_approx(goal.x,g.FIELD.position.x+f.rules.radius),"wall clips the predicted overshoot at body radius")
	advance(f.left)
	advance(f.left)
	check(f.phase=="stun" and f.p.is_equal_approx(goal) and f.hits==0 and g.hp==8,"wall stun instead of ordinary rest")
	check(not f.lure(g,g.hero,"聚风"),"stunned hound ignores lures")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"stun also ends without kill credit")

func collision(offset):
	if not start(): return
	advance(f.left)
	var normal=f.start.direction_to(f.goal).orthogonal()
	g.hero=f.start.lerp(f.goal,0.5)+normal*offset
	advance(f.left)
	for i in 45:
		if f.phase!="pounce": break
		g.invul=0
		advance(DT)
	var expected=1 if offset<=g.PLAYER_RADIUS+f.rules.radius else 0
	check(f.phase=="rest" and f.hits==expected and g.hp==8-expected,"one touch through tangent, none one pixel beyond")

func dash():
	if not start(): return
	advance(f.left)
	advance(f.left)
	advance(f.left*0.6)
	var dir=g.hero.direction_to(f.start)
	g.walking=dir
	g.do_dash()
	g.invul=0
	frames(8,dir)
	check(f.hit and f.hits==0 and g.hp==8 and (g.hero-f.p).dot(dir)>0,"dash crosses the hound without invulnerability")
	frames(6)
	check(f.phase=="rest" and g.hp==8,"no delayed damage after crossing")

func cleanup():
	for phase in ["listen","lock","pounce"]:
		if not start(): return
		for i in 2:
			if f.phase==phase: break
			advance(f.left)
		check(f.phase==phase,"interrupt "+phase)
		g.damage(f.foe,f.foe.hp+1,false,g.CROW)
		advance(0.6)
		check(f.phase=="idle" and f.foe==null and g.kills==1 and g.hp==8,"death cancels the pounce once")
	if not start(): return
	f.lure(g,g.FIELD.position,"聚风")
	advance(f.left)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and not f.skill and not f.wall,"retry clears old skill and lock")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	check(f.phase=="listen" and f.noise==g.hero and f.steps==0,"fresh trail after retry")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.noise==Vector2.ZERO,"camp discards the current sound")
	g.launch_wave()
	check(g.wave==2 and not f.active and f.index==0 and f.foe==null and not f.lure(g,g.hero,"聚风"),"no listener in act three")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.silent
	footsteps()
	lock_and_evade()
	wall()
	collision(0)
	collision(f.rules.radius+g.PLAYER_RADIUS)
	collision(f.rules.radius+g.PLAYER_RADIUS+1)
	dash()
	cleanup()
	print("silent hall failures: ",errors)
	quit(1 if errors else 0)
