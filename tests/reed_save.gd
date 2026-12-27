extends "res://tests/cave_save.gd"

const REED_FILE="res://.build/reed-boundary.dat"
const GLADE="J222-245A-ZH9HR5"
const FERRY="J222-245A-ZZ9HMH"

func summary():
	return Ledger.encode(g.Trial.summary(g))

func reed_codes():
	var r=g.Trial.summary(g)
	r.reed=true
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.queen=bool(i&1)
		r.star=bool(i&2)
		r.wire=bool(i&4)
		r.roads=(2 if not r.wire else 0)|(4 if not r.star else 0)
		r.coil=bool(i&8)
		r.burrow=bool(i&16)
		r.lamp=bool(i&4)
		r.wisp=bool(i&8)
		for start in 3:
			r.ferry=start==0
			r.glade=start==2
			var raw=Ledger.clean(Ledger.encode(r))
			var d=Ledger.decode(raw.to_lower())
			check(raw.length()==14 and d.get("reed",false),"reed format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+raw)
			for field in ["seed","queen","ferry","glade","lamp","wisp","roads","cave","star","wire","coil","burrow"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,14):
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# These previously invalid inputs have matching check digits. Retain
	# rejection of the bridge-only starter and conflicting cave markers.
	for suffix in ["ZZ5H5V","ZH5HMV","ZH5H9H","ZZ9H4Y","ZH5HRZ"]:
		check(Ledger.decode("J222-245A-"+suffix).is_empty(),"invalid route "+suffix)

func reed_restore(state,selected):
	check(Save.write_state(REED_FILE,state),"write reed save")
	g.activate("title")
	g.reed_selected=not selected
	g.checkpoint=Save.read_state(REED_FILE)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==1 and g.elapsed==0 and g.reed_selected==selected,"restore second act")
	g.checkpoint={}

func detour(code):
	var old=Ledger.decode(code)
	replay(code,old.cave)
	check(not g.reed_selected,"no reed flag on old code")
	choose()
	var steps=1 if old.cave else (3 if old.roads&1 else 2)
	for i in steps: key(KEY_G)
	check(g.road_id()==g.REED and not g.cave_selected and not (g.road_flags&1),"select reed road")
	var changed=summary()
	replay(changed,false)
	choose()
	check(g.reed_selected and g.road_id()==g.REED,"share detour")
	for i in range(4-steps): key(KEY_G)
	check(not g.reed_selected and summary()==code,"recover exact code "+code)

func reed_boundaries():
	replay(GLADE,false)
	choose()
	var menu=Save.snapshot(g)
	key(KEY_G)
	check(g.road_id()==1 and not g.reed_selected,"reed to bridge")
	reed_restore(menu,true)
	check(g.road_id()==g.REED,"restore choice")
	key(KEY_ENTER)
	check(g.reed.active and not g.stage.id and not g.cave.active and not g.brute.active,"reed only")
	check(g.bell_itinerary()==[g.Outpost.FLAG,2],"no reed echo")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("reed")
	reed_restore(old,false)
	check(not g.reed.active and g.road_id()==0,"legacy forest")
	var r=g.Trial.summary(g)
	r.erase("reed")
	check(g.Trial.valid_result(r) and Ledger.encode(r)==summary(),"legacy report")
	reed_restore(state,true)
	check(g.reed.active and g.reed.phase=="idle" and g.reed.captures==0 and summary()==GLADE,"fresh reed restore")
	r=g.Trial.summary(g)
	var conflicts={"roads":7,"cave":true,"reed":1}
	for field in conflicts:
		var bad=state.duplicate(true)
		var report=r.duplicate(true)
		bad[field]=conflicts[field]
		report[field]=conflicts[field]
		check(not Save.valid(bad) and not g.Trial.valid_result(report) and Ledger.encode(report)=="","reject conflicting "+field)
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and g.reed_selected and not g.reed.active and summary()==GLADE,"retry and redraft")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(not g.reed_selected,"default hunt")
	reed_codes()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3",CAVE,"J222-245A-YVCHY","J222-245A-ZH5HQY"]:
		detour(code)
	for glade in [false,true]:
		replay(GLADE if glade else FERRY,false)
		check(g.reed_selected and g.glade.active==glade and g.ferry.active!=glade and g.pair==[0,1] and g.deck.is_empty(),"bare crow")
		replay("J222-245C-ZH9HRB" if glade else "J222-245C-ZZ9HMP",false)
		check(g.reed_selected and g.glade.active==glade and g.pair==[1,0] and g.deck.is_empty(),"bare fox")
		replay("J222-245N-ZG5HRA" if glade else "J222-245N-ZY5HMN",false)
		check(g.reed_selected and g.glade.active==glade and g.pair==[2,0] and g.next_card()==g.BAIT,"decoy starter")
	reed_boundaries()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.reed_selected and not g.reed.active and not report.has("reed"),"trial isolation")
	state.reed=true
	report.reed=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject trial reed")
	print("reed save failures: ",errors)
	quit(1 if errors else 0)
