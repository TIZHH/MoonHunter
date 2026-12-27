extends "res://tests/glade_save.gd"

const WISP_FILE="res://.build/wisp-boundary.dat"
const WOLF_BARE="J222-245Q-ZH5HQA"
const CROW_BARE="J222-245A-ZH5HQY"
const CROW_WIND="J222-2452-ZH5HN6"
const WOLF_BAIT="J222-245N-ZH5HN2"
const STAG_SILK="J222-2458-ZH5HQS"
const NEW_FERRY="J222-245A-ZZ5HLC"
const NEW_FOREST="J222-245A-ZH5HLU"

func wisp_codes():
	var r=g.Trial.summary(g)
	for i in 48:
		r.opening=Book.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.cave=bool(i&1)
		r.wire=bool(i&2)
		r.star=bool(i&4)
		r.roads=(i>>3)&7&(~i)
		r.coil=bool(i&8)
		r.burrow=bool(i&16)
		for choice in 3:
			r.ferry=choice==0
			r.glade=choice==2
			r.lamp=bool(i&2)
			var raw=Book.clean(Book.encode(r))
			var d=Book.decode(raw.to_lower())
			check(raw.length()==14 and d.get("wisp",false),"wisp format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+raw)
			for field in ["ferry","glade","lamp","roads","cave","star","wire","coil","burrow"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,14):
				check(Book.decode(raw.left(size)).is_empty(),"truncated "+raw)
	for suffix in ["ZZ5HQG","ZH5HRZ","ZH5HQG","ZH5H8Y"]:
		check(Book.decode("J222-245A-"+suffix).is_empty(),"conflicting flags or changed rule "+suffix)

func reroute(ferry_code,forest_code,glade_code,enabled):
	launch(ferry_code,true)
	check(g.ferry.active and not g.wisp.active and g.wisp_enabled==enabled,"ferry keeps wisp rule")
	redraft()
	key(KEY_G)
	key(KEY_ENTER)
	check(summary()==forest_code and not g.wisp.active,"forest keeps wisp rule")
	launch(forest_code,true)
	redraft()
	key(KEY_G)
	key(KEY_ENTER)
	check(g.glade.active and g.wisp.active==enabled and summary()==glade_code,"glade respects original rule")
	retry(false)
	check(g.wisp.active==enabled and summary()==glade_code,"R and Tab retain encounter")
	redraft()
	key(KEY_G)
	key(KEY_ENTER)
	check(g.lamp.active and not g.wisp.active and summary()==ferry_code,"back to exact ferry")

func resume_wisp(state,enabled,active):
	check(Save.write_state(WISP_FILE,state),"write wisp save")
	g.activate("title")
	g.wisp_enabled=not enabled
	g.checkpoint=Save.read_state(WISP_FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==state.wave and g.elapsed==0,"restore wave boundary")
	check(g.wisp_enabled==enabled and g.wisp.active==active,"restore rule")
	check(g.wisp.phase=="idle" and g.wisp.foe==null and not g.wisp.carrying,"no transient wisp")
	g.checkpoint={}

func wisp_saves():
	launch(CROW_BARE,true)
	check(g.pair==[g.CROW,g.FOX] and g.deck.is_empty(),"cardless crow and fox")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("wisp")
	resume_wisp(old,false,false)
	check(g.glade.active and summary()==CROW_FIRST,"old glade checkpoint")
	var report=g.Trial.summary(g)
	report.erase("wisp")
	check(g.Trial.valid_result(report) and Book.encode(report)==CROW_FIRST,"old glade report")
	resume_wisp(state,true,true)
	check(summary()==CROW_BARE,"new glade checkpoint")
	state.wisp=1
	report.wisp="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(report) and Book.encode(report)=="","invalid flag")
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	resume_wisp(Save.snapshot(g),true,false)
	retry(false)
	check(g.wisp.active and summary()==CROW_BARE,"later wave retry returns to new glade")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_G)
	key(KEY_G)
	key(KEY_ENTER)
	check(g.glade.active and g.wisp_enabled and g.wisp.active,"new glade defaults")
	wisp_codes()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3","J222-245A-UY99",OLD,OLD_GLADE]:
		launch(code,false)
		check(not g.wisp_enabled and not g.wisp.active,"legacy rule "+code)
	reroute(DEFAULT,FOREST,CROW_FIRST,false)
	reroute(NEW_FERRY,NEW_FOREST,CROW_BARE,true)
	launch(WOLF_BARE,true)
	check(g.pair==[g.WOLF,g.FOX] and g.deck.is_empty() and g.wisp.active,"cardless wolf and fox")
	for starter in [[CROW_WIND,g.CROW,g.FOX,g.WIND],[WOLF_BAIT,g.WOLF,g.CROW,g.BAIT],[STAG_SILK,g.STAG,g.WOLF,g.SILK]]:
		launch(starter[0],true)
		check(g.pair==[starter[1],starter[2]] and g.wisp.active and g.next_card()==starter[3],"starter "+starter[0])
		key(KEY_E)
		check(g.previous_card==starter[3],"first cast "+starter[0])
	wisp_saves()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.wisp_enabled and not g.wisp.active and not report.has("wisp"),"daily isolation")
	state.wisp=true
	report.wisp=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily wisp")
	print("wisp save failures: ",errors)
	quit(1 if errors else 0)
