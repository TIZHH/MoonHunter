extends "res://tests/star_play.gd"

func third_span():
	reset(g.CENTER)
	g.elapsed=g.wire.rules.events[2][0]-0.01
	frames(1)
	check(g.wire.index==3 and g.coil.phase=="march" and g.enemies.size()==2,"guard marches with third wire")

func dash_across():
	var w=g.wire
	g.walking=g.hero.direction_to(Geometry2D.get_closest_point_to_segment(g.hero,w.a,w.b))
	press(KEY_SPACE)
	frames(10)
	g.walking=Vector2.ZERO

func heavy():
	for b in g.shots:
		if b.has("heavy_coil"): return b
	return null

func prime_shot():
	third_span()
	frames(180)
	check(g.coil.phase=="aim","unanswered charge aims")
	frames(47)
	var b=heavy()
	check(b!=null and g.coil.shots_fired==1,"one round released")
	return b

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for c in "J222245NZXLHH": press(c.unicode_at(0))
	await snap("coil_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	for i in 3:
		g.finish_wave()
		g.activate("skip")
		g.activate("continue")
	var c=g.coil
	check(c.active and g.current()==g.FOX and g.deck.is_empty(),"published fox and wolf")
	g.invul=90
	frames(775)
	check(not c.attempted and g.wire.index==2,"first two spans unchanged")
	frames(64)
	await snap("coil_march")
	frames(50)
	print("natural ",c.phase," wire ",g.wire.phase," guard ",c.foe.hp if c.foe!=null else -1)
	await snap("coil_live")
	dash_across()
	frames(11)
	await snap("coil_natural")
	check(c.friendly,"live encounter conversion")
	third_span()
	var e=c.foe
	var initial=e.p
	g.damage(e,20)
	check(is_equal_approx(e.hp,c.rules.hp-20*c.rules.shield),"charging armour")
	frames(91)
	check(c.phase=="charge" and e.p!=initial,"advances along wire")
	var group=[]
	for i in 8:
		var other=g.spawn(0,c.p+Vector2(-140+i*42,-157))
		other.speed=0
		other.hp=250
		other.maxhp=250
		group.append(other)
	var before_rng=g.encounter_rng.state
	var credit=g.dealt[g.FOX]
	dash_across()
	check(c.friendly and c.owner==g.FOX and e not in g.enemies and e.hp>0,"converted before wire targets")
	press(KEY_Q)
	g.damage(e,999)
	check(e.hp>0 and c.friendly,"stale target cannot kill ally")
	frames(15)
	await snap("coil_ally")
	frames(66)
	var hits=0
	for target in group:
		if target.hp<250:
			hits+=1
			check(target.hp==250-c.rules.friendly.damage,"single pulse per mob")
	check(hits==6 and c.discharges==3 and c.seen.size()==6,"bounded pulses")
	check(g.dealt[g.FOX]>=credit+6*c.rules.friendly.damage and g.encounter_rng.state==before_rng,"original credit and no extra RNG")
	frames(27)
	check(c.foe==null and not c.friendly and c.seen.is_empty() and not c.shots_fired,"ally cleanup")
	third_span()
	g.damage(g.wire.foe,9999)
	frames(235)
	check(c.phase=="chase" and c.shots_fired==0,"kill source")
	third_span()
	frames(80)
	g.chill(g.wire.foe,3)
	frames(170)
	check(c.phase=="chase" and c.shots_fired==0,"freeze source")
	third_span()
	frames(197)
	await snap("coil_aim")
	g.walking=c.dir.orthogonal()
	frames(32)
	g.walking=Vector2.ZERO
	frames(96)
	check(g.hp==8 and c.shots_fired==1,"sidestep locked line")
	var b=prime_shot()
	frames(90)
	check(g.hp==7 and g.last_hit==c.rules.burst.source and heavy()==null,"one direct hit and source")
	b=prime_shot()
	for i in 100:
		if b.p.distance_to(g.hero)<123: break
		frames(1)
	await snap("coil_parry")
	var hp=c.foe.hp
	press(KEY_E)
	check(b.get("detonated",false) and heavy()==null and c.foe.hp==hp-c.rules.burst.damage,"fox returns to moving guard")
	await snap("coil_reflect")
	g.coil_round.reflect(g,b)
	check(c.foe.hp==hp-c.rules.burst.damage,"no repeat")
	g.subtle=true
	b=prime_shot()
	press(KEY_Q)
	g.manual=true
	g.cursor=b.coil_origin
	g.request_card()
	g.attack_cd=INF
	for i in 120:
		if heavy()==null: break
		frames(1)
	check(b.get("detonated",false) and g.hp==8,"wolf fire wall detonation")
	await snap("coil_fire")
	b=prime_shot()
	for i in 100:
		if g.hero.distance_to(b.p)<190: break
		frames(1)
	g.collection=[g.WIND,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	var dummy=g.spawn(0,g.hero+Vector2(100,0))
	dummy.hp=250
	await snap("coil_wind")
	if DisplayServer.get_name()!="headless": check(g.coil_warning.contains("卷回"),"wind cue follows real selection")
	press(KEY_E)
	check(b.get("detonated",false) and heavy()==null and dummy.hp<250,"wind returns heavy into pack")
	third_span()
	g.collection=[g.SILK,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	press(KEY_E)
	g.attack_cd=INF
	g.walking=g.hero.direction_to(Geometry2D.get_closest_point_to_segment(g.hero,g.wire.a,g.wire.b))
	frames(35)
	g.walking=Vector2.ZERO
	frames(45)
	check(g.wire.grounded and c.friendly,"silk overload")
	g.wave=4
	g.start_wave()
	check(not c.active and c.phase=="idle" and c.foe==null and not c.attempted and heavy()==null,"no keeper carryover")
	print("coil play failures: ",errors)
	quit(1 if errors else 0)
