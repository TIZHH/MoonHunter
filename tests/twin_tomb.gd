extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.camp_action("free_road",8-g.free_build.rules.roads[0].size())
	check(g.tomb_selected and g.free_build.roads[0]==8 and g.free_road_name()=="双生冢","reverse route selection")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	check(g.deck.is_empty() and g.other_deck.is_empty() and f.active and not g.resin.active and not g.glade.active,"bare opening in tomb alone")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0,"no early spawn")

func start():
	setup()
	frames(1)
	var ready=f.phase=="pair" and f.index==1 and null not in f.members
	check(ready,"first pair enters together")
	if not ready: return false
	for i in 2:
		var e=f.members[i]
		check(e.tomb_slot==i and e.hp==e.maxhp and not e.get("tomb_copy",false),"healthy original in each slot")
	check(f.members[0].p.x>g.hero.x and f.members[1].p.x>g.hero.x,"both enter from the right")
	return true

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func kill(e):
	g.damage(e,e.hp+1,false,g.CROW)

func first_down(slot):
	var e=f.members[slot]
	var at=e.p
	kill(e)
	check(f.phase=="down" and f.down_slot==slot and f.ghost==at and f.members[slot]==null,"first death leaves one ghost")
	check(f.left==f.rules.window and g.kills==1 and not g.soul.pending,"one normal kill opens the full window")

func double_kill():
	if not start(): return
	first_down(1)
	advance(f.left-DT)
	var last=f.members[0]
	check(f.phase=="down" and not f.revived,"last frame remains available")
	kill(last)
	check(f.clears==1 and f.phase=="idle" and f.members==[null,null],"pair cleared before timeout")
	check(g.kills==2 and g.final_hits[g.CROW]==2 and g.soul.pending,"two original kills queue one sweep")
	g.damage(last,1,false,g.CROW)
	frames(1)
	check(not g.soul.pending and f.clears==1 and g.kills==2,"resolve once at end of frame")
	advance(f.rules.window)
	check(f.phase=="idle" and f.members==[null,null],"no delayed revival after a clear")

func cascade():
	if not start(): return
	check(g.growth.take(g.CROW,1),"equip frozen death blast")
	var frozen=f.members[0]
	var other=f.members[1]
	frozen.ice=1.0
	other.p=frozen.p+Vector2.DOWN*55
	other.hp=1
	kill(frozen)
	check(other.hp<=0 and g.kills==2,"an original's death blast can finish its partner")
	check(f.phase=="idle" and f.clears==1 and g.soul.pending,"nested damage still queues a single sweep")
	frames(1)
	check(not g.soul.pending and f.clears==1,"nested sweep paid once")

func revival(copy_first):
	if not start(): return
	first_down(0)
	g.hero=f.ghost
	var survivor=f.members[1]
	advance(f.left)
	var revived=f.members[0]
	check(f.phase=="spent" and f.revived and revived!=null and is_same(survivor,f.members[1]),"single replacement at timeout")
	if revived==null: return
	check(revived.get("tomb_copy",false) and revived.tomb_slot==0 and revived.hp>0 and revived.hp<revived.maxhp,"wounded copy replaces only the first slot")
	check(revived.p.distance_to(g.hero)>=f.rules.safe-0.001 and revived.contact_after>g.elapsed,"revival cannot spawn on the hunter")
	if not copy_first: kill(survivor)
	# Frozen originals can burst. Give the copy a nearby witness to detect a spurious burst.
	check(g.growth.take(g.CROW,1),"equip frozen death blast")
	var witness=g.spawn(0,revived.p+Vector2.LEFT*38)
	var before=witness.hp
	var score=g.kills
	var drops=g.drops.size()
	revived.ice=1.0
	kill(revived)
	check(g.kills==score and g.final_hits[g.CROW]==score and g.drops.size()==drops,"copy grants no extra credit or drop")
	check(witness.hp==before,"copy cannot trigger frozen death growth")
	if copy_first:
		advance(f.rules.window+DT)
		check(f.phase=="spent" and f.members[0]==null and is_same(survivor,f.members[1]),"no second revival")
		kill(survivor)
	check(f.phase=="idle" and f.clears==0 and g.kills==2 and not g.soul.pending,"spent pair ends without a sweep in either kill order")

func schedules():
	if not start(): return
	var original=f.members.duplicate()
	advance(f.rules.events[1]-g.elapsed+DT)
	check(f.index==2 and f.phase=="pair" and is_same(f.members[0],original[0]) and is_same(f.members[1],original[1]),"next group skipped while originals live")
	kill(original[0])
	kill(original[1])
	frames(1)
	check(f.phase=="idle" and f.index==2,"no catch-up group after late clear")
	advance(f.rules.events[2]-g.elapsed+DT)
	check(f.index==3 and f.phase=="pair" and not f.revived and f.clears==1,"third group arrives independently")
	setup()
	for i in g.MOB_LIMIT-1: g.spawn(0,g.FIELD.position)
	advance(DT)
	check(f.index==1 and f.phase=="idle" and f.members==[null,null] and g.enemies.size()==g.MOB_LIMIT-1,"never spawn a partial pair")

func cleared():
	check(f.phase=="idle" and f.index==0 and f.members==[null,null] and f.down_slot==-1,"release all tomb references")
	check(f.ghost==Vector2.ZERO and f.left==0 and not f.revived and f.clears==0 and not g.soul.pending,"clear window and queued sweep")

func cleanup():
	if not start(): return
	first_down(0)
	g.start_wave()
	cleared()
	check(f.active,"retry keeps route")
	advance(f.rules.events[0]+DT)
	if f.phase!="pair":
		check(false,"new pair after retry")
		return
	kill(f.members[0])
	kill(f.members[1])
	check(g.soul.pending,"sweep queued before leaving")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	cleared()
	g.launch_wave()
	check(g.wave==1 and not f.active,"no tomb in act two")
	cleared()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.tomb
	double_kill()
	cascade()
	revival(true)
	revival(false)
	schedules()
	cleanup()
	print("twin tomb failures: ",errors)
	quit(1 if errors else 0)
