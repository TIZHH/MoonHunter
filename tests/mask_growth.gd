extends SceneTree

const DT=1.0/60
var g
var growth
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func setup(mask):
	g.pair=[mask,(mask+1)%4]
	g.free_build.begin(g)
	g.begin_hunt(false,false,true)
	g.free_build.apply(g)
	g.start_wave()
	g.enemies.clear()
	g.attack_cd=99
	g.next_spawn=99
	g.invul=99

func target(offset,hp=500):
	var e=g.spawn(0,g.hero+offset)
	e.hp=hp
	e.maxhp=hp
	e.speed=0
	return e

func advance(frames):
	for i in frames: growth.tick(g,DT)

func fire():
	g.attack(g.current(),g.hero,Vector2.RIGHT,0,1.0,-1,false,true)

func choices():
	for mask in 4:
		setup(mask)
		check(growth.options(mask)==[0,4,1],"two forms and a passive")
		check(not growth.take(mask,2) and not growth.take(mask,3),"locked follow-ups")
		check(growth.take(mask,1) and not growth.take(mask,1),"take exactly once")
		check(growth.options(mask)==[0,4,2],"branch unlock")
		check(growth.take(mask,2) and growth.options(mask)==[0,4,3],"last branch unlock")
		check(growth.take(mask,3) and growth.take(mask,0) and growth.options(mask).is_empty(),"four picks complete")
		check(growth.options(g.pair[1])==[0,4,1],"independent partner")
		g.start_wave()
		check(growth.owned[mask].size()==4,"carry picks across acts")
	check(not growth.take(-1,0) and not growth.take(4,1) and not growth.take(1,5),"invalid picks")

func full(mask):
	setup(mask)
	for id in 4: growth.take(mask,id)

func crow():
	full(g.CROW)
	var near=target(Vector2.RIGHT*34)
	fire()
	check(g.shots.size()==3,"crow three arrows")
	for i in 8: g.update_shots(DT)
	check(near.frost==2 and g.dealt[g.CROW]==g.weapon(g.CROW).damage,"one arrow per enemy per volley and two frost")
	g.shots.clear()
	g.enemies.clear()
	var main=target(Vector2.ZERO,1)
	var frozen=target(Vector2.UP*46,1)
	var first=target(Vector2.RIGHT*170)
	var second=target(Vector2.RIGHT*290)
	g.chill(main,3)
	g.chill(frozen,3)
	g.switch_mask()
	g.hit(main,10,g.FOX)
	check(frozen.hp<=0 and growth.active.size()==4,"fox shatter triggers one capped four-crystal burst")
	var credit=g.dealt[g.CROW]
	advance(72)
	check(first.frost==2 and second.frost==2,"crystal jumps to enemy beyond initial reach")
	check(g.dealt[g.CROW]>credit and growth.active.is_empty(),"crow owns follow-up after swap")
	g.enemies.clear()
	var seed=target(Vector2.ZERO,1)
	var chained=target(Vector2.RIGHT*160,1)
	var witness=target(Vector2.RIGHT*230)
	g.chill(seed,3)
	g.chill(chained,1)
	g.damage(seed,2,false,g.CROW)
	advance(26)
	check(chained.hp<=0 and witness.hp<witness.maxhp,"crystal freezes and shatters")
	check(growth.active.size()<=4,"crystal kill cannot spawn another generation")

func fox():
	full(g.FOX)
	var behind=target(Vector2.LEFT*117)
	var enemy=target(Vector2.RIGHT*229)
	fire()
	check(behind.hp<behind.maxhp and growth.active.size()==1,"full circle and one wave per swing")
	for i in 3: g.projectile(g.hero+Vector2.RIGHT*160,Vector2.ZERO)
	g.switch_mask()
	advance(29)
	var after=enemy.hp
	check(after<enemy.maxhp and g.shots.size()==3,"outgoing slash pierces without parry")
	advance(35)
	check(enemy.hp<after and g.shots.size()==1 and g.parries==2,"return cuts and parries twice")
	check(growth.active.is_empty(),"return retires")

func wolf():
	full(g.WOLF)
	var foe=target(Vector2.RIGHT*46)
	fire()
	check(g.shots.size()==7 and g.weapon(g.WOLF).hit_cap==5,"wider capped shotgun")
	for frame in 12: g.update_shots(DT)
	check(growth.active.size()==1,"one seed per volley")
	g.shots.clear()
	var edge=target(Vector2.RIGHT*195)
	advance(29)
	check(foe.burn>0 and growth.active.size()==3,"delayed ignition and three sparks")
	var after=foe.hp
	advance(40)
	var extra=growth.card(g.WOLF,2).damage+growth.card(g.WOLF,3).damage
	check(is_equal_approx(after-foe.hp,extra*g.power),"one spark and one hot detonation per target")
	check(edge.burn>0 and growth.active.is_empty(),"sparks reach beyond seed")

func stag():
	full(g.STAG)
	var a=target(Vector2.RIGHT*160)
	var b=target(Vector2.LEFT*160)
	var c=target(Vector2.UP*160)
	fire()
	check([a,b,c].all(func(e):return e.hp<e.maxhp),"radial staff reaches disconnected targets")
	check(growth.active.size()==1,"single delayed bolt")
	check(a.ice>0 and b.frost==2 and c.frost==2,"frost triangle combines with first contact")
	# An icebound first target reacts immediately with ignite. Start a
	# fresh pair to measure the delayed wire without this separate reaction.
	full(g.STAG)
	a=target(Vector2.RIGHT*160)
	b=target(Vector2.LEFT*160)
	var middle=target(Vector2.ZERO)
	# Recreate the one layer previously supplied by the lead wire.
	g.chill(a,1,g.CROW)
	g.ignite(a,0,g.WOLF)
	g.chill(b,1,g.CROW)
	growth.strike(g,g.STAG,a,g.hero,Vector2.RIGHT)
	advance(22)
	check(middle.hp==middle.maxhp,"first strike leaves a contact")
	growth.strike(g,g.STAG,b,g.hero,Vector2.LEFT)
	advance(22)
	check(middle.hp<middle.maxhp and middle.ice>0 and middle.burn>0,"wire triggers fire and group freeze")
	full(g.STAG)
	a=target(Vector2.RIGHT*160)
	b=target(Vector2.LEFT*160)
	middle=target(Vector2.ZERO)
	g.chill(a,1,g.CROW)
	for endpoint in [a,b]:
		growth.strike(g,g.STAG,endpoint,g.hero,Vector2.RIGHT)
		advance(22)
	check(middle.frost==2 and middle.burn==0 and middle.ice==0,"cold wire alone adds two layers")

func lifecycle():
	full(g.CROW)
	for i in 15:
		var e=target(Vector2.ZERO,1)
		g.chill(e,3)
		g.damage(e,1,false,g.CROW)
	check(growth.active.size()==int(growth.rules.pool),"growth pool is bounded")
	g.start_wave()
	check(growth.active.is_empty() and growth.pool.all(func(a):return a.is_empty()),"wave frees every reference")
	check(g.weapon(g.CROW).count==3,"profile survives wave")
	g.free_build.reset()
	check(g.weapon(g.CROW).count==1,"ordinary bow unchanged")
	growth.reset()
	check(growth.owned==[[],[],[],[]],"clear run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	growth=g.growth
	choices()
	crow()
	fox()
	wolf()
	stag()
	lifecycle()
	print("mask growth failures: ",errors)
	quit(1 if errors else 0)
