extends "res://tests/wire_save.gd"

const COIL_FILE="res://.build/coil-boundary.dat"
const FOX_FIRST="J222-245N-ZXLHH"
const WOLF_FIRST="J222-245Q-ZXLHK"
const STAG_FIRST="J222-2458-ZXLH3"
const WORKSHOP="J222-245N-ZZ4HK"
const OLD_WIRE="J222-245N-YXLHN"

func guard_codes():
	# Exercise Z on all forks and previous encounter combinations, even
	# before the player has decided whether to take the wire road.
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	for flags in 32:
		r.shell=bool(flags&1)
		r.thief=bool(flags&2)
		r.valve=bool(flags&4)
		r.brute=bool(flags&8)
		r.burrow=bool(flags&16)
		r.opening=Ledger.PAIRS[flags%6].duplicate()
		if flags&4: r.opening.reverse()
		r.variant=flags%4
		for forks in 8:
			r.cave=bool(forks&1)
			r.wire=bool(forks&2)
			r.star=bool(forks&4)
			r.roads=flags&7&(~forks)
			var raw=Ledger.clean(Ledger.encode(r))
			var d=Ledger.decode(raw.to_lower())
			check(raw.length()==13 and raw[8]=="Z" and d.get("coil",false),"guard format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+raw)
			for field in ["roads","cave","star","wire","brute","burrow","shell","thief","valve"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,13):
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# Two routes at the same fork or a marker changed without recalculating.
	for code in ["J222-245N-ZZLH3","J222-245N-ZXQHV","J222-245N-ZXLHN","J222-245N-YXLHH"]:
		check(Ledger.decode(code).is_empty(),"conflicting flags "+code)

func resume_guard(state,enabled,active):
	check(Save.write_state(COIL_FILE,state),"write guard checkpoint")
	g.activate("title")
	g.coil_enabled=not enabled
	g.checkpoint=Save.read_state(COIL_FILE)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==3 and g.elapsed==0,"resume fourth act")
	check(g.coil_enabled==enabled and g.coil.active==active,"guard rule")
	check(g.coil.phase=="idle" and g.coil.foe==null,"fresh encounter")
	g.checkpoint={}

func guard_routes():
	replay(WORKSHOP,false)
	fourth_camp()
	resume_guard(Save.snapshot(g),true,false)
	key(KEY_G)
	key(KEY_G)
	check(g.wire_selected and summary()==FOX_FIRST,"reroute keeps guard rule")
	g.activate("continue")
	check(g.wire.active and g.coil.active,"new wire road")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("coil")
	resume_guard(old,false,false)
	check(g.wire.active and summary()==OLD_WIRE,"old wire checkpoint")
	var report=g.Trial.summary(g)
	report.erase("coil")
	check(g.Trial.valid_result(report) and Ledger.encode(report)==OLD_WIRE,"old report")
	resume_guard(state,true,true)
	check(summary()==FOX_FIRST,"new checkpoint")
	state.coil=1
	report.coil="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Ledger.encode(report)=="","invalid guard flag")
	rematch(FOX_FIRST)
	replay(FOX_FIRST,false)
	check(g.pair==[g.FOX,g.WOLF] and g.deck.is_empty(),"fox first")
	fourth_camp()
	key(KEY_G)
	g.activate("continue")
	check(g.stage.id==2 and not g.coil.active and summary()==WORKSHOP,"workshop keeps inactive rule")
	replay(WOLF_FIRST,false)
	check(g.pair==[g.WOLF,g.FOX] and g.deck.is_empty(),"wolf first")
	replay(STAG_FIRST,false)
	check(g.pair==[g.STAG,g.WOLF] and g.collection==[g.SILK,g.BAIT],"stag silk and decoy")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.coil_enabled and not g.coil.active,"new rule")
	guard_codes()
	guard_routes()
	daily()
	var state=Save.snapshot(g)
	var r=g.Trial.summary(g)
	check(not g.coil_enabled and not g.coil.active and not r.has("coil"),"trial isolation")
	state.coil=true
	r.coil=true
	check(not Save.valid(state) and not g.Trial.valid_result(r),"reject trial guard")
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3","J222-245A-UY99",OLD_WIRE]:
		replay(code,false)
		check(not g.coil_enabled,"old marker "+code)
	fourth_camp()
	g.activate("continue")
	check(g.wire.active and not g.coil.active,"old wire encounter")
	rematch(OLD_WIRE)
	print("coil save failures: ",errors)
	quit(1 if errors else 0)
