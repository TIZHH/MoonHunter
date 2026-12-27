extends SceneTree

const Ledger=preload("res://scripts/ledger.gd")
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/cave-boundary.dat"
const CAVE="J222-245A-RY9E"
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
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	r.erase("burrow")
	r.erase("brute")
	r.cave=true
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.roads=(i&3)<<1
		r.bells=bool(i&4)
		r.ferry=bool(i&8)
		for flags in 8:
			r.shell=bool(flags&1)
			r.thief=bool(flags&2)
			r.valve=bool(flags&4)
			var code=Ledger.encode(r)
			var raw=Ledger.clean(code)
			var d=Ledger.decode(code.to_lower())
			check(raw.length()==12 and d.get("cave",false),"cave format "+code)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"ordered starter "+code)
			check(d.roads==r.roads and d.bells==r.bells and d.ferry==r.ferry,"route bits "+code)
			check(d.shell==r.shell and d.thief==r.thief and d.valve==r.valve,"encounters "+code)
			for size in [9,10,11]:
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+code)
	# Matching check digits cannot make a reserved group, bridge conflict,
	# unsupported encounter or padded pre-cave group legal.
	for code in ["J222-245A-YY9D","J222-245A-RZ9H","J222-245A-RYAF","J222-245A-NY9K"]:
		check(Ledger.decode(code).is_empty(),"reserved "+code)
	check(Ledger.decode("J222-245A-RY9F").is_empty(),"bad check digit")

func replay(code,cave):
	g.activate("code")
	for ch in code: key(ch.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("cave")==cave,"typed "+code)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.cave_selected==cave and not g.cave.active,"first act "+code)
	var report=g.Trial.summary(g)
	if not cave: report.erase("cave")
	check(g.Trial.valid_result(report) and Ledger.encode(report)==code,"report "+code)

func restart(code):
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and g.cave_selected and not g.cave.active,"retry or redraft")
		check(Ledger.encode(g.Trial.summary(g))==code,"retry keeps rules "+code)

func choose():
	g.finish_wave()
	g.activate("skip")
	check(g.mode=="deck" and g.wave==1,"second act menu")

func restore(state):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==1 and g.elapsed==0,"restore second act")
	g.checkpoint={}

func saves():
	replay(CAVE,true)
	check(g.pair==[0,1] and g.deck.is_empty(),"published cardless start")
	choose()
	check(g.road_id()==8 and g.road_flags==6,"published cave")
	var menu=Save.snapshot(g)
	key(KEY_G)
	check(g.road_id()==g.REED and g.reed_selected and not g.cave_selected,"cave to reed bank")
	key(KEY_G)
	check(g.road_id()==1 and g.road_flags==7 and not g.cave_selected and not g.reed_selected,"reed bank to bridge")
	key(KEY_G)
	check(g.road_id()==0 and g.road_flags==6 and not g.cave_selected,"bridge to forest")
	key(KEY_G)
	check(g.road_id()==8 and Ledger.encode(g.Trial.summary(g))==CAVE,"forest to cave")
	key(KEY_G)
	restore(menu)
	check(g.road_id()==8 and g.cave_selected,"saved menu")
	key(KEY_ENTER)
	check(g.cave.active and g.road_id()==8,"entered cave")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("cave")
	restore(old)
	check(not g.cave_selected and not g.cave.active and g.road_id()==0,"old forest")
	old.roads|=1
	restore(old)
	check(not g.cave_selected and not g.cave.active and g.road_id()==1,"old bridge")
	restore(state)
	check(g.cave.active and Ledger.encode(g.Trial.summary(g))==CAVE,"cave resume")
	var r=g.Trial.summary(g)
	state.roads|=1
	r.roads|=1
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","reject bridge and cave")
	state.roads=6
	r.roads=6
	state.cave=1
	r.cave=1
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","invalid cave flag")
	restart(CAVE)

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	choose()
	key(KEY_G)
	key(KEY_ENTER)
	check(not g.cave_selected and not g.cave.active and g.road_id()==0,"daily forest locked")
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(Save.valid(state) and g.Trial.valid_result(report),"daily data")
	state.cave=true
	report.cave=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily cave")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	codes()
	choose()
	check(g.road_id()==1 and not g.cave_selected,"default bridge")
	saves()
	for code in ["J222-2452-LZ3","J222-2422-42","J222-2422-5"]:
		replay(code,false)
	choose()
	key(KEY_G)
	key(KEY_ENTER)
	check(g.cave.active and not g.shell_enabled and not g.thief_enabled and not g.valve_enabled,"legacy rules in cave")
	restart("J222-2452-P223")
	daily()
	print("cave save failures: ",errors)
	quit(1 if errors else 0)
