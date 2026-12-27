extends "res://tests/ferry_play.gd"

func fresh(pair,variant,at=3.99):
	g.pair=pair
	g.variant_index=variant
	g.begin_hunt(true)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=at
	var rng=g.encounter_rng.state
	frames(1)
	check(g.encounter_rng.state==rng,"no encounter RNG draw")
	check(f.active and f.foe!=null and f.phase=="flank","first sight of panther")

func cast_at(p):
	g.manual=true
	g.cursor=p
	g.request_card()
	g.attack_cd=INF
	g.manual=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.glade
	key(KEY_ENTER)
	key(KEY_G)
	key(KEY_G)
	await snap("glade_picker")
	check(g.pending_glade and not g.pending_ferry,"route selectable")
	key(KEY_ESCAPE)
	key(KEY_J)
	for c in "J222245QZH5H8S": key(c.unicode_at(0))
	await snap("glade_code")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and g.current()==g.WOLF and not g.ferry.active,"published wolf opener")
	frames(67)
	await snap("glade_forest")
	frames(195)
	await snap("glade_flank")
	frames(16,Vector2.UP)
	frames(39)
	await snap("glade_lead")
	check(f.phase=="track" and f.aligned,"the actual route telegraphs the trap")
	frames(41)
	await snap("glade_locked")
	frames(54)
	await snap("glade_live")
	check(f.traps==1,"normal combat interception")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	frames(88)
	check(f.phase=="track" and not f.aligned,"centre unsafe")
	await snap("glade_track")
	frames(48)
	await snap("glade_aim")
	frames(20)
	await snap("glade_rush")
	frames(31)
	check(g.hp==7 and g.last_hit==f.rules.source and f.traps==0,"missed grass hit once")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	frames(105)
	check(f.phase=="lock","locks on target")
	frames(38,Vector2.UP)
	frames(52)
	check(g.hp==8 and f.traps==0,"side step avoids pounce")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	frames(78)
	cast_at(f.foe.p)
	g.chill(f.foe,3)
	frames(106)
	check(g.hp==8 and f.traps==0 and f.phase!="rush","freeze interrupts")
	fresh([g.WOLF,g.CROW],1)
	frames(60)
	frames(16,Vector2.UP)
	check(g.next_card()==g.BAIT,"decoy first")
	cast_at(g.hero+Vector2.RIGHT*200)
	key(KEY_Q)
	frames(36,Vector2.DOWN)
	check(f.aligned and f.phase=="lock","decoy locks through grass")
	await snap("glade_bait")
	frames(69)
	check(f.traps==1 and g.hp==8 and f.owner==g.WOLF and g.current()==g.CROW,"decoy keeps credit")
	fresh([g.WOLF,g.FOX],g.Book.BARE)
	frames(60)
	frames(16,Vector2.UP)
	g.manual=true
	g.cursor=g.hero+Vector2(180,180)
	g.choose_aim()
	await snap("glade_preview")
	cast_at(g.cursor)
	frames(3)
	check(g.grass_fire[0]>0 and g.grass.owners[0]==g.WOLF,"wall lights patch")
	key(KEY_Q)
	frames(46)
	await snap("glade_fire")
	var group=[]
	for i in 7:
		var e=g.spawn(0,f.patches[0]+Vector2(i*16-48,-80))
		e.speed=0
		e.hp=200
		e.maxhp=200
		group.append(e)
	var before=g.dealt[g.WOLF]
	for i in 65:
		frames(1)
		if g.grass.blasts: break
	await snap("glade_burst")
	check(g.grass.blasts==1 and g.grass.hits==5 and f.traps==1,"one bounded blast")
	check(g.dealt[g.WOLF]>=before+g.grass.rules.damage*4,"wall owner credited across switch")
	check(group.filter(func(e):return e.burn>0).size()==4,"includes panther first")
	frames(40)
	check(g.grass_fire[0]==0 and g.grass.blasts==1,"continuous wall cannot rearm")
	key(KEY_ESCAPE)
	await snap("glade_pause")
	key(KEY_ESCAPE)
	fresh([g.STAG,g.CROW],1)
	check(g.next_card()==g.FIRE,"real trail starter")
	g.hero=f.patches[1]
	cast_at(g.hero+Vector2.LEFT*90)
	frames(3)
	check(g.grass_fire[1]>0 and g.grass.owners[1]==g.STAG,"trail lights other patch")
	fresh([g.STAG,g.WOLF],2)
	frames(108)
	check(g.next_card()==g.SILK,"silk first")
	cast_at(g.hero+Vector2.RIGHT*200)
	frames(18,Vector2.RIGHT)
	frames(60)
	check(g.hp==8 and f.traps==0 and f.phase=="rest","snare interrupts rush")
	fresh([g.WOLF,g.FOX],g.Book.BARE)
	frames(61)
	frames(16,Vector2.UP)
	cast_at(g.hero+Vector2(180,180))
	frames(56)
	f.foe.hp=1
	frames(47)
	check(f.foe==null and f.traps==1 and g.grass.blasts==1,"fatal impact releases the patch once")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	frames(80)
	check(f.guide_index==0,"nearby patch has a walkable guide")
	g.damage(f.foe,99999)
	frames(569)
	check(g.hare.dispatched and f.foe==null and f.hint.is_empty(),"hare window")
	frames(417)
	check(f.foe!=null and f.phase=="flank","second pounce")
	g.subtle=true
	frames(41)
	frames(16,Vector2.DOWN)
	frames(61)
	await snap("glade_second")
	frames(55)
	check(f.traps==1 and g.hp==8,"second patch stops return")
	g.wave=1
	g.start_wave()
	check(not f.active and f.foe==null and f.traps==0 and g.grass_fire==[0.0,0.0],"wave reset")
	print("glade play failures: ",errors)
	quit(1 if errors else 0)
