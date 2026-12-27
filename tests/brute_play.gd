extends "res://tests/cave_play.gd"

func guard(bat=false):
	reset_cave(g.CENTER)
	g.cave.index=2
	g.elapsed=g.cave.rules.events[2][0]
	g.direct_wave(0)
	if not bat:
		g.damage(g.cave.foe,999)
		g.enemies=g.enemies.filter(func(e):return e.hp>0)
	check(g.brute.phase=="guard" and not g.brute.broken,"new armoured guard")
	return g.brute.foe

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for letter in "J222245AUY99": press(letter.unicode_at(0))
	press(KEY_ENTER)
	press(KEY_ENTER)
	g.finish_wave()
	g.activate("skip")
	press(KEY_ENTER)
	var b=g.brute
	check(b.active and g.cave.active and g.deck.is_empty(),"published cave starter")
	# Keep the ordinary enemies and weapon fire for the introductory shot.
	g.invul=16
	frames(901)
	check(not b.attempted,"first two bats alone")
	frames(28)
	check(b.foe!=null and b.phase=="guard","third bat and crystal brute")
	await snap("brute_guard")
	var spot=g.cave.pillar+g.cave.source.direction_to(g.cave.pillar)*140
	g.walking=spot-g.hero
	frames(roundi(g.walking.length()/(DT*g.hunter.walk_speed)))
	g.walking=Vector2.ZERO
	check(g.cave.aligned,"reachable hint on third warning")
	frames(135)
	check(b.broken and g.cave.phase=="return","ordinary encounter breaks armour on return")
	await snap("brute_natural")
	var e=guard(true)
	g.hero=g.cave.pillar+e.dir*150
	frames(96)
	check(g.cave.aligned and not b.broken,"line up behind the pillar")
	await snap("brute_line")
	frames(64)
	await snap("brute_return")
	frames(18)
	check(b.broken and b.phase=="stun" and b.owner==g.CROW and e.hp<b.rules.hp,"reflected wave breaks plate")
	await snap("brute_stun")
	var timer=b.left
	check(not b.echo(g,e,g.FOX) and b.owner==g.CROW and b.left==timer,"only one break")
	e=guard()
	g.hero=e.p-e.dir*85
	g.hit(e,20/g.power,g.FOX,-1,false,e.p+e.dir*80)
	check(is_equal_approx(e.hp,b.rules.hp-20*b.rules.front_multiplier) and not b.broken,"front depends on source")
	var hp=e.hp
	g.damage(e,10,false,g.WOLF)
	check(e.hp==hp-10 and not b.broken,"indirect damage never breaks armour")
	g.hero=e.p+e.dir*80
	g.attack(g.CROW,e.p-e.dir*128,e.dir,0,0.6,-1,false,true)
	frames(18)
	check(b.broken and b.owner==g.CROW,"delayed rear arrows use launch origin")
	e=guard()
	g.hero=e.p+e.dir*120
	g.chain(e.p-e.dir*80,e,10,1,-1,false)
	check(b.broken and b.owner==g.STAG,"relay strikes from the far side")
	e=guard()
	g.hero=e.p+e.dir*75
	g.walking=-e.dir
	g.do_dash()
	frames(8)
	check(b.broken and b.phase=="stun","dash across shoulder line")
	await snap("brute_dash")
	e=guard()
	g.hero=e.p+e.dir*80+e.dir.orthogonal()*(e.r+12)
	g.walking=-e.dir
	g.do_dash()
	frames(10)
	check(not b.broken,"grazing dash misses")
	g.walking=Vector2.ZERO
	g.hero=e.p+e.dir*140
	g.subtle=true
	frames(228)
	check(b.phase=="lock","locked pounce")
	await snap("brute_lock")
	frames(58)
	check(g.hp==7 and b.hit and g.last_hit==b.rules.source,"one pounce hit")
	e=guard()
	g.hero=e.p+e.dir*100
	frames(229)
	g.chill(e,3)
	check(b.phase=="rest" and not b.broken,"freeze interrupts pounce")
	e=guard()
	g.collection=[g.SHADE,g.WIND]
	g.deck=[0,1]
	g.other_deck=[1,0]
	g.hero=e.p-e.dir*68
	g.request_card()
	var shadow=g.pending_pincer()
	shadow.cd=2
	g.attack_cd=INF
	g.hero=e.p+e.dir*75
	g.update_zones(DT)
	check(b.broken and b.owner==g.FOX and not shadow.armed,"pincer uses the shade's actual side")
	frames(5)
	await snap("brute_shade")
	g.chill(e,3)
	frames(90)
	check(b.phase!="stun" and e.weak<=0,"freeze does not extend break vulnerability")
	g.damage(e,999)
	check(b.foe==null and b.hint.is_empty(),"defeat clears pounce")
	g.start_wave()
	check(not b.attempted and b.foe==null and not b.broken and b.owner==-1,"retry clears plate state")
	g.brute_enabled=false
	g.start_wave()
	g.cave.index=2
	g.elapsed=15.21
	g.direct_wave(0)
	check(g.cave.foe!=null and b.foe==null and not b.active,"old cave unchanged")
	print("brute play failures: ",errors)
	quit(1 if errors else 0)
