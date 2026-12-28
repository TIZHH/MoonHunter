extends "res://tests/ferry_play.gd"

func setup(sub,corner=false):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	g.free_build.roads[0]=2
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.ferry.active and not g.glade.active and not g.mill.active,"forest only")
	if corner: g.hero=g.FIELD.position
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0,"no early spawn")
	frames(1)
	check(f.phase=="charge" and f.index==1 and f.spiders.size()==2 and g.raid.is_empty(),"one web instead of a raid")
	for i in 2:
		var e=f.spiders[i]
		check(e.loom_spider and e.spider_index==i and e.p==[f.a,f.b][i],"fixed spider on each end")

func target(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=e.hp
	e.speed=0
	return e

func arrow(e,swap=false):
	g.attack(g.CROW,g.hero,g.hero.direction_to(e.p),0,1.0,-1,false,true)
	if swap: key(KEY_Q)
	for i in 30: g.update_shots(DT)

func weapon():
	setup(g.FOX)
	var pair=f.spiders.duplicate()
	g.hit(pair[1],1,g.CROW)
	check(f.lit==[false,false],"non-weapon damage cannot light a spider")
	arrow(pair[0])
	arrow(pair[0])
	check(f.lit==[true,false] and f.phase=="charge" and f.counters==0,"repeated arrows on one end only")
	pair[1].hp=1
	arrow(pair[1],true)
	check(g.current()==g.FOX and f.owner==g.FOX and f.friendly and f.counters==1,"in-flight arrow retains its reserve")
	check(not f.expanded,"separate volleys keep ordinary reach")
	check(f.phase=="sweep" and g.kills==1,"lethal last mark still launches")
	frames(1)
	check(g.enemies.is_empty() and g.kills==1,"surviving spider retreats without kill credit")

func sweep(sub):
	setup(sub)
	var mask=g.current()
	var pair=f.spiders.duplicate()
	for e in pair: f.contact(g,e,mask)
	check(f.phase=="sweep" and f.friendly and f.owner==sub,"both ends launch reserve sweep")
	key(KEY_Q)
	f.contact(g,pair[1],g.current())
	check(f.counters==1 and f.owner==sub,"no second launch after switch")
	var row=[]
	var side=[]
	var r=f.rules.masks[sub]
	for i in 10:
		var point=f.source+f.dir*(95+i*63)
		if sub==g.STAG:
			point=f.source+f.dir*(95+floori(i/2.0)*152)
			if i%2:
				point+=Vector2.UP*110
				side.append(target(point))
				row.append(side.back())
				continue
		row.append(target(point))
	if sub==g.FOX: g.chill(row[0],3)
	var outside=target(f.source+f.dir*60+Vector2.DOWN*215)
	# Only advance the sweep, isolating hits from AI, collisions and later burn ticks.
	for i in 180:
		if f.phase=="idle": break
		g.elapsed+=DT
		f.tick(g,DT)
	var struck=row.filter(func(e):return e.hp<e.maxhp)
	check(f.phase=="idle" and struck.size()==f.rules.limit and f.hits==struck.size(),"shared eight-target budget")
	var total=0
	for e in struck:
		var amount=r.damage
		if sub==g.FOX and is_same(e,row[0]): amount+=r.shatter
		if sub==g.STAG and e in side: amount=r.jump_damage
		total+=amount
		check(e.maxhp-e.hp==amount,"one hit per target")
		if sub==g.CROW: check(e.ice>0,"frozen by reserve")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"burn belongs to reserve")
	if sub==g.FOX: check(row[0].ice<=0 and row[0].hp<row[0].maxhp,"shatter on the frozen target")
	if sub==g.STAG: check(side.filter(func(e):return e.hp<e.maxhp).size()==4,"four side jumps share limit")
	check(g.dealt[sub]==total and g.dealt[mask]==0 and g.bond.count==0,"indirect hits stay with reserve")
	check(outside.hp==outside.maxhp and g.hp==8 and g.kills==0,"friendly sweep skips player and off-lane enemies")

func forms():
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]:
		for form in [g.growth.WIDE,g.growth.FOCUSED]:
			setup(g.FOX if mask==g.CROW else g.CROW)
			g.pair[0]=mask
			g.growth.take(mask,form)
			if form==g.growth.FOCUSED: g.hero=f.a-Vector2.DOWN*70
			elif mask==g.FOX: g.hero=f.p-Vector2.RIGHT*90
			var aim=g.hero.direction_to(f.p)
			g.cursor=f.p
			g.attack(mask,g.hero,aim,0,1.0,-1,false,true)
			frames(36)
			check(f.friendly and f.expanded and f.counters==1,"wide net from "+g.growth.card(mask,form).name)
			check(f.b.y-f.a.y==2*f.rules.wide_half,"wider segment matches art")
			var edge=target(f.source+f.dir*360+Vector2.DOWN*111)
			# Wait for the actual sweep, including the flight time of the slowest pellet.
			for i in 120:
				if f.phase=="idle": break
				frames(1)
			check(f.hits==1 and edge.hp<edge.maxhp,"expanded sweep reaches side target "+g.growth.card(mask,form).name)

func evade(delta):
	setup(g.WOLF)
	var fixed=f.source
	g.hero.y=f.b.y+f.rules.width+g.PLAYER_RADIUS+delta
	check(f.danger(g.hero)==(delta==0),"preview matches sweep boundary")
	frames(ceili(f.rules.charge/DT)+1)
	check(f.phase=="sweep" and not f.friendly and f.source==fixed,"hostile launch holds initial lane")
	for i in 180:
		if f.phase=="idle": break
		g.invul=0
		g.step(DT)
	check(f.phase=="idle" and g.hp==(7 if delta==0 else 8),"tangent hits only once, one pixel farther dodges")
	check(g.enemies.is_empty() and g.kills==0 and f.counters==0,"hostile retreat has no rewards")

func dash_through():
	setup(g.WOLF)
	frames(ceili(f.rules.charge/DT)+1)
	for i in 35:
		if f.p.distance_to(g.hero)<95: break
		g.step(DT)
	check(f.danger(g.hero),"hunter is in the incoming lane")
	g.walking=-f.dir
	g.do_dash()
	frames(14)
	check((g.hero-f.p).dot(f.dir)<0 and g.hp==8 and not f.hit_player,"dash crosses the hostile web")

func cleanup():
	setup(g.FOX,true)
	check(f.a.y>=g.FIELD.position.y+f.spiders[0].r and f.b.y-f.a.y==2*f.rules.half,"clamp whole pair at wall")
	var pair=f.spiders.duplicate()
	g.damage(pair[0],999,false,g.CROW)
	check(f.phase=="charge" and g.kills==1,"one unmarked kill does not cancel")
	g.damage(pair[1],999,false,g.CROW)
	frames(1)
	check(f.phase=="idle" and g.enemies.is_empty() and g.kills==2 and f.counters==0,"two unmarked kills cancel cleanly")
	g.hero=g.CENTER+Vector2.RIGHT*95
	g.elapsed=f.rules.events[1]-DT*0.5
	frames(1)
	check(f.index==2 and f.phase=="charge" and f.lit==[false,false] and f.dir==Vector2.RIGHT,"fresh pair sweeps from far side")
	for e in f.spiders.duplicate(): f.contact(g,e,g.current())
	check(f.friendly and f.counters==1,"second web claimed")
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.counters==0 and f.owner<0 and f.spiders.is_empty(),"restart clears moving web")
	check(f.lit==[false,false] and not f.friendly and f.hits==0,"restart clears all marks")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.notice_left==0,"new act disables webs")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.spiders
	weapon()
	forms()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: sweep(sub)
	evade(0)
	evade(1)
	dash_through()
	cleanup()
	print("loom spider failures: ",errors)
	quit(1 if errors else 0)
