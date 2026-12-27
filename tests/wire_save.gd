extends "res://tests/star_save.gd"

const BOUNDARY="res://.build/wire-boundary.dat"
const STAG="J222-245L-YXLHL"
const SILK="J222-2458-YXLH8"
const TRIPLE="J222-245L-YSYHB"
const LEGACY="J222-2452-Y2JJQ"

func payloads():
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	r.wire=true
	for flags in 32:
		r.shell=bool(flags&1)
		r.thief=bool(flags&2)
		r.valve=bool(flags&4)
		r.brute=bool(flags&8)
		r.burrow=bool(flags&16)
		r.bells=bool(flags&8)
		r.ferry=bool(flags&4)
		r.opening=Ledger.PAIRS[flags%6].duplicate()
		if flags&4: r.opening.reverse()
		r.variant=flags%4
		for forks in 4:
			r.cave=bool(forks&1)
			r.star=bool(forks&2)
			r.roads=flags&5
			if r.cave: r.roads&=~1
			if r.star: r.roads&=~4
			var raw=Ledger.clean(Ledger.encode(r))
			var d=Ledger.decode(raw.to_lower())
			check(raw.length()==13 and d.get("wire",false),"wire format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+raw)
			for field in ["roads","bells","ferry","cave","star","brute","burrow","shell","thief","valve"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,13):
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# Valid check digits, but two fourth acts or a burrow opt-out without wire.
	for code in ["J222-245L-YZLH6","J222-245L-YX4ZL"]:
		check(Ledger.decode(code).is_empty(),"conflicting flags "+code)

func fourth_camp():
	camp()
	g.activate("continue")
	check(not g.wire.active and g.star.active==g.star_selected,"third act independent")
	g.finish_wave()
	g.activate("skip")
	check(g.wave==3 and g.mode=="deck","fourth act menu")

func resume_boundary(state):
	check(Save.write_state(BOUNDARY,state),"write fourth act")
	g.activate("title")
	g.checkpoint=Save.read_state(BOUNDARY)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==3 and g.elapsed==0,"restore fourth act")
	g.checkpoint={}

func rematch(code):
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and g.wire_selected and not g.wire.active and summary()==code,"retry or redraft "+code)

func fourth_routes():
	replay(STAG,false)
	check(g.pair==[g.STAG,g.CROW] and g.deck.is_empty(),"cardless stag")
	fourth_camp()
	var menu=Save.snapshot(g)
	key(KEY_G)
	check(g.road_id()==2 and not g.wire_selected and summary()=="J222-245L-YZ4HN","return to forge")
	key(KEY_G)
	check(g.road_id()==0 and g.road_flags==5 and not g.wire_selected,"original road")
	key(KEY_G)
	check(g.road_id()==32 and g.wire_selected and summary()==STAG,"wire route")
	key(KEY_G)
	resume_boundary(menu)
	check(g.road_id()==32 and g.wire_selected,"restore menu choice")
	g.activate("continue")
	check(g.wire.active and not g.valve.active,"wire excludes valve")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("wire")
	resume_boundary(old)
	check(not g.wire.active and g.road_id()==0,"old fourth act")
	old.roads|=2
	resume_boundary(old)
	check(not g.wire.active and g.stage.id==2 and g.valve.active,"old workshop")
	var r=g.Trial.summary(g)
	r.erase("wire")
	check(g.Trial.valid_result(r) and Ledger.encode(r)=="J222-245L-YZ4HN","legacy report")
	resume_boundary(state)
	check(g.wire.active and g.wire.phase=="idle" and summary()==STAG,"resume fresh wires")
	r=g.Trial.summary(g)
	state.roads|=2
	r.roads|=2
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","conflicting fourth acts")
	state.roads=5
	r.roads=5
	state.wire=1
	r.wire="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","invalid flag")
	rematch(STAG)
	for code in [SILK,"J222-2458-YSYHX"]:
		replay(code,code!=SILK)
		check(g.pair==[g.STAG,g.WOLF] and g.collection==[g.SILK,g.BAIT] and g.wire_selected,"silk starter "+code)
	replay(TRIPLE,true)
	fourth_camp()
	g.activate("continue")
	check(g.wire.active and g.cave_selected and g.star_selected and summary()==TRIPLE,"all alternate routes")
	check(g.bell_itinerary()==[g.CAVE,g.STAR,g.WIRE],"keeper echoes all three routes")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	payloads()
	fourth_camp()
	check(not g.wire_selected and g.road_id()==2,"default workshop")
	fourth_routes()
	daily()
	g.finish_wave()
	g.activate("skip")
	key(KEY_G)
	g.activate("continue")
	var state=Save.snapshot(g)
	var r=g.Trial.summary(g)
	check(not g.wire_selected and not g.wire.active and Save.valid(state) and not r.has("wire"),"trial lock")
	state.wire=true
	r.wire=true
	check(not Save.valid(state) and not g.Trial.valid_result(r),"reject trial wire")
	replay("J222-2422-5",false)
	fourth_camp()
	key(KEY_G)
	g.activate("continue")
	check(g.wire.active and not g.burrow_enabled and summary()==LEGACY,"legacy reroute")
	rematch(LEGACY)
	replay(LEGACY,false)
	check(g.wire_selected and not g.burrow_enabled,"legacy rule preserved")
	print("wire save failures: ",errors)
	quit(1 if errors else 0)
