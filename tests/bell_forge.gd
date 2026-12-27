extends "res://tests/ferry_play.gd"

var lanes

func setup(sub,enraged=false,queen=false,bridge=false):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=2 if bridge else 0
	build.roads[2]=2
	build.roads[3]=1
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	if enraged: g.boss.hp=g.boss.maxhp*0.5
	check(not f.active and not g.kiln.active and not g.valve.active,"no live workshop in keeper fight")

func start(sub,enraged=false):
	setup(sub,enraged)
	g.step(DT)
	var n=2 if enraged else 1
	var ok=f.active and lanes.warning and f.targets.size()==n and lanes.rects.size()==n
	check(ok and g.bell_kind==lanes.FORGE and lanes.resonant and not lanes.escaped,"third move locks the keeper lane")
	return ok

func shut(i=0):
	var p=f.targets[i]
	check(f.hit(g,p,p,0,g.pair[1-g.hand]) and f.safe and f.lane==lanes.rects[i],"close the selected gate")
	check(not f.hit(g,f.targets[0],f.targets[0],0,g.current()),"cannot switch gates")

func strike():
	g.tick_bell(g.boss,lanes.windup)
	check(not lanes.warning and g.boss.pattern==3 and g.boss.windup==0,"one resolved keeper pattern")

func uncharged(leave):
	if not start(g.WOLF): return
	shut()
	g.hero=g.FIELD.position if leave else f.lane.get_center()
	var hp=g.boss.hp
	strike()
	var expected=lanes.rules.backlash if leave else 0
	check(g.hp==8 and hp-g.boss.hp==expected and g.dealt[g.current()]==expected,"closed lane protects without awarding an escape")
	check(not f.fired and not f.relay(g) and (g.boss.weak>0)==leave,"only full escape earns original weakness")

func boundary():
	setup(g.FOX)
	g.hero=g.FIELD.end
	g.step(DT)
	if not f.active:
		check(false,"outer lane has a gate")
		return
	var gate=f.targets[0]
	check(not f.relay(g) and not f.can_relay(g),"cannot charge unopened gate")
	var edge=gate+Vector2.LEFT*(f.radius+g.SHOT_RADIUS)
	check(not f.hit(g,edge+Vector2.LEFT,edge+Vector2.LEFT,g.SHOT_RADIUS,g.FOX),"outside swept radius")
	check(f.hit(g,edge,edge,g.SHOT_RADIUS,g.FOX) and f.can_relay(g),"tangent point opens far corner")
	g.hero=f.lane.position-Vector2.RIGHT
	check(not f.can_relay(g) and not f.relay(g),"one pixel into adjacent lane")
	g.hero=f.lane.position
	check(f.can_relay(g) and f.relay(g),"shared edge belongs to next strip")
	check(not f.impact(g) and not f.fired,"early impact rejected")
	check(not lanes.resonant,"keeper outside original lane")
	var hp=g.boss.hp
	strike()
	check(hp-g.boss.hp==f.rules.damage+g.post_shot.rules[g.FOX].damage,"charged gate works without original resonance")

func mob(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func charged(sub):
	if not start(sub): return
	shut()
	g.hero=f.lane.get_center()
	key(KEY_Q)
	check(g.current()==sub and f.partner==sub and f.relay(g) and not f.relay(g),"swap before charging preserves gate partner")
	g.hero=g.FIELD.position
	var pack=[]
	var axis=g.boss.p.direction_to(f.targets[0])
	for i in 7: pack.append(mob(g.boss.p+axis*(15+i*10)))
	var hp=g.boss.hp
	g.tick_bell(g.boss,lanes.windup-DT)
	check(lanes.escaped and lanes.resonant and not f.fired and g.boss.hp==hp,"wait for bell even after leaving")
	g.tick_bell(g.boss,DT)
	var shot=g.post_shot.rules[sub]
	var hit=pack.filter(func(e):return e.hp<e.maxhp)
	check(f.fired and not f.impact(g) and hp-g.boss.hp==f.rules.damage+shot.damage,"no stacking with old backlash")
	check(hit.size()==shot.limit-1 and g.dealt[sub]==f.rules.damage+shot.limit*shot.damage,"keeper occupies one arrow slot")
	check(g.boss.weak==f.rules.weak and g.bond.count==0,"new weakness after indirect damage")
	if sub==g.CROW: check(g.boss.frost==shot.layers,"frost arrow")
	if sub==g.WOLF: check(g.boss.burn>0 and g.boss.fire_owner==sub,"wolf fire ownership")
	var credit=g.dealt[sub]
	g.tick_bell(g.boss,lanes.rules.duration+DT)
	check(g.bell_kind==0 and not f.active and not f.safe and not f.relayed and not f.fired,"afterglow clears gates")
	check(g.dealt[sub]==credit and f.partner==-1,"no repeat damage during cleanup")

func double_fire():
	if not start(g.FOX,true): return
	shut(1)
	var cold=mob(f.lane.get_center())
	var hot=lanes.rects[0].get_center()
	var row=[]
	for i in int(lanes.rules.foe_limit)+2: row.append(mob(hot+Vector2.DOWN*i))
	g.hero=cold.p
	check(f.relay(g),"second gate can be charged")
	g.hero=hot
	var hp=g.boss.hp
	strike()
	check(g.hp==7 and f.fired and hp-g.boss.hp==f.rules.damage+g.post_shot.rules[g.FOX].damage,"other lane hurts despite successful charge")
	check(cold.burn==0 and row.filter(func(e):return e.burn>0).size()==lanes.rules.foe_limit,"only active lane ignites, bounded")
	g.invul=0
	g.tick_bell(g.boss,DT)
	check(g.hp==7,"afterglow never hurts twice")

func cleanup():
	if not start(g.WOLF): return
	shut()
	g.hero=f.lane.get_center()
	f.relay(g)
	g.damage(g.boss,g.boss.hp,false,g.CROW)
	g.step(DT)
	check(g.win and not f.active and not f.relayed and g.dealt[g.WOLF]==0,"death before bell cancels charged return")
	if not start(g.STAG): return
	shut()
	g.hero=f.lane.get_center()
	f.relay(g)
	g.boss.hp=f.rules.damage
	var e=mob(g.boss.p+Vector2.DOWN*60)
	strike()
	check(g.kills==1 and g.final_hits[g.STAG]==1 and e.hp==e.maxhp,"lethal return skips its arrow")
	g.step(DT)
	check(g.win and not f.active and g.bell_kind==0,"boss death clears gate")
	setup(g.CROW,false,false,true)
	g.step(DT)
	check(g.bell_kind==lanes.BRIDGE and g.next_bell()==lanes.FORGE and not f.active,"no forge gates during tide")
	setup(g.CROW,false,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not f.active,"queen never borrows forge")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	lanes=g.bell_lanes
	f=g.bell_forge
	uncharged(false)
	uncharged(true)
	boundary()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: charged(sub)
	double_fire()
	cleanup()
	print("bell forge failures: ",errors)
	quit(1 if errors else 0)
