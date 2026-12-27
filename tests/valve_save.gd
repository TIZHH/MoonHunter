extends SceneTree

const Ledger=preload("res://scripts/ledger.gd")
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/valve-boundary.dat"
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	if errors<=10: printerr("FAIL ",note)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func codes():
	# Rotate route bits across the 48 ordered starts, testing each encounter
	# combination without advancing combat.
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	r.erase("burrow")
	r.erase("brute")
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.roads=i&7
		r.bells=bool(i&8)
		r.ferry=bool(i&16)
		for flags in 8:
			r.shell=bool(flags&1)
			r.thief=bool(flags&2)
			r.valve=bool(flags&4)
			var code=Ledger.encode(r)
			var raw=Ledger.clean(code)
			var d=Ledger.decode(code.to_lower())
			check(not d.is_empty() and d.shell==r.shell and d.thief==r.thief and d.valve==r.valve,"encounters "+code)
			check(not d.is_empty() and d.pair==r.opening and d.variant==r.variant,"starter "+code)
			check(not d.is_empty() and d.roads==r.roads and d.bells==r.bells and d.ferry==r.ferry,"routes "+code)
			if flags:
				check(raw.length()==11 and Ledger.decode(raw.left(9)).is_empty() and Ledger.decode(raw.left(10)).is_empty(),"truncated "+code)
			else: check(raw.length()==(9 if i%32==0 else 10),"legacy length "+code)
	check(Ledger.decode("J222-2452-PZC").is_empty(),"reserved group with matching check digit")
	check(Ledger.decode("J222-2452-LZX").is_empty(),"changed encounter without new check digit")

func replay(code,enabled):
	g.activate("code")
	for ch in code: key(ch.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("valve")==enabled,"typed "+code)
	key(KEY_ENTER)
	var report=g.Trial.summary(g)
	check(g.mode=="fight" and g.valve_enabled==enabled and not g.valve.active,"opening "+code)
	check(report.valve==enabled and Ledger.encode(report)==code,"reproduction "+code)
	if not enabled:
		report.erase("valve")
		check(g.Trial.valid_result(report) and Ledger.encode(report)==code,"old report "+code)
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and g.valve_enabled==enabled and Ledger.encode(g.Trial.summary(g))==code,"retry or redraft "+code)

func restore(state,enabled,active):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.valve_enabled=not enabled
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==3 and g.elapsed==0 and g.stage.id==(state.roads&2),"resume fourth act")
	check(g.valve_enabled==enabled and g.valve.active==active,"workshop rule after restore")
	check(g.shell_enabled==state.shell and g.thief_enabled==state.thief,"independent encounters")
	g.checkpoint={}

func saves():
	for i in 3:
		g.finish_wave()
		g.activate("skip")
		if g.mode=="awaken":
			g.activate("card",0)
			g.activate("confirm_awake")
		g.activate("continue")
		check(g.valve.active==(g.wave==3),"valve only in workshop")
	var state=Save.snapshot(g)
	check(state.valve and Save.valid(state) and g.stage.id==2,"new workshop")
	restore(state,true,true)
	var forest=state.duplicate(true)
	forest.roads=state.roads & (~2)
	restore(forest,true,false)
	state.erase("valve")
	state.erase("brute")
	state.erase("coil")
	state.erase("burrow")
	restore(state,false,false)
	check(Ledger.encode(g.Trial.summary(g))=="J222-2452-8ZX","old workshop retains old code")
	state.valve=1
	check(not Save.valid(state),"invalid checkpoint flag")
	var report=g.Trial.summary(g)
	report.valve="yes"
	check(not g.Trial.valid_result(report),"invalid report flag")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.valve_enabled and not g.valve.active and Save.valid(state),"daily disables valve")
	check(g.Trial.valid_result(report) and not report.has("valve") and Ledger.encode(report)=="","daily result")
	state.valve=true
	report.valve=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily valve data")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.shell_enabled and g.thief_enabled and g.valve_enabled and not g.valve.active,"new hunt defaults")
	codes()
	daily()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-2ZD","J222-2452-5ZN","J222-2452-8ZX"]:
		replay(code,false)
	for code in ["J222-2452-BZ8","ZZZZ-ZZZZ-NZN","J222-2452-LZ3"]:
		replay(code,true)
	saves()
	print("valve save failures: ",errors)
	quit(1 if errors else 0)
