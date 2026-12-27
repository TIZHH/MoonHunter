extends "res://tests/mask_growth.gd"

func equip(sub,form):
	setup(g.CROW)
	g.pair[1]=sub
	if form>=0: check(growth.take(g.CROW,form),"learn bow form")

func fly():
	var volley=g.shots.back().volley
	for i in 90: g.update_shots(DT)
	return volley

func arrows(sub,form):
	equip(sub,form)
	var links=g.crow_links
	var rule=links.rule(sub,form)
	check(not rule.name.is_empty() and not rule.tip.is_empty(),"named link")
	var w=g.weapon(g.CROW)
	var a=Vector2.RIGHT*200
	var b=Vector2.RIGHT.rotated(-w.spread)*315
	var first=target(a)
	var second=target(b)
	# Witnesses stand outside every arrow lane. Only the partner can reach them.
	var witnesses=[]
	if sub==g.STAG:
		if form==0:
			witnesses=[target(a+Vector2.DOWN*120),target(b+Vector2.UP*100)]
		else:
			witnesses=[target(b+Vector2(100,64)),target(b+Vector2(200,128))]
	elif sub==g.FOX and form==4:
		witnesses=[target(b+Vector2.UP*106),target(b+Vector2.DOWN*106)]
	else:
		# Between the two blasts, or between the two endpoints of the fire line.
		witnesses=[target(a.lerp(b,0.5)+Vector2.DOWN*(28 if form==4 else 0))]
	var outside=target(Vector2(-110,80))
	fire()
	g.switch_mask()
	var volley=fly()
	check(g.current()==sub and g.bond.count==0,rule.name+" no post-swap assistance")
	check(volley.hits==[first,second] and volley.get("linked",false),rule.name+" two direct hits")
	check(links.counters==1 and links.last_sub==sub and links.last_form==form,rule.name+" volley identity")
	check(is_equal_approx(g.dealt[g.CROW],2*w.damage*g.power),rule.name+" direct damage")
	if sub==g.WOLF and form==4:
		links.tick(g,rule.delay-0.01)
		check(links.pending==1 and g.dealt[sub]==0,"fire waits for the fuse")
		links.tick(g,0.02)
		links.tick(g,1.0)
		check(links.pending==0,"fire retires once")
		var burning=g.enemies.filter(func(e):return e.burn>0)
		check(burning.size()==1 and burning[0].fire_owner==sub and is_equal_approx(burning[0].burn,rule.burn),"one short burn")
	for e in witnesses:
		check(is_equal_approx(e.maxhp-e.hp,rule.damage*g.power),rule.name+" secondary hit once")
	var count=witnesses.size()
	if sub!=g.STAG: count+=2 if form==0 or sub==g.WOLF else 1
	check(is_equal_approx(g.dealt[sub],count*rule.damage*g.power),rule.name+" partner credit")
	check(outside.hp==outside.maxhp,rule.name+" outside")

func volley_limits():
	equip(g.FOX,0)
	target(Vector2.RIGHT*46)
	fire()
	var overlap=fly()
	check(overlap.hits.size()==1 and g.crow_links.counters==0,"overlapping arrows on one target cannot link")
	for form in [0,4]:
		equip(g.FOX,form)
		for x in [140,220,300]: target(Vector2.RIGHT*x)
		fire()
		var volley=fly()
		check(volley.hits.size()==3 and g.bond.count==1,"one assistance count for three hits")
		check(volley.get("linked",false)==(form==4) and g.crow_links.counters==int(form==4),"one arrow cannot link wide")
		if form==0:
			var angle=g.weapon(g.CROW).spread
			for signum in [-1,1]: target(Vector2.RIGHT.rotated(signum*angle)*355)
			fire()
			volley=fly()
			check(volley.hits.size()==5 and volley.linked and g.crow_links.counters==1,"later lanes link only once")
			check(g.bond.count==2,"one more volley, one more assistance count")
	for form in [-1,0,4]:
		equip(g.FOX,form)
		target(Vector2.RIGHT*130)
		target(Vector2.RIGHT.rotated(-g.weapon(g.CROW).spread)*240)
		g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0 if form<0 else 0.5,-1,false,true)
		var volley=fly()
		check(volley.hits.size()==2 and not volley.get("linked",false) and g.crow_links.counters==0,"base bow and shade cannot link")

func contact_limits():
	for sub in [g.FOX,g.WOLF]:
		for form in [0,4]:
			equip(sub,form)
			var links=g.crow_links
			var r=links.rule(sub,form)
			var a=target(Vector2(140,0))
			var b=target(Vector2(200,0))
			for i in int(r.limit)+1: target(Vector2(200,i+1))
			var volley={"hits":[a],"form":form,"sub":sub,"origin":g.hero}
			check(not links.contact(g,volley,0,a,Vector2.RIGHT),"no link on first contact")
			volley.hits.append(b)
			var lane=1 if form==0 else 0
			check(links.contact(g,volley,lane,b,Vector2.RIGHT),"second contact links")
			check(not links.contact(g,volley,lane,b,Vector2.RIGHT),"cannot reuse volley")
			links.tick(g,1.0)
			check(g.enemies.filter(func(e):return e.hp<e.maxhp).size()==r.limit,r.name+" target cap")
			check(is_equal_approx(g.dealt[sub],r.limit*r.damage*g.power) and g.dealt[g.CROW]==0,r.name+" no double credit")

func fire_cleanup():
	equip(g.WOLF,4)
	target(Vector2.RIGHT*130)
	target(Vector2.RIGHT*285)
	fire()
	fly()
	check(g.crow_links.pending==1,"armed fire line")
	g.start_wave()
	g.enemies.clear()
	var next=target(Vector2.RIGHT*204)
	g.crow_links.tick(g,1.0)
	check(g.crow_links.pending==0 and g.crow_links.counters==0 and next.hp==next.maxhp and next.burn==0,"no fire across waves")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	growth=g.growth
	for sub in [g.FOX,g.WOLF,g.STAG]:
		for form in [0,4]: arrows(sub,form)
	volley_limits()
	contact_limits()
	fire_cleanup()
	print("crow links failures: ",errors)
	quit(1 if errors else 0)
