extends "res://tests/lamp_save.gd"

const GLADE_FILE="res://.build/glade-boundary.dat"
const CROW_FIRST="J222-245A-ZH5H8G"
const WOLF_FIRST="J222-245Q-ZH5H8S"
const BAIT_FIRST="J222-245N-ZH5H6J"
const SILK_FIRST="J222-2458-ZH5H8A"
const OLD_GLADE="J222-245A-ZH5HGQ"

func glade_payloads():
	var r=g.Trial.summary(g)
	r.glade=true
	r.ferry=false
	for i in 48:
		r.opening=Book.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.queen=bool(i&1)
		r.cave=bool(i&1)
		r.wire=bool(i&2)
		r.star=bool(i&4)
		r.roads=(i>>3)&7&(~i)
		r.coil=bool(i&8)
		r.burrow=bool(i&16)
		for lamp in [false,true]:
			r.lamp=lamp
			var raw=Book.clean(Book.encode(r))
			var d=Book.decode(raw.to_lower())
			check(raw.length()==14 and d.get("glade",false),"glade code "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"ordered starter "+raw)
			for field in ["seed","queen","ferry","lamp","roads","cave","star","wire","coil","burrow"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,14):
				check(Book.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# Matching checksums cannot legalize ferry plus glade, an unneeded
	# opt-out or an out-of-range starter with or without the wisp.
	for suffix in ["ZZ5H8Y","ZH5HCL","ZH5HMV","ZH5H9H"]:
		check(Book.decode("J222-245A-"+suffix).is_empty(),"invalid opening "+suffix)

func redraft():
	g.hp=0
	g.step(1.0/60)
	key(KEY_TAB)
	check(g.mode=="pick" and g.pending_glade==g.glade_selected and g.pending_ferry==g.ferry_enabled,"redraft keeps opening")

func detour(code,has_lamp):
	launch(code,has_lamp)
	var ferry=g.ferry_enabled
	check(not g.glade_selected and not g.glade.active,"old opening "+code)
	redraft()
	if ferry: key(KEY_G)
	key(KEY_G)
	check(g.pending_glade and not g.pending_ferry,"pick glade")
	key(KEY_ENTER)
	check(g.glade.active and not g.ferry.active and not g.lamp.active,"glade alone")
	var changed=summary()
	check(Book.decode(changed).get("lamp")==has_lamp,"moth rule on detour")
	if code==OLD: check(changed==OLD_GLADE,"old ferry converted without moth")
	if code==DEFAULT: check(changed==CROW_FIRST,"new ferry converted with moth")
	launch(changed,has_lamp)
	redraft()
	key(KEY_G)
	if not ferry: key(KEY_G)
	key(KEY_ENTER)
	check(not g.glade.active and g.ferry.active==ferry and summary()==code,"return to exact original "+code)
	check(g.lamp.active==(has_lamp and ferry),"original ferry encounter restored")

func resume_glade(state,selected):
	check(Save.write_state(GLADE_FILE,state),"write glade checkpoint")
	g.activate("title")
	g.glade_selected=not selected
	g.checkpoint=Save.read_state(GLADE_FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==state.wave and g.elapsed==0,"restore boundary")
	check(g.glade_selected==selected and g.glade.active==(selected and state.wave==0),"only active on first act")
	g.checkpoint={}

func boundaries():
	launch(CROW_FIRST,true)
	check(g.pair==[g.CROW,g.FOX] and g.deck.is_empty(),"cardless crow and fox")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("glade")
	resume_glade(old,false)
	check(summary()==FOREST and not g.ferry.active,"old forest save")
	var report=g.Trial.summary(g)
	report.erase("glade")
	check(g.Trial.valid_result(report) and Book.encode(report)==FOREST,"old forest report")
	resume_glade(state,true)
	check(summary()==CROW_FIRST,"exact glade restore")
	report=g.Trial.summary(g)
	state.ferry=true
	report.ferry=true
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Book.encode(report)=="","two openings")
	state.ferry=false
	report.ferry=false
	state.glade=1
	report.glade="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Book.encode(report)=="","bad glade flag")
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	resume_glade(Save.snapshot(g),true)
	retry(false)
	check(g.glade.active and summary()==CROW_FIRST,"later wave R and Tab return to glade")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	check(g.pending_ferry and not g.pending_glade,"default ferry")
	key(KEY_G)
	check(not g.pending_ferry and not g.pending_glade,"original forest")
	key(KEY_G)
	check(g.pending_glade and not g.pending_ferry,"glade after two G presses")
	key(KEY_ENTER)
	check(g.glade.active and not g.ferry.active and g.lamp_enabled,"fresh glade")
	glade_payloads()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3","J222-245A-UY99",OLD,DEFAULT,FOREST]:
		detour(code,code in [DEFAULT,FOREST])
	launch(WOLF_FIRST,true)
	check(g.pair==[g.WOLF,g.FOX] and g.deck.is_empty(),"cardless wolf and fox")
	for code in [BAIT_FIRST,SILK_FIRST,"J222-245W-ZH5H6A"]:
		launch(code,true)
		var card=g.BAIT if code==BAIT_FIRST else g.SILK
		check(g.glade.active and g.next_card()==card,"published starter "+code)
		key(KEY_E)
		check(g.previous_card==card,"cast starter "+code)
	boundaries()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.glade_selected and not g.glade.active and not report.has("glade"),"trial lock")
	state.glade=true
	report.glade=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily glade")
	print("glade save failures: ",errors)
	quit(1 if errors else 0)
