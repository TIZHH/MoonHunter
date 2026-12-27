extends SceneTree

const POST=Vector2(380,350)
const POWER=1.5
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if ok: return
	errors+=1
	printerr("FAIL ",message)

func setup(owner):
	g.pair=[owner,(owner+1)%4]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	g.enemies.clear()
	g.hero=POST+Vector2(0,165)
	g.power=POWER
	g.other_power=1.0
	g.switch_mask()
	g.borrowed.armed=true
	g.borrowed.left=2
	g.borrowed.source=owner
	g.weapon_swing=true
	return g.post_shot.rules[owner]

func dummy(x,y=0):
	var e=g.spawn(0,POST+Vector2(x,y))
	e.hp=500.0
	e.maxhp=e.hp
	e.mark=3.0
	return e

func shoot(owner):
	var aim=g.post_shot.fire(g,POST,owner)
	check(g.borrowed.armed and g.borrowed.left==2,"no loan charges spent")
	check(g.weapon_contact==null and g.bond.count==0 and g.swaps==0,"no weapon or card procs")
	check(g.enemies.all(func(e):return e.stored==0),"no fuse storage")
	check(g.dealt[g.current()]==0 and g.post_shot.selected.is_empty(),"credit and release")
	return aim

func crow():
	var rule=setup(g.CROW)
	var rear=dummy(-120)
	var flank=dummy(0,150)
	var distant=dummy(440)
	for x in [350,260,170,80]: dummy(x)
	check(shoot(g.CROW)==Vector2.RIGHT,"aim from post, not hero")
	check(rear.hp==500 and flank.hp==500 and distant.hp==500,"forward line and nearest first")
	check(g.dealt[g.CROW]==rule.limit*rule.damage*POWER,"crow pierce cap")
	check(g.enemies.back().frost==rule.layers,"frost layers")
	shoot(g.CROW)
	check(g.enemies.back().ice>0,"successive bolts freeze")

func fox():
	var rule=setup(g.FOX)
	var ice=dummy(70)
	g.chill(ice,3,g.CROW)
	for x in [135,180,250]: dummy(x)
	for x in [-90,260,200,110,60]: g.projectile(POST+Vector2(x,0),Vector2.LEFT)
	g.shots.back().gold_tail=true
	g.shots.append({"mask":g.CROW,"t":1.0,"p":POST+Vector2(30,0)})
	shoot(g.FOX)
	check(ice.ice==0 and ice.maxhp-ice.hp==(rule.damage+rule.shatter)*POWER,"shatter")
	check(g.dealt[g.FOX]==(rule.damage*rule.limit+rule.shatter)*POWER,"fox line cap")
	check(g.banner_won and g.parries==rule.intercepts and g.shots.size()==3,"gold tail and interception cap")
	check(g.shots[0].p.x<POST.x and g.shots[1].p.x==POST.x+260 and g.shots[2].mask==g.CROW,"rear, far and friendly shots survive")
	setup(g.FOX)
	g.projectile(POST+Vector2.UP*90,Vector2.DOWN)
	check(shoot(g.FOX)==Vector2.UP and g.shots.is_empty(),"no enemy, intercept nearest shot")

func wolf():
	var rule=setup(g.WOLF)
	var far=dummy(80,155)
	var fifth=dummy(95,-70)
	for y in [60,-45,40,0]: dummy(80,y)
	shoot(g.WOLF)
	check(far.burn==0 and fifth.burn==0 and g.dealt[g.WOLF]==rule.limit*rule.damage*POWER,"blast radius and cap")
	check(g.enemies.back().fire_owner==g.WOLF and g.enemies.back().burn>0,"ignite ownership")
	setup(g.WOLF)
	var frozen=dummy(85)
	var outside=dummy(290)
	g.chill(frozen,3,g.CROW)
	shoot(g.WOLF)
	check(outside.burn>0 and outside.fire_owner==g.WOLF,"primary impact starts ice to fire reaction")

func stag():
	for fire in [false,true]:
		var rule=setup(g.STAG)
		var first=dummy(65)
		if fire: g.ignite(first,0,g.WOLF)
		else: g.chill(first,1,g.CROW)
		for x in [205,345,485,625]: dummy(x)
		shoot(g.STAG)
		check(g.dealt[g.STAG]==rule.limit*rule.damage*POWER and g.enemies.back().hp==500,"bounded chain")
		for i in range(1,int(rule.limit)):
			var e=g.enemies[i]
			check(e.maxhp-e.hp==rule.damage*POWER,"one hit per jump")
			check((e.burn>0 and e.fire_owner==g.STAG) if fire else e.frost==rule.layers,"chain carries status")

func capture():
	var rule=setup(g.CROW)
	g.exchange_decks()
	g.hero=POST
	g.mask_cd=0
	g.outpost.begin(true)
	g.outpost.phase="open"
	g.outpost.p=POST
	g.outpost.left=g.outpost.rules.window
	var victim=dummy(110)
	g.outpost.tick(g,g.outpost.rules.capture)
	g.switch_mask()
	for i in int(g.outpost.rules.shots)-1:
		g.elapsed+=g.outpost.rules.interval
		g.outpost.tick(g,g.outpost.rules.interval)
	check(g.outpost.owner==g.CROW and g.current()==g.FOX,"capturer retained")
	check(victim.maxhp-victim.hp==g.outpost.rules.shots*rule.damage*POWER and g.dealt[g.FOX]==0,"full volley keeps original power and credit")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=16
	for owner in 4:
		setup(owner)
		check(shoot(owner)==Vector2.RIGHT,"empty field fallback")
	crow()
	fox()
	wolf()
	stag()
	capture()
	print("post shot failures: ",errors)
	quit(1 if errors else 0)
