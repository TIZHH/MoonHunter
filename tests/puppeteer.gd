extends "res://tests/ferry_play.gd"

func setup(full=false,fox=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX if fox else g.WOLF]
	var build=g.free_build
	build.advance()
	g.wave=build.stage
	build.roads[1]=3
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	build.picks=build.rules.rewards[1].size()
	check(f.active and not g.twin.active and not g.sail.active and g.stage.id==0,"plain second road")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0,"no early formation")
	if full: return
	frames(1)
	check(f.phase=="bind" and f.index==1 and f.guards.size()==3 and f.foe.puppeteer,"full formation")
	for i in 3:
		var e=f.guards[i]
		check(e.paper_guard and e.p==g.hero+f.dir*f.rules.distances[i],"front guard "+str(i))

func released(group):
	check(f.phase=="idle" and f.foe==null and f.guards.is_empty(),"no references retained")
	for e in group:
		check(not e.has("paper_guard") and not e.has("puppeteer"),"released formation flags")

func guard_death():
	setup()
	var group=f.guards+[f.foe]
	var first=group[0]
	g.chill(first,2)
	g.damage(first,first.hp,true,g.CROW)
	g.damage(first,999,false,g.WOLF)
	check(first.hp==1 and g.kills==0 and f.phase=="bind","two layers still protect against lethal and indirect damage")
	check(g.dealt[g.CROW]==first.maxhp-1 and g.dealt[g.WOLF]==0,"no damage credit below one HP")
	g.chill(first,1)
	check(first.ice>0 and f.phase=="bind","freezing a guard alone does not break the formation")
	g.damage(first,1,false,g.WOLF)
	check(f.phase=="stun" and f.counters==1 and f.owner==g.WOLF and g.kills==1,"frozen kill credited to finisher")
	for e in group.slice(1): check(e.weak>0,"surviving group weakened")
	g.damage(group[1],999,false,g.CROW)
	g.chill(group[3],3)
	check(g.kills==2 and f.counters==1 and f.owner==g.WOLF,"no more protection or second counter during stun")
	frames(ceili(f.left/DT)+1)
	released(group)
	check(group[2] in g.enemies and group[3] in g.enemies and g.kills==2,"survivors stay in play")

func shatter():
	setup(false,true)
	var first=f.guards[0]
	g.chill(first,3)
	key(KEY_Q)
	g.hit(first,1,g.FOX)
	frames(1)
	g.damage(first,999,false,g.FOX)
	check(first.ice<=0 and first.hp==1 and f.phase=="bind","a surviving shatter only bypasses protection on its own frame")
	var last=f.guards[2]
	g.chill(last,3)
	g.hit(last,999,g.FOX)
	check(last.ice==0 and last.hp<=0 and f.owner==g.FOX and f.counters==1,"same-frame lethal shatter breaks the strings")

func master():
	setup()
	var mage=f.foe
	g.chill(mage,2)
	check(f.phase=="bind","partial frost on master")
	g.chill(mage,1)
	check(mage.ice>0 and f.phase=="stun" and f.owner==g.CROW and g.kills==0,"master freeze without a kill")
	setup()
	var guard=f.guards[0]
	g.damage(f.foe,999,false,g.WOLF)
	check(f.phase=="stun" and f.owner==g.WOLF and guard.weak>0 and g.kills==1,"master death without frost")
	g.damage(guard,999,false,g.CROW)
	check(g.kills==2 and f.counters==1,"master death ends protection immediately")

func timeout():
	setup()
	var group=f.guards+[f.foe]
	g.chill(group[0],3)
	frames(95)
	check(group[0].ice<=0 and group[0].immune>0,"thaw before freeze immunity expires")
	g.damage(group[0],999,false,g.CROW)
	g.damage(group[1],group[1].hp-2,false,g.CROW)
	frames(ceili(f.left/DT-0.00001)-1)
	check(f.phase=="bind" and group[0].hp==1,"protection returns after thaw through final frame")
	frames(2)
	released(group)
	check(group[0].hp==group[0].maxhp*f.rules.revive and group[1].hp==2,"only one-HP survivors mend")
	check(g.enemies.size()==4 and f.counters==0 and g.kills==0,"timeout releases four ordinary enemies")
	check(group[0].p.distance_to(g.hero)<f.rules.distances[0] and group[3].k==2,"ordinary pursuit resumes and shooter keeps its role")
	g.damage(group[0],999,false,g.WOLF)
	check(g.kills==1 and f.counters==0,"ordinary guard can die after release")

func capacity_and_reset():
	setup(true)
	for i in g.MOB_LIMIT-3: g.spawn(0,g.FIELD.position)
	g.elapsed=f.rules.events[0]
	f.tick(g,DT)
	check(f.index==1 and f.phase=="idle" and g.enemies.size()==g.MOB_LIMIT-3,"no partial formation at capacity")
	g.enemies.pop_back()
	f.tick(g,DT)
	check(f.phase=="idle","skipped event is not retried every frame")
	g.elapsed=f.rules.events[1]
	f.tick(g,DT)
	check(f.index==2 and f.phase=="bind" and g.enemies.size()==g.MOB_LIMIT,"exactly four free slots")
	var group=f.guards+[f.foe]
	g.finish_wave()
	g.launch_wave()
	released(group)
	check(not f.active and f.index==0 and f.owner<0 and f.counters==0,"wave clears formation")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.puppet
	guard_death()
	shatter()
	master()
	timeout()
	capacity_and_reset()
	print("puppeteer failures: ",errors)
	quit(1 if errors else 0)
