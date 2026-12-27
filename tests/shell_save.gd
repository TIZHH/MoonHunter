extends SceneTree

const Save=preload("res://scripts/checkpoint.gd")
const Ledger=preload("res://scripts/ledger.gd")
const FILE="res://.build/shell-boundary.dat"
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if ok: return
	errors+=1
	if errors<=10: printerr("FAIL ",message)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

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
	var seen={}
	for pair in Ledger.PAIRS:
		for reverse in 2:
			report.opening=pair.duplicate()
			if reverse: report.opening.reverse()
			for variant in 4:
				report.variant=variant
				for flags in 32:
					report.roads=flags&7
					report.bells=bool(flags&8)
					report.ferry=bool(flags&16)
					var code=Ledger.encode(report)
					var raw=Ledger.clean(code)
					var info=Ledger.decode(code.to_lower())
					check(raw.length()==11 and not seen.has(code),"unique extended code "+code)
					seen[code]=true
					check(not info.is_empty() and info.shell and info.pair==report.opening and info.variant==variant,"starter "+code)
					check(not info.is_empty() and info.roads==report.roads and info.bells==report.bells and info.ferry==report.ferry,"flags "+code)
					check(Ledger.decode(raw.left(9)).is_empty() and Ledger.decode(raw.left(10)).is_empty(),"reject both prefixes "+code)
	check(seen.size()==48*32,"all ordered starters and route settings")
	var sample=Ledger.clean("J222-2452-2ZD")
	for i in sample.length():
		var edited=sample.left(i)+("3" if sample[i]=="2" else "2")+sample.substr(i+1)
		check(Ledger.decode(edited).is_empty(),"reject edited character "+str(i))
	check(Ledger.decode("J222-2422-422").is_empty(),"do not extend a legacy prefix")
	check(Ledger.decode("J222-2452-?ZD").is_empty(),"reject invalid suffix character")

func retry(enabled):
	var original=Ledger.encode(g.Trial.summary(g))
	g.hp=0
	g.step(1.0/60)
	check(g.mode=="end" and g.last_result.shell==enabled,"record shell after defeat")
	key(KEY_R)
	check(g.mode=="fight" and g.shell_enabled==enabled and Ledger.encode(g.Trial.summary(g))==original,"R retains route rules")
	g.hp=0
	g.step(1.0/60)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.shell_enabled==enabled and Ledger.encode(g.Trial.summary(g))==original,"redraft retains route rules")

func replay(code,enabled):
	g.activate("code")
	for c in code: key(c.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("shell")==enabled,"typed code "+code)
	key(KEY_ENTER)
	var result=g.Trial.summary(g)
	check(g.mode=="fight" and g.shell_enabled==enabled and result.shell==enabled,"launch "+code)
	check(Ledger.encode(result)==code,"round trip "+code)
	if not enabled:
		result.erase("shell")
		check(g.Trial.valid_result(result) and Ledger.encode(result)==code,"legacy record keeps exact format")
	retry(enabled)

func resume_run(state,enabled):
	check(Save.write_state(FILE,state),"write second wave")
	g.activate("title")
	g.shell_enabled=not enabled
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==1 and g.stage.id==1 and g.elapsed==0,"resume bridge at wave boundary")
	check(g.shell_enabled==enabled and g.road_flags==state.roads and g.bell_enabled==state.bells and g.ferry_enabled==state.ferry,"restore shell independently")
	check(g.crab.active==enabled and not g.crab.shelled,"rebuild shell encounter without transient warning")
	g.checkpoint={}

func saves():
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	var state=Save.snapshot(g)
	check(state.shell and Save.valid(state),"new bridge checkpoint")
	resume_run(state,true)
	retry(true)
	state.erase("shell")
	resume_run(state,false)
	retry(false)
	state.shell=1
	check(not Save.valid(state),"reject malformed checkpoint")
	var report=g.Trial.summary(g)
	report.shell="yes"
	check(not g.Trial.valid_result(report),"reject malformed result")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var result=g.Trial.summary(g)
	check(g.trial_day==20261226 and not g.shell_enabled and Save.valid(state),"trial has no shell")
	check(not result.get("shell",false) and g.Trial.valid_result(result) and Ledger.encode(result)=="","daily record remains unshared")
	state.shell=true
	result.shell=true
	check(not Save.valid(state) and not g.Trial.valid_result(result),"reject daily shell data")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.shell_enabled and g.Trial.summary(g).shell,"normal hunt enables shell")
	codes()
	replay("J222-2422-5",false)
	replay("J222-2422-42",false)
	replay("2222-2252-22U",true)
	replay("ZZZZ-ZZZZ-4ZY",true)
	saves()
	daily()
	print("shell save failures: ",errors)
	quit(1 if errors else 0)
