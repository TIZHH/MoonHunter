extends "res://tests/mask_growth.gd"

func equip(sub,form):
	setup(g.FOX)
	g.pair[1]=sub
	if form>=0: check(growth.take(g.FOX,form),"learn fox form")
	check(g.fox_links.form_for(g)==form,"fox form lookup")

func charge(sub,form):
	equip(sub,form)
	var links=g.fox_links
	var points=[]
	if form==0:
		for x in [65,-85,130,-130]: target(Vector2.RIGHT*x)
		points=[g.hero+Vector2.RIGHT*130,g.hero+Vector2.LEFT*130]
	else:
		target(Vector2.RIGHT*60)
		target(Vector2.RIGHT*155)
		var tip=target(Vector2.RIGHT*205)
		points=[tip.p+Vector2.RIGHT*links.rules.offset]
	fire()
	check(links.armed and links.form==form and links.sub==sub,"one stored swing")
	check(links.charges==1 and links.counters==0 and g.bond.count==1,"one real hit round")
	check(links.points==points and is_equal_approx(links.left,links.rules.duration),"outermost marks")
	# Return paths must survive losing every enemy from the initial strike.
	g.enemies.clear()
	return points

func return_sweep(sub,form):
	var points=charge(sub,form)
	var links=g.fox_links
	var r=links.rule(sub,form)
	check(not r.name.is_empty() and not r.tip.is_empty(),"named return")
	var finish=g.hero+Vector2.DOWN*230
	var direct=[]
	var extra=[]
	for p in points:
		# Stay beyond the normal second swing but on the mark-to-new-position line.
		direct.append(target(p.lerp(finish,0.2)-g.hero))
		if sub==g.STAG and form==0: extra.append(target(p+Vector2.UP*100-g.hero))
	if sub==g.CROW and form==4:
		direct.append(target(points[0].lerp(finish,0.08)-g.hero))
	if sub==g.STAG and form==4:
		for i in [1,2]: extra.append(target(direct[0].p-g.hero+Vector2(115,-36)*i))
	if sub==g.WOLF and form==4: extra.append(target(finish-g.hero+Vector2.LEFT*65))
	var old=target(Vector2.ZERO)
	var before=g.dealt.duplicate()
	g.hero=finish
	fire()
	check(not links.armed and links.counters==1 and links.charges==1,r.name+" manual miss spends one charge")
	check(links.last_hits==direct.size()+extra.size() and old.hp==old.maxhp,r.name+" changed aim")
	check(g.dealt[g.FOX]==before[g.FOX] and g.bond.count==1,r.name+" no weapon callbacks")
	for e in direct:
		check(is_equal_approx(e.maxhp-e.hp,r.damage*g.power),r.name+" line damage")
		if sub==g.CROW:
			if form==0: check(e.frost==r.layers,r.name+" frost")
			else: check((e.ice>0)==is_same(e,direct.back()),"freeze nearest mark first, even when spawned last")
		if sub==g.WOLF and form==0:
			check(e.fire_owner==sub and is_equal_approx(e.burn,r.burn),r.name+" short fire")
	for e in extra:
		check(is_equal_approx(e.maxhp-e.hp,r.extra*g.power),r.name+" extra hit")
	var total=direct.size()*r.damage+extra.size()*r.get("extra",0)
	check(is_equal_approx(g.dealt[sub]-before[sub],total*g.power),r.name+" reserve credit")

func conditions():
	equip(g.WOLF,-1)
	for x in [-100,100]: target(Vector2.RIGHT*x)
	g.attack(g.FOX,g.hero,Vector2.RIGHT,2,1.0,-1,false,true)
	check(not g.fox_links.armed,"base third swing is not a moon upgrade")
	equip(g.WOLF,0)
	for x in [78,108]: target(Vector2.RIGHT*x)
	fire()
	g.enemies.clear()
	target(Vector2.LEFT*120)
	fire()
	check(g.fox_links.charges==0,"opposing hits must share a swing")
	equip(g.WOLF,4)
	var edge=g.weapon(g.FOX).reach*g.BLADE_EDGE
	target(Vector2.RIGHT*(edge-1))
	fire()
	check(not g.fox_links.armed,"melee contact below tip threshold")
	target(Vector2.RIGHT*(edge+1))
	fire()
	check(g.fox_links.armed,"tip beyond threshold")
	fire()
	check(not g.fox_links.armed and g.fox_links.charges==1 and g.fox_links.counters==1,"release cannot recharge itself")

func overlap():
	charge(g.CROW,0)
	var links=g.fox_links
	# Both marks sweep over the same enemies on the way to the player.
	for i in int(links.rules.limit)+2: target(Vector2.RIGHT*(158+i*16))
	g.hero+=Vector2.RIGHT*450
	fire()
	var hit=g.enemies.filter(func(e):return e.hp<e.maxhp)
	check(hit.size()==links.rules.limit and links.last_hits==hit.size(),"shared return limit")
	for e in hit:
		var r=links.rule(g.CROW,0)
		check(e.frost==r.layers and is_equal_approx(e.maxhp-e.hp,r.damage*g.power),"overlap hits once")

func lifetime():
	for form in [0,4]:
		equip(g.WOLF,form)
		for x in [-110,110,190]: target(Vector2.RIGHT*x)
		g.attack(g.FOX,g.hero,Vector2.RIGHT,0,0.5,-1,false,true)
		var links=g.fox_links
		check(not links.armed and links.charges==0,"shade cannot charge")
		fire()
		g.attack(g.FOX,g.hero,Vector2.RIGHT,0,0.5,-1,false,true)
		check(links.armed and links.counters==0,"shade cannot release")
		g.switch_mask()
		links.tick(g,links.rules.duration-0.01)
		check(g.current()==g.WOLF and links.armed,"switch preserves marks")
		links.tick(g,0.02)
		check(not links.armed and links.counters==0,"marks expire off-hand")
	charge(g.WOLF,0)
	g.start_wave()
	check(not g.fox_links.armed and g.fox_links.points.is_empty() and g.fox_links.charges==0,"wave clears marks")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	growth=g.growth
	for sub in [g.CROW,g.WOLF,g.STAG]:
		for form in [0,4]: return_sweep(sub,form)
	conditions()
	overlap()
	lifetime()
	print("fox links failures: ",errors)
	quit(1 if errors else 0)
