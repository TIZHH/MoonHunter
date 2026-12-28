extends "res://tests/ferry_play.gd"

func setup(sub):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	g.free_build.roads[0]=5
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	check(f.active and not g.bamboo.active and not g.glade.active and not g.mill.active,"drum ridge only")
	g.elapsed=f.rules.events[0]-DT*1.5
	frames(1)
	check(f.phase=="idle" and not f.steal(g,sub) and not f.cast(g),"no action before the first beat")

func start(sub):
	setup(sub)
	frames(1)
	var ok=f.phase=="raise" and f.foe!=null and f.members.size()==3
	check(ok and f.foe.drummer and f.index==1 and f.owner==-1,"first beat has one drummer and three runners")
	return ok

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func released(team):
	check(f.members.is_empty(),"formation releases all members")
	for e in team:
		check(not e.has("drum_runner") and not e.has("start") and not e.has("end") and not e.has("stopped"),"runner state stripped before normal AI")

func rush():
	if not start(g.FOX): return
	var team=f.members.duplicate()
	advance(f.left-DT)
	check(f.phase=="raise" and g.hp==8,"full raise window")
	advance(DT)
	check(f.phase=="lock" and f.target==g.hero and not f.lured,"fixed target after raise")
	advance(f.left)
	check(f.phase=="rush" and not f.steal(g,g.FOX) and not f.cast(g),"no claiming after the downbeat")
	for i in 45:
		if f.phase!="rush": break
		g.invul=0
		advance(DT)
	check(f.hits==1 and g.hp==7 and f.phase=="flash","converging charges cost one life even without invulnerability")
	released(team)
	check(team.all(func(e):return e.hp>0 and e in g.enemies and e.bound_until>g.elapsed),"living pursuers recover before normal contact")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"drummer retreats without awarding a kill")

func edge(delta):
	if not start(g.CROW): return
	advance(f.left)
	var line=f.members.duplicate()
	line.sort_custom(func(a,b):return a.start.y<b.start.y)
	var center=line[1]
	check(center.start.y==center.end.y and center.start.y==g.hero.y,"central path is horizontal")
	var top=line[0]
	var bottom=line[2]
	g.chill(top,3)
	bottom.bound_until=g.elapsed+3
	g.hero.y+=center.r+g.PLAYER_RADIUS+delta
	advance(f.left)
	advance(f.left*0.4)
	check(top.p==top.start and bottom.p==bottom.start and center.p!=center.start,"frozen and bound runners stay behind")
	advance(f.left)
	check(g.hp==(7 if delta==0 else 8),"swept contact at tangent vs one pixel beyond")
	released(line)

func bait():
	if not start(g.FOX): return
	var z=g.zone("bait",g.CENTER+Vector2.UP*180,4)
	z.caught=0
	advance(f.left)
	check(f.lured and f.target==z.p,"decoy determines lock")
	var team=f.members.duplicate()
	var goals=team.map(func(e):return e.end)
	g.zones.clear()
	advance(f.left)
	check(goals==team.map(func(e):return e.end),"removing bait does not retarget the charge")
	advance(f.left)
	check(g.hp==8 and f.hits==0,"bait pulls the charge away")

func cancel():
	if not start(g.WOLF): return
	advance(f.left)
	var team=f.members.duplicate()
	g.damage(f.foe,999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and f.counters==0 and g.kills==1,"unclaimed drummer kill stops locked beat")
	released(team)
	advance(2.0)
	check(g.hp==8 and g.kills==1 and not f.cast(g),"no delayed strike or free kills")

func stolen(early):
	if not start(g.CROW): return
	var team=f.members.duplicate()
	for e in team:
		e.hp=500
		e.maxhp=500
	var source=f.source
	check(not f.cast(g),"E alone cannot steal the beat")
	if not early:
		advance(f.left)
		advance(f.left-DT)
		check(f.phase=="lock","last lock frame still available")
	check(f.steal(g,g.CROW) and f.owner==g.CROW,"reserve fixed on first contact")
	key(KEY_Q)
	check(g.current()==g.CROW and not f.steal(g,g.FOX) and f.counters==1,"switch cannot steal a second time")
	g.damage(f.foe,999,false,g.FOX)
	check(f.foe==null and f.source==source and f.members.size()==3,"claimed formation survives drummer death")
	check(team.all(func(e):return e.hp==e.maxhp),"claim does not strike until cast or beat")
	if early:
		check(f.cast(g),"E releases early during raise")
	else:
		advance(DT)
	check(f.phase=="flash" and f.counters==1 and not f.cast(g),"exactly one friendly beat")
	var damage=g.drum_beat.rules.masks[g.CROW].damage
	check(team.all(func(e):return e.maxhp-e.hp==damage and e.ice>0),"original reserve freezes all surviving runners")
	check(g.drum_beat.struck==3 and g.drum_beat.targets.is_empty(),"reserve target list returned empty")
	released(team)
	var amount=g.dealt[g.CROW]
	advance(f.left)
	check(amount>0 and g.dealt[g.CROW]==amount and g.hp==8 and g.kills==1,"no second strike or friendly damage on retirement")
	g.elapsed=f.rules.events[1]-DT*0.5
	advance(DT)
	check(f.index==2 and f.phase=="raise" and f.owner<0 and f.hits==0 and not f.cast(g),"second beat does not inherit first claim")

func capacity():
	for slots in [1,2,3]:
		setup(g.FOX)
		for i in g.MOB_LIMIT-slots: g.spawn(0,g.FIELD.position)
		advance(DT)
		check(f.index==1 and g.enemies.size()<=g.MOB_LIMIT,"formation respects enemy capacity")
		if slots==1:
			check(f.phase=="idle" and f.foe==null and f.members.is_empty(),"no lone drummer")
		else:
			check(f.phase=="raise" and f.members.size()==slots-1,"partial formation uses available slots")

func no_survivors():
	if not start(g.STAG): return
	var team=f.members.duplicate()
	f.steal(g,g.STAG)
	for e in team: g.damage(e,999,false,g.CROW)
	check(f.cast(g) and g.drum_beat.struck==0 and g.drum_beat.targets.is_empty(),"empty team cannot start a chain")
	check(f.foe.hp==f.foe.maxhp and g.kills==3 and g.dealt[g.STAG]==0,"no stray hit or repeated kill")
	released(team)

func clear_line():
	if not start(g.FOX): return
	for e in f.members: g.damage(e,999,false,g.CROW)
	check(not f.steal(g,g.FOX),"cannot claim an empty formation")
	advance(DT)
	check(f.phase=="flash" and f.members.is_empty() and f.counters==0 and g.hp==8,"empty formation stops the warning")

func corner():
	setup(g.STAG)
	g.hero=g.FIELD.end
	advance(DT)
	advance(f.left)
	for e in f.members:
		var room=g.FIELD.grow(-e.r)
		check(e.start==e.start.clamp(room.position,room.end),"runner body fits at wall")
		check(e.end.is_equal_approx(g.hero),"overrun stops at far corner")
	advance(f.left)
	advance(f.left)
	check(g.hp==7 and f.hits==1,"whole rush in one tick still hits once")

func cleanup():
	if not start(g.FOX): return
	var team=f.members.duplicate()
	f.steal(g,g.FOX)
	advance(f.left)
	g.start_wave()
	released(team)
	check(f.phase=="idle" and f.active and f.owner<0 and f.counters==0 and f.foe==null and f.index==0,"retry resets claimed beat")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	var drummer=f.foe
	team=f.members.duplicate()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	released(team)
	check(not f.active and f.foe==null and f.notice_left<=0 and not drummer.has("drummer"),"second act clears encounter and tags")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.drum
	rush()
	edge(0)
	edge(1)
	bait()
	cancel()
	stolen(true)
	stolen(false)
	no_survivors()
	clear_line()
	capacity()
	corner()
	cleanup()
	print("drum failures: ",errors)
	quit(1 if errors else 0)
