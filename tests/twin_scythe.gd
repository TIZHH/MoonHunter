extends "res://tests/ferry_play.gd"

func setup(sub,corner=false):
	g.new_hunt()
	g.pair=[g.CROW if sub==g.FOX else g.FOX,sub]
	var build=g.free_build
	build.advance()
	g.wave=build.stage
	build.roads[1]=5
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	build.picks=build.rules.rewards[1].size()
	check(f.active and not g.sail.active and not g.reed.active and not g.cave.active and g.stage.id==0,"scythe court only")
	if corner: g.hero=g.FIELD.position
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.a==null and f.b==null,"no early pair")
	frames(1)
	check(f.phase=="inner" and f.index==1 and g.enemies.size()==2,"two blades, one warning")

func resolve():
	var phase=f.phase
	var n=ceili(f.left/DT-0.00001)
	frames(maxi(0,n-1))
	check(f.phase==phase,"full warning before "+phase+" resolves")
	frames(1)

func boundary():
	var inner=f.rules.inner_radius
	var outer=f.rules.outer_radius
	for distance in [inner,inner+1,outer,outer+1]:
		setup(g.CROW)
		g.hero=f.center+Vector2.DOWN*distance
		var hp=g.hp
		resolve()
		check(f.phase=="outer" and g.hp==hp-int(distance<=inner),"inner edge "+str(distance))
		var after=g.hp
		g.invul=0
		resolve()
		var exposed=distance>inner and distance<=outer
		check(f.phase=="rest" and g.hp==after-int(exposed),"outer edge "+str(distance))
		check(f.counters==0 and g.kills==0,"no automatic return or kill")

func counter(sub):
	setup(sub)
	check(not f.cast(g),"standing inside cannot counter the first swing")
	g.hero=f.center+Vector2.DOWN*(f.rules.inner_radius+1)
	resolve()
	check(g.hp==8 and not f.cast(g),"must return to the center for E")
	var pair=[f.a,f.b]
	var near=g.spawn(0,f.center+Vector2.LEFT*65)
	var far=g.spawn(0,f.center+Vector2.RIGHT*47)
	var mobs=[]
	for i in 6:
		var e=g.spawn(0,f.center+Vector2.DOWN*175+Vector2.RIGHT*(i-2)*15)
		e.hp=160
		mobs.append(e)
	g.hero=f.center+Vector2.DOWN*f.rules.inner_radius
	check(f.cast(g) and f.phase=="rest" and f.owner==sub,"reserve counters at inner boundary")
	check(not f.cast(g) and not f.cut(g,f.a.p,f.b.p,18) and f.counters==1,"cannot stack another counter")
	for e in pair:
		check(e.maxhp-e.hp==f.rules.damage and e.weak>0,"both blades hit before weakness")
		if sub==g.CROW: check(e.ice>0,"frozen blades")
		if sub==g.FOX: check(e.p.distance_to(f.center)==f.rules.offset+f.rules.masks[sub].push,"pushed away from center")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"wolf burn ownership")
	var jump=f.rules.masks[sub].extra if sub==g.STAG else 0
	check(is_equal_approx(near.maxhp-near.hp,jump) and far.hp==far.maxhp,"one jump to nearest bystander")
	check(f.swept==4 and mobs.filter(func(e):return e.hp==160-f.rules.sweep_damage).size()==4,"four distinct ring targets")
	if sub==g.CROW: check(mobs[0].ice>0,"ring freezes bystanders")
	if sub==g.WOLF: check(mobs[0].burn>0,"ring ignites bystanders")
	check(g.dealt[sub]==2*f.rules.damage+jump+4*f.rules.sweep_damage and g.bond.count==0,"only reserve credited")

func early_cut():
	setup(g.CROW)
	var width=g.fox_links.rules.width
	var at=f.a.p+Vector2.DOWN*(f.a.r+width)
	var span=Vector2.RIGHT*48
	check(not f.cut(g,at-span+Vector2.DOWN,at+span+Vector2.DOWN,width),"miss outside blade capsule")
	check(f.cut(g,at-span,at+span,width) and f.cut_ready and f.phase=="inner","tangent cut schedules return")
	check(not f.cut(g,f.a.p,f.b.p,width) and f.counters==0,"second trail cannot stack")
	key(KEY_Q)
	resolve()
	check(g.hp==7 and f.phase=="rest","scheduled cut never cancels first strike")
	check(f.counters==1 and f.owner==g.CROW and g.dealt[g.CROW]==2*f.rules.damage,"reserved owner survives switch")
	resolve()
	check(f.phase=="idle" and f.a==null and f.b==null and g.kills==0,"retreat grants no kills")

func late_cut():
	setup(g.WOLF)
	g.hero=f.center+Vector2.DOWN*155
	resolve()
	check(f.phase=="outer" and f.cut(g,f.center,f.b.p,0),"other blade can be cut during outer ring")
	check(f.phase=="rest" and f.counters==1 and not f.cut_ready,"immediate counter instead of reservation")
	resolve()
	check(g.hp==8 and f.counters==1,"outer strike cancelled once")

func deaths():
	setup(g.CROW)
	var survivor=f.b
	check(f.cut(g,f.center,f.a.p,0),"prepare a return")
	g.damage(f.a,999,false,g.FOX)
	check(f.phase=="rest" and f.counters==0 and not f.cut_ready,"death disarms both warnings")
	resolve()
	check(g.hp==8 and g.kills==1 and g.dealt[g.CROW]==0 and survivor not in g.enemies,"retiring partner is not a second kill")
	setup(g.CROW)
	g.hero=f.center+Vector2.DOWN*160
	resolve()
	g.hero=f.center
	survivor=f.b
	f.a.hp=1
	check(f.cast(g) and g.final_hits[g.CROW]==1 and f.counters==1,"lethal first counter hit")
	check(survivor.maxhp-survivor.hp==f.rules.damage and survivor.ice>0,"return still reaches second blade")

func layout(axis):
	check(f.a.p==f.center-axis*f.rules.offset and f.b.p==f.center+axis*f.rules.offset,"symmetric placement")
	for e in [f.a,f.b]:
		var inset=g.FIELD.grow(-e.r)
		check(e.p==e.p.clamp(inset.position,inset.end),"body stays inside field")

func corners():
	setup(g.CROW,true)
	layout(Vector2.RIGHT)
	g.damage(f.b,999,false,g.FOX)
	resolve()
	g.hero=g.FIELD.end
	g.elapsed=f.rules.events[1]-0.5*DT
	frames(1)
	check(f.index==2 and f.phase=="inner" and f.owner<0,"second warning starts fresh")
	layout(Vector2.DOWN)
	g.chill(f.a,3)
	frames(10)
	check(f.phase=="inner" and f.left<f.rules.inner,"freeze does not erase telegraph")
	check(f.cut(g,f.center,f.b.p,0),"armed before changing route")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.a==null and f.b==null and not f.cut_ready and f.counters==0,"wave clears both bodies and reservation")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.twin
	boundary()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: counter(sub)
	early_cut()
	late_cut()
	deaths()
	corners()
	print("twin scythe failures: ",errors)
	quit(1 if errors else 0)
