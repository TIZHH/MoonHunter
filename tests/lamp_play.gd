extends "res://tests/ferry_play.gd"

var m

func third(pos=g.CENTER):
	g.start_wave()
	g.enemies.clear()
	g.hero=pos
	g.hp=8
	g.elapsed=f.rules.times[2]-0.01
	g.attack_cd=INF
	g.next_spawn=INF
	var seed_before=g.encounter_rng.state
	frames(1)
	check(f.phase=="track" and f.index==3 and m.foe!=null,"third lamp brings one moth")
	check(g.enemies.size()==2 and g.encounter_rng.state==seed_before,"no extra spawns or RNG use")

func sparks():
	return g.shots.filter(func(b):return b.has("lamp_spark"))

func until_aim():
	for i in 205:
		if m.phase=="aim": break
		frames(1)
	check(m.phase=="aim" and not m.broken,"missed moth warns")

func until_volley():
	for i in 95:
		if m.shots_fired>0: break
		frames(1)
	check(sparks().size()==4,"one four-spark fan")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.ferry
	m=g.lamp
	key(KEY_J)
	for c in "J222245AZZ5H4U": key(c.unicode_at(0))
	await snap("moth_code")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.mode=="fight" and m.active and g.current()==g.CROW and g.deck.is_empty(),"published bare starter")
	g.invul=90
	frames(1315)
	check(f.index==2 and m.foe==null and g.hare.dispatched,"first two lights and hare unchanged")
	frames(16)
	await snap("moth_track")
	frames(13,Vector2.UP)
	frames(27)
	check(m.aligned,"actual wave alignment")
	await snap("moth_guide")
	frames(17)
	frames(28,Vector2.DOWN)
	frames(49)
	check(m.broken,"actual wave break")
	await snap("moth_live")
	third()
	var e=m.foe
	check(not m.aligned,"idle misses")
	g.damage(e,20)
	check(e.hp>e.maxhp-20,"armour reduces normal hit")
	frames(13,Vector2.UP)
	frames(48)
	check(m.aligned and f.phase=="lock","walk onto line")
	var other=g.spawn(0,m.point+f.dir*85)
	other.hp=200
	other.maxhp=200
	other.speed=0
	frames(32,Vector2.DOWN)
	frames(15)
	var owner=g.current()
	g.chill(e,3)
	key(KEY_Q)
	frames(35)
	check(m.broken and m.owner==owner and e.weak>0 and g.hp==8,"sidestep and break credited to launch mask")
	await snap("moth_stun")
	frames(12)
	check(other.hp==200-f.rules.damage,"lamp continues beyond broken armour")
	frames(121)
	check(m.shots_fired==0 and f.index==4,"no volley after break or another moth")
	third()
	frames(63)
	frames(30,Vector2.UP)
	until_aim()
	g.chill(m.foe,3)
	frames(9)
	await snap("moth_freeze")
	frames(113)
	check(m.stopped and m.shots_fired==0 and f.index==4,"freeze cancels fan before fourth lamp")
	third()
	frames(63)
	frames(30,Vector2.UP)
	until_aim()
	frames(23)
	await snap("moth_aim")
	until_volley()
	frames(31)
	await snap("moth_fan")
	frames(42)
	check(g.hp==8,"fan middle stays safe")
	third()
	until_aim()
	until_volley()
	var b=sparks()[0]
	g.hero=b.lamp_origin+b.v.normalized()*100
	var before=g.hp
	frames(34)
	check(g.hp==before-1 and g.last_hit==m.rules.source,"spark attribution")
	third()
	key(KEY_Q)
	until_aim()
	until_volley()
	for i in 80:
		if sparks().any(func(s):return s.p.distance_to(g.hero)<108): break
		frames(1)
	await snap("moth_parry")
	var hp=m.foe.hp
	key(KEY_E)
	check(g.parries>0 and sparks().size()<4 and m.foe.hp<hp,"fox reflects sparks")
	third()
	g.collection=[g.WIND,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	g.manual=true
	g.cursor=m.point
	g.request_card()
	g.attack_cd=INF
	g.manual=false
	frames(41,Vector2.RIGHT)
	await snap("moth_wind")
	frames(20)
	check(f.pulled and m.aligned and f.target==m.point,"wind keeps target after movement")
	frames(30,Vector2.DOWN)
	frames(57)
	check(m.broken,"moved lamp shatters armour")
	third()
	key(KEY_Q)
	g.collection=[g.SILK,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	until_aim()
	key(KEY_E)
	g.attack_cd=INF
	g.walking=g.hero.direction_to(m.foe.p)
	key(KEY_SPACE)
	frames(18,g.walking)
	check(m.stopped and m.interruption.contains("牵丝"),"draw a live silk line to interrupt")
	await snap("moth_silk")
	third()
	g.collection=[g.BAIT,g.WIND]
	g.deck=[0,1]
	g.other_deck=[1,0]
	frames(13,Vector2.UP)
	key(KEY_E)
	g.attack_cd=INF
	frames(48,Vector2.DOWN)
	check(f.lured and m.aligned and f.target.distance_to(g.hero)>100,"decoy holds alignment after retreat")
	frames(84)
	check(m.broken,"decoy lamp breaks shell")
	for corner in [g.FIELD.position,g.FIELD.end,Vector2(g.FIELD.position.x,g.FIELD.end.y),Vector2(g.FIELD.end.x,g.FIELD.position.y)]:
		third(corner)
		check(g.bound(m.point).is_equal_approx(m.point),"moth stays inside arena")
		var guide=m.guide
		frames(roundi(guide.distance_to(g.hero)*60/g.hunter.walk_speed),g.hero.direction_to(guide))
		check(m.aligned,"footprints work from the corner")
	third()
	g.damage(m.foe,99999)
	frames(227)
	check(m.foe==null and sparks().is_empty(),"defeat cancels volley")
	g.wave=1
	g.start_wave()
	check(not m.active and m.foe==null and not m.broken and sparks().is_empty(),"no carryover")
	print("lamp play failures: ",errors)
	quit(1 if errors else 0)
