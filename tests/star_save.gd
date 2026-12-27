extends SceneTree

const Ledger=preload("res://scripts/ledger.gd")
const Save=preload("res://scripts/checkpoint.gd")
const FILE="res://.build/star-boundary.dat"
const BARE="J222-245A-XVH3"
const BAIT="J222-245G-VVHK"
const BOTH="J222-245A-UUH5"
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
	# Three starter groups, each with all combinations of cave, brute
	# and earlier encounters. No combat frames needed.
	var r=g.Trial.summary(g)
	r.erase("glint")
	r.erase("wisp")
	r.erase("lamp")
	r.erase("coil")
	r.erase("burrow")
	r.star=true
	for starter in [[[0,1],0],[[2,3],0],[[0,1],g.Book.BARE]]:
		r.opening=starter[0]
		r.variant=starter[1]
		for flags in 32:
			r.shell=bool(flags&1)
			r.thief=bool(flags&2)
			r.valve=bool(flags&4)
			r.brute=bool(flags&8)
			r.cave=bool(flags&16)
			r.roads=flags&(2 if r.cave else 3)
			r.bells=bool(flags&4)
			r.ferry=bool(flags&8)
			var code=Ledger.encode(r)
			var raw=Ledger.clean(code)
			var d=Ledger.decode(code.to_lower())
			check(raw.length()==12 and d.get("star",false),"steppe "+code)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+code)
			for field in ["roads","bells","ferry","cave","brute","shell","thief","valve"]:
				check(d[field]==r[field],field+" "+code)
			for size in [9,10,11]:
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+code)
	# All three check digits match. Reject outpost plus steppe, and
	# redundant legacy markers without the steppe or with a cave.
	for code in ["J222-245A-XZHF","J222-245A-XVRB","J222-245A-UUZM"]:
		check(Ledger.decode(code).is_empty(),"invalid flags "+code)

func replay(code,star):
	g.activate("code")
	for ch in code: key(ch.unicode_at(0))
	key(KEY_ENTER)
	check(g.mode=="pick" and g.invite.get("star")==star,"typed "+code)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.star_selected==star and not g.star.active,"opening "+code)
	var r=g.Trial.summary(g)
	if not star: r.erase("star")
	check(g.Trial.valid_result(r) and Ledger.encode(r)==code,"report "+code)

func restart(code):
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.mode=="fight" and g.star_selected and not g.star.active and summary()==code,"retry or redraft "+code)

func camp():
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	check(not g.star.active and g.cave.active==g.cave_selected,"second act independent")
	g.finish_wave()
	g.activate("skip")
	if g.mode=="awaken":
		g.activate("card",0)
		g.activate("confirm_awake")
	check(g.wave==2 and g.mode=="deck","third act menu")

func restore(state):
	check(Save.write_state(FILE,state),"write boundary")
	g.activate("title")
	g.checkpoint=Save.read_state(FILE)
	g.activate("restore")
	check(g.mode==state.mode and g.wave==2 and g.elapsed==0,"resume third act")
	g.checkpoint={}

func saves():
	replay(BARE,true)
	check(g.pair==[0,1] and g.deck.is_empty(),"published cardless route")
	camp()
	var menu=Save.snapshot(g)
	key(KEY_G)
	check(g.road_id()==4 and not g.star_selected and g.road_flags==7,"back to outpost")
	key(KEY_G)
	check(g.road_id()==0 and not g.star_selected and g.road_flags==3,"forest")
	key(KEY_G)
	check(g.road_id()==16 and g.star_selected and summary()==BARE,"steppe")
	key(KEY_G)
	restore(menu)
	check(g.road_id()==16 and g.star_selected,"menu choice restored")
	g.activate("continue")
	check(g.star.active and not g.outpost.active,"steppe only")
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("star")
	restore(old)
	check(not g.star_selected and not g.star.active and g.road_id()==0,"legacy forest")
	old.roads|=4
	restore(old)
	check(g.outpost.active and not g.star.active and g.road_id()==4,"legacy outpost")
	restore(state)
	check(g.star.active and g.star.phase=="idle" and summary()==BARE,"steppe resume")
	var r=g.Trial.summary(g)
	state.roads|=4
	r.roads|=4
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","reject two third acts")
	state.roads=3
	r.roads=3
	state.star=1
	r.star="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","bad flag")
	restart(BARE)
	replay(BAIT,true)
	check(g.pair==[0,2] and g.collection==[g.WIND,g.BAIT],"published decoy route")
	camp()
	g.activate("fork")
	g.activate("challenge")
	check(g.hunt.active() and not g.star.active and not g.outpost.active,"elite overrides steppe")
	restore(Save.snapshot(g))
	check(g.hunt.active() and not g.star.active,"elite restore")
	replay(BOTH,true)
	camp()
	g.activate("continue")
	check(g.star.active and not g.cave.active and summary()==BOTH,"both choices retained")

func daily():
	g.activate("daily")
	g.pending_day=20261226
	g.activate("trial_pick")
	key(KEY_ENTER)
	camp()
	key(KEY_G)
	g.activate("continue")
	var state=Save.snapshot(g)
	var r=g.Trial.summary(g)
	check(not g.star_selected and not g.star.active and Save.valid(state),"daily forest")
	check(g.Trial.valid_result(r) and not r.has("star") and Ledger.encode(r)=="","daily report")
	state.star=true
	r.star=true
	check(not Save.valid(state) and not g.Trial.valid_result(r),"reject daily steppe")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	codes()
	camp()
	check(g.road_id()==4 and not g.star_selected,"default outpost")
	saves()
	daily()
	for code in ["J222-245A-UY99","J222-245A-RY9E","J222-2452-LZ3","J222-2422-42","J222-2422-5"]:
		replay(code,false)
	camp()
	key(KEY_G)
	g.activate("continue")
	check(g.star.active and not g.brute_enabled and summary()=="J222-2452-V2SH","legacy route switched to steppe")
	restart("J222-2452-V2SH")
	replay("J222-2452-V2SH",true)
	check(not g.brute_enabled and not g.cave_selected,"legacy rules replayed")
	print("star save failures: ",errors)
	quit(1 if errors else 0)
