extends SceneTree

var g
var errors=0
var names=[]

func check(ok,label):
	if ok: return
	errors+=1
	printerr("FAIL ",label)

func foe(x,y=0):
	var e=g.spawn(0,g.hero+Vector2(x,y))
	e.hp=400.0
	e.maxhp=400.0
	return e

func setup(main,sub):
	g.pair=[main,sub]
	g.free_build.begin(g)
	g.begin_hunt(false,false,true)
	g.free_build.apply(g)
	g.start_wave()
	g.enemies.clear()
	var r=g.partner_attack.rule(main,sub)
	check(not r.name.is_empty() and r.name not in names and not r.tip.is_empty(),"pair description "+r.name)
	names.append(r.name)
	return foe(100)

func fire(index=0,mult=1.0):
	g.attack(g.current(),g.hero,Vector2.RIGHT,index,mult,-1,false,false)
	# Stop after the first real contact, before the pellets can reach the next row.
	for i in 24:
		if g.shots.is_empty(): break
		g.update_shots(1.0/120.0)
	if index==0 and mult==1.0:
		check(g.bond.count==1 and not g.bond.ready,"one real round "+str(g.pair))

func bow():
	var a=setup(g.CROW,g.FOX)
	var side=foe(100,82)
	var diagonal=foe(148,40)
	fire()
	check(side.hp<side.maxhp and diagonal.hp==diagonal.maxhp,"arrow cuts across its path")
	check(g.dealt[g.FOX]==g.partner_attack.rule(g.CROW,g.FOX).damage*2,"cut belongs to fox")
	a=setup(g.CROW,g.WOLF)
	diagonal=foe(148,40)
	var b=foe(145,-38)
	var far=foe(154,52)
	fire()
	check(diagonal.hp<diagonal.maxhp and b.hp<b.maxhp and far.hp==far.maxhp,"explosion picks nearest three including center")
	a=setup(g.CROW,g.STAG)
	var upper=foe(183,-74)
	var lower=foe(183,74)
	var middle=foe(198)
	fire()
	check(upper.hp<upper.maxhp and lower.hp<lower.maxhp and middle.hp==middle.maxhp,"two diverging bolts")

func blade():
	var a=setup(g.FOX,g.CROW)
	fire()
	check(a.frost==2 and a.ice==0,"first blade coats the primary target")
	fire(1)
	check(a.ice==0 and g.combo_hits[g.FOX]>0,"second blade shatters before lethal damage")
	fire(2)
	fire(3)
	check(g.bond.ready and g.bond.count==0,"fourth-round assist still works")
	a=setup(g.FOX,g.WOLF)
	fire()
	var r=g.partner_attack.rule(g.FOX,g.WOLF)
	var tool=g.partner_attack
	tool.tick(g,0.01)
	check(g.dealt[g.WOLF]==r.damage and a.burn>0,"first ground pulse ignites")
	g.exchange_decks()
	tool.tick(g,r.duration)
	tool.tick(g,r.duration)
	check(g.dealt[g.WOLF]==2*r.damage,"exactly one delayed pulse with original owner")
	g.exchange_decks()
	for i in 5: fire(i+1)
	check(tool.pools.size()==r.slots,"bounded burn pool")
	g.start_wave()
	for pool in tool.pools: check(pool.left==0 and not pool.pending,"no ground fire between acts")
	a=setup(g.FOX,g.STAG)
	var b=foe(190)
	var c=foe(282)
	var d=foe(380)
	fire()
	check(b.hp<b.maxhp and c.hp<c.maxhp and d.hp==d.maxhp,"lightning advances two hops")

func gun():
	var a=setup(g.WOLF,g.CROW)
	var flank=foe(168,85)
	var rear=foe(-126)
	fire()
	check(a.frost==1 and flank.frost==1 and rear.frost==0,"single front frost fan per spread")
	a=setup(g.WOLF,g.FOX)
	rear=foe(-115)
	fire()
	check(rear.hp<rear.maxhp and g.dealt[g.FOX]>0,"rear guard on firing")
	a=setup(g.WOLF,g.STAG)
	var b=foe(180)
	flank=foe(180,90)
	fire()
	check(b.hp<b.maxhp and flank.hp==flank.maxhp,"electric follow-through behind victim")
	check(g.dealt[g.STAG]==g.partner_attack.rule(g.WOLF,g.STAG).damage,"one beam for the volley")

func staff():
	var a=setup(g.STAG,g.CROW)
	var flank=foe(135,65)
	fire()
	check(a.frost==1 and flank.frost==0,"frost follows first arc only")
	a=setup(g.STAG,g.FOX)
	var weak=foe(152,18)
	weak.hp=100
	fire()
	check(g.dealt[g.FOX]==g.partner_attack.rule(g.STAG,g.FOX).finisher,"finisher prioritizes weakest neighbor")
	a=setup(g.STAG,g.WOLF)
	fire()
	check(a.burn>0 and a.fire_owner==g.WOLF and a.gen==0,"short burn belongs to wolf")
	fire(1)
	check(g.dealt[g.WOLF]==g.partner_attack.rule(g.STAG,g.WOLF).damage,"burning target sparks")

func exclusions():
	g.pair=[g.FOX,g.CROW]
	g.free_build.begin(g)
	g.begin_hunt(false,false,true)
	g.free_build.apply(g)
	g.start_wave()
	g.enemies.clear()
	var e=foe(100)
	fire(0,0.5)
	check(e.frost==0 and g.bond.count==0,"copy cannot proc partner")
	g.free_build.reset()
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(e.frost==0,"ordinary hunt keeps original attack")

func _initialize():
	g=load("res://scripts/combat.gd").new()
	bow()
	blade()
	gun()
	staff()
	exclusions()
	check(names.size()==12,"twelve ordered pairs")
	g.free()
	print("Partner attack failures: ",errors)
	quit(1 if errors else 0)
