extends "res://tests/free_build.gd"

const BLADE_FILE="res://.build/return-blade-boundary.dat"

func fixture():
	g.save_path=BLADE_FILE
	g.pair=[g.CROW,g.FOX]
	g.variant_index=1 # Ordinary Throw → Fuse
	g.hunt_seed=58101
	g.begin_hunt(true)
	g.hp=5
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(BLADE_FILE)==g.checkpoint,"valid throw checkpoint")
	saved=FileAccess.get_file_as_bytes(BLADE_FILE)
	g.activate("title")
	before=records()

func isolated(note):
	check(records()==before,"unchanged records "+note)
	check(FileAccess.get_file_as_bytes(BLADE_FILE)==saved,"unchanged checkpoint "+note)

func configure():
	key(KEY_P)
	defaults()
	var f=g.free_build
	key(KEY_D)
	key(KEY_F)
	check(f.mains==[g.THROW,g.THROW] and f.returns==[false,false],"locked at first camp")
	start(0)
	key(KEY_E)
	check(f.casts==1 and g.blade.phase=="idle","ordinary throw in act one")
	end_act()
	menu(1)
	for enabled in [true,false,true]:
		key(KEY_F)
		check(f.returns==[enabled,false],"toggle lead blade")
	key(KEY_A)
	key(KEY_F)
	check(f.wind==[1,0] and f.returns==[true,false],"wind and throw remember separate choices")
	key(KEY_D)
	key(KEY_Q)
	key(KEY_F)
	check(f.returns==[true,true],"independent reserve evolution")
	key(KEY_F)
	key(KEY_Q)
	check(f.mains==[g.THROW,g.THROW] and f.returns==[true,false],"restore lead throw only")
	start(1)

func dummy(pos):
	var foe=g.spawn(0,pos)
	foe.speed=0
	foe.hp=1000
	foe.maxhp=foe.hp
	return foe

func sweep():
	g.enemies.clear()
	g.next_spawn=99
	g.invul=99
	var blade=g.blade
	var caster=g.current()
	var home=g.hero
	var origin=home+Vector2.RIGHT*290
	dummy(origin)
	key(KEY_E)
	check(blade.phase=="aim" and blade.origin==origin and blade.owner==caster,"blade waits at throw site")
	check(is_equal_approx(blade.left,blade.rules.aim) and g.wind_evo.kind==0,"fresh aim without wind")
	g.attack_cd=99
	g.enemies.clear()
	key(KEY_Q)
	var reserve=g.current()
	check(reserve!=caster and blade.owner==caster,"swap preserves caster")
	g.walking=Vector2.DOWN
	for i in ceili(blade.rules.aim/DT)+2:
		g.step(DT)
		if blade.phase!="aim": break
		check(blade.p==origin and blade.dest==g.hero,"stationary blade tracks sidestep")
	var locked=g.hero
	check(blade.phase=="return" and blade.dest==locked and locked.y>home.y+120,"lock after lateral movement")
	check(g.delayed.is_empty() and g.free_build.casts==1,"echo never relaunches the blade")

	# Only the returning blade can hit these targets. Keep them far enough
	# apart that enemy separation never changes which ones are on the line.
	var missed=dummy(origin.lerp(home,0.7))
	var row=[]
	for i in range(8,0,-1): row.push_front(dummy(origin.lerp(locked,0.1*i)))
	var credit=g.dealt.duplicate()
	g.walking=Vector2.LEFT
	for i in ceili(blade.rules.duration/DT)+3:
		g.step(DT)
		if blade.phase=="return": check(blade.dest==locked,"locked path does not chase player")
	g.walking=Vector2.ZERO
	check(blade.phase=="idle" and blade.p==locked and g.hero!=locked,"return ends at frozen position")
	check(missed.hp==missed.maxhp and not blade.heated,"original line misses after sidestep")
	var hit_count=0
	var damage=blade.rules.damage*g.power
	for foe in row:
		if foe.hp==foe.maxhp: continue
		hit_count+=1
		check(is_equal_approx(foe.maxhp-foe.hp,damage),"one hit despite overlapping frames")
	check(hit_count==6 and blade.hits==hit_count and blade.rules.limit==hit_count,"six distinct targets at most")
	check(row[6].hp==row[6].maxhp and row[7].hp==row[7].maxhp,"first six by travel order, not spawn order")
	check(is_equal_approx(g.dealt[caster]-credit[caster],damage*hit_count) and g.dealt[reserve]==credit[reserve],"return credited to original mask")

func transition():
	var f=g.free_build
	g.card_cd=0
	key(KEY_E)
	check(g.next_card()==g.THROW and g.blade.phase=="idle","reserve still casts ordinary throw")
	g.mask_cd=0
	key(KEY_Q)
	g.card_cd=0
	key(KEY_E)
	check(g.blade.phase=="aim" and g.blade.hits==0,"recast clears old targets")
	end_act()
	menu(2)
	check(f.returns==[true,false],"carry per-mask selection")
	key(KEY_Q)
	key(KEY_F)
	check(f.returns==[true,true],"reserve unlock in third act")
	start(2)
	check(g.blade.phase=="idle" and g.blade.hits==0 and g.delayed.is_empty(),"no blade or echo across acts")
	key(KEY_E)
	check(g.hand==1 and g.blade.phase=="aim" and g.blade.owner==g.current(),"reserve leads with return")
	leave_fight()
	check(g.blade.phase=="idle" and f.returns==[false,false],"exit clears blade and selections")
	g.activate("restore")
	check(g.mode=="fight" and g.hunt_seed==58101 and g.hp==5 and g.next_card()==g.THROW,"restore ordinary hunt")
	key(KEY_E)
	check(g.blade.phase=="idle" and g.next_card()==g.FUSE,"ordinary throw still cycles")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	fixture()
	configure()
	sweep()
	transition()
	print("return blade failures: ",errors)
	quit(1 if errors else 0)
