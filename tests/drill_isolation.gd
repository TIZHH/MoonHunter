extends SceneTree

const DT=1.0/60
const FILE="res://.build/drill-isolation.dat"
var g
var errors=0
var before
var saved

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func snapshot():
	return [g.Checkpoint.snapshot(g),g.checkpoint,g.ledger.save(),g.last_result,g.daily_best,
		g.enemies,g.encounter_rng.state,g.best,g.best_win,g.config.encode_to_text()].duplicate(true)

func enter(page):
	g.activate("page",page)
	if page%2: g.activate("boss_practice")
	else: key(KEY_V)
	var p=g.practice
	check(p!=null,"open ledger slot "+str(page))
	if p!=null: p.set_process(false)
	return p

func leave(page):
	key(KEY_V if page%2 else KEY_ESCAPE)
	check(g.practice==null and g.mode=="ledger" and g.page==page,"return to selected ledger slot")
	check(snapshot()==before and not g.save_failed,"parent combat, records, checkpoint and RNG unchanged")
	check(FileAccess.get_file_as_bytes(FILE)==saved,"save bytes unchanged")

func slots():
	for page in 12:
		var p=enter(page)
		if p==null: return
		var expected=g.Ledger.PAIRS[int(page/2)].duplicate()
		check(p.waiting and not p.finished and not p.hard and not p.with_cards and p.lesson==0,"clean defaults")
		check(p.pair==expected and p.queen==bool(page%2) and p.boss!=null and p.wave==4,"roster and boss "+str(page))
		check(p.bell_roads==([] if p.queen else [1]) and p.deck.is_empty() and p.other_deck.is_empty(),"default course and bare hands")
		key(KEY_E)
		p.advance(DT)
		check(p.elapsed==0 and p.swaps==0,"no input or time before start")
		key(KEY_Q)
		check(p.waiting and p.current()==expected[1] and g.Ledger.PAIRS[int(page/2)]==expected,"change practice lead only")
		key(KEY_ENTER)
		key(KEY_E)
		key(KEY_Q)
		p.advance(DT)
		check(not p.waiting and p.current()==expected[0] and p.swaps==1 and p.previous_card==-1,"live bare cast and swap")
		leave(page)

func loadouts():
	var p=enter(0)
	if p==null: return
	key(KEY_LEFT)
	check(p.lesson==2 and p.bell_roads==[2],"wrap to furnace")
	key(KEY_RIGHT)
	check(p.lesson==0 and p.bell_roads==[1],"back to bridge")
	key(KEY_RIGHT)
	check(p.lesson==1 and p.bell_roads==[g.Outpost.FLAG],"post lesson")
	key(KEY_F)
	key(KEY_TAB)
	check(p.waiting and p.hard and p.boss_enraged and p.boss.hp==p.boss.maxhp*0.5,"half health phase")
	check(p.with_cards and p.deck.size()==2 and p.other_deck.size()==2,"dual starter decks")
	for deck in [p.deck,p.other_deck]:
		check(deck.map(func(i):return p.collection[i])==[g.BAIT,g.WIND],"decoy then wind")
	key(KEY_ENTER)
	key(KEY_E)
	check(p.live_decoy()!=null and p.next_card()==g.WIND,"real decoy cast")
	key(KEY_Q)
	check(p.next_card()==g.BAIT,"independent reserve cursor")
	key(KEY_SPACE)
	check(p.dash>0,"dash in live practice")
	key(KEY_R)
	check(p.waiting and p.lesson==1 and p.hard and p.with_cards and p.elapsed==0,"retry preserves setup")
	check(p.swaps==0 and p.zones.is_empty() and p.shots.is_empty() and p.dash==0,"retry clears combat")
	key(KEY_F)
	key(KEY_TAB)
	check(not p.hard and not p.with_cards and p.deck.is_empty() and p.other_deck.is_empty(),"restore normal bare drill")
	key(KEY_ENTER)
	for i in 240:
		p.advance(DT)
		if p.bell_post.phase=="open": break
	check(p.bell_post.phase=="open","keeper opens real post")
	p.hero=p.bell_post.p
	for i in 35: p.advance(DT)
	check(p.drill.successes==1 and p.bell_post.phase=="held","one capture credited once")
	key(KEY_R)
	check(p.drill.successes==0 and not p.bell_post.active,"reset capture progress")
	leave(0)

func timer():
	var p=enter(1)
	if p==null: return
	key(KEY_RIGHT)
	check(p.lesson==0 and p.queen and p.bell_roads.is_empty(),"queen has no keeper rotation")
	key(KEY_ENTER)
	# Keep the timer check independent of combat balance and deaths.
	p.invul=99
	p.attack_cd=99
	check(p.drill.duration==25.0,"25 second duration")
	for i in 1499: p.advance(DT)
	check(not p.finished and is_equal_approx(p.elapsed,25.0-DT),"full playable final frame")
	p.advance(DT)
	check(p.finished and is_equal_approx(p.elapsed,25.0),"timer ends practice")
	var stopped=p.elapsed
	key(KEY_E)
	p.advance(DT)
	check(p.swaps==0 and p.elapsed==stopped,"results freeze input and time")
	key(KEY_ENTER)
	check(not p.finished and not p.waiting and p.elapsed==0,"restart from results")
	p.hp=0
	p.advance(DT)
	check(p.finished and p.last_result.is_empty() and p.ledger.records.is_empty(),"death creates no practice result record")
	key(KEY_ENTER)
	p.boss.hp=0
	p.advance(DT)
	check(p.finished and p.win and p.last_result.is_empty() and p.ledger.records.is_empty(),"practice kill earns no ledger slot")
	leave(1)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=FILE
	g.hunt_seed=730
	g.pair=[g.STAG,g.WOLF]
	g.variant_index=1
	g.begin_hunt(true)
	g.hp=6
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(FILE)==g.checkpoint,"fixture checkpoint")
	saved=FileAccess.get_file_as_bytes(FILE)
	g.last_result=g.Trial.summary(g)
	g.last_result.wave=4
	g.last_result.win=true
	g.ledger.collect(g.last_result)
	g.activate("title")
	g.activate("boss_practice")
	check(g.practice==null,"practice restricted to ledger")
	key(KEY_B)
	before=snapshot()
	slots()
	loadouts()
	timer()
	g.activate("restore")
	check(g.mode=="fight" and g.hp==6 and g.hunt_seed==730 and g.pair==[g.STAG,g.WOLF],"resume original hunt")
	print("drill isolation failures: ",errors)
	quit(1 if errors else 0)
