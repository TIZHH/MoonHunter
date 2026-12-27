extends "res://tests/mask_growth.gd"

func equip(sub,form):
	setup(g.WOLF)
	g.pair[1]=sub
	if form>=0: check(growth.take(g.WOLF,form),"learn wolf form")

func fly():
	var volley=g.shots.back().volley
	# Resolve flight alone so both delayed steps can be measured separately.
	for i in 50: g.update_shots(DT)
	return volley

func scatter(sub):
	equip(sub,0)
	var links=g.wolf_links
	var r=links.rule(sub,0)
	# Spawn after the muzzle effect to isolate this link from the old partner swing.
	fire()
	var focus=target(Vector2.RIGHT*56)
	var outside=target(Vector2(56,-98))
	var side=[]
	if sub==g.CROW:
		side.append(target(Vector2(185,8)))
	elif sub==g.FOX:
		side.append(target(Vector2.LEFT*72))
	else:
		# A closer unlit enemy is left behind if the first jump prefers fire.
		side=[target(Vector2(56,146)),target(Vector2(190,195)),target(Vector2(320,209))]
		g.ignite(side[0],0,g.WOLF,false)
	g.switch_mask()
	g.hero+=Vector2.DOWN*124
	var volley=fly()
	check(volley.hits.count(focus)==5 and volley.get("linked",false),r.name+" five pellets")
	check(links.counters==1 and links.last_sub==sub and links.last_form==0 and links.pending==0,r.name+" one immediate link")
	check(g.current()==sub and g.bond.count==0 and g.combo_hits[g.WOLF]==1,r.name+" original shock without post-swap assistance")
	check(outside.hp==outside.maxhp and outside.ice==0,r.name+" excluded target")
	for e in side:
		check(is_equal_approx(e.maxhp-e.hp,r.damage*g.power),r.name+" secondary hit")
	if sub==g.CROW: check(focus.ice>0 and side[0].ice>0,"frost fan freezes center and forward")
	var hits=side.size()+int(sub!=g.STAG)
	check(links.last_hits==hits and is_equal_approx(g.dealt[sub],hits*r.damage*g.power),r.name+" reserve damage")
	check(is_equal_approx(g.dealt[g.WOLF],5*g.weapon(g.WOLF).damage*g.power),r.name+" only pellets credited to wolf")

func piercing(sub):
	equip(sub,4)
	var links=g.wolf_links
	var r=links.rule(sub,4)
	var gap=links.rules.interval
	fire()
	var sites=[]
	var victims=[]
	for x in [90,265,440]:
		var e=target(Vector2.RIGHT*x)
		victims.append(e)
		sites.append(e.p)
	var third=target(Vector2(440,100)) if sub==g.STAG else victims[2]
	g.switch_mask()
	var volley=fly()
	check(volley.hits==victims and volley.get("linked",false),r.name+" one piercing round")
	check(links.pending==1 and links.counters==1 and links.last_sub==sub and links.last_form==4,r.name+" one return sequence")
	check(links.last_hits==1 and is_equal_approx(g.dealt[sub],r.damage*g.power),r.name+" last point fires immediately")
	check(victims.all(func(e):return e.burn>0) and g.bond.count==0,r.name+" original ignition survives switch")
	if sub==g.STAG:
		check(is_equal_approx(third.maxhp-third.hp,r.damage*g.power),"lightning skips pierced enemies")
	if sub==g.CROW: check(third.ice>0 and victims[1].ice==0,"only far end starts frozen")
	var queue=links.slots.filter(func(s):return s.index>=0)
	check(queue.size()==1,r.name+" one occupied slot")
	if queue.is_empty(): return
	var slot=queue[0]
	check(slot.sites==sites and slot.index==1 and slot.sub==sub and slot.axis==Vector2.RIGHT,r.name+" immutable firing line")
	# Move original enemies away. New arrivals at the old sites must be struck.
	var arrivals=[]
	for i in 2:
		victims[i].p+=Vector2.UP*200
		arrivals.append(target(sites[i]-g.hero+Vector2.DOWN*(50 if sub==g.CROW else 100)))
	for i in [1,0]:
		links.tick(g,gap-0.01)
		var e=arrivals[i]
		check(e.hp==e.maxhp and slot.index==i,r.name+" no early return")
		links.tick(g,0.01)
		check(is_equal_approx(e.maxhp-e.hp,r.damage*g.power),r.name+" recorded site "+str(i))
		if sub==g.CROW: check(e.ice>0,"return freezes new arrival")
	links.tick(g,1.0)
	check(links.pending==0 and links.last_hits==3 and is_equal_approx(g.dealt[sub],3*r.damage*g.power),r.name+" one hit per site")

func conditions():
	equip(g.FOX,0)
	fire()
	for lane in [-2,0,2]:
		target(Vector2.RIGHT.rotated(lane*g.weapon(g.WOLF).spread)*245)
	var mixed=fly()
	check(mixed.hits.size()==3 and g.combo_hits[g.WOLF]==1 and g.wolf_links.counters==0,"mixed pellets shock but cannot link")
	g.enemies.clear()
	fire()
	target(Vector2.RIGHT*56)
	fly()
	check(g.bond.count==2 and g.wolf_links.counters==1,"one assistance count per real volley")
	for form in [-1,0,4]:
		equip(g.FOX,form)
		g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1.0 if form<0 else 0.5,-1,false,true)
		if form==4:
			for x in [100,250,400]: target(Vector2.RIGHT*x)
		else: target(Vector2.RIGHT*56)
		var volley=fly()
		check(volley.hits.size()>=3 and g.wolf_links.counters==0 and g.wolf_links.pending==0,"base weapon and shade cannot link")

func overlap():
	equip(g.CROW,4)
	var links=g.wolf_links
	fire()
	for x in [100,166,232]: target(Vector2.RIGHT*x)
	for i in 4: target(Vector2(100,40+i*8))
	fly()
	# Every site overlaps the next. A large tick must drain both remaining steps.
	links.tick(g,1.0)
	var frozen=g.enemies.filter(func(e):return e.ice>0)
	check(links.pending==0 and frozen.size()==links.rules.limit and links.last_hits==frozen.size(),"shared cap across overlapping blasts")
	check(is_equal_approx(g.dealt[g.CROW],frozen.size()*links.rule(g.CROW,4).damage*g.power),"no repeated frost damage")

func cleanup():
	equip(g.FOX,4)
	fire()
	for x in [100,250,400]: target(Vector2.RIGHT*x)
	fly()
	check(g.wolf_links.pending==1,"queued before new wave")
	g.start_wave()
	g.enemies.clear()
	var next=target(Vector2.RIGHT*250)
	var links=g.wolf_links
	links.tick(g,1.0)
	check(links.slots.size()==links.rules.slots and links.slots.all(func(s):return s.index<0),"all slots reusable")
	check(links.pending==0 and links.counters==0 and next.hp==next.maxhp,"no delayed hit across waves")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	growth=g.growth
	for sub in [g.CROW,g.FOX,g.STAG]:
		scatter(sub)
		piercing(sub)
	conditions()
	overlap()
	cleanup()
	print("wolf links failures: ",errors)
	quit(1 if errors else 0)
