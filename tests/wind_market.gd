extends "res://tests/ferry_play.gd"

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func start():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",12-g.free_build.rules.roads[1].size())
	check(g.market_selected and g.free_build.roads[1]==12 and g.free_road_name()=="风灯集","reverse from reeds to market")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.attack_cd=INF
	g.next_spawn=INF
	g.invul=0
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.silent.active and not g.reed.active and f.phase=="idle" and f.index==0,"no early bandit or other route")
	frames(1)
	var ready=f.phase=="warn" and f.index==1 and f.foe!=null
	check(ready and f.foe.has("lamp_bandit") and not f.restore(g),"warning before the theft")
	if not ready: return false
	g.enemies.assign([f.foe])
	check(f.lit(f.path[0]) and f.foe.p==f.path[0],"target lamp still shines during warning")
	advance(f.left)
	check(f.phase=="run" and not f.lit(f.path[0]) and f.shadows.size()==2,"one lamp goes out and two ambushes are scheduled")
	return f.phase=="run" and f.shadows.size()==2

func wait_for(i,state):
	for frame in 250:
		if f.phase!="run": break
		if f.shadows[i].phase==state: return true
		advance(DT)
	check(false,"missing shadow "+str(i)+" "+state+" during "+f.phase)
	return false

func ambush():
	if not start(): return
	check(not f.lit(g.hero),"starting position is exposed")
	if not wait_for(0,"eyes") or not wait_for(0,"lock"): return
	var shadow=f.shadows[0]
	check(shadow.target==g.hero and f.hits==0 and g.hp==8,"eyes telegraph before the strike")
	if not wait_for(0,"pounce"): return
	advance(f.rules.pounce)
	check(shadow.hit and f.hits==1 and g.hp==7,"swept strike catches a stationary hunter once")
	g.invul=0
	if not wait_for(1,"spent"): return
	check(f.shadows[1].hit and f.hits==1 and g.hp==7,"both attackers share one damage limit even without invulnerability")
	advance(f.left)
	check(f.phase=="rest" and f.lit(f.path[0]) and not f.restore(g),"lamps return when the runner escapes")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"normal exit gives no kill")

func light_edge():
	for outside in [0,1]:
		if not start(): return
		var lamp=f.lamps[1-f.slot]
		g.hero=lamp+Vector2.LEFT*(f.rules.radius+outside)
		check(f.lit(g.hero)==(outside==0),"light includes its boundary")
		advance(f.rules.turn)
		check(f.leg==1 and f.foe.p.is_equal_approx(f.path[1]),"bandit turns on the corner")
		if not wait_for(0,"spent"): return
		check(f.shadows[0].hit and f.hits==outside and g.hp==8-outside,"actual strike respects the light boundary")
		if outside==0:
			g.hero=f.lamps[f.slot]
			if not wait_for(1,"spent"): return
			check(f.hits==1 and g.hp==7,"a blocked strike does not consume the damage limit")

func dash():
	if not start() or not wait_for(0,"pounce"): return
	var shadow=f.shadows[0]
	advance(f.rules.pounce*0.4)
	g.walking=-shadow.dir
	g.do_dash()
	g.invul=0
	frames(8)
	check(shadow.hit and g.dash>0 and (shadow.p-g.hero).dot(shadow.dir)>0,"dash through the charging shadow")
	if not wait_for(0,"spent"): return
	check(g.hp==8 and f.hits==0,"no delayed damage after crossing without invulnerability")

func sidestep():
	if not start() or not wait_for(0,"lock"): return
	var shadow=f.shadows[0]
	var aim=shadow.target
	g.hero+=shadow.dir.orthogonal()*80
	if not wait_for(0,"spent"): return
	check(shadow.target==aim and not shadow.hit and g.hp==8,"moving across the locked line evades")
	if not start() or not wait_for(0,"lock"): return
	shadow=f.shadows[0]
	g.hero=shadow.target+shadow.dir*70
	check(not f.lit(shadow.target) and f.lit(g.hero),"move into light on the locked overshoot")
	if not wait_for(0,"spent"): return
	check(shadow.hit and f.hits==0 and g.hp==8,"safe at impact even after a dark lock")

func rescue():
	if not start() or not wait_for(0,"pounce"): return
	var lamp=f.path[0]
	check(f.restore(g) and f.phase=="safe" and f.lit(lamp) and f.foe.weak>0 and not f.restore(g),"recover once during a live strike")
	advance(f.left)
	check(f.phase=="idle" and g.hp==8 and f.hits==0,"recovery cancels both attackers")

func cleanup():
	if not start() or not wait_for(0,"pounce"): return
	var lamp=f.path[0]
	g.damage(f.foe,f.foe.hp+1,false,g.CROW)
	advance(0.6)
	check(f.phase=="idle" and f.foe==null and f.lit(lamp) and g.kills==1 and g.hp==8,"bandit death relights and cancels attacks")
	if not start() or not wait_for(0,"lock"): return
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and f.hits==0,"restart clears lock and resets round")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	check(f.index==1 and f.phase=="warn" and f.lit(f.path[0]),"fresh warning after retry")
	advance(f.left)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.phase=="idle" and f.foe==null,"no bandit in camp")
	g.launch_wave()
	check(g.wave==2 and not f.active and f.index==0 and not f.restore(g),"no old lamp in third act")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.market
	ambush()
	light_edge()
	dash()
	sidestep()
	rescue()
	cleanup()
	print("wind market failures: ",errors)
	quit(1 if errors else 0)
