extends "res://tests/drill_play.gd"

func sample(id):
	await draw_sample("mirror_"+id)

func advance_to(phase,allow_victory=false):
	for i in 360:
		if d.mirror.phase==phase or d.finished: break
		d.advance(DT)
	if allow_victory and d.finished and d.win: return
	check(d.mirror.phase==phase,"expected "+phase+" got "+d.mirror.phase)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	key(KEY_B)
	g.page=0
	await sample("ledger")
	if DisplayServer.get_name()=="headless": key(KEY_H)
	else: tap("mirror_arena")
	d=g.practice
	d.set_process(false)
	await sample("intro")
	tap("start")
	frames(20,Vector2.DOWN)
	frames(112)
	check(d.mirror.aligned==3,"walk behind lower pillar")
	await sample("aim")
	advance_to("lock")
	key(KEY_Q)
	frames(28,Vector2.RIGHT)
	check(d.mirror.aligned==3,"leave pillar after lock")
	await sample("lock")
	advance_to("return")
	frames(8)
	await sample("return")
	var hp=d.boss.hp
	advance_to("open")
	check(d.current()==d.FOX and d.mirror.owner==d.CROW and d.dealt[d.CROW]>=d.mirror.rules.reflection,"locked mask owns extra bolt after switch")
	key(KEY_Q)
	check(d.mirror.reflections==1 and hp-d.boss.hp>=d.mirror.rules.reflection and d.hp==8,"one safe counter")
	check(d.mirror.absorb(10)==10 and d.boss.weak>0,"exposed boss")
	frames(10)
	await sample("open")
	frames(28,Vector2.LEFT)
	advance_to("volley")
	await sample("volley")
	advance_to("track")
	check(d.mirror.cooling==3 and d.mirror.aligned==-1 and d.mirror.absorb(10)<10,"cannot reuse a dark pillar")
	await sample("cool")
	frames(101,Vector2.UP)
	advance_to("lock")
	check(d.mirror.aligned==0,"change to upper pillar")
	advance_to("open")
	check(d.mirror.reflections==2,"second counter")
	advance_to("volley")
	frames(14)
	await sample("ring")
	key(KEY_R)
	key(KEY_ENTER)
	advance_to("lock")
	check(d.mirror.aligned==-1,"unprotected")
	await sample("miss")
	advance_to("volley")
	check(d.hp==7 and d.mirror.reflections==0 and d.last_hit=="照夜穿云箭","red shot deals one hit")
	key(KEY_R)
	key(KEY_ENTER)
	advance_to("lock")
	frames(31,Vector2.UP)
	advance_to("volley")
	check(d.hp==8,"sidestep locked red shot")
	key(KEY_TAB)
	key(KEY_ENTER)
	frames(20,Vector2.DOWN)
	frames(103)
	key(KEY_E)
	frames(51,Vector2.UP)
	check(d.mirror.lured and d.mirror.aligned==3,"decoy holds sight while hero leaves")
	await sample("lure")
	advance_to("lock")
	advance_to("open")
	check(d.mirror.reflections==1 and d.live_decoy()==null,"locked before decoy expires")
	# A complete run using only movement and auto attack. Alternate the two
	# western pillars and leave after each volley warning.
	key(KEY_R)
	key(KEY_TAB)
	key(KEY_ENTER)
	var double_volley=false
	for cycle in 5:
		var down=cycle%2==0
		frames(20 if cycle==0 else 101,Vector2.DOWN if down else Vector2.UP)
		if d.finished: break
		advance_to("lock",true)
		if d.finished: break
		check(d.mirror.aligned==(3 if down else 0),"alternate pillars "+str(cycle))
		advance_to("open",true)
		if d.finished: break
		advance_to("volley",true)
		if d.finished: break
		if d.boss_enraged:
			check(d.mirror.volley_left==2,"enraged double volley")
			frames(48)
			double_volley=d.mirror.volley_left==1 and d.mirror.phase=="volley"
			await sample("rage")
	check(double_volley,"second warning")
	check(d.finished and d.win,"win mirror fight")
	print("mirror route ",d.mirror.reflections," counters / ",d.hp," hearts / ",d.elapsed," seconds")
	await sample("end")
	tap("leave")
	check(g.mode=="ledger" and g.practice==null,"exit to ledger")
	g.pair=[0,1]
	g.variant_index=0
	g.begin_hunt()
	g.wave=4
	g.start_wave()
	g.damage(g.boss,99999)
	g.step(DT)
	await sample("win")
	key(KEY_H)
	d=g.practice
	d.set_process(false)
	await sample("carry")
	check(d.carry and d.deck==g.deck,"end screen challenge")
	key(KEY_ESCAPE)
	print("mirror play failures: ",errors)
	quit(1 if errors else 0)
