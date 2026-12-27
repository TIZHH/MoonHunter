extends "res://tests/drill_isolation.gd"

const SPAN_FILE="res://.build/span-isolation.dat"

func snapshot():
	return [super.snapshot(),g.prior_result,g.medals,g.win,g.slot,g.other_slot,g.wire.index,
		g.wire.phase,g.coil.phase,g.coil.shots_fired,g.coil.discharges].duplicate(true)

func open_span(page):
	g.activate("page",page)
	if page%2: g.activate("span_practice")
	else: key(KEY_T)
	var p=g.practice
	check(p!=null,"T or button opens slot "+str(page))
	if p==null: return null
	p.set_process(false)
	check(not is_same(p.encounter_rng,g.encounter_rng),"independent encounter RNG")
	p.encounter_rng.randi()
	return p

func back_to_ledger(page,code):
	key(code)
	check(g.practice==null and g.mode=="ledger" and g.page==page,"return to selected slot")
	check(snapshot()==before and not g.save_failed,"parent run, records and RNG unchanged")
	check(FileAccess.get_file_as_bytes(SPAN_FILE)==saved,"checkpoint bytes unchanged")

func fresh(p,waiting):
	check(p.waiting==waiting and not p.finished and not p.won and p.elapsed==0,"round clock reset")
	check(p.wave==3 and p.boss==null and p.wire.active and p.coil.active,"isolated wire encounter")
	check(p.wire.index==3 and p.wire.phase=="warning" and p.wire.progress==0,"third wire starts in warning")
	check(p.coil.phase=="march" and not p.coil.friendly and p.coil.shots_fired==0 and p.coil.discharges==0,"fresh guard")
	check(p.wire.foe!=null and p.coil.foe!=null and p.wire.foe in p.enemies and p.coil.foe in p.enemies,"both special enemies present")
	check(p.span.total==(10 if p.hard else 8) and p.span.remaining()==p.span.total,"targets reset")
	check(p.enemies.size()==p.span.total+2 and p.hp>0,"only targets and two special enemies")
	check(p.swaps==0 and p.slot==0 and p.other_slot==0 and p.shots.is_empty() and p.zones.is_empty() and p.dash==0,"combat state reset")

func roster_slots():
	for page in 12:
		var p=open_span(page)
		if p==null: return
		var pair=g.Ledger.PAIRS[int(page/2)].duplicate()
		check(p.pair==pair and not p.hard and not p.with_cards,"initial roster "+str(page))
		fresh(p,true)
		key(KEY_E)
		p.advance(DT)
		check(p.elapsed==0 and p.swaps==0,"waiting blocks combat")
		key(KEY_Q)
		check(p.waiting and p.current()==pair[1] and g.Ledger.PAIRS[int(page/2)]==pair,"swap lead locally")
		key(KEY_ENTER)
		key(KEY_Q)
		p.advance(DT)
		check(not p.waiting and p.elapsed>0 and p.current()==pair[0] and p.hand==1,"live mask swap")
		back_to_ledger(page,KEY_ESCAPE if page%2 else KEY_T)

func setups():
	var p=open_span(4)
	if p==null: return
	key(KEY_TAB)
	check(p.waiting and p.with_cards,"enable cards")
	check(p.deck.map(func(i):return p.collection[i])==[g.SILK,g.WIND],"lead silk then wind")
	check(p.other_deck.map(func(i):return p.collection[i])==[g.WIND,g.SILK],"reserve wind then silk")
	key(KEY_F)
	check(p.hard and p.with_cards and p.hp==1,"hard with cards")
	fresh(p,true)
	key(KEY_ENTER)
	key(KEY_E)
	check(p.previous_card==g.SILK and p.next_card()==g.WIND,"lead advances")
	key(KEY_Q)
	check(p.slot==0 and p.next_card()==g.WIND and p.other_slot==1,"reserve independent")
	key(KEY_SPACE)
	p.advance(DT)
	var target=p.enemies.filter(func(e):return e.get("span_target",false)).front()
	p.damage(target,9999,false,p.current())
	p.advance(DT)
	check(p.span.remaining()<p.span.total,"one target removed")
	key(KEY_R)
	fresh(p,true)
	check(p.hard and p.with_cards and p.next_card()==g.SILK,"retry retains setup")
	key(KEY_ENTER)
	key(KEY_TAB)
	fresh(p,true)
	check(p.hard and not p.with_cards and p.deck.is_empty() and p.other_deck.is_empty(),"live Tab returns to bare setup")
	key(KEY_ENTER)
	key(KEY_F)
	fresh(p,true)
	check(not p.hard and not p.with_cards,"live F returns to normal setup")
	back_to_ledger(4,KEY_T)

func outcomes():
	var p=open_span(11)
	if p==null: return
	key(KEY_ENTER)
	p.attack_cd=99
	for e in [p.wire.foe,p.coil.foe]:
		p.damage(e,9999,false,p.current())
	p.advance(DT)
	check(not p.finished and p.span.remaining()==p.span.total,"special kills give no objective credit")
	key(KEY_R)
	fresh(p,true)
	key(KEY_ENTER)
	p.attack_cd=99
	for e in p.enemies.duplicate():
		if e.get("span_target",false): p.damage(e,9999,false,p.current())
	p.advance(DT)
	check(p.finished and p.won and p.span.remaining()==0,"clear only marked targets")
	check(p.wire.foe!=null and p.coil.foe!=null,"special enemies not required")
	check(not p.span.result.is_empty() and p.last_result.is_empty() and p.ledger.records.is_empty(),"local result only")
	var ended=p.elapsed
	key(KEY_E)
	p.advance(DT)
	check(p.elapsed==ended and p.swaps==0,"results freeze combat")
	key(KEY_ENTER)
	fresh(p,false)
	p.hp=0
	p.advance(DT)
	check(p.finished and not p.won and p.last_result.is_empty(),"death ends local round")
	key(KEY_ENTER)
	fresh(p,false)
	# No attacks or incoming damage. Wait for timeout, checking that neither
	# the ordinary wave spawner nor a second wire enters this short fight.
	p.invul=99
	p.attack_cd=99
	var first=p.wire.foe
	var extra=false
	var frames=roundi(p.span.duration/DT)
	for i in frames:
		p.advance(DT)
		if p.wire.foe!=null and not is_same(p.wire.foe,first): extra=true
		for e in p.enemies:
			if not e.has("span_target") and not e.has("coil") and not is_same(e,first): extra=true
		if i==frames-2: check(not p.finished,"last playable frame")
	check(not extra and p.span.remaining()==p.span.total,"no extra wires or targets")
	check(p.finished and not p.won and is_equal_approx(p.elapsed,p.span.duration),"timeout")
	key(KEY_R)
	fresh(p,true)
	back_to_ledger(11,KEY_ESCAPE)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=SPAN_FILE
	g.hunt_seed=730
	g.pair=[g.STAG,g.WOLF]
	g.variant_index=1
	g.begin_hunt(true)
	g.hp=6
	g.save_boundary()
	check(not g.save_failed and g.Checkpoint.read_state(SPAN_FILE)==g.checkpoint,"fixture checkpoint")
	saved=FileAccess.get_file_as_bytes(SPAN_FILE)
	g.last_result=g.Trial.summary(g)
	g.last_result.wave=4
	g.last_result.win=true
	g.ledger.collect(g.last_result)
	g.activate("title")
	g.activate("span_practice")
	check(g.practice==null,"short fight restricted to ledger")
	key(KEY_B)
	before=snapshot()
	roster_slots()
	setups()
	outcomes()
	key(KEY_V)
	var drill=g.practice
	check(drill!=null and drill.wave==4 and drill.boss!=null and drill.queen and drill.waiting,"V still opens queen drill")
	if drill!=null: back_to_ledger(11,KEY_V)
	g.activate("restore")
	check(g.mode=="fight" and g.hp==6 and g.hunt_seed==730 and g.pair==[g.STAG,g.WOLF],"resume original hunt")
	print("span isolation failures: ",errors)
	quit(1 if errors else 0)
