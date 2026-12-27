extends SceneTree

const DT=1.0/60
const FILE="res://.build/mirror-state.dat"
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
	return [g.Checkpoint.snapshot(g),g.checkpoint,g.slot,g.other_slot,g.other_power,g.win,
		g.page,g.sound_on,g.ledger.save(),g.last_result,g.prior_result,g.daily_best,g.medals,
		g.best,g.best_win,g.enemies,g.encounter_rng.state,g.config.encode_to_text()].duplicate(true)

func enter():
	before=snapshot()
	saved=FileAccess.get_file_as_bytes(FILE)
	key(KEY_H)
	var p=g.practice
	check(p!=null,"H opens bonus fight from "+g.mode)
	if p==null: return null
	p.set_process(false)
	check(p.waiting and not p.finished and p.boss!=null and p.mirror!=null and g.mirror==null,"independent mirror encounter")
	check(not is_same(p.encounter_rng,g.encounter_rng),"independent encounter RNG")
	p.encounter_rng.randi()
	return p

func leave(code):
	key(code)
	check(g.practice==null and snapshot()==before,"return to unchanged parent, records and build")
	check(not g.save_failed and FileAccess.get_file_as_bytes(FILE)==saved,"save unchanged")

func ledger():
	key(KEY_B)
	check(g.mode=="ledger","B opens ledger")
	key(KEY_M)
	check(g.sound_on and g.practice==null,"M still toggles sound")
	key(KEY_M)
	for page in 12:
		g.activate("page",page)
		var expected=g.Ledger.PAIRS[int(page/2)].duplicate()
		var p=enter()
		if p==null: return
		check(p.pair==expected and not p.queen and p.deck.is_empty() and p.other_deck.is_empty(),"bare mirror roster "+str(page))
		if page==0:
			key(KEY_E)
			p.advance(DT)
			check(p.elapsed==0 and p.swaps==0,"waiting blocks combat")
			key(KEY_Q)
			check(p.waiting and p.current()==expected[1] and g.Ledger.PAIRS[0]==expected,"select lead without changing ledger")
			key(KEY_TAB)
			for deck in [p.deck,p.other_deck]:
				check(deck.map(func(i):return p.collection[i])==[g.BAIT,g.WIND],"starter order")
			key(KEY_ENTER)
			key(KEY_E)
			check(p.live_decoy()!=null and p.next_card()==g.WIND,"cast and advance")
			key(KEY_Q)
			check(p.current()==expected[0] and p.next_card()==g.BAIT,"independent second deck")
			key(KEY_R)
			check(p.waiting and p.swaps==0 and p.next_card()==g.BAIT and p.live_decoy()==null,"retry clears combat")
			key(KEY_TAB)
			check(p.deck.is_empty() and p.other_deck.is_empty(),"return to bare masks")
			key(KEY_ENTER)
			p.elapsed=31.0
			p.advance(DT)
			check(not p.finished and p.elapsed>31.0,"no practice or wave timeout")
			p.hp=0
			p.advance(DT)
			check(p.finished and not p.win,"death ends bonus fight")
			key(KEY_ENTER)
			check(not p.finished and not p.waiting and p.hp>0 and p.elapsed==0,"Enter retries immediately")
		leave(KEY_ESCAPE if page%2 else KEY_V)

func victory():
	g.activate("restore")
	check(g.mode=="fight" and g.hunt_seed==390,"resume original save")
	# Finish on hand 1, with different powers, cursors and orders on both masks.
	g.wave=4
	g.collection=[g.THROW,g.FUSE,g.BAIT,g.WIND,g.WIND,g.ECHO]
	g.deck=[1,0,5]
	g.other_deck=[2,3,0,4]
	g.forms=[0,0,1,2]
	g.masteries=[0,0,2,1]
	g.awake=3
	g.gems=7
	g.start_wave()
	g.exchange_decks()
	g.slot=1
	g.other_slot=2
	g.attack_cd=99
	g.damage(g.boss,99999,false,g.current())
	g.step(DT)
	g.save_boundary()
	check(g.mode=="end" and g.win and g.hand==1 and g.power!=g.other_power and g.ledger.records.size()==1,"recorded victory fixture")
	var p=enter()
	if p==null: return
	for field in ["pair","collection","deck","other_deck","forms","masteries"]:
		check(p.get(field)==g.get(field) and not is_same(p.get(field),g.get(field)),"copied "+field)
	check(p.hand==g.hand and p.awake==g.awake and p.power==g.power and p.other_power==g.other_power,"hand, awakening and power")
	check(p.slot==0 and p.other_slot==0 and p.next_card()==g.BAIT,"fresh cursors")
	var initial=p.boss.hp
	key(KEY_TAB)
	key(KEY_F)
	check(p.waiting and p.boss.hp==initial and p.deck==g.deck and p.other_deck==g.other_deck,"victory build locked")
	key(KEY_Q)
	check(p.current()==g.pair[0] and p.deck==g.other_deck and p.power==g.other_power,"change lead with matching build")
	key(KEY_Q)
	key(KEY_ENTER)
	key(KEY_E)
	key(KEY_Q)
	check(p.live_decoy()!=null and p.next_card()==g.FUSE,"winning decks are playable")
	p.boss.hp=0
	p.advance(DT)
	check(p.finished and p.win and p.last_result.is_empty() and p.ledger.records.is_empty(),"bonus victory creates no run record")
	leave(KEY_V)
	check(g.mode=="end" and g.win and g.slot==1 and g.other_slot==2,"original win and cursors retained")
	g.win=false
	key(KEY_H)
	check(g.practice==null,"no bonus after defeat")
	g.win=true
	g.trial_day=20261226
	key(KEY_H)
	check(g.practice==null,"no bonus after daily trial")
	g.trial_day=0

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=FILE
	g.hunt_seed=390
	g.pair=[g.STAG,g.WOLF]
	g.variant_index=1
	g.begin_hunt(true)
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(FILE)==g.checkpoint,"checkpoint fixture")
	g.activate("title")
	ledger()
	victory()
	print("mirror state failures: ",errors)
	quit(1 if errors else 0)
