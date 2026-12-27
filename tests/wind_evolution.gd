extends "res://tests/free_build.gd"

const WIND_FILE="res://.build/wind-evolution-boundary.dat"

func fixture():
	# Keep an ordinary hunt with the same pair and an actual Wind card.
	g.save_path=WIND_FILE
	g.pair=[g.CROW,g.FOX]
	g.variant_index=0
	g.hunt_seed=57101
	g.begin_hunt(true)
	g.hp=5
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(WIND_FILE)==g.checkpoint,"valid wind checkpoint")
	saved=FileAccess.get_file_as_bytes(WIND_FILE)
	g.activate("title")
	before=records()

func isolated(note):
	check(records()==before,"unchanged records "+note)
	check(FileAccess.get_file_as_bytes(WIND_FILE)==saved,"unchanged checkpoint "+note)

func prepare():
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=99
	g.invul=99
	g.hero=g.CENTER
	g.walking=Vector2.ZERO
	g.look=Vector2.RIGHT
	g.aim=g.look

func dummy(pos):
	var e=g.spawn(0,pos)
	e.speed=0
	e.hp=5000
	e.maxhp=e.hp
	return e

func unlock():
	key(KEY_P)
	defaults()
	var f=g.free_build
	key(KEY_F)
	check(f.wind==[0,0],"no evolution at the first camp")
	start(0)
	key(KEY_E)
	check(f.casts==1 and g.wind_evo.kind==0,"first act uses basic wind")
	end_act()
	menu(1)
	for choice in [1,2,0,1]:
		key(KEY_F)
		check(f.wind==[choice,0],"cycle lead wind "+str(choice))
	key(KEY_Q)
	key(KEY_A)
	key(KEY_F,true)
	check(f.mains==[g.WIND,g.WIND] and f.wind==[1,2],"independent reverse cycle")
	key(KEY_D)
	key(KEY_F)
	check(f.mains[1]==g.THROW and f.wind==[1,2],"non-wind main preserves but locks its choice")
	key(KEY_Q)
	start(1)

func shield():
	prepare()
	var w=g.wind_evo
	var owner=g.current()
	var limit=int(w.rules.shield.limit)
	key(KEY_E)
	check(w.kind==1 and w.remaining==limit and w.p==g.hero,"shield ready")
	g.attack_cd=99
	key(KEY_Q)
	var reserve=g.current()
	g.walking=Vector2.DOWN
	var old=g.hero
	g.step(DT)
	g.walking=Vector2.ZERO
	check(reserve!=owner and old!=g.hero and w.p==g.hero and w.owner==owner,"shield follows after swap")
	# Add rounds after the initial pull. One outside the shield stays untouched.
	var target=dummy(g.hero+Vector2.RIGHT*185)
	var inside=g.hero+Vector2.UP*w.radius*0.7
	g.projectile(g.hero+Vector2.UP*(w.radius+5),Vector2.ZERO)
	g.projectile(inside,Vector2.ZERO)
	var credit=g.dealt.duplicate()
	g.step(DT)
	check(w.remaining==limit-1 and g.shots.size()==1,"first interception and radius")
	check(target.hp<target.maxhp and g.dealt[owner]>credit[owner] and g.dealt[reserve]==credit[reserve],"return credited to caster")
	for i in limit+1: g.projectile(inside,Vector2.ZERO)
	g.step(DT)
	g.step(DT)
	check(w.kind==0 and w.remaining==0 and w.blocked==limit and g.shots.size()==3,"shared capacity across volleys")
	g.card_cd=0
	key(KEY_E)
	check(w.kind==0 and g.next_card()==g.THROW and g.elements_tool.fire_time>0,"inactive dragon on throw")
	g.mask_cd=0
	key(KEY_Q)
	g.card_cd=0
	key(KEY_E)
	check(w.kind==1 and w.remaining==limit,"new shield refills")
	w.tick(g,w.duration+DT)
	check(w.kind==0 and w.remaining==0,"unused shield expires")
	g.card_cd=0
	key(KEY_E)
	check(w.kind==1,"active shield before transition")
	end_act()
	menu(2)
	check(g.free_build.wind==[1,2],"carry both choices between acts")
	key(KEY_F)
	check(g.free_build.wind==[2,2],"switch shield to dragon in final camp")
	start(2)
	check(g.wind_evo.kind==0 and g.wind_evo.remaining==0 and g.delayed.is_empty(),"no transient shield or echo crosses acts")

func dragon():
	prepare()
	var w=g.wind_evo
	var owner=g.current()
	var edge=g.FIELD.end-Vector2(30,120)
	check(w.landing(g,edge,Vector2.ONE).is_equal_approx(edge+Vector2(30,30)),"diagonal stops at first edge")
	var center=g.wind_center()
	var dest=center+Vector2.RIGHT*w.rules.dragon.reach
	key(KEY_E)
	g.attack_cd=99
	check(w.kind==2 and w.p==center and w.dest.is_equal_approx(dest),"dragon launched from wind center")
	check(g.delayed.size()==1,"one landing echo")
	if not g.delayed.is_empty():
		var echo=g.delayed[0]
		check(is_equal_approx(echo[0],g.elapsed+w.duration) and echo[1]==owner and echo[2]==dest and echo[4]==dest,"echo time, caster and destination")
	# Spawn after the cast so the initial pull cannot move either target.
	var swept=dummy(center+Vector2.DOWN*w.radius*0.5)
	var outside=dummy(center+Vector2.DOWN*(w.radius+45))
	var fixed=outside.p
	key(KEY_Q)
	for i in ceili(w.duration/DT)+2:
		g.step(DT)
		if i==0: check(w.p.x>center.x and w.p.x<dest.x and w.owner==owner,"moving dragon keeps caster")
	check(w.kind==0 and w.p==dest and w.pulses==int(w.rules.dragon.pulses),"dragon finishes all pulses")
	check(swept.p.distance_to(dest)<30 and outside.p==fixed,"drag nearby target only")
	check(g.delayed.is_empty() and g.free_build.casts==1 and swept.hp<swept.maxhp,"landing echo hits without recasting")
	g.mask_cd=0
	g.card_cd=0
	key(KEY_Q)
	g.star.phase="lock"
	g.star.p=g.hero+Vector2.UP*125
	key(KEY_E)
	check(w.kind==2 and w.start==g.star.p and w.dest==g.star.p,"locked meteor holds dragon at the impact point")
	check(g.delayed.size()==1 and g.delayed[0][2]==g.star.p,"meteor also anchors landing echo")
	leave_fight()
	check(w.kind==0 and g.free_build.wind==[0,0],"exit clears evolution")
	g.activate("restore")
	check(g.mode=="fight" and g.hunt_seed==57101 and g.hp==5 and g.next_card()==g.WIND,"restore ordinary hunt")
	key(KEY_E)
	check(g.wind_evo.kind==0 and g.delayed.is_empty() and g.next_card()==g.SHADE,"regular wind still cycles")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.guide=false
	fixture()
	unlock()
	shield()
	dragon()
	print("wind evolution failures: ",errors)
	quit(1 if errors else 0)
