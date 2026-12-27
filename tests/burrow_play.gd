extends "res://tests/star_play.gd"

func start_third():
	reset(g.CENTER)
	g.elapsed=g.star.rules.events[2][0]-0.01
	frames(1)
	check(g.burrow.phase=="track" and g.burrow.foe==null and g.star.index==3,"third star starts buried")
	check(g.enemies.size()==1 and g.star.foe!=null,"underground is untargetable")

func split_marks():
	start_third()
	g.walking=Vector2.LEFT
	frames(51)
	g.walking=Vector2.ZERO
	frames(43)
	check(g.star.phase=="lock" and g.burrow.phase=="lock" and not g.burrow.aligned,"separate marks")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for c in "J222245AYVCHY": press(c.unicode_at(0))
	await snap("burrow_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	for i in 2:
		g.finish_wave()
		g.activate("skip")
		g.activate("continue")
	var b=g.burrow
	check(g.wave==2 and b.active and g.deck.is_empty(),"cardless steppe")
	frames(800)
	check(not b.attempted and g.star.index==2,"first two stars unchanged")
	frames(38)
	await snap("burrow_track")
	frames(66)
	print("opening hp ",g.hp," star ",g.star.phase," ridge ",b.phase," overlap ",b.aligned)
	g.walking=Vector2.UP
	frames(32)
	await snap("burrow_dodge")
	frames(20)
	await snap("burrow_natural")
	print("opening escape hp ",g.hp," response ",b.phase)
	start_third()
	frames(95)
	check(b.aligned and b.phase=="lock","stand to align")
	var state=g.encounter_rng.state
	press(KEY_Q)
	g.walking=Vector2.LEFT
	frames(37)
	await snap("burrow_lock")
	frames(17)
	check(b.phase=="stun" and b.forced and b.owner==g.CROW and g.current()==g.FOX,"star keeps original owner")
	check(b.foe!=null and b.foe.hp==b.rules.hp-b.rules.damage and g.star.hits==0,"one impact, separate from splash")
	check(g.hp==8 and g.encounter_rng.state==state,"walk to safety, no encounter RNG consumed")
	g.walking=Vector2.ZERO
	frames(20)
	await snap("burrow_stun")
	var e=b.foe
	g.chill(e,3)
	frames(73)
	check(e.weak<=0 and b.phase=="chase" and e.ice>0,"stun and weakness expire together while frozen")
	g.damage(e,999)
	check(b.foe==null and b.phase=="idle","death clears creature")
	frames(232)
	check(b.attempted and b.phase=="idle" and g.star.index==4,"no second beast")
	start_third()
	g.damage(g.star.foe,999)
	frames(103)
	g.subtle=true
	await snap("burrow_warning")
	frames(63)
	check(g.hp==7 and g.last_hit==b.rules.source and b.phase=="rest" and not b.forced,"independent eruption")
	g.walking=Vector2.RIGHT
	frames(29)
	await snap("burrow_rest")
	frames(25)
	check(b.phase=="chase" and g.hp==7,"one hit before pursuit")
	start_third()
	g.damage(g.star.foe,999)
	frames(96)
	g.walking=Vector2.RIGHT
	frames(70)
	check(g.hp==8 and b.phase=="rest","walk out without star or cards")
	start_third()
	g.damage(g.star.foe,999)
	frames(99)
	press(KEY_E)
	check(b.sealed and b.foe==null,"frost ring seals cracks")
	frames(33)
	await snap("burrow_frost")
	frames(34)
	check(g.hp==8 and b.foe!=null and b.foe.ice>0 and not b.forced,"sealed eruption freezes instead of hurting")
	start_third()
	g.star.foe.ice=2.4
	frames(242)
	check(b.phase=="lock" and not b.aligned and not g.can_drag_burrow(),"late star cannot promise a counter")
	frames(33)
	check(b.phase=="rest" and g.last_hit==b.rules.source,"burrow resolves before a late star")
	g.subtle=false
	split_marks()
	g.walking=Vector2.UP
	frames(70)
	check(g.hp==8 and not b.forced and b.phase=="rest","missed star, escape both")
	g.collection=[g.WIND,g.BAIT]
	g.deck=[0,1]
	g.other_deck=[1,0]
	split_marks()
	check(g.can_drag_burrow() and g.next_card()==g.WIND,"wind in reach")
	frames(8)
	await snap("burrow_wind")
	var left=b.left
	press(KEY_E)
	check(b.p==g.star.p and b.aligned and b.dragged and b.left==left and not g.can_drag_burrow(),"E pulls ridge once without extending lock")
	g.walking=Vector2.DOWN
	frames(30)
	await snap("burrow_drag")
	frames(19)
	check(b.forced and g.hp==8,"wind counter")
	start_third()
	g.slot=1
	frames(53)
	press(KEY_E)
	g.walking=Vector2.LEFT
	frames(44)
	check(b.lured and b.aligned and g.star.lured and b.p==g.CENTER,"decoy draws both")
	frames(57)
	check(g.hp==8 and b.forced,"decoy counter")
	g.wave=3
	g.start_wave()
	check(not b.active and not b.attempted and b.foe==null and not b.forced and b.hint=="","no carryover")
	print("burrow play failures: ",errors)
	quit(1 if errors else 0)
