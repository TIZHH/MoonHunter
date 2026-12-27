extends SceneTree

const Ledger=preload("res://scripts/ledger.gd")
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/thief-boundary.dat"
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
	# Exercise each ordered starter with all four combinations, cycling
	# through the 32 previous route settings without simulating any fights.
	var result=g.Trial.summary(g)
	result.erase("glint")
	result.erase("wisp")
	result.erase("lamp")
	result.erase("coil")
	result.erase("burrow")
	result.erase("valve")
	result.erase("brute")
	for i in 48:
		result.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: result.opening.reverse()
		result.variant=int(i/12)
		result.roads=i&7
		result.bells=bool(i&8)
		result.ferry=bool(i&16)
		for flags in 4:
			result.shell=bool(flags&1)
			result.thief=bool(flags&2)
			var code=Ledger.encode(result)
			var raw=Ledger.clean(code)
			var decoded=Ledger.decode(code.to_lower())
			check(not decoded.is_empty() and decoded.shell==result.shell and decoded.thief==result.thief,"independent encounter flags "+code)
			check(not decoded.is_empty() and decoded.pair==result.opening and decoded.variant==result.variant,"ordered starter "+code)
			check(not decoded.is_empty() and decoded.roads==result.roads and decoded.bells==result.bells and decoded.ferry==result.ferry,"route bits "+code)
			if flags:
				check(raw.length()==11 and Ledger.decode(raw.left(9)).is_empty() and Ledger.decode(raw.left(10)).is_empty(),"no truncated prefix "+code)
			else: check(raw.length()==(9 if i%32==0 else 10),"legacy format "+code)
	check(Ledger.decode("J222-2452-PZC").is_empty(),"reserved format")
	check(Ledger.decode("J222-2452-8ZD").is_empty(),"changed encounter digit")

func replay(code,shell,thief):
	g.activate("code")
	for ch in code: key(ch.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("shell")==shell and g.invite.get("thief")==thief,"typed "+code)
	key(KEY_ENTER)
	var report=g.Trial.summary(g)
	check(g.mode=="fight" and g.shell_enabled==shell and g.thief_enabled==thief and not g.thief.active,"opening "+code)
	check(report.thief==thief and Ledger.encode(report)==code,"exact reproduction "+code)
	if not thief:
		report.erase("thief")
		check(g.Trial.valid_result(report) and Ledger.encode(report)==code,"pre-thief result")
	g.hp=0
	g.step(1.0/60)
	key(KEY_R)
	check(g.mode=="fight" and Ledger.encode(g.Trial.summary(g))==code,"retry "+code)
	g.hp=0
	g.step(1.0/60)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.mode=="fight" and Ledger.encode(g.Trial.summary(g))==code,"redraft "+code)

func restore(state,enabled,active):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.thief_enabled=not enabled
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==2 and g.elapsed==0,"resume third act")
	check(g.thief_enabled==enabled and g.thief.active==active and g.shell_enabled==state.shell,"independent rules after restore")
	check(g.thief.foe==null and g.thief.returned==0,"no transient pursuit after restore")
	g.checkpoint={}

func saves():
	for i in 2:
		g.finish_wave()
		g.activate("skip")
		if g.mode=="awaken":
			g.activate("card",0)
			g.activate("confirm_awake")
		g.activate("continue")
	var state=Save.snapshot(g)
	check(state.thief and Save.valid(state) and g.outpost.active and g.thief.active,"new outpost")
	restore(state,true,true)
	var elite=state.duplicate(true)
	elite.hunt=[1,0,-1]
	restore(elite,true,false)
	check(g.hunt.active(),"elite present instead of thief")
	var forest=state.duplicate(true)
	forest.roads=state.roads & (~g.Outpost.FLAG)
	restore(forest,true,false)
	check(not g.outpost.active,"forest excludes thief")
	state.erase("thief")
	restore(state,false,false)
	check(g.outpost.active and g.shell_enabled,"old outpost retains its shell rule")
	state.thief=1
	check(not Save.valid(state),"malformed checkpoint")
	var report=g.Trial.summary(g)
	report.thief="yes"
	check(not g.Trial.valid_result(report),"malformed report")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.thief_enabled and not g.thief.active and Save.valid(state),"daily disables thief")
	check(g.Trial.valid_result(report) and not report.get("thief",false) and Ledger.encode(report)=="","daily result")
	state.thief=true
	report.thief=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily thief data")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.shell_enabled and g.thief_enabled and not g.thief.active,"both new encounters enabled")
	codes()
	replay("J222-2422-5",false,false)
	replay("J222-2422-42",false,false)
	replay("J222-2452-2ZD",true,false)
	replay("ZZZZ-ZZZZ-4ZY",true,false)
	replay("J222-2452-5ZN",false,true)
	replay("J222-2452-8ZX",true,true)
	saves()
	daily()
	print("thief save failures: ",errors)
	quit(1 if errors else 0)
