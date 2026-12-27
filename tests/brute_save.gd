extends SceneTree

const Ledger=preload("res://scripts/ledger.gd")
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/brute-boundary.dat"
const OLD="J222-245A-RY9E"
const CAVE="J222-245A-UY99"
const BRIDGE="J222-245A-XZ97"
const FOREST="J222-245A-XY94"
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

func summary():
	return Ledger.encode(g.Trial.summary(g))

func codes():
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	r.erase("burrow")
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.bells=bool(i&8)
		r.ferry=bool(i&16)
		for cave in [true,false]:
			r.cave=cave
			r.roads=i&(6 if cave else 7)
			for flags in 8:
				r.shell=bool(flags&1)
				r.thief=bool(flags&2)
				r.valve=bool(flags&4)
				var code=Ledger.encode(r)
				var raw=Ledger.clean(code)
				var d=Ledger.decode(code.to_lower())
				check(raw.length()==12 and d.get("brute",false),"new rule "+code)
				if d.is_empty(): continue
				check(d.pair==r.opening and d.variant==r.variant and d.cave==cave,"starter "+code)
				check(d.roads==r.roads and d.bells==r.bells and d.ferry==r.ferry,"routes "+code)
				check(d.shell==r.shell and d.thief==r.thief and d.valve==r.valve,"encounters "+code)
				for size in [9,10,11]:
					check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+code)
	# Valid check digits, but reserved group, bridge and cave together, or bad encounter bits.
	for code in ["J222-245A-YY9D","J222-245A-UZ9C","J222-245A-UYAA"]:
		check(Ledger.decode(code).is_empty(),"invalid payload "+code)
	check(Ledger.decode("J222-245A-UY9E").is_empty(),"changed rule digit")

func replay(code,enabled):
	g.activate("code")
	for ch in code: key(ch.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("brute")==enabled,"typed "+code)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.brute_enabled==enabled and not g.brute.active,"opening "+code)
	var r=g.Trial.summary(g)
	if not enabled: r.erase("brute")
	check(g.Trial.valid_result(r) and Ledger.encode(r)==code,"report "+code)

func restart(code):
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and not g.brute.active and summary()==code,"retry or redraft "+code)

func camp():
	g.finish_wave()
	g.activate("skip")
	check(g.wave==1 and g.mode=="deck","second act menu")

func restore(state,enabled,active):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.brute_enabled=not enabled
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==1 and g.elapsed==0,"resume second act")
	check(g.brute_enabled==enabled and g.brute.active==active,"rule and active state")
	g.checkpoint={}

func saves():
	replay(BRIDGE,true)
	restart(BRIDGE)
	camp()
	restore(Save.snapshot(g),true,false)
	key(KEY_G)
	check(g.road_id()==0 and summary()==FOREST,"forest retains brute rule")
	key(KEY_G)
	check(g.road_id()==8 and summary()==CAVE,"switch into cave")
	key(KEY_ENTER)
	check(g.cave.active and g.brute.active,"new cave")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("brute")
	restore(old,false,false)
	check(g.cave.active and summary()==OLD,"old cave checkpoint")
	restore(state,true,true)
	check(g.cave.active and summary()==CAVE,"new cave checkpoint")
	var r=g.Trial.summary(g)
	state.brute=1
	r.brute="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","invalid flag")
	restart(CAVE)
	replay(FOREST,true)
	camp()
	key(KEY_ENTER)
	check(not g.cave.active and not g.brute.active and g.brute_enabled,"forest excludes brute")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var r=g.Trial.summary(g)
	check(not g.brute_enabled and not g.brute.active and Save.valid(state),"trial clears rule")
	check(g.Trial.valid_result(r) and not r.has("brute") and Ledger.encode(r)=="","trial report")
	state.brute=true
	r.brute=true
	check(not Save.valid(state) and not g.Trial.valid_result(r),"reject trial brute")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.brute_enabled and not g.cave_selected and not g.brute.active,"new hunt")
	codes()
	saves()
	daily()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3",OLD]:
		replay(code,false)
	camp()
	key(KEY_ENTER)
	check(g.cave.active and not g.brute.active,"published old cave")
	restart(OLD)
	replay(CAVE,true)
	check(g.pair==[0,1] and g.deck.is_empty(),"published cardless cave")
	replay("J222-2452-SY9X",true)
	check(g.pair==[0,1] and g.collection==[g.WIND,g.SHADE],"published shade start")
	print("brute save failures: ",errors)
	quit(1 if errors else 0)
