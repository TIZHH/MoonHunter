extends "res://tests/ferry_play.gd"

func setup(form=-1,stag=true):
	g.new_hunt()
	g.pair=[g.STAG if stag else g.FOX,g.CROW]
	if form>=0: check(g.growth.take(g.STAG,form),"learn staff form")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(g.glade.active and g.wave==0 and f.active==stag,"only a stag team can arm grass")

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func approach():
	g.elapsed=g.glade.rules.events[0][0]-DT*0.5
	frames(1)
	check(g.glade.phase=="flank" and g.glade.foe!=null,"natural first pounce")

func wait_for(phase):
	for i in 180:
		if g.glade.phase==phase: return true
		g.step(DT)
	check(false,"expected "+phase+" got "+g.glade.phase)
	return false

func shape(form):
	setup(form)
	var forest=g.glade
	g.cursor=forest.patches[0]
	g.attack(g.STAG,g.hero,g.hero.direction_to(g.cursor),0,1.0,-1,false,true)
	check(f.left>0 and f.form==form and f.source==0,"a real manual swing arms empty grass")
	key(KEY_Q)
	approach()
	if not wait_for("lock"): return
	check(forest.aligned and forest.wire_trip and forest.patch_index==-1,"wire intercepts missed patches")
	var end=forest.end
	var left=f.left
	check(not f.charge(g,1),"cannot refresh a committed wire")
	frames(12)
	check(f.left==left and forest.end==end,"wire clock and path fixed during warning")
	var a=forest.patches[0]
	var b=forest.patches[1]
	var axis=a.direction_to(b)
	var line=target(a+axis*76)
	var off=target(g.CENTER+axis.orthogonal()*100)
	var past=target(b+axis*110)
	var far=target(g.CENTER-axis.orthogonal()*220)
	var hp=forest.foe.hp
	if not wait_for("stun"): return
	check(g.hp==8 and forest.traps==1 and f.counters==1 and f.left==0,"wire spent, hunter protected")
	check(is_equal_approx(hp-forest.foe.hp,f.rules.damage) and forest.foe.weak>0,"panther takes impact before weakness")
	check(line.hp==line.maxhp-f.rules.shock and far.hp==far.maxhp,"line shock has finite reach")
	check((off.hp<off.maxhp)==(form==0),"forks reach off-line enemies only in wide form")
	if form!=0: check((past.hp<past.maxhp)==(form==4),"beam extends beyond grass")
	var hits=[line,off,past].filter(func(e):return e.hp<e.maxhp)
	check(f.hits==hits.size() and g.current()==g.CROW and g.dealt[g.CROW]==0,"reserve stag owns every shock")
	check(is_equal_approx(g.dealt[g.STAG],f.rules.damage+f.hits*f.rules.shock) and g.bond.count==0,"one impact without weapon callbacks")
	check(f.rest>0 and not f.charge(g,1),"no immediate rearming")

func priority(icy):
	setup()
	f.charge(g,0)
	approach()
	if not wait_for("track"): return
	if icy:
		key(KEY_Q)
		key(KEY_E)
		g.attack_cd=INF
	else: frames(16,Vector2.UP)
	if not wait_for("lock"): return
	check(g.glade.patch_index==0 and not g.glade.wire_trip and g.glade.frozen_trip==icy,"natural grass takes priority")
	if not wait_for("stun"): return
	check(g.glade.traps==1 and f.counters==0 and f.left>0,"natural interception preserves charge")

func late():
	setup()
	approach()
	if not wait_for("lock"): return
	var end=g.glade.end
	check(not g.glade.aligned and f.charge(g,1),"charge after a normal lock")
	frames(5)
	check(not g.glade.wire_trip and g.glade.end==end,"late charge cannot redirect")
	if not wait_for("rest"): return
	check(g.hp==7 and f.counters==0 and f.left>0,"original pounce still hits")

func lethal(before):
	setup()
	f.charge(g,0)
	approach()
	if not wait_for("lock"): return
	var group=[]
	for t in [0.05,0.16,0.27,0.73,0.84,0.95]:
		group.append(target(g.glade.patches[0].lerp(g.glade.patches[1],t)))
	if before: g.damage(g.glade.foe,999,false,g.CROW)
	else: g.glade.foe.hp=1
	frames(90)
	check(g.kills==1 and g.glade.foe==null and not g.glade.wire_trip,"death clears the pounce")
	var count=0 if before else int(f.rules.limit)
	check(f.counters==int(not before) and (f.left>0)==before,"only an actual impact spends charge")
	check(f.hits==count and group.filter(func(e):return e.hp<e.maxhp).size()==count,"lethal impact still shocks a bounded group")
	check(g.final_hits[g.STAG]==int(not before) and g.hp==8,"lethal credit and no phantom hit")

func growth_at_lock():
	setup()
	f.charge(g,0)
	approach()
	if not wait_for("lock"): return
	var end=g.glade.end
	g.growth.take(g.STAG,g.growth.FOCUSED)
	frames(6)
	check(f.form==-1 and g.glade.end==end,"committed preview is unchanged by growth")

func lifecycle():
	setup(-1,false)
	check(not f.charge(g,0),"no stag, no charge")
	setup()
	g.glade.index=1
	g.cursor=g.glade.patches[0]
	var far=target(g.cursor+Vector2.RIGHT*350)
	check(g.auto_relay(g.hero,far)==g.hero and g.hero.distance_to(far.p)>g.ARC_REACH,"inactive grass is not an automatic relay")
	g.attack(g.STAG,g.hero,g.hero.direction_to(g.cursor),0,1.0,-1,false,true)
	check(far.hp<far.maxhp and g.auto_relay(g.hero,far)==g.cursor,"activating grass extends the attack")
	frames(12)
	check(f.left<f.rules.duration and f.charge(g,1) and f.left==f.rules.duration,"refresh before lock")
	frames(ceili(f.rules.duration/DT)+2)
	check(f.left==0 and f.counters==0 and g.auto_relay(g.hero,far)==g.hero,"unspent charge and relay expire")
	check(f.charge(g,0),"ordinary rearm after expiry")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.left==0 and f.rest==0 and not g.glade.wire_trip,"no stale wire on new route")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.grass_wire
	for form in [-1,0,4]: shape(form)
	priority(false)
	priority(true)
	late()
	lethal(true)
	lethal(false)
	growth_at_lock()
	lifecycle()
	print("grass wire failures: ",errors)
	quit(1 if errors else 0)
