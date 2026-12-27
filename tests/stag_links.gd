extends "res://tests/mask_growth.gd"

func equip(sub,form):
	setup(g.STAG)
	g.pair[1]=sub
	if form>=0: check(growth.take(g.STAG,form),"learn staff form")

func triangle(sub):
	equip(sub,0)
	var links=g.stag_links
	var r=links.rule(sub,0)
	var old=g.partner_attack.rule(g.STAG,sub)
	# Aim at the far vertex. The two nearest targets complete the triangle.
	var a=target(Vector2(365,0))
	var b=target(Vector2(-105,126))
	var c=target(Vector2(-105,-126))
	var edge=target(Vector2(190,-47))
	var outside=target(Vector2(0,-230))
	g.cursor=a.p
	if sub==g.FOX:
		g.projectile(g.hero+Vector2.LEFT*105,Vector2.RIGHT*100)
		g.shots.back().gold_tail=true
		for y in [-90,0,90]: g.projectile(g.hero+Vector2(-105,y),Vector2.RIGHT*100)
		g.projectile(outside.p,Vector2.LEFT*100)
	elif sub==g.WOLF:
		for e in [a,b]: g.ignite(e,0,g.WOLF,false)
	fire()
	check(links.counters==1 and links.last_form==0 and links.last_sub==sub,r.name+" once per swing")
	# The two equidistant rear vertices can be visited in either direction.
	check(links.last_points.size()==3 and links.last_points[0]==a.p and b.p in links.last_points and c.p in links.last_points and links.last_hits==4,r.name+" three corners, one edge")
	check(g.bond.count==1 and is_equal_approx(g.dealt[g.STAG],3*g.weapon(g.STAG).damage*g.power),r.name+" three direct hits")
	check(outside.hp==outside.maxhp and is_equal_approx(edge.maxhp-edge.hp,r.damage*g.power),r.name+" finite edges")
	var total=4*r.damage
	if sub==g.CROW:
		check(a.ice>0 and b.frost==r.layers and c.frost==r.layers and edge.frost==r.layers,"first-hit frost combines with both edges only once")
	elif sub==g.FOX:
		total+=old.damage
		var live=g.shots.filter(func(s):return s.t>0)
		check(links.last_blocks==r.blocks and g.parries==r.blocks and live.size()==3,"two interceptions on triangle only")
		check(live.any(func(s):return s.p==outside.p) and live.any(func(s):return s.get("gold_tail",false)),"outside and special shots survive")
	else:
		total+=old.damage+2*r.bonus
		check(edge.fire_owner==sub and is_equal_approx(edge.burn,r.burn) and a.burn>edge.burn,"new burns and existing fire")
	check(is_equal_approx(g.dealt[sub],total*g.power),r.name+" partner and original strike credit")

func fold(sub):
	equip(sub,4)
	var links=g.stag_links
	var r=links.rule(sub,4)
	var from=target(Vector2.RIGHT*338)
	var near=target(Vector2.RIGHT*86)
	var close=target(Vector2(338,-163))
	var low=target(Vector2(338,190))
	low.hp=100
	var splash=target(Vector2(388,-176))
	var tail=target(Vector2(338,-183)) if sub==g.CROW else null
	# The farthest hit comes first in the direct hit list. The nearer one has
	# another neighbor which must not attract a fold starting at the far end.
	var decoy=target(Vector2(66,100))
	g.cursor=from.p
	fire()
	var end=low if sub==g.FOX else close
	check(links.counters==1 and links.last_points==[from.p,end.p] and not links.last_relay,r.name+" bend from farthest hit")
	check(g.bond.count==1 and is_equal_approx(g.dealt[g.STAG],2*g.weapon(g.STAG).damage*g.power),r.name+" two direct hits")
	check(decoy.hp==decoy.maxhp and near.hp==near.maxhp-g.weapon(g.STAG).damage*g.power,r.name+" no extra hit on beam")
	var total=r.damage
	if sub==g.CROW:
		total+=r.damage
		check(close.ice>0 and tail.ice>0 and low.hp==100 and splash.hp==splash.maxhp,"frost covers the bend and excludes the flank")
	elif sub==g.FOX:
		total=r.damage*r.multiplier+g.partner_attack.rule(g.STAG,sub).damage
		check(is_equal_approx(100-low.hp,r.damage*r.multiplier*g.power) and close.hp==close.maxhp,"weakened target preferred")
	else:
		total+=r.extra
		check(close.fire_owner==sub and is_equal_approx(close.burn,r.burn),"fold ignites endpoint")
		check(is_equal_approx(splash.maxhp-splash.hp,r.extra*g.power) and links.last_hits==2,"one splash, no endpoint double hit")
	check(is_equal_approx(g.dealt[sub],total*g.power),r.name+" fold credit")

func gates():
	equip(g.CROW,0)
	target(Vector2.RIGHT*160)
	target(Vector2.LEFT*160)
	fire()
	check(g.stag_links.counters==0,"two vertices cannot form triangle")
	equip(g.CROW,4)
	var first=target(Vector2.RIGHT*96)
	var side=target(Vector2(96,100))
	g.cursor=first.p
	fire()
	check(g.stag_links.counters==0 and side.hp==side.maxhp,"one hit without relay")
	equip(g.CROW,4)
	var line=[]
	for i in range(1,6): line.append(target(Vector2.RIGHT*76*i))
	g.cursor=line[0].p
	fire()
	check(g.stag_links.counters==0 and line.back().hp==line.back().maxhp,"fifth collinear enemy is not a side target")
	for form in [-1,0,4]:
		equip(g.CROW,form)
		target(Vector2.RIGHT*85)
		target(Vector2.RIGHT*192)
		target(Vector2(192,100))
		g.cursor=g.hero+Vector2.RIGHT*85
		g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0 if form<0 else 0.5,-1,false,true)
		check(g.dealt[g.STAG]>0 and g.stag_links.counters==0,"base staff and shade cannot link")

func relay():
	for kind in ["post","bait"]:
		equip(g.CROW,4)
		var z=g.zone(kind,g.hero+Vector2.RIGHT*280,2)
		z.mask=g.STAG
		var direct=target(Vector2.RIGHT*474)
		var side=target(Vector2(474,135))
		g.cursor=z.p
		fire()
		var links=g.stag_links
		check(links.counters==1 and links.last_relay and links.last_points==[direct.p,side.p] and side.ice>0,kind+" relay enables one-hit fold")
		g.start_wave()
		check(links.counters==0 and links.last_hits==0 and links.last_points.is_empty(),"clear link on wave start")

func shared_limit():
	equip(g.WOLF,4)
	target(Vector2.RIGHT*100)
	var far=target(Vector2.RIGHT*310)
	g.cursor=far.p
	var tip=target(Vector2(310,100))
	var second=target(Vector2(310,120))
	var splash=[]
	for dx in [36,-40,48,-56]: splash.append(target(Vector2(310+dx,118)))
	fire()
	var links=g.stag_links
	var r=links.rule(g.WOLF,4)
	check(links.last_hits==links.rules.limit and tip.burn>0 and second.burn>0,"fire line before splash")
	check(splash.filter(func(e):return e.hp<e.maxhp).size()==links.rules.limit-2,"shared limit across fire line and burst")
	check(is_equal_approx(g.dealt[g.WOLF],(2*r.damage+(links.rules.limit-2)*r.extra)*g.power),"no double damage at endpoint")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	growth=g.growth
	for sub in [g.CROW,g.FOX,g.WOLF]:
		triangle(sub)
		fold(sub)
	gates()
	relay()
	shared_limit()
	print("stag links failures: ",errors)
	quit(1 if errors else 0)
