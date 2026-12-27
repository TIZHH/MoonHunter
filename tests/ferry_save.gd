extends SceneTree

const Save=preload("res://scripts/checkpoint.gd")
const Book=preload("res://scripts/ledger.gd")
const FILE="res://.build/ferry-boundary.dat"
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func flags_of(info):
	return info.roads | (8 if info.bells else 0) | (16 if info.ferry else 0)

func codes():
	var report=g.Trial.summary(g)
	report.erase("glint")
	report.erase("wisp")
	report.erase("lamp")
	report.erase("coil")
	report.erase("burrow")
	report.erase("thief")
	report.erase("valve")
	report.erase("brute")
	report.erase("shell") # Exercise historic 9/10-character ferry codes.
	report.seed=4294967295
	report.queen=true
	var seen={}
	for flags in 32:
		report.roads=flags&7
		report.bells=bool(flags&8)
		report.ferry=bool(flags&16)
		var code=Book.encode(report)
		var raw=Book.clean(code)
		var info=Book.decode(code.to_lower())
		check(not seen.has(raw) and raw.length()==(9 if flags==0 else 10),"distinct code "+code)
		seen[raw]=true
		check(not info.is_empty() and flags_of(info)==flags,"all route bits "+code)
		check(info.seed==report.seed and info.pair==report.opening and info.variant==report.variant and info.queen,"opening intact")
		check(Book.decode(raw.left(-1)).is_empty(),"truncated code "+code)
		if flags: check(Book.decode(raw.left(8)+raw[-1]).is_empty(),"missing route character "+code)
	# Fixed examples also catch a simultaneous drift of the writer and reader.
	var examples={"5":0,"CS":7,"LJ":15,"MM":16,"42":31}
	for suffix in examples:
		var info=Book.decode("J222-2422-"+suffix)
		check(not info.is_empty() and flags_of(info)==examples[suffix],"known suffix "+suffix)
	report.erase("ferry")
	check(g.Trial.valid_result(report) and not Book.decode(Book.encode(report)).ferry,"legacy result stays in forest")
	report.ferry=1
	check(not g.Trial.valid_result(report),"reject non-boolean result")

func retry(enabled):
	var seed_value=g.hunt_seed
	g.hp=0
	g.step(1.0/60)
	check(g.mode=="end" and g.last_result.ferry==enabled,"opening recorded on defeat")
	key(KEY_R)
	check(g.mode=="fight" and g.hunt_seed==seed_value and g.ferry.active==enabled,"retry retains opening")
	g.hp=0
	g.step(1.0/60)
	key(KEY_TAB)
	check(g.mode=="pick" and g.pending_ferry==enabled,"redraft shows original opening")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.hunt_seed==seed_value and g.ferry.active==enabled,"redraft retains opening")

func replay(code,flags):
	g.activate("code")
	for c in code: key(c.unicode_at(0))
	key(KEY_ENTER)
	var enabled=bool(flags&16)
	check(g.mode=="pick" and g.pending_ferry==enabled,"preview opening "+code)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.ferry_enabled==enabled and g.ferry.active==enabled,"launch "+code)
	check(flags_of(g.Trial.summary(g))==flags and Book.encode(g.Trial.summary(g))==code,"same code after replay")
	retry(enabled)

func resume_run(state,enabled):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.ferry_enabled=not enabled
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.ferry_enabled==enabled,"restore route flag")
	check(g.ferry.active==(enabled and g.wave==0) and g.elapsed==0,"restart only at wave boundary")
	g.checkpoint={}

func saves():
	var state=Save.snapshot(g)
	check(state.ferry and Save.valid(state),"new checkpoint")
	g.elapsed=3.2
	g.direct_wave(0)
	resume_run(state,true)
	check(g.ferry.phase=="idle" and g.ferry.captures==0,"no in-flight lantern saved")
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	var later=Save.snapshot(g)
	check(later.ferry and not g.ferry.active,"later waves retain only the route flag")
	resume_run(later,true)
	retry(true)
	state.erase("ferry")
	resume_run(state,false)
	check(g.bell_enabled==state.bells and g.road_flags==state.roads,"legacy routes preserved")
	retry(false)
	state.ferry="yes"
	check(not Save.valid(state),"reject malformed checkpoint flag")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_G)
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(g.trial_day==20261226 and not g.ferry_enabled and not g.ferry.active and Save.valid(state),"daily forest only")
	check(g.Trial.valid_result(report) and not report.get("ferry",false) and Book.encode(report)=="","daily not shareable")
	state.ferry=true
	report.ferry=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject ferry in daily data")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.pair=[g.STAG,g.WOLF]
	g.activate("pick")
	key(KEY_ENTER)
	check(g.ferry_enabled and g.ferry.active,"new normal hunt starts at ferry")
	codes()
	g.activate("title")
	g.activate("pick")
	key(KEY_G)
	key(KEY_ENTER)
	check(not g.ferry_enabled and not g.ferry.active,"G selects forest")
	retry(false)
	replay("J222-2422-5",0)
	replay("J222-2422-LJ",15)
	replay("J222-2422-42",31)
	saves()
	daily()
	print("ferry save failures: ",errors)
	quit(1 if errors else 0)
