extends SceneTree

const START=Vector2(480,350)
const FINISH=Vector2(620,350)
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if ok: return
	errors+=1
	printerr("FAIL ",reason)

func setup(first,second):
	g.pair=[first,second]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	g.enemies.clear()
	g.hero=START
	g.power=1.0
	# A stray call to hit() would spend this and charge a marked dummy.
	g.borrowed.source=second
	g.borrowed.left=2
	g.borrowed.armed=true
	return g.bond.combo(g)

func dummy(pos):
	var e=g.spawn(0,pos)
	e.hp=500.0
	e.maxhp=e.hp
	e.mark=3.0
	return e

func isolated(label):
	check(g.borrowed.left==2 and g.borrowed.armed and g.swaps==0,label+" no borrow or cast")
	check(g.bond.count==0 and g.enemies.all(func(e):return e.stored==0),label+" no weapon or fuse charge")

func release():
	g.bond.ready=true
	g.finish_resonance(START,START)
	check(g.bond.ready,"blocked dash saves charge")
	g.finish_resonance(START,FINISH)
	g.finish_resonance(START,FINISH)
	check(not g.bond.ready and g.resonance_uses==1,"one charge per dash")

func reserves():
	for partner in 4:
		setup(g.FOX if partner==g.CROW else g.CROW,partner)
		var rule=g.bond.rules.reserve[partner]
		var e=dummy(START+Vector2(40,0))
		var near=dummy(START+Vector2(105,0))
		var far=dummy(START+Vector2(162,0))
		if partner==g.FOX:
			for x in [95,40]: g.projectile(START+Vector2(x,0),Vector2.LEFT)
		for i in 3: g.weapon_landed(g.current(),e,START,Vector2.RIGHT)
		check(not g.bond.ready and g.bond.count==3 and e.hp==e.maxhp,rule.name+" waits")
		g.weapon_landed(g.current(),e,START,Vector2.RIGHT)
		check(g.bond.ready and e.maxhp-e.hp==rule.damage,rule.name+" fourth hit")
		match partner:
			g.CROW: check(e.ice>0 and near.ice==0,"single ice lock")
			g.FOX: check(g.parries==1 and g.shots.size()==1 and g.shots[0].p.x==START.x+95,"nearest bullet only")
			g.WOLF: check(e.burn>0 and e.fire_owner==partner and near.burn==0,"ignite ownership")
			g.STAG: check(near.maxhp-near.hp==rule.damage and far.hp==far.maxhp,"one jump")
		check(g.dealt[partner]==rule.damage*(2 if partner==g.STAG else 1),rule.name+" attribution")
		isolated(rule.name)
		# The next lethal fourth hit still helps while the dash is banked.
		e.hp=0
		var before=near.hp
		for i in 4: g.weapon_landed(g.current(),e,START,Vector2.RIGHT)
		check(g.bond.ready and near.hp<before,rule.name+" retarget on kill")
		release()

func sweeps():
	for key in ["01","02","03","12"]:
		var a=int(key[0])
		var b=int(key[1])
		var rule=setup(b,a)
		check(rule==g.bond.rules.combos[key],"reverse pair "+key)
		var outside=dummy(FINISH+Vector2(-90,0) if key=="12" else START+Vector2(-300,-130))
		var pack=[]
		for i in int(rule.limit)+1:
			var p=FINISH+Vector2(50+20*i,0)
			if key=="01": p=START+Vector2(15*i,0)
			if key=="02": p=FINISH+Vector2(85,10*i)
			if key=="03": p=FINISH+Vector2(30+70*i,0)
			pack.append(dummy(p))
		if key=="12": g.ignite(pack[0],0,g.WOLF)
		release()
		check(outside.hp==outside.maxhp and pack.back().hp==pack.back().maxhp,key+" range and cap")
		for i in int(rule.limit):
			var e=pack[i]
			var amount=rule.damage
			match key:
				"01":
					amount+=rule.shatter
					check(e.ice==0 and e.immune>0,"frozen then shattered")
				"02": check(e.ice>0 and e.burn>0 and e.p.distance_to(FINISH)<=rule.core+0.01,"vortex pull and statuses")
				"03": check(e.ice>0 if i==0 else e.frost==rule.spread,"frost jumps")
				"12":
					if i==0: amount+=rule.bonus
					check(e.burn>0 and e.fire_owner==g.WOLF,"flame arc ignition")
			check(e.maxhp-e.hp==amount,key+" damage "+str(i))
		isolated(key)

func counter():
	var rule=setup(g.FOX,g.STAG)
	var e=dummy(FINISH+Vector2(180,0))
	g.projectile(FINISH,Vector2.DOWN)
	release()
	check(g.parries==1 and e.maxhp-e.hp==rule.damage,"immediate counter")
	g.hero=START-Vector2(180,0)
	for i in int(rule.limit):
		g.projectile(FINISH+Vector2(rule.radius+5+i,0),Vector2.LEFT*300)
	g.bond.tick(g,0.1)
	check(g.shots.size()==1 and g.parries==rule.limit and g.bond.field_left==0,"fixed guard and lifetime cap")
	check(g.dealt[g.STAG]==rule.damage*rule.limit and g.dealt[g.FOX]==0,"reflected damage owner")
	isolated(rule.name)

func rush():
	var rule=setup(g.FOX,g.STAG)
	var rusher=g.spawn(1,FINISH+Vector2.RIGHT*40)
	var boss=g.spawn(g.BOSS,FINISH)
	rusher.charge=130
	boss.charge=130
	release()
	check(rusher.charge==0 and boss.charge==130 and g.bond.field_hits==1,"only normal rush interrupted")
	check(rusher.hp==rusher.maxhp-rule.damage,"rusher counter")
	for i in 3: g.projectile(FINISH,Vector2.LEFT)
	g.bond.tick(g,0.02)
	check(g.shots.size()==1 and g.bond.field_left==0,"shared counter budget")

func web():
	var rule=setup(g.WOLF,g.STAG)
	var a=dummy(START)
	var b=dummy(FINISH)
	var middle=START.lerp(FINISH,0.5)+Vector2(0,32)
	var late=dummy(middle+Vector2(0,70))
	release()
	check(a.burn>0 and b.burn>0 and late.hp==late.maxhp,"both endpoints")
	late.p=middle
	g.bond.tick(g,0.1)
	check(late.maxhp-late.hp==rule.damage and late.burn==0,"enter wire away from flames")
	late.p=FINISH
	g.bond.tick(g,0.1)
	check(late.maxhp-late.hp==rule.damage and late.burn==0 and a.maxhp-a.hp==rule.damage,"one hit per visitor")
	for i in int(rule.limit)-2: dummy(START+Vector2(i,0))
	g.bond.tick(g,0.1)
	check(g.bond.field_left==0 and g.enemies.back().hp==500 and g.dealt[g.STAG]==rule.limit*rule.damage,"web cap")
	isolated(rule.name)

func cleanup():
	for first in [g.FOX,g.WOLF]:
		var rule=setup(first,g.STAG)
		release()
		g.bond.tick(g,rule.duration+0.01)
		var e=dummy(FINISH)
		g.projectile(FINISH,Vector2.UP)
		g.bond.tick(g,0.1)
		check(e.hp==e.maxhp and g.shots.size()==1,rule.name+" expired")
		setup(first,g.STAG)
		release()
		g.start_wave()
		check(g.bond.field_left==0 and g.bond.field_seen.is_empty() and not g.bond.ready,rule.name+" cleared on wave change")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=16
	reserves()
	sweeps()
	counter()
	rush()
	web()
	cleanup()
	print("bond effects failures: ",errors)
	quit(1 if errors else 0)
