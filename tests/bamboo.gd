extends "res://tests/ferry_play.gd"

func advance(seconds=DT):
	g.elapsed+=seconds
	f.tick(g,seconds)

func event(i):
	g.elapsed=f.rules.events[i]-DT*0.5
	advance()
	check(f.phase=="rustle" and f.foe==null,"no target while the bamboo rustles")

func setup(sub):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	g.free_build.roads[0]=4
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.glade.active and not g.mill.active and not g.spiders.active and not g.ferry.active,"bamboo only")
	check(not f.contact(g,g.current(),sub,false),"no early strike")
	event(0)

func target(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func release():
	for i in 180:
		if f.phase!="rustle": break
		advance()
	check(f.phase=="wave" and f.foe==null,"only the wave leaves the bamboo")
	check(not f.contact(g,g.current(),g.pair[1-g.hand],true),"late attack cannot cancel wave")

func shadow():
	setup(g.FOX)
	check(not f.contact(g,g.CROW,g.CROW,false) and not f.contact(g,g.CROW,g.STAG,true),"invalid reserve cannot spend the warning")
	var axis=f.source.direction_to(f.cover)
	var behind=f.cover+axis*110
	check(f.safe(f.cover) and f.safe(behind),"safe in the grove and directly behind it")
	check(not f.safe(f.source) and not f.safe(g.CENTER),"source and open ground are unsafe")
	check(not f.safe(f.cover-axis*(f.radius+2)),"the infinite ray alone cannot protect the near side")
	check(f.safe(f.cover+Vector2.RIGHT*f.radius) and not f.safe(f.cover+Vector2.RIGHT*(f.radius+1)),"closed near edge")
	var flank=axis.orthogonal()*f.radius
	check(f.safe(behind+flank*1.3) and not f.safe(behind+flank*1.7),"shadow widens with distance")
	release()
	g.hero=behind
	key(KEY_Q)
	var e=target(g.hero.lerp(f.source,0.5))
	for i in 80:
		if f.phase!="wave": break
		advance()
	check(f.phase=="exposed" and f.reason=="shade" and f.counters==1 and g.hp==8,"enter cover after launch to counter")
	check(f.owner==g.CROW and e.ice>0 and g.dealt[g.CROW]>0,"reserve at wave arrival owns counter")

func crossing(dodge):
	setup(g.WOLF)
	release()
	for i in 80:
		if f.front>=f.source.distance_to(g.hero)-65: break
		advance()
	check(g.hp==8 and f.phase=="wave","safe before wave arrives")
	if dodge:
		g.look=g.hero.direction_to(f.source)
		g.do_dash()
		frames(9)
		check(f.front>f.source.distance_to(g.hero),"dash passes through front")
	else:
		advance(0.25)
	check(f.phase=="wave" and f.reason==("dodge" if dodge else "hit"),"resolve a crossing once even on a long frame")
	g.invul=0
	g.dash=0
	g.hero=f.source+Vector2.LEFT*f.front
	advance()
	g.hero=f.cover+f.source.direction_to(f.cover)*100
	for i in 160:
		if f.phase!="wave": break
		advance()
	check(g.hp==(8 if dodge else 7) and f.counters==0 and f.phase=="exposed","no second hit or late cover counter")
	check(f.foe!=null and f.foe.hp==f.foe.maxhp,"dodging alone deals no damage")

func counter(sub):
	setup(sub)
	var r=f.rules.masks[sub]
	var direct=target(g.hero.lerp(f.source,0.5))
	direct.p.y+=r.width+direct.r
	var side=target(f.source+Vector2.DOWN*115)
	if sub==g.FOX: g.chill(direct,3)
	check(f.contact(g,g.current(),sub,false),"direct manual reveal")
	check(f.phase=="exposed" and f.reason=="manual" and f.foe.bamboo_foe and f.owner==sub,"reserve counter on reveal")
	var damage=r.damage+(r.shatter if sub==g.FOX else 0)
	var jump=r.jump_damage if sub==g.STAG else 0
	check(f.foe.maxhp-f.foe.hp==r.foe and direct.maxhp-direct.hp==damage,"foe separate from tangent mob")
	check(side.maxhp-side.hp==jump and f.hits==1+int(sub==g.STAG),"only lightning jumps off line")
	if sub==g.CROW: check(direct.ice>0,"crow freezes")
	if sub==g.FOX: check(direct.ice<=0,"fox shatters")
	if sub==g.WOLF: check(direct.burn>0 and direct.fire_owner==sub,"wolf ignites")
	check(not f.contact(g,g.current(),sub,true) and f.counters==1,"duplicate contact ignored")
	check(g.dealt[sub]==r.foe+damage+jump and g.bond.count==0,"indirect reserve credit without extra assistance")

func boosted():
	setup(g.STAG)
	var r=f.rules.masks[g.STAG]
	g.hero=f.cover+f.source.direction_to(f.cover)*100
	var row=[]
	for i in 8: row.append(target(g.hero.lerp(f.source,0.1+i*0.1)))
	var side=target(f.source+Vector2.DOWN*110)
	key(KEY_Q)
	check(f.contact(g,g.CROW,g.STAG,true) and f.owner==g.STAG and f.reason=="via","through bamboo retains launch pair")
	var hit=row.filter(func(e):return e.hp<e.maxhp)
	check(f.hits==f.rules.limit and hit.size()==f.hits and side.hp==side.maxhp,"jump shares the five-target limit")
	check(row.slice(0,int(f.rules.limit))==hit,"nearest five take priority")
	for e in hit: check(e.maxhp-e.hp==r.damage*f.rules.boost,"one boosted strike per target")
	check(f.foe.maxhp-f.foe.hp==r.foe*f.rules.boost,"boost applies to hidden foe too")
	g.damage(f.foe,999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and g.kills==1,"killing the exposed foe retires it once")
	event(1)
	check(f.source.x<g.CENTER.x and f.counters==1 and f.hits==0,"second side resets local contacts")
	f.contact(g,g.current(),g.CROW,false)
	for i in 130:
		if f.phase=="idle": break
		advance()
	check(f.phase=="idle" and f.foe==null and g.kills==1,"retreat awards no kill")
	event(2)
	release()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.counters==0 and f.foe==null,"next stage clears live wave")

func capacity():
	setup(g.WOLF)
	g.hero=f.source
	var e=target(g.hero)
	while g.enemies.size()<g.MOB_LIMIT: target(g.CENTER)
	check(f.contact(g,g.CROW,g.WOLF,false) and f.foe==null and g.enemies.size()==g.MOB_LIMIT,"no entity overflow")
	check(f.hits==1 and e.burn>0,"point-blank counter still resolves")
	advance(f.rules.exposed+DT)
	check(f.phase=="idle" and g.kills==0,"empty exposure retires without reward")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.bamboo
	shadow()
	crossing(false)
	crossing(true)
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: counter(sub)
	boosted()
	capacity()
	print("bamboo failures: ",errors)
	quit(1 if errors else 0)
