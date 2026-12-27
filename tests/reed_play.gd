extends "res://tests/ferry_play.gd"

func fresh(pair,variant):
	g.pair=pair
	g.variant_index=variant
	g.begin_hunt(true)
	g.wave=1
	g.start_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	var state=g.encounter_rng.state
	frames(108)
	check(g.encounter_rng.state==state,"archer leaves random stream alone")
	check(f.active and f.phase=="track" and f.foe!=null,"archer tracks")

func dash(dir):
	g.walking=dir
	key(KEY_SPACE)
	frames(10)

func until(state,limit=200):
	for i in limit:
		if f.phase==state: return true
		frames(1)
	return f.phase==state

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.reed
	key(KEY_J)
	for c in "J222245CZH9HRB": key(c.unicode_at(0))
	await snap("reed_code")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.reed_selected and not f.active and g.current()==g.FOX,"published opener")
	g.finish_wave()
	key(KEY_0)
	await snap("reed_deck")
	check(g.wave_name()=="镜苇滩","deck shows second act")
	key(KEY_ENTER)
	check(f.active and not g.cave.active and not g.stage.id and not g.crab.active,"second act only")
	frames(125)
	await snap("reed_track")
	frames(46)
	await snap("reed_lock")
	check(f.phase=="lock","first telegraph with regular enemies")
	dash(Vector2.RIGHT)
	check(f.claimed and f.owner==g.FOX,"right dash captures mirror")
	await snap("reed_claim")
	key(KEY_Q)
	check(until("return"),"return after crossing")
	await snap("reed_reflect")
	frames(19)
	await snap("reed_return")
	check(f.owner==g.FOX and g.current()==g.CROW,"dash owner persists")
	frames(75)
	print("opening phase ",f.phase," health ",g.hp," fox damage ",g.dealt[g.FOX])
	fresh([g.CROW,g.FOX],g.Book.BARE)
	frames(275)
	check(g.hp==7 and g.last_hit==f.rules.source,"unanswered ray hits only once")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	until("lock")
	frames(40,Vector2.UP)
	frames(200)
	check(g.hp==8,"sidestep after lock")
	fresh([g.CROW,g.FOX],g.Book.BARE)
	g.chill(f.foe,3)
	frames(226)
	check(g.hp==8 and f.phase not in ["fly","return"],"freeze interrupts draw")
	fresh([g.FOX,g.CROW],g.Book.BARE)
	g.subtle=true
	until("fly")
	for i in 145:
		if f.phase!="fly" or f.p.distance_to(g.hero)<75: break
		frames(1)
	await snap("reed_parry")
	var before=g.parries
	key(KEY_E)
	check(f.phase=="return" and g.parries==before+1 and f.owner==g.FOX,"fox reflects a live shot")
	frames(12)
	await snap("reed_fox")
	frames(114)
	check(g.hp==8 and g.parries==before+1,"reflected once")
	fresh([g.WOLF,g.CROW],1)
	frames(38)
	check(g.next_card()==g.BAIT,"bait opener")
	key(KEY_E)
	g.attack_cd=INF
	var bait=g.live_decoy()
	frames(22,Vector2.LEFT)
	await snap("reed_bait")
	check(f.lured,"decoy draws aim")
	frames(124)
	await snap("reed_catch")
	check(g.hp==8 and bait.caught==1 and g.saved_rounds()==1,"decoy captures an arrow for the next card")
	frames(16)
	check(g.hp==8 and bait.caught==1,"no double capture")
	fresh([g.FOX,g.CROW],g.Book.BARE)
	dash(Vector2.RIGHT)
	var archer=f.foe
	var hp=archer.hp
	until("return")
	check(f.counters==1 and f.captures==1 and archer.hp<hp,"one slash at mirror")
	var after=archer.hp
	until("rest")
	check(is_equal_approx(after-archer.hp,f.rules.backlash) and f.counters==1,"one returning arrow")
	key(KEY_ESCAPE)
	await snap("reed_pause")
	key(KEY_ESCAPE)
	frames(143)
	check(f.index==2 and f.phase=="track","next archer")
	await snap("reed_second")
	for event in [3,4,5]:
		frames(345)
		check(f.index==event and f.phase=="track" and not f.claimed,"fresh attack "+str(event))
	fresh([g.FOX,g.CROW],g.Book.BARE)
	until("fly")
	g.damage(f.foe,1000)
	check(f.foe==null and f.phase=="fly","killing after release keeps arrow")
	frames(123)
	check(g.hp==7,"released arrow hits")
	fresh([g.FOX,g.CROW],g.Book.BARE)
	g.damage(f.foe,1000)
	frames(220)
	check(g.hp==8 and f.phase=="idle","early kill breaks draw")
	g.wave=2
	g.start_wave()
	check(not f.active and f.foe==null and not f.claimed and f.phase=="idle","no carry over")
	print("reed play failures: ",errors)
	quit(1 if errors else 0)
