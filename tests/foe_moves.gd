extends SceneTree

var g
var errors=0

func check(ok,reason):
	if ok: return
	errors+=1
	printerr("FAIL ",reason)

func prepare(id):
	g.begin_hunt(true)
	g.enemies.clear()
	var pos=g.hero+Vector2.RIGHT*(95 if id=="core" else 240)
	var e=g.foes.spawn(g,id,pos)
	g.update_enemy(e,0.01,null)
	check(e.windup==0 and e.k<g.BOSS and g.hp==8,id+" arrival grace")
	e.cd=0
	g.update_enemy(e,0.01,null)
	check(e.windup>0 and e.launch==e.p,id+" warning")
	return e

func release(e):
	g.update_enemy(e,g.foes.rules[e.breed].windup+0.01,null)

func dodge_and_interrupt(id):
	var e=prepare(id)
	var lock=e.lock
	var dir=e.dir
	g.hero+=Vector2.DOWN*190
	var safe=g.hero
	release(e)
	if id=="frog":
		check(e.charge>0 and e.p==e.launch,"frog starts flight")
		g.update_enemy(e,g.foes.rules.frog.duration+0.01,null)
		check(e.p==lock and e.charge==0,"frog lands at original lock")
	check(g.hp==8 and g.hero==safe and e.lock==lock and e.dir==dir,id+" sidestep after lock")
	e=prepare(id)
	g.chill(e,3)
	check(e.windup==0 and e.charge==0 and e.cd>0,id+" freeze cancels")
	g.update_enemy(e,0.2,null)
	check(e.hp>0 and g.hp==8 and not e.spent,id+" interrupt safe")
	if id=="core":
		var bystander=g.spawn(0,e.p+Vector2.UP*30)
		g.damage(e,e.hp,true,g.FOX)
		check(bystander.hp==bystander.maxhp,"disarmed core cannot explode")

func hook():
	var e=prepare("hook")
	var start=g.hero
	release(e)
	check(g.hp==7 and is_equal_approx(start.distance_to(g.hero),g.foes.rules.hook.drag),"hook lands and pulls")
	e=prepare("hook")
	var bait=g.zone("bait",e.p.lerp(g.hero,0.5),3)
	bait.caught=0
	release(e)
	check(g.hp==8 and g.hero==start and bait.caught==1,"decoy catches hook after lock")
	e=prepare("hook")
	g.invul=0.1
	release(e)
	check(g.hp==8 and g.hero==start,"invulnerable hunter is not dragged")

func frog():
	var e=prepare("frog")
	release(e)
	g.update_enemy(e,g.foes.rules.frog.duration*0.95,null)
	check(g.hp==8 and e.charge>0,"no contact damage in flight")
	g.update_enemy(e,0.1,null)
	check(g.hp==7 and e.charge==0,"landing hits once")
	e=prepare("frog")
	release(e)
	g.interrupt_attack(e,g.MINT)
	check(e.charge==0 and e.cd>0,"midair interruption")

func smith():
	var e=prepare("smith")
	var front=g.spawn(0,e.p+e.dir*100)
	var back=g.spawn(0,e.p-e.dir*100)
	var start=g.hero
	release(e)
	check(g.hp==7 and g.hero==start+e.dir*g.foes.rules.smith.push,"gust displaces hunter")
	check(front.push.dot(e.dir)>0 and back.push==Vector2.ZERO,"gust moves foes inside cone only")

func core(dangerous):
	var e=prepare("core")
	var rule=g.foes.rules.core
	var owner=g.FOX
	var second=g.foes.spawn(g,"core",e.p+Vector2.LEFT*38)
	var outside=g.spawn(0,e.p+Vector2.UP*(rule.radius+1))
	var victims=[]
	for i in int(rule.limit)+2:
		var mob=g.spawn(3,e.p+Vector2.from_angle(i*0.7)*75)
		mob.hp=rule.damage+5
		victims.append(mob)
	if dangerous:
		g.exchange_decks()
		release(e)
	else:
		g.damage(e,e.hp,true,owner)
	# Even if a delayed callback arrives, death should not repeat the blast.
	g.foes.on_death(g,e,owner)
	var hit=0
	for mob in victims:
		if mob.hp==5: hit+=1
	check(hit==rule.limit and outside.hp==outside.maxhp and second.hp==second.maxhp,"blast radius, cap and no recursion")
	check(g.hp==(7 if dangerous else 8) and e.hp<=0 and e.spent,"only a timed blast hurts the hunter")
	check(g.dealt[owner]==e.maxhp+rule.damage*rule.limit and g.dealt[g.CROW]==0,"blast owner and no double count")
	check(g.kills==1 and g.final_hits[owner]==1 and g.drops.size()==1,"one core kill and drop")

func _initialize():
	g=load("res://scripts/combat.gd").new()
	for id in ["hook","frog","smith","core"]: dodge_and_interrupt(id)
	hook()
	frog()
	smith()
	core(false)
	core(true)
	g.free()
	print("Route foe failures: ",errors)
	quit(1 if errors else 0)
