extends "res://tests/star_save.gd"

const BOUNDARY="res://.build/burrow-boundary.dat"
const STEPPE="J222-245A-YVCHY"
const DECOY="J222-245G-YVAHY"
const POST="J222-245A-YZ4HC"

func payloads():
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	# Cover all 48 starter IDs, cycling independent encounter and fork bits.
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.shell=bool(i&1)
		r.thief=bool(i&2)
		r.valve=bool(i&4)
		r.brute=bool(i&8)
		r.bells=bool(i&16)
		r.ferry=bool(i&32)
		r.queen=bool(i&8)
		for pair in 4:
			r.cave=bool(pair&1)
			r.star=bool(pair&2)
			r.roads=i&7
			if r.cave: r.roads&=~1
			if r.star: r.roads&=~4
			var code=Ledger.encode(r)
			var raw=Ledger.clean(code)
			var d=Ledger.decode(code.to_lower())
			check(raw.length()==13 and d.get("burrow",false),"new format "+code)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+code)
			for field in ["seed","queen","roads","bells","ferry","cave","star","brute","shell","thief","valve"]:
				check(d[field]==r[field],field+" "+code)
			for size in range(9,13):
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+code)
	# Matching checksums with reserved marker, conflicting roads, invalid
	# starter high bits, or a reserved route/encounter bit.
	for suffix in ["XVCH5","YZCH4","YVGHC","YVDH3","YVUHG","YVCZG"]:
		check(Ledger.decode("J222-245A-"+suffix).is_empty(),"invalid payload "+suffix)
	for code in [STEPPE+"2",STEPPE.left(-1)+"Z","J222-245A-YVC?Y"]:
		check(Ledger.decode(code).is_empty(),"bad input "+code)

func resume_boundary(state,enabled,active):
	check(Save.write_state(BOUNDARY,state),"write boundary")
	g.activate("title")
	g.burrow_enabled=not enabled
	g.checkpoint=Save.read_state(BOUNDARY)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==2 and g.elapsed==0,"restore third act")
	check(g.burrow_enabled==enabled and g.burrow.active==active,"burrow rule")
	check(g.burrow.foe==null and g.burrow.phase=="idle","no stale encounter")
	g.checkpoint={}

func routes():
	replay(POST,false)
	camp()
	resume_boundary(Save.snapshot(g),true,false)
	key(KEY_G)
	key(KEY_G)
	check(g.star_selected and summary()==STEPPE,"reroute with new rule")
	g.activate("continue")
	check(g.star.active and g.burrow.active,"new steppe")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("burrow")
	resume_boundary(old,false,false)
	check(g.star.active and summary()==BARE,"old steppe retained")
	var report=g.Trial.summary(g)
	report.erase("burrow")
	check(g.Trial.valid_result(report) and Ledger.encode(report)==BARE,"old report retained")
	resume_boundary(state,true,true)
	check(summary()==STEPPE,"restore exact new code")
	state.burrow=1
	report.burrow="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Ledger.encode(report)=="","invalid flag")
	restart(STEPPE)
	replay(DECOY,true)
	check(g.collection==[g.WIND,g.BAIT] and g.pair==[0,2],"decoy starter")
	camp()
	g.activate("fork")
	g.activate("challenge")
	check(g.hunt.active() and not g.star.active and not g.burrow.active,"elite excludes burrow")
	resume_boundary(Save.snapshot(g),true,false)
	replay(STEPPE,true)
	check(g.pair==[0,1] and g.deck.is_empty() and not g.burrow.active,"published cardless start")
	camp()
	key(KEY_G)
	g.activate("continue")
	check(g.outpost.active and not g.burrow.active and summary()==POST,"outpost retains inactive rule")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.burrow_enabled and not g.burrow.active,"new hunt")
	payloads()
	routes()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.burrow_enabled and not g.burrow.active and not report.has("burrow"),"trial clears rule")
	state.burrow=true
	report.burrow=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject trial encounter")
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3","J222-245A-UY99"]:
		replay(code,false)
		check(not g.burrow_enabled,"legacy code "+code)
	replay(BARE,true)
	camp()
	g.activate("continue")
	check(g.star.active and not g.burrow.active,"legacy steppe")
	restart(BARE)
	print("burrow save failures: ",errors)
	quit(1 if errors else 0)
