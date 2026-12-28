extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=0
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.elapsed=f.rules.events[0][0]-DT*0.5
	frames(1)
	check(f.active and f.phase=="track" and not f.routed,"new mirror")
	check(not f.can_route(g,g.WIND,g.wind_center()) and not f.route(g,g.THROW,f.pivot,g.FOX),"no route while tracking")
	wait_for("lock")

func wait_for(state):
	for i in 150:
		if f.phase==state: return true
		g.step(DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func target(at):
	var e=g.spawn(0,at)
	e.hp=500
	e.maxhp=e.hp
	e.speed=0
	return e

func gates():
	setup()
	check(not f.can_route(g,g.FUSE,f.pivot),"only two main actions redirect")
	g.free_build.active=false
	check(not f.can_route(g,g.THROW,f.pivot),"legacy hunts retain ordinary mirror")
	g.free_build.active=true
	g.hero=f.pivot+Vector2.DOWN*(g.WIND_REACH+1)
	g.aim=Vector2.UP
	check(not f.can_route(g,g.WIND,g.wind_center()),"nearby gather point alone is insufficient")
	g.hero.y-=1
	check(f.can_route(g,g.WIND,g.wind_center()),"wind includes exact hunter boundary")
	var edge=f.a+Vector2.UP*f.rules.route.reach
	g.hero=edge+Vector2.UP*25
	check(not f.can_route(g,g.THROW,edge+Vector2.UP) and f.can_route(g,g.THROW,edge),"throw checks finite mirror endpoint")
	g.hero=g.CENTER
	var landing=g.hero+Vector2.RIGHT*220
	check(f.can_route(g,g.THROW,landing),"crossing accepts distant landing")
	if not wait_for("fly"): return
	frames(3)
	check(f.route(g,g.THROW,landing,g.FOX) and f.via==landing and f.route_card==g.THROW,"inbound arrow can turn")
	check(not f.route(g,g.WIND,g.wind_center(),g.CROW) and not f.dash(g,g.hero,landing),"one claim per shot")
	if not wait_for("rest"): return
	check(f.passed and f.captures==1 and f.counters==1 and f.owner==g.FOX,"one reflected shot")
	if not wait_for("idle"): return
	check(not f.routed and not f.passed and f.route_card<0 and f.route_hits==0,"route cleared at retirement")

func piercing():
	setup()
	var r=f.rules.route
	g.hero=f.pivot+Vector2.DOWN*130
	g.aim=Vector2.DOWN
	var via=g.wind_center()
	var archer=f.foe
	check(f.route(g,g.WIND,via,g.CROW) and f.routed and f.claimed and f.end==f.source,"lock stores route")
	key(KEY_Q)
	g.hero=g.CENTER
	if not wait_for("return"): return
	check(f.via==via and f.owner==g.CROW and f.route_card==g.WIND and g.glint.forming,"fixed gather point plus mirror follow-up")
	var first=target(f.pivot.lerp(via,0.4))
	var joint=target(via)
	g.chill(joint,3)
	var row=[]
	for i in range(6,0,-1): row.push_front(target(via.lerp(f.source,i/7.0)))
	var outside=target(via+Vector2.RIGHT*110)
	# Isolate arrow contacts from enemy movement and auto-attacks.
	for i in 80:
		if f.phase!="return": break
		g.elapsed+=DT
		f.tick(g,DT)
	check(f.phase=="rest" and f.passed and f.route_hits==r.limit,"bounded two-leg piercing")
	check(first.maxhp-first.hp==r.damage and joint.ice<=0 and joint.maxhp-joint.hp==r.damage+r.shatter,"frozen joint hit and shattered once")
	for i in row.size():
		check(row[i].maxhp-row[i].hp==(r.damage if i<r.limit-2 else 0),"shared cap across both legs")
	check(outside.hp==outside.maxhp and archer.maxhp-archer.hp==f.rules.backlash,"separate archer hit and no splash")
	check(g.current()==g.FOX and g.dealt[g.FOX]==0 and g.dealt[g.CROW]==r.limit*r.damage+r.shatter+f.rules.backlash,"caster owns every hit after swap")
	check(g.bond.count==0 and g.glint.uses==0,"no weapon callbacks")

func degenerate(first):
	setup()
	g.hero=f.pivot+Vector2.RIGHT*90
	var point=f.pivot if first else f.source
	check(f.route(g,g.THROW,point,g.FOX),"accept zero-length leg")
	if not wait_for("return"): return
	check(f.passed==first,"skip only a zero-length first leg")
	var victim=target(f.pivot.lerp(f.source,0.5))
	if not wait_for("rest"): return
	check(f.p.is_finite() and f.p.is_equal_approx(f.source) and f.passed,"zero-length leg reaches archer")
	check(f.route_hits==1 and victim.maxhp-victim.hp==f.rules.route.damage,"remaining leg still hits")

func ordinary():
	setup()
	check(f.dash(g,g.hero,g.hero+Vector2.RIGHT*150) and not f.route(g,g.THROW,f.pivot,g.FOX),"ordinary dash retains claim")
	if not wait_for("return"): return
	var victim=target(f.pivot.lerp(f.source,0.5))
	if not wait_for("rest"): return
	check(not f.routed and victim.hp==victim.maxhp and g.glint.ready,"ordinary return arms mirror without piercing")
	setup()
	if not wait_for("fly"): return
	for i in 120:
		if f.reflected: break
		g.step(DT)
	check(f.reflected and f.phase=="fly" and not f.route(g,g.THROW,f.pivot,g.FOX),"outgoing leg too late")

func reinforcements():
	setup()
	check(f.reinforce(g)==0,"no escort before release")
	if not wait_for("fly"): return
	var old=g.hero
	g.hero=f.source+Vector2.RIGHT*150
	check(f.reinforce(g)==0 and not f.escorted,"no close spawns")
	g.hero=old
	g.spawn_pack()
	check(f.escorted and g.enemies.size()==3,"one pair joins an incoming arrow")
	check(g.next_spawn>g.elapsed+1.6,"two ordinary reinforcement slots consumed")
	check(f.reinforce(g)==0,"no repeat escort")
	for e in g.enemies:
		if e!=f.foe: check(e.has("reed_escort") and e.p.distance_to(g.hero)>=f.rules.escort.safe_distance,"safe escort placement")

func cleanup():
	setup()
	check(f.route(g,g.WIND,g.wind_center(),g.CROW),"claim during warning")
	g.chill(f.foe,3)
	frames(1)
	check(f.phase=="rest" and not f.claimed and not f.routed and f.route_card<0 and f.counters==0,"freeze before release cancels route")
	setup()
	if not wait_for("fly"): return
	check(f.route(g,g.WIND,g.wind_center(),g.CROW),"claim during flight")
	g.damage(f.foe,999,false,g.FOX)
	if not wait_for("rest"): return
	check(f.foe==null and f.p==f.source and f.passed and f.counters==1 and g.kills==1,"released arrow completes route after archer death")
	setup()
	check(f.route(g,g.WIND,g.wind_center(),g.CROW),"claim before wave transition")
	if not wait_for("return"): return
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and not f.routed and not f.passed and f.route_hits==0 and f.route_card<0,"next act clears active route")
	check(not f.route(g,g.THROW,f.pivot,g.FOX) and not g.glint.active,"no inactive claims")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.reed
	gates()
	piercing()
	degenerate(true)
	degenerate(false)
	ordinary()
	reinforcements()
	cleanup()
	print("reed route failures: ",errors)
	quit(1 if errors else 0)
