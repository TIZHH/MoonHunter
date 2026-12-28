extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",7-g.free_build.rules.roads[1].size())
	check(g.free_build.roads[1]==7 and g.shoal_selected,"reverse from reed reaches the shoal")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	check(f.active and not g.reed.active and not g.honey.active and g.stage.id==0,"only the shoal is enabled")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.index==0 and f.phase=="idle" and f.fish.is_empty(),"no early ripples")

func start():
	setup()
	frames(1)
	var ready=f.phase=="stalk" and f.index==1 and f.fish.size()==2
	check(ready and f.fish.all(func(fish):return fish.hidden),"two concealed fish at first warning")
	check(g.enemies.is_empty() and g.nearest(g.hero)==null,"hidden fish do not attract automatic attacks")
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func surface():
	if not start(): return
	var first=f.fish.front()
	var second=f.fish.back()
	var origin=first.p
	var distance=second.p.distance_to(g.hero)
	var state=g.encounter_rng.state
	check(f.reveal(g,first,-1)==null and f.reveal(g,first.duplicate(),g.CROW)==null,"invalid owner or copied ripple cannot claim a fish")
	var e=f.reveal(g,first,g.CROW)
	check(e!=null and e.get("finfish",false) and e.p==origin and e.k==0,"early reveal produces a normal enemy on the ripple")
	if e==null: return
	check(e.hp==f.rules.hp and e.r==f.rules.body_radius and g.encounter_rng.state==state,"surfacing uses fish stats without changing future spawn rolls")
	check(not first.hidden and second.hidden and is_same(g.nearest(g.hero),e),"only the exposed fish becomes targetable")
	check(e.weak>0 and e.get("bound_until",0)>g.elapsed,"exposed fish is vulnerable and briefly stunned")
	check(f.reveal(g,first,g.CROW)==null and g.enemies.size()==1,"one body per ripple")
	advance(f.left)
	check(f.phase=="lock" and second.hidden,"remaining ambusher still locks on")
	check(second.p.distance_to(g.hero)<distance and first.p==origin,"only submerged fish stalk the hunter")
	advance(f.left-DT)
	check(f.reveal(g,second,g.FOX)!=null and f.phase=="idle","last warning frame still permits a reveal")
	advance(f.rules.leap+DT)
	check(g.enemies.size()==2 and g.hp==8 and f.hits==0 and g.kills==0,"no leap or extra spawn after both reveals")
	g.damage(e,999,false,g.CROW)
	check(g.kills==1 and e.hp<=0,"normal kill credit for a surfaced fish")
	g.elapsed=f.rules.events[1]-DT*0.5
	advance(DT)
	check(f.index==2 and f.phase=="stalk" and f.fish.all(func(fish):return fish.hidden),"next ambush starts submerged")
	check(f.reveal(g,first,g.CROW)==null,"a previous ripple cannot reveal a new body")

func partial():
	if not start(): return
	advance(f.left)
	var first=f.fish.front()
	var second=f.fish.back()
	var e=f.reveal(g,first,g.FOX)
	var landing=second.to
	advance(f.left)
	check(f.phase=="leap" and f.reveal(g,second,g.CROW)==null,"late contact cannot cancel the jump")
	advance(f.left)
	check(f.hits==1 and g.hp==7 and g.enemies.size()==2,"one exposed fish leaves one live attack")
	check(e!=null and e.p==first.p and not second.hidden and g.enemies.back().p.is_equal_approx(landing),"only the hidden fish travels to its landing")

func sidestep():
	if not start(): return
	advance(f.left-DT)
	check(f.phase=="stalk" and g.enemies.is_empty(),"whole stalking interval remains hidden")
	advance(f.left)
	var locked=g.hero
	var ends=f.fish.map(func(fish):return fish.to)
	frames(25,Vector2.DOWN)
	check(f.phase=="lock" and f.target==locked and g.hero.y>locked.y+f.rules.width,"ordinary walking leaves the locked line")
	frames(ceili((f.left+f.rules.leap)/DT)+2)
	check(g.hp==8 and f.hits==0 and f.phase=="idle","sidestep avoids both jumps")
	check(g.enemies.size()==2 and g.enemies.all(func(e):return e.get("finfish",false) and e.get("bound_until",0)>g.elapsed),"landed enemies recover before chasing")
	for e in g.enemies: check(e.p in ends,"locked landing does not follow the sidestep")

func edge(offset):
	if not start(): return
	advance(f.left)
	g.hero.y+=f.rules.width+offset
	advance(f.left)
	for i in 40:
		if f.phase!="leap": break
		g.invul=0
		advance(DT)
	var hit=1 if offset==0 else 0
	check(f.phase=="idle" and f.hits==hit and g.hp==8-hit,"both passes share one hit at the tangent, none beyond it")

func bait():
	if not start(): return
	var z=g.zone("bait",g.hero+Vector2.UP*170,4.0)
	z.caught=0
	advance(f.left)
	check(f.phase=="lock" and f.lured and f.target==z.p,"decoy draws the ambush")
	var ends=f.fish.map(func(fish):return fish.to)
	g.zones.clear()
	advance(f.left)
	check(f.fish.map(func(fish):return fish.to)==ends,"losing the decoy does not change locked lanes")
	advance(f.left)
	check(f.hits==0 and g.hp==8,"decoy keeps the hunter clear")

func capacity():
	setup()
	for i in g.MOB_LIMIT: g.spawn(0,g.FIELD.position)
	advance(DT)
	check(f.index==1 and f.phase=="idle" and f.fish.is_empty(),"full arena skips the event")
	if not start(): return
	for i in g.MOB_LIMIT: g.spawn(0,g.FIELD.position)
	check(f.reveal(g,f.fish.front(),g.CROW)==null and g.enemies.size()==g.MOB_LIMIT,"no extra spawn if the arena fills mid-warning")
	advance(f.left)
	advance(f.left)
	advance(f.left)
	check(f.phase=="idle" and g.enemies.size()==g.MOB_LIMIT,"landing also honors the enemy cap")

func cleanup():
	if not start(): return
	var stale=f.fish.front()
	advance(f.left)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.fish.is_empty(),"retry clears the locked school")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	g.hero=g.FIELD.end
	advance(DT)
	check(f.phase=="stalk" and f.reveal(g,stale,g.CROW)==null,"retry rejects a stale ripple")
	advance(f.left)
	for fish in f.fish:
		check(fish.p==g.bound(fish.p) and fish.to==g.bound(fish.to),"corner lanes stay inside arena")
	advance(f.left)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.fish.is_empty() and f.hits==0 and f.notice_left<=0,"change of act discards an in-flight ambush")
	if not start(): return
	advance(f.left)
	key(KEY_ESCAPE)
	key(KEY_T)
	check(g.mode=="title" and not f.active and f.fish.is_empty(),"leaving via pause releases both ripples")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.shoal
	surface()
	partial()
	sidestep()
	edge(0)
	edge(1)
	bait()
	capacity()
	cleanup()
	print("moon shoal failures: ",errors)
	quit(1 if errors else 0)
