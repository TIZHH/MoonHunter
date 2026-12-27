extends "res://tests/ferry_save.gd"

const LAMP_FILE="res://.build/lamp-boundary.dat"
const DEFAULT="J222-245A-ZZ5H4U"
const FOX_WOLF="J222-245N-ZZ5H4Y"
const WIND_BAIT="J222-245G-ZZ5H2C"
const WIND_SHADE="J222-2452-ZZ5H22"
const FOREST="J222-245A-ZH5H4C"
const OLD="J222-245A-ZZ4H7"

func summary():
	return Book.encode(g.Trial.summary(g))

func lamp_payloads():
	var r=g.Trial.summary(g)
	for i in 48:
		r.opening=Book.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.queen=bool(i&1)
		r.ferry=bool(i&2)
		r.bells=bool(i&4)
		for mask in [i,63-i]:
			r.shell=bool(mask&1)
			r.thief=bool(mask&2)
			r.valve=bool(mask&4)
			r.brute=bool(mask&8)
			r.burrow=bool(mask&16)
			r.coil=bool(mask&32)
			r.cave=bool(mask&1)
			r.wire=bool(mask&2)
			r.star=bool(mask&4)
			r.roads=(mask>>3)&7&(~mask)
			var raw=Book.clean(Book.encode(r))
			var d=Book.decode(raw.to_lower())
			check(raw.length()==14 and d.get("lamp",false),"lamp format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"ordered starter "+raw)
			for field in ["seed","queen","ferry","bells","roads","cave","star","wire","shell","thief","valve","brute","burrow","coil"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,14):
				check(Book.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# Valid check digits with a reserved starter, missing lamp marker, old
	# marker group or conflicting choices at each of the three forks.
	for suffix in ["ZZ5H5V","ZZ4H4K","XZ5H4S","ZZ9H4Y","ZZDH44","ZZMH4C"]:
		check(Book.decode("J222-245A-"+suffix).is_empty(),"invalid payload "+suffix)
	for code in [DEFAULT+"2",DEFAULT.left(-1)+"Z","J222-245A-ZZ5H?U"]:
		check(Book.decode(code).is_empty(),"bad input "+code)

func launch(code,enabled):
	# Title J, type 13 digits, try Enter early, then finish and press Enter twice.
	g.activate("title")
	key(KEY_J)
	var raw=Book.clean(code)
	for i in raw.length():
		if i==13:
			key(KEY_ENTER)
			check(g.mode=="code" and g.invite.is_empty(),"cannot start at digit 13")
		key(raw.unicode_at(i))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("lamp")==enabled,"preview "+code)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.lamp_enabled==enabled and g.lamp.active==(enabled and g.ferry.active),"launch "+code)
	check(summary()==code,"replay "+code)

func resume_lamp(state,enabled,active):
	check(Save.write_state(LAMP_FILE,state),"write lamp checkpoint")
	g.activate("title")
	g.lamp_enabled=not enabled
	g.checkpoint=Save.read_state(LAMP_FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==state.wave and g.elapsed==0,"restore boundary")
	check(g.lamp_enabled==enabled and g.lamp.active==active,"restore lamp rule")
	check(g.lamp.phase=="idle" and g.lamp.foe==null,"no stale moth")
	g.checkpoint={}

func route_changes():
	# Starting in the forest, cycle through the glade back to the ferry.
	launch(FOREST,true)
	check(not g.ferry.active and not g.lamp.active,"forest defers encounter")
	g.hp=0
	g.step(1.0/60)
	key(KEY_R)
	check(summary()==FOREST and not g.lamp.active,"retry forest")
	g.hp=0
	g.step(1.0/60)
	key(KEY_TAB)
	key(KEY_G)
	check(g.pending_glade and not g.pending_ferry,"redraft offers glade")
	key(KEY_G)
	key(KEY_ENTER)
	check(g.lamp.active and summary()==DEFAULT,"redraft back to ferry")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("lamp")
	resume_lamp(old,false,false)
	check(g.ferry.active and summary()==OLD,"old ferry save")
	var report=g.Trial.summary(g)
	report.erase("lamp")
	check(g.Trial.valid_result(report) and Book.encode(report)==OLD,"legacy report")
	resume_lamp(state,true,true)
	check(summary()==DEFAULT,"new ferry save")
	state.lamp=1
	report.lamp="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Book.encode(report)=="","invalid flags")
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	resume_lamp(Save.snapshot(g),true,false)
	retry(true)
	check(g.lamp.active and summary()==DEFAULT,"next wave retry retains lamp")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_G)
	key(KEY_ENTER)
	check(g.lamp_enabled and not g.ferry.active and not g.lamp.active,"new forest hunt retains lamp rule")
	lamp_payloads()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3","J222-245A-UY99","J222-245A-YVCHY",OLD]:
		launch(code,false)
	retry(true)
	check(not g.lamp_enabled and summary()==OLD,"old ferry retry and redraft")
	launch(DEFAULT,true)
	check(g.pair==[g.CROW,g.FOX] and g.deck.is_empty(),"cardless crow and fox")
	launch(FOX_WOLF,true)
	check(g.pair==[g.FOX,g.WOLF] and g.deck.is_empty(),"cardless fox and wolf")
	for code in [WIND_BAIT,WIND_SHADE]:
		launch(code,true)
		var bait=code==WIND_BAIT
		check(g.pair==[g.CROW,g.WOLF if bait else g.FOX] and g.next_card()==g.WIND,"wind first "+code)
		key(KEY_E)
		check(g.previous_card==g.WIND and g.next_card()==(g.BAIT if bait else g.SHADE),"E advances wind "+code)
	route_changes()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.lamp_enabled and not g.lamp.active and not report.has("lamp"),"daily isolation")
	state.lamp=true
	report.lamp=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily lamp")
	print("lamp save failures: ",errors)
	quit(1 if errors else 0)
