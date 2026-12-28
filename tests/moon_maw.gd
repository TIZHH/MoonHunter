extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.camp_action("free_road",8-g.free_build.rules.roads[3].size())
	check(g.free_build.roads[3]==8 and g.maw_selected,"reverse from wire reaches the den")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.wire.active and not g.well.active and g.stage.id==0,"only the den is active")
	g.elapsed=f.rules.events[0]-DT*1.5
	frames(1)
	check(f.phase=="idle" and f.foe==null and f.index==0,"no early draw")

func start():
	setup()
	frames(1)
	var ready=f.phase=="draw" and f.foe!=null and f.members.size()==3
	check(ready and f.index==1 and f.foe.get("maw_beast",false) and f.foe.p==f.source,"first beast and three pursuers")
	check(f.members.all(func(e):return e.get("maw_food",false) and e.hp>0 and e.k==0),"food consists of real living pursuers")
	return ready

# Keep the released enemies and projectiles still for precise clock checks.
func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func untagged(food):
	return food.all(func(e):return not e.has("maw_food") and not e.has("maw_start") and not e.has("maw_end") and not e.has("maw_slot"))

func spits():
	return g.shots.filter(func(b):return b.get("maw_spit",false))

func meal(count):
	if not start(): return
	var beast=f.foe
	var food=f.members.duplicate()
	var distances=food.map(func(e):return e.p.distance_to(f.source))
	advance(f.left*0.5)
	for i in food.size():
		check(food[i].p.distance_to(f.source)<distances[i],"food moves toward the beast")
	advance(f.left-DT)
	check(f.phase=="draw" and f.eaten==0 and g.shots.is_empty(),"no bites before the deadline")
	var killed=food.size()-count
	for i in killed: g.damage(food[i],999,false,g.CROW)
	var dealt=g.dealt[g.CROW]
	advance(DT)
	check(f.eaten==count and f.members.is_empty() and untagged(food),"only surviving food is consumed")
	check(food.all(func(e):return e.hp<=0),"no consumed body remains alive")
	check(g.kills==killed and g.final_hits[g.CROW]==killed,"swallowing grants no kills")
	if count==0:
		check(f.phase=="recover" and beast.weak>0 and f.rays.is_empty() and spits().is_empty(),"empty meal skips fan and exposes the beast")
	else:
		check(g.dealt[g.CROW]==dealt,"swallowing grants no attack credit")
		var rays=f.rays.duplicate()
		check(f.phase=="lock" and not f.lured and f.p==g.hero and rays.size()==2*count+1,"meal size determines locked fan width")
		var aim=f.source.direction_to(g.hero)
		for i in rays.size():
			var expected=aim.rotated((i-count)*f.rules.spread)*f.rules.speed
			check(rays[i].is_equal_approx(expected),"fan is symmetric around the locked target")
		g.hero+=Vector2.UP*145
		advance(f.left-DT)
		check(f.phase=="lock" and f.rays==rays and g.shots.is_empty(),"sidestep does not rotate or fire the locked fan")
		advance(f.left)
		var fan=spits()
		check(f.phase=="recover" and fan.size()==rays.size(),"one shot per telegraphed ray")
		for i in mini(fan.size(),rays.size()):
			var shot=fan[i]
			check(shot.mask==-1 and shot.p==f.source and shot.v.is_equal_approx(rays[i]),"actual projectile follows warning")
	var fired=spits().size()
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and beast.hp<=0,"surviving beast leaves after recovery")
	check(spits().size()==fired and g.kills==killed,"no second fan or retirement kill")

func release_and_bait():
	if not start(): return
	var released=f.members.front()
	check(f.release(g,released) and not released.has("maw_food") and released.bound_until>g.elapsed,"rescued food gets a short recovery")
	check(not f.release(g,released) and not f.release(g,f.foe),"one release only and never the beast")
	var late=g.spawn(0,f.source+Vector2.LEFT*100)
	var z=g.zone("bait",g.hero+Vector2.DOWN*180,4.0)
	z.caught=0
	advance(f.left)
	check(f.eaten==2 and released.hp>0 and late.hp>0,"neither a rescued nor a late pursuer refills the slot")
	check(f.phase=="lock" and f.lured and f.p==z.p and f.rays.size()==5,"decoy determines the five-shot fan")
	var direction=f.source.direction_to(z.p)
	g.zones.clear()
	advance(f.left)
	check(g.shots.size()==5 and g.shots[2].v.is_equal_approx(direction*f.rules.speed),"bait expiry does not retarget locked shots")

func cancel(locked):
	if not start(): return
	var food=f.members.duplicate()
	if locked: advance(f.left)
	advance(f.left*0.5)
	g.damage(f.foe,9999,false,g.FOX)
	check(f.phase=="idle" and f.foe==null and f.members.is_empty() and f.rays.is_empty(),"beast death cancels draw or lock immediately")
	check(untagged(food) and g.kills==1 and g.final_hits[g.FOX]==1,"only the beast awards a kill")
	if not locked:
		check(food.all(func(e):return e.hp>0 and e.get("bound_until",0)>g.elapsed),"interrupted meal returns living pursuers")
	advance(f.rules.draw+f.rules.lock)
	check(g.shots.is_empty() and g.kills==1,"cancelled attack leaves no delayed volley")
	g.elapsed=f.rules.events[1]-DT*0.5
	advance(DT)
	check(f.index==2 and f.phase=="draw" and f.eaten==0 and f.rays.is_empty() and not f.lured,"next event starts clean")

func capacity():
	setup()
	for i in g.MOB_LIMIT: g.spawn(0,g.CENTER)
	advance(DT)
	check(f.index==1 and f.phase=="idle" and f.foe==null,"no spawn at the mob limit")
	setup()
	for i in g.MOB_LIMIT-1: g.spawn(0,g.hero+Vector2.RIGHT*185)
	advance(DT)
	check(f.phase=="draw" and g.enemies.size()==g.MOB_LIMIT and f.members.size()==3,"one free slot suffices when prey is already present")

func schedule():
	setup()
	for i in f.rules.events.size():
		g.enemies.clear()
		g.shots.clear()
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.index==i+1 and f.phase=="draw" and f.members.size()==3,"each scheduled meal has three slots")
		var room=g.FIELD.grow(-f.rules.radius)
		check(f.source==f.source.clamp(room.position,room.end) and f.members.all(func(e):return e.p==g.bound(e.p)),"corner spawns stay inside the arena")
		advance(f.left)
		advance(f.left)
		advance(f.left)
		check(f.phase=="idle" and spits().size()==7 and g.kills==0,"full meal completes before next event")
	check(f.index==4 and g.elapsed<30.0,"last recovery finishes before camp")

func cleanup():
	if not start(): return
	var beast=f.foe
	var food=f.members.duplicate()
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.foe==null and f.members.is_empty(),"retry drops a pending meal")
	check(untagged(food) and not beast.has("maw_beast"),"old bodies no longer belong to a draw")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	advance(f.left)
	check(f.phase=="lock" and f.rays.size()==7,"retry can lock a fresh volley")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.members.is_empty() and f.rays.is_empty() and f.eaten==0,"keeper act clears the locked fan")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.maw
	for count in [3,2,1,0]: meal(count)
	release_and_bait()
	cancel(false)
	cancel(true)
	capacity()
	schedule()
	cleanup()
	print("moon maw failures: ",errors)
	quit(1 if errors else 0)
