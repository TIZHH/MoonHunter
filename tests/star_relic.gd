extends "res://tests/ferry_play.gd"

func setup(lead=0):
	g.new_hunt()
	g.pair=[g.CROW,g.WOLF]
	for i in 2: g.free_build.advance()
	g.free_build.edit=lead
	g.wave=g.free_build.stage
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(g.star.active and f.active and f.left==0 and f.counters==0,"steppe starts without a fragment")
	f.drop(g,g.CENTER)
	check(f.p==g.CENTER and f.left==f.rules.duration,"fresh fragment")

func target(point):
	var e=g.spawn(0,point)
	e.maxhp=500
	e.hp=e.maxhp
	e.speed=0
	return e

func expiry():
	setup()
	var delta=Vector2.RIGHT*(f.rules.radius+1)
	check(not f.echo(g,f.p+delta,g.CROW),"outside echo radius")
	check(not f.shade(g,f.p,f.p,g.WOLF),"stationary shade")
	check(not f.shade(g,f.p+delta,f.p+2*delta,g.WOLF),"line extension alone cannot activate")
	var wall=g.zone("wall",f.p,1.0)
	wall.axis=delta
	f.tick(g,DT)
	check(f.left>0 and f.counters==0,"wall is not a footprint")
	f.tick(g,f.left+DT)
	check(f.left==0 and not f.echo(g,f.p,g.CROW) and not f.shade(g,f.p-delta,f.p+delta,g.WOLF),"expired fragment")

func echo_freeze():
	setup()
	var r=f.rules.echo
	var oracle=target(f.p+Vector2.UP*50)
	oracle.oracle=true
	var burrow=target(f.p+Vector2.DOWN*65)
	burrow.burrow=true
	var outside=target(f.p+Vector2.LEFT*(r.reach+1))
	var group=[]
	for i in int(r.limit)+1:
		group.append(target(f.p+Vector2.RIGHT*(r.reach-i*24)))
	check(f.echo(g,f.p+Vector2.UP*f.rules.radius,g.CROW),"echo includes radius boundary")
	check(f.kind==g.ECHO and f.left==0 and f.hits==r.limit,"one bounded pull")
	check(not f.echo(g,f.p,g.CROW) and not f.shade(g,f.p,g.hero+Vector2.RIGHT*130,g.WOLF),"fragment cannot be spent twice")
	var late=target(f.p)
	key(KEY_Q)
	f.tick(g,r.delay-DT)
	check(group.back().p.distance_to(f.p)<=r.gather and group.back().ice<=0,"pull before freeze")
	f.tick(g,2*DT)
	check(f.owner==g.CROW and g.current()==g.WOLF and f.counters==1,"delayed ownership")
	check(group.filter(func(e):return e.ice>0).size()==r.limit and group.front().ice<=0,"nearest five frozen")
	check(oracle.ice<=0 and burrow.ice<=0 and outside.ice<=0 and late.ice<=0,"exclude fixed, burrow, distant and late targets")

func shade_line():
	setup()
	var r=f.rules.shade
	var left=f.p+Vector2.LEFT*100+Vector2.DOWN*f.rules.radius
	var right=left+Vector2.RIGHT*200
	var a=left+Vector2.LEFT*r.extension
	var b=right+Vector2.RIGHT*r.extension
	var missed=target(left)
	missed.p.y+=r.width+missed.r+1
	var first=target(a)
	var last=target(b)
	check(f.shade(g,left,right,g.WOLF),"tangent segment activates both extensions")
	check(f.a==a and f.b==b and f.kind==g.SHADE and f.hits==2,"both extended ends")
	check(missed.hp==missed.maxhp and first.weak>0 and last.weak>0,"finite slash width and weakness")
	check(g.dealt[g.WOLF]==2*r.damage and f.owner==g.WOLF,"shade damage credited before weakness")
	f.drop(g,g.CENTER)
	g.enemies.clear()
	for i in int(r.limit)+2: target(f.p)
	var oracle=target(f.p+Vector2.RIGHT*160)
	oracle.oracle=true
	check(f.shade(g,g.CENTER+Vector2.LEFT*150,g.CENTER+Vector2.RIGHT*150,g.CROW),"next fragment")
	check(f.counters==2 and f.hits==r.limit and g.dealt[g.CROW]==r.limit*r.damage,"shade damage cap")
	check(oracle.weak>0 and g.enemies.filter(func(e):return e.weak>0).size()==r.limit,"one hit each, reserving an oracle slot")

func fire_guard():
	setup(1)
	var r=f.rules.fire
	g.hero=f.p+Vector2.LEFT*f.rules.radius
	g.elements_tool.cast(g,g.FIRE,false)
	f.tick(g,DT)
	check(f.left>0 and f.counters==0,"footprint still underfoot")
	key(KEY_Q)
	g.hero+=Vector2.LEFT*48
	g.elements_tool.tick(g,DT)
	f.tick(g,DT)
	check(g.current()==g.CROW and f.kind==g.FIRE and f.owner==g.WOLF and f.charges==r.charges,"trail keeps original owner after switching")
	var enemy=target(f.orb+Vector2.RIGHT*120)
	var span=Vector2.RIGHT*(r.radius+12)
	var old=f.orb-span
	var shot={"mask":-1,"p":f.orb+span,"v":span,"t":1.0}
	var special=shot.duplicate()
	special.gold_tail=true
	var friendly=shot.duplicate()
	friendly.mask=g.CROW
	check(not f.intercept(g,special,old) and not f.intercept(g,friendly,old),"no special or friendly interception")
	check(not f.intercept(g,shot,shot.p),"outside guard orb")
	check(f.intercept(g,shot,old) and not f.intercept(g,shot,old),"one intercept per projectile")
	for i in int(r.charges)-1: check(f.intercept(g,shot.duplicate(),old),"intercept across orb")
	check(not f.intercept(g,shot.duplicate(),old) and f.charges==0 and f.hits==r.charges,"no fourth intercept")
	check(enemy.fire_owner==g.WOLF and enemy.burn>0 and g.dealt[g.WOLF]==r.charges*r.damage,"return fire owner and damage")
	f.tick(g,DT)
	check(f.counters==1 and f.charges==0,"remaining trail cannot refill an empty guard")

func overlapping_fragments():
	setup(1)
	g.elements_tool.cast(g,g.FIRE,false)
	g.hero+=Vector2.LEFT*48
	g.elements_tool.tick(g,DT)
	f.tick(g,DT)
	key(KEY_Q)
	f.drop(g,g.CENTER)
	f.tick(g,DT)
	check(f.left>0 and f.charges==f.rules.fire.charges and f.counters==1,"existing orb cannot consume a second fragment")
	var enemy=target(g.CENTER+Vector2.UP*130)
	check(f.echo(g,f.p,g.CROW),"a different link can use the next fragment")
	var hits=f.hits
	var shot={"mask":-1,"p":f.orb,"v":Vector2.RIGHT,"t":1.0}
	check(f.intercept(g,shot,f.orb-Vector2.RIGHT) and enemy.fire_owner==g.WOLF,"old orb keeps original owner")
	check(f.owner==g.CROW and f.hits==hits and f.counters==2,"orb interception does not count toward new echo")
	g.finish_wave()
	g.launch_wave()
	f.drop(g,g.CENTER)
	check(not f.active and f.left==0 and f.time==0 and f.orb_time==0 and f.charges==0 and f.counters==0,"no pending effect or drop on another road")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.relic
	expiry()
	echo_freeze()
	shade_line()
	fire_guard()
	overlapping_fragments()
	print("star relic failures: ",errors)
	quit(1 if errors else 0)
