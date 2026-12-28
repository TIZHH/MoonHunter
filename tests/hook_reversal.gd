extends "res://tests/ferry_play.gd"

func setup(mask,card=-1,lured=false):
	g.new_hunt()
	g.pair=[mask,(mask+1)%4]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=2
	g.free_build.select(0,false,card)
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	check(g.stage.id==1 and f.active and not f.valid(),"clear bridge")
	var e=g.foes.spawn(g,"hook",g.hero+Vector2(320,-152))
	var aim=g.hero
	if lured:
		aim+=Vector2.UP*85
		var bait=g.zone("bait",aim,3.0)
		bait.caught=0
		bait.plus=false
		bait.axis=Vector2.RIGHT
		e.dir=e.p.direction_to(aim)
	g.foes._warn(g,e,g.foes.rules.hook,aim,lured)
	if not lured: check(f.valid() and is_same(f.foe,e),"armed hook")
	return e

func attack_at(point):
	g.manual=true
	g.cursor=point
	g.attack(g.current(),g.hero,g.hero.direction_to(point),0,1.0,-1,false,true)
	g.manual=false

func reversed_hook(e,point,mask):
	check(f.counters==1 and not f.valid() and f.owner==mask,"single counter for "+g.MASKS[mask])
	check(e.p.is_equal_approx(point) and e.windup<=0,"hook stopped at knot")
	check(e.weak>0 and e.get("bound_until",0)>g.elapsed,"hook pinned and vulnerable")

func weapons():
	for mask in [g.CROW,g.WOLF,g.FOX,g.STAG]:
		var e=setup(mask)
		var point=f.p
		if mask==g.FOX:
			g.hero=point+Vector2.LEFT*95
			attack_at(g.hero+Vector2.LEFT*95)
			check(f.valid(),"back of blade misses")
		attack_at(point)
		if mask==g.CROW or mask==g.WOLF:
			check(f.valid() and f.counters==0,"no ranged counter at muzzle")
			for i in 40:
				g.update_shots(DT)
				if not f.valid(): break
		reversed_hook(e,point,mask)
		attack_at(point)
		for i in 18: g.update_shots(DT)
		check(f.counters==1 and g.hp==8,"further attacks cannot repeat")

func skills():
	for card in [g.WIND,g.THROW]:
		var e=setup(g.WOLF,card)
		var point=f.p
		g.manual=true
		var home=g.hero
		if card==g.WIND: g.hero=point+Vector2.LEFT*300
		g.cursor=point if card==g.WIND else point+Vector2.UP*(f.rules.radius+12)
		g.request_card()
		check(f.valid() and f.counters==0,"out-of-range pull or misplaced throw misses")
		g.hero=home
		g.card_cd=0
		g.cursor=point
		g.request_card()
		g.manual=false
		check(g.card_cd>0 and g.next_card()==card,"cast "+g.CARDS[card])
		reversed_hook(e,point,g.WOLF)
	var hook=setup(g.STAG)
	var knot=f.p
	g.hero=knot+Vector2.LEFT*85
	g.walking=Vector2.RIGHT
	g.do_dash()
	for i in 10:
		g.step(DT)
		if not f.valid(): break
	g.walking=Vector2.ZERO
	reversed_hook(hook,knot,g.STAG)

func crowd():
	var e=setup(g.STAG)
	var knot=f.p
	var row=[]
	for i in [1,2,3]:
		var foe=g.spawn(0,e.p.lerp(knot,i/4.0))
		foe.hp=300
		foe.speed=0
		row.append(foe)
	var far=g.spawn(0,g.hero+Vector2.DOWN*120)
	g.elapsed=3.0
	g.stage.tick(g,DT)
	check(g.stage.warning and f.in_tide(g),"knot in announced lane")
	attack_at(knot)
	reversed_hook(e,knot,g.STAG)
	var moved=row.filter(func(m):return m.get("bound_until",0)>g.elapsed and m.weak>0)
	check(f.pulled==2 and moved==row.slice(1) and far.get("bound_until",0)==0,"reel two nearest bystanders")
	check(moved.all(func(m):return m.p.distance_to(knot)<40),"dragged to the knot")
	check(e.ice<=0 and e.towed_until>4.45,"held through warning without early freeze")
	# Fill the lane with other targets ahead of the rescued group in iteration order.
	for i in 7: g.spawn(0,g.hero+Vector2.LEFT*(200+i*20))
	g.enemies.reverse()
	g.elapsed=4.5
	g.invul=1
	g.stage.tick(g,DT)
	check(e.ice>0 and moved.all(func(m):return m.ice>0) and g.stage.frozen==6,"all three get priority within the six freeze slots")

func cancellation():
	var e=setup(g.CROW)
	g.attack(g.CROW,g.hero,g.hero.direction_to(f.p),0,1.0,-1,false,false)
	for i in 15: g.update_shots(DT)
	check(f.valid() and f.counters==0,"automatic arrow crosses knot without reversing")
	e=setup(g.CROW)
	var home=g.hero
	attack_at(home+Vector2.LEFT*100)
	frames(ceili(e.windup/DT)+1)
	check(g.hp==7 and g.hero.distance_to(e.launch)<home.distance_to(e.launch),"missed knot leaves ordinary hook intact")
	check(not f.valid() and f.counters==0,"warning expires")
	e=setup(g.CROW,-1,true)
	check(not f.valid() and e.lured,"decoy target offers no knot")
	frames(ceili(e.windup/DT)+1)
	check(g.live_decoy().caught==1 and g.hp==8 and f.counters==0,"decoy catches hook normally")
	e=setup(g.CROW)
	g.chill(e,3)
	frames(1)
	check(not f.valid() and e.windup==0 and f.counters==0,"freeze cancels warning")
	e=setup(g.CROW)
	g.damage(e,999,false,g.CROW)
	frames(1)
	check(not f.valid() and f.counters==0,"dead hook cannot be reversed")
	setup(g.CROW)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and not f.valid() and f.foe==null and f.counters==0,"next act discards live knot")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.reversal
	weapons()
	skills()
	crowd()
	cancellation()
	print("hook reversal failures: ",errors)
	quit(1 if errors else 0)
