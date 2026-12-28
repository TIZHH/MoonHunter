extends "res://tests/ferry_play.gd"

func setup(pair):
	g.new_hunt()
	g.pair=pair
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=1
	g.free_build.select(1,false,-1)
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	check(f.active and not f.in_range(g) and f.charge_left==0,"empty pillar")

func charge():
	for i in 255:
		if f.phase=="return": break
		frames(1)
	check(f.reflections==1 and f.charge_left>0 and f.in_range(g),"opening wave hits stone")
	if f.foe!=null: g.damage(f.foe,999,false,g.current())
	check(f.foe==null and f.charge_left>0,"charge survives bat defeat")

func cast_once():
	setup([g.CROW,g.FOX])
	charge()
	g.hero=f.pillar+Vector2.LEFT*(f.rules.cast_range+1)
	key(KEY_E)
	check(g.card_cd>0 and not f.in_range(g) and f.charge_left>0 and f.uses==0,"far cast preserves sound")
	g.hero+=Vector2.RIGHT
	key(KEY_E)
	check(f.in_range(g) and f.uses==0,"cooldown cannot spend charge")
	key(KEY_Q)
	check(g.current()==g.FOX and f.in_range(g) and f.uses==0,"swap preserves charge")
	# Outside both hunter attacks, in the pillar's frost circle.
	var e=g.spawn(0,f.pillar+Vector2.RIGHT*95)
	var before=g.dealt[g.CROW]
	var cooldown=g.other_card_cd
	key(KEY_E)
	var damage=g.Book.technique(g.CROW,-1).damage*f.rules.partner_power*g.power
	check(f.uses==1 and f.charge_left==0 and f.last_mask==g.CROW and f.notice_left>0,"near E spends once")
	check(e.ice>0 and is_equal_approx(g.dealt[g.CROW]-before,damage),"pillar uses reserve base skill and owner")
	check(g.other_card_cd==cooldown and g.free_build.casts==2,"partner is not another real cast")
	g.card_cd=0
	key(KEY_E)
	check(f.uses==1 and is_equal_approx(g.dealt[g.CROW]-before,damage),"empty pillar cannot repeat")

func relay():
	setup([g.STAG,g.CROW])
	charge()
	var e=g.spawn(0,f.pillar+Vector2.RIGHT*345)
	e.hp=500
	e.speed=0
	check(g.hero.distance_to(e.p)>g.ARC_REACH and g.auto_relay(g.hero,e)==f.pillar,"automatic pillar route")
	g.cursor=f.pillar
	var arc=g.manual_arc(g.hero,Vector2.RIGHT)
	check(arc[0]==f.pillar and is_same(arc[1],e),"manual pillar route")
	for manual in [false,true]:
		var hp=e.hp
		g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,manual)
		check(e.hp<hp and f.in_range(g) and f.uses==0,"relay extends attack without consuming")
	frames(ceili(f.charge_left/DT)+2)
	check(f.charge_left==0 and not f.in_range(g) and g.auto_relay(g.hero,e)==g.hero,"expired pillar cannot relay")

func parry():
	setup([g.CROW,g.FOX])
	g.hero=Vector2(800,542)
	key(KEY_Q)
	for i in 245:
		if f.phase=="fly" and f.p.distance_to(g.hero)<=100: break
		frames(1)
	check(f.phase=="fly" and not f.aligned,"unobstructed sound wave")
	key(KEY_E)
	check(f.phase=="return" and f.owner==g.FOX and f.reflections==1,"fox parry")
	frames(45)
	check(f.charge_left==0 and f.uses==0,"parry without pillar gives no charge")

func armor():
	setup([g.CROW,g.FOX])
	f.index=2
	g.elapsed=f.rules.events[2][0]
	g.direct_wave(0)
	var b=g.brute
	check(b.foe!=null and not b.broken,"third bat brings guard")
	if b.foe==null: return
	g.hero=f.pillar+b.foe.dir*150
	frames(178)
	check(b.broken and b.owner==g.CROW and f.reflections==1 and f.charge_left>0,"one wave charges and breaks guard")
	var left=b.left
	key(KEY_Q)
	key(KEY_E)
	check(f.uses==1 and b.owner==g.CROW and b.left==left,"pillar attack does not retrigger break")
	check(not b.echo(g,b.foe,g.FOX) and b.left==left,"no second armour break")
	setup([g.CROW,g.FOX])
	charge()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.charge_left==0 and f.uses==0 and f.notice_left==0,"clear on next act")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.cave
	cast_once()
	relay()
	parry()
	armor()
	print("cave partner failures: ",errors)
	quit(1 if errors else 0)
