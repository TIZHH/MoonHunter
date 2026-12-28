extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 3: build.advance()
	g.wave=build.stage
	build.roads[3]=5
	g.launch_wave()
	build.picks=build.rules.rewards[3].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.guard.active and not g.wire.active and g.stage.id==0,"quarry only")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0,"no early stone")
	frames(1)
	check(f.phase=="track" and f.index==1 and f.foe!=null and f.foe.quarry,"first golem")
	return f.foe

# The quarry clock alone keeps the test targets still and prevents contact damage.
func reach(state,clear_invul=false):
	for i in 240:
		if f.phase==state: return true
		if clear_invul: g.invul=0
		g.elapsed+=DT
		f.tick(g,DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func dummy(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	return e

func shot(point):
	return {"p":point,"v":Vector2.LEFT*180,"mask":-1,"t":1.0}

func shelter():
	setup()
	var span=Vector2.RIGHT*(f.radius+12)
	var edge=f.p+Vector2.DOWN*f.radius
	var friendly=shot(f.p)
	friendly.mask=g.CROW
	var special=shot(f.p)
	special.gold_tail=true
	var spent=shot(f.p)
	spent.t=0.0
	check(not f.block(g,friendly,f.p) and not f.block(g,special,f.p) and not f.block(g,spent,f.p),"only live ordinary enemy shots")
	check(not f.block(g,shot(edge+span+Vector2.DOWN),edge-span+Vector2.DOWN),"one pixel beyond stone")
	g.projectile(edge-span,span*2/DT)
	var bullet=g.shots.back()
	g.update_shots(DT)
	check(bullet.t<=0 and g.shots.is_empty() and f.blocked==1,"tangent swept bullet removed by combat")
	for phase in ["lock","roll","cover"]:
		if not reach(phase,true): return
		check(f.block(g,shot(f.p),f.p),"stone shields during "+phase)
	check(f.blocked==4 and g.hp==7,"one roll hit even without hurt immunity")
	var site=f.p
	if not reach("idle",true): return
	check(g.hp==7 and not f.block(g,shot(site),site),"cover does not hurt or block after dismissal")

func decoy():
	setup()
	var bait=g.zone("bait",g.hero+Vector2.UP*145,2.0)
	if not reach("lock"): return
	var path=f.dir
	check(path.is_equal_approx(f.source.direction_to(bait.p)),"bait wins tracking")
	g.zones.clear()
	if not reach("cover"): return
	check(f.dir.is_equal_approx(path) and g.hp==8,"locked aim survives decoy loss")

func roll_back():
	var golem=setup()
	if not reach("lock"): return
	g.hero+=Vector2.DOWN*100
	if not reach("cover"): return
	var row=[]
	for i in range(8,0,-1): row.append(dummy(f.p.lerp(f.source,i/9.0)))
	var side=dummy(f.p.lerp(f.source,0.5)+Vector2.UP*100)
	check(not f.cast(g,g.BAIT,f.p,g.CROW),"unrelated card")
	g.hero=f.p+Vector2.RIGHT*(g.WIND_REACH+1)
	check(not f.cast(g,g.WIND,g.hero,g.CROW),"outside wind radius")
	g.hero.x-=1
	check(f.cast(g,g.WIND,g.hero,g.CROW) and f.phase=="return","wind at exact reach")
	key(KEY_Q)
	check(not f.cast(g,g.THROW,f.p,g.FOX) and f.counters==1,"cannot turn twice")
	check(f.block(g,shot(f.p),f.p),"returning stone is still cover")
	if not reach("rest"): return
	var count=0
	for e in row:
		if e.hp==e.maxhp: continue
		count+=1
		check(e.maxhp-e.hp==f.rules.damage,"each victim struck once")
	check(count==f.rules.limit and f.hits==count and side.hp==side.maxhp,"bounded return sweep")
	check(row.front().hp==row.front().maxhp and row.back().hp<row.back().maxhp,"travel order wins over spawn order")
	check(golem.maxhp-golem.hp==f.rules.crush and golem.weak>0,"golem hit separately before weakness")
	check(g.current()==g.FOX and f.owner==g.CROW and g.dealt[g.CROW]==f.rules.crush+count*f.rules.damage and g.dealt[g.FOX]==0,"credit survives switch")
	check(g.hp==8 and g.kills==0,"sidestep then safe return")
	if not reach("idle"): return
	check(f.foe==null and not golem.has("quarry") and g.kills==0,"surviving golem retires without kill credit")

func freeze():
	var golem=setup()
	g.chill(golem,2)
	check(f.phase=="track" and f.counters==0,"two frost layers do not turn stone")
	g.chill(golem,1)
	check(f.phase=="return" and f.owner==g.CROW and f.counters==1,"freeze before release")
	if not reach("rest"): return
	check(golem.hp==golem.maxhp-f.rules.crush and g.hp==8,"short return hits once")
	g.damage(golem,999,false,g.FOX)
	check(f.phase=="idle" and not f.notice.contains("易伤") and g.final_hits[g.FOX]==1,"follow-up retires weak target")
	golem=setup()
	golem.hp=f.rules.crush
	g.chill(golem,3)
	if not reach("idle"): return
	check(f.foe==null and f.counters==1 and g.kills==1 and g.final_hits[g.CROW]==1,"lethal crush retires exactly once")

func deaths():
	var golem=setup()
	if not reach("lock"): return
	g.damage(golem,999,false,g.FOX)
	check(f.phase=="idle" and f.foe==null and not f.cast(g,g.WIND,f.p,g.CROW),"early kill cancels launch")
	frames(150)
	check(g.hp==8 and g.kills==1 and f.counters==0,"no ghost impact")
	g.elapsed=f.rules.events[1]-DT*0.5
	frames(1)
	check(f.index==2 and f.foe!=null and not is_same(golem,f.foe),"new golem")
	if not reach("roll"): return
	g.damage(f.foe,999,false,g.FOX)
	check(f.phase=="roll" and f.block(g,shot(f.p),f.p),"released stone persists after kill")
	var at=f.p+Vector2.DOWN*f.rules.throw_radius
	check(not f.cast(g,g.THROW,at+Vector2.DOWN,g.FOX) and f.cast(g,g.THROW,at,g.FOX),"throw radius boundary after kill")
	if not reach("idle"): return
	check(g.kills==2 and f.counters==1 and g.hp==8,"no duplicate caster reward")
	g.elapsed=f.rules.events[2]-DT*0.5
	frames(1)
	check(f.index==3 and f.phase=="track" and f.owner<0 and f.hits==0,"third launch starts fresh")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.counters==0 and f.blocked==0 and f.notice_left==0,"boss clears quarry")
	check(not f.block(g,shot(f.p),f.p) and not f.cast(g,g.THROW,f.p,g.CROW),"inactive stone")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.quarry
	shelter()
	decoy()
	roll_back()
	freeze()
	deaths()
	print("quarry failures: ",errors)
	quit(1 if errors else 0)
