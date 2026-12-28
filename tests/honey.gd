extends "res://tests/ferry_play.gd"

func setup(sub):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=6
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	check(f.active and not g.twin.active and not g.reed.active and g.stage.id==0,"flower valley alone")
	g.elapsed=f.rules.events[0]-DT*1.5
	frames(1)
	check(f.phase=="idle" and f.foe==null,"no early pollen")
	frames(1)
	check(f.phase=="warn" and f.foe.beekeeper and f.marked(),"first pollen warning")

func mob(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func advance(seconds=DT):
	g.elapsed+=seconds
	f.tick(g,seconds)

func reach(state):
	for i in 240:
		if f.phase==state: return true
		advance()
	check(false,"expected "+state+", got "+f.phase)
	return false

func evade(move):
	setup(g.CROW)
	if not reach("chase"): return
	check(f.marked() and not f.armed,"transfer window opens before body interception")
	if not reach("lock"): return
	var end=f.end
	check(not f.marked() and not f.transfer(g,f.foe,g.CROW) and not f.gust(g,f.p,g.WIND_REACH,g.CROW),"locking ends transfers and gusts")
	if move: g.hero+=Vector2.DOWN*120
	advance(f.left-DT)
	check(f.phase=="lock" and f.end==end and g.hp==8,"last warning frame keeps locked direction")
	if not reach("rest"): return
	check(f.reason==("miss" if move else "hit") and g.hp==(8 if move else 7),"sidestep after lock or take one hit")
	if not move: check(g.last_hit==f.rules.source,"swarm damage source")
	g.invul=0
	advance()
	check(f.counters==0 and g.hp==(8 if move else 7),"no repeated impact")

func manual(sub):
	setup(sub)
	var victim=mob(g.CENTER+Vector2.DOWN*125)
	var dead=mob(g.CENTER+Vector2.UP*150)
	dead.hp=0
	check(not f.transfer(g,dead,sub),"dead enemy cannot take pollen")
	check(f.transfer(g,victim,sub) and is_same(f.victim,victim) and f.phase=="return","redirect during warning")
	check(not f.transfer(g,f.foe,sub) and not f.gust(g,f.p,g.WIND_REACH,sub),"cannot redirect twice")
	key(KEY_Q)
	victim.p+=Vector2.LEFT*145
	if not reach("rest"): return
	var arrow=g.post_shot.rules[sub]
	var amount=f.rules.damage+arrow.damage
	check(f.reason=="manual" and f.owner==sub and f.hits==1 and f.counters==1,"original reserve follows moving target")
	check(victim.maxhp-victim.hp==amount and g.dealt[sub]==amount and g.bond.count==0,"one blast and one credited bolt")
	if sub==g.CROW: check(victim.frost==arrow.layers,"crow bolt applies frost")
	if sub==g.WOLF: check(victim.burn>0 and victim.fire_owner==sub,"wolf bolt applies fire")
	check(g.hp==8 and g.current()==sub,"switch leaves the hunter safe")

func body():
	setup(g.WOLF)
	if not reach("chase"): return
	var early=mob(f.source+Vector2.LEFT*35)
	for i in 100:
		if f.armed or f.phase!="chase": break
		advance()
	check(f.armed and f.phase=="chase" and early.hp==early.maxhp,"initial travel clears spawn crowd")
	key(KEY_Q)
	var blocker=mob(f.p+f.p.direction_to(g.hero)*55)
	if not reach("rest"): return
	check(f.reason=="body" and f.counters==1 and f.owner==g.CROW,"blocking samples reserve on interception")
	check(blocker.hp<blocker.maxhp and g.hp==8,"chaser absorbs swarm")

func first_contact():
	setup(g.STAG)
	if not reach("dash"): return
	var behind=mob(g.hero+f.dir*65)
	# Both collisions occur in this tick. The later one cannot steal the hit.
	advance(0.35)
	check(g.hp==7 and f.reason=="hit" and behind.hp==behind.maxhp and f.counters==0,"a mob behind the hunter cannot intercept retroactively")

func bait():
	setup(g.FOX)
	var z=g.zone("bait",g.CENTER+Vector2.DOWN*150,6.0)
	z.mask=g.CROW
	z.caught=0
	if not reach("chase"): return
	advance()
	check(f.lured and f.target==z.p,"live decoy takes priority")
	if not reach("rest"): return
	check(f.reason=="bait" and z.caught==1 and f.counters==0 and g.hp==8 and f.hits==0,"bait absorbs without free bolt")

func gust():
	setup(g.WOLF)
	if not reach("chase"): return
	for i in 30: advance()
	var origin=f.p+Vector2.LEFT*g.WIND_REACH
	var caster=f.foe
	check(not f.gust(g,origin+Vector2.LEFT,g.WIND_REACH,g.WOLF),"gust misses by one pixel")
	check(f.gust(g,origin,g.WIND_REACH,g.WOLF),"gust touches swarm at exact radius")
	key(KEY_Q)
	if not reach("rest"): return
	check(f.reason=="gust" and f.owner==g.WOLF and caster.hp<caster.maxhp and caster.burn>0,"gust targets beekeeper")

func lost_target():
	setup(g.WOLF)
	var victim=mob(g.CENTER+Vector2.DOWN*140)
	var row=[]
	for i in range(8,0,-1): row.push_front(mob(victim.p+Vector2.LEFT*i*8))
	check(f.transfer(g,victim,g.WOLF),"pollen applied before lethal hit")
	g.damage(victim,999,false,g.CROW)
	advance()
	check(f.victim==null and f.target==victim.p,"dead target leaves pollen at last point")
	if not reach("rest"): return
	check(f.hits==f.rules.limit and g.hp==8 and g.kills==1,"bounded explosion after target death")
	for i in int(f.rules.limit): check(row[i].maxhp-row[i].hp>=f.rules.damage,"nearest mobs absorb explosion")

func cleanup():
	setup(g.FOX)
	if not reach("chase"): return
	g.damage(f.foe,999,false,g.CROW)
	check(f.foe==null and f.phase=="chase","beekeeper death does not erase released bees")
	if not reach("rest"): return
	check(g.hp==7 and g.kills==1,"loose swarm still resolves")
	if not reach("idle"): return
	g.elapsed=f.rules.events[1]-DT*0.5
	advance()
	check(f.phase=="warn" and f.owner<0 and f.foe!=null,"fresh second warning")
	check(f.transfer(g,f.foe,g.FOX),"beekeeper can receive pollen")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.victim==null and f.foe==null and f.counters==0,"new stage clears return")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.honey
	evade(false)
	evade(true)
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: manual(sub)
	body()
	first_contact()
	bait()
	gust()
	lost_target()
	cleanup()
	print("honey failures: ",errors)
	quit(1 if errors else 0)
