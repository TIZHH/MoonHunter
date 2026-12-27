extends SceneTree

var g
var errors=0

func check(ok,reason):
	if ok: return
	printerr("FAIL ",reason)
	errors+=1

func setup(mask):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt(true)
	g.enemies.clear()
	return g.spawn(0,g.hero+Vector2.RIGHT*100)

func strike(foe,reach=0.0):
	g.traits.strike(g,g.current(),foe,g.hero,Vector2.RIGHT,reach)
	check(g.traits.progress(g)>=0 and g.traits.progress(g)<=1 and g.traits.hint(g).length()<=12,"trait HUD bounds")

func reset_wave():
	var old=g.traits
	g.start_wave()
	check(not is_same(g.traits,old) and g.traits.progress(g)==0 and g.zones.is_empty(),"clean wave "+str(g.current()))

func crow():
	var e=setup(g.CROW)
	var t=g.traits
	var distance=t.rules.primary[g.CROW].distance
	t.tick(g,0.1,distance-1)
	strike(e)
	check(e.ice==0,"partial draw has no effect")
	t.tick(g,0.1,200)
	check(t.progress(g)==1,"dash charge capped")
	var far=g.spawn(0,e.p+Vector2(265,0))
	var side=g.spawn(0,e.p+Vector2(50,90))
	var near=g.spawn(0,e.p+Vector2(70,0))
	var mid=g.spawn(0,e.p+Vector2(140,0))
	g.exchange_decks()
	t.strike(g,g.CROW,e,g.hero,Vector2.RIGHT)
	g.exchange_decks()
	check(e.ice==0 and t.progress(g)==1,"off-mask arrow cannot spend draw")
	strike(e)
	check(e.ice>0 and near.ice>0 and mid.ice>0 and far.ice==0 and side.ice==0,"first three in ray order")
	check(t.progress(g)==0 and e.hp==e.maxhp,"draw spent without bonus damage")
	e.hp=0
	t.tick(g,0.1,distance)
	strike(e)
	check(far.ice>0,"lethal arrow still projects the ray")
	t.tick(g,0.1,distance)
	reset_wave()

func fox():
	var e=setup(g.FOX)
	var t=g.traits
	var rule=t.rules.primary[g.FOX]
	strike(e,230)
	check(t.guard_time==0,"enhanced swing uses its actual reach")
	strike(e,137)
	t.tick(g,rule.duration+0.01,0)
	check(t.guard_time==0,"unused guard expires")
	strike(e,137)
	g.shots.append({"mask":g.CROW,"t":1.0})
	g.shots.append({"mask":-1,"t":0.0})
	g.projectile(g.hero+Vector2.RIGHT*90,Vector2.LEFT*1800)
	g.shots.back().gold_tail=true
	g.projectile(g.hero+Vector2.RIGHT*25,Vector2.LEFT)
	t.tick(g,0.1,0)
	check(g.parries==1 and g.shots.size()==3 and g.banner_won and t.guard_time==0,"swept golden intercept spends exactly one guard")
	strike(e,137)
	check(t.guard_time==0,"guard cooldown")
	g.shots.clear()
	t.tick(g,rule.cooldown+0.01,0)
	strike(e,137)
	check(t.guard_time>0,"guard ready again")
	reset_wave()

func wolf():
	var e=setup(g.WOLF)
	var t=g.traits
	var rule=t.rules.primary[g.WOLF]
	t.tick(g,rule.charge*0.8,0)
	t.tick(g,0.1,2)
	strike(e)
	check(t.road==null and t.progress(g)==0,"motion interrupts partial steady aim")
	t.tick(g,rule.charge,0)
	t.tick(g,0.1,10)
	strike(e)
	check(g.fire_crossing(g.hero,e.p)!=null and e.burn>0 and e.fire_owner==g.WOLF,"charged shot heats lane and ignites")
	g.update_zones(0.15)
	t.tick(g,rule.charge,0)
	strike(e)
	check(g.zones.size()==1 and e.hp==e.maxhp,"no wall hit or stacking")
	g.update_zones(rule.duration)
	t.tick(g,0.01,1)
	check(t.road==null and g.fire_crossing(g.hero,e.p)==null,"fire lane expires")
	t.tick(g,rule.charge,0)
	strike(e)
	reset_wave()

func stag():
	var e=setup(g.STAG)
	var t=g.traits
	var rule=t.rules.primary[g.STAG]
	strike(e)
	t.tick(g,rule.window+0.01,0)
	check(t.rounds==0,"broken streak expires")
	for i in int(rule.rounds)-1: strike(e)
	check(t.post==null,"incomplete streak")
	strike(e)
	g.update_zones(0.1)
	for i in int(rule.rounds): strike(e)
	var post=g.dash_post(Vector2.RIGHT)
	check(post!=null and g.zones.size()==1 and e.hp==e.maxhp,"one charged post with no automatic hit")
	g.do_dash()
	check(post!=null and not post.charged,"dash discharges the post")
	g.update_zones(rule.duration)
	t.tick(g,0.01,0)
	check(t.post==null and g.zones.is_empty(),"short post expires")
	for i in int(rule.post_limit): g.zone("post",g.hero+Vector2.UP*(i+1)*50,8.0)
	for i in int(rule.rounds): strike(e)
	check(t.post==null and g.zones.size()==rule.post_limit,"active pillars retain priority")
	reset_wave()

func _initialize():
	g=load("res://scripts/combat.gd").new()
	crow()
	fox()
	wolf()
	stag()
	g.free()
	print("Mask trait failures: ",errors)
	quit(1 if errors else 0)
