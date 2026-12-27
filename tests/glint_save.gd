extends "res://tests/reed_save.gd"

const GLINT_FILE="res://.build/glint-boundary.dat"
const CROW_BARE="J222-245A-QZRHM8"
const FOX_BARE="J222-245C-QZRHME"
const BRIDGE="J222-245A-QZMHL3"
const OLD_BRIDGE="J222-245A-ZZ5HLC"

func glint_codes():
	var r=g.Trial.summary(g)
	for i in 48:
		r.opening=Ledger.PAIRS[int((i%12)/2)].duplicate()
		if i%2: r.opening.reverse()
		r.variant=int(i/12)
		r.reed=i%4==3
		r.cave=i%4==2
		r.star=bool(i&4)
		r.ferry=bool(i&8)
		r.glade=not r.ferry and bool(i&16)
		r.burrow=bool(i&16)
		r.lamp=bool(i&2)
		r.wisp=bool(i&4)
		for flags in 4:
			r.coil=bool(flags&1)
			r.wire=bool(flags&2)
			r.roads=int(i%4==1)|(0 if r.wire else 2)|(0 if r.star else 4)
			var raw=Ledger.clean(Ledger.encode(r))
			var d=Ledger.decode(raw.to_lower())
			check(raw.length()==14 and d.get("glint",false),"guarded format "+raw)
			if d.is_empty(): continue
			check(d.pair==r.opening and d.variant==r.variant,"starter "+raw)
			for field in ["seed","ferry","glade","lamp","wisp","roads","cave","reed","star","wire","coil","burrow"]:
				check(d[field]==r[field],field+" "+raw)
			for size in range(9,14):
				check(Ledger.decode(raw.left(size)).is_empty(),"truncated "+raw)
	# Valid checksum without the prefix guard, then a changed group digit.
	for code in ["J222-245A-QZ9HMQ","J222-245A-ZZRHM8"]:
		check(Ledger.decode(code).is_empty(),"bad marker "+code)

func type_collision():
	# The 12th character here matches the old 12-digit checksum. The
	# reserved route bit must still prevent the preview from accepting it.
	g.activate("code")
	var raw="J22224D6QYRHM9"
	for i in raw.length():
		if i==12 or i==13:
			key(KEY_ENTER)
			check(g.mode=="code" and g.invite.is_empty(),"early Enter rejected at "+str(i))
		key(raw.unicode_at(i))
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.hunt_seed==18 and g.glint_enabled and Ledger.clean(summary())==raw,"full code after early Enter")

func restore_glint(state,enabled):
	check(Save.write_state(GLINT_FILE,state),"write glint boundary")
	g.activate("title")
	g.glint_enabled=not enabled
	g.checkpoint=Save.read_state(GLINT_FILE)
	g.activate("restore")
	check(g.mode=="fight" and g.wave==1 and g.elapsed==0 and g.reed.active,"restore reed")
	check(g.glint_enabled==enabled and g.glint.active==enabled,"restore glint rule")
	check(not g.glint.ready and not g.glint.forming and g.glint.uses==0,"no transient image")
	g.checkpoint={}

func round_trip(bridge,reed,enabled):
	replay(bridge,false)
	check(g.glint_enabled==enabled and not g.glint.active,"rule before reroute")
	choose()
	for i in 3: key(KEY_G)
	check(g.reed_selected and summary()==reed,"share reroute "+reed)
	key(KEY_ENTER)
	check(g.reed.active and g.glint.active==enabled,"encounter after reroute")
	for action in [KEY_R,KEY_TAB]:
		g.hp=0
		g.step(1.0/60)
		key(action)
		if action==KEY_TAB: key(KEY_ENTER)
		check(g.glint_enabled==enabled and not g.glint.active and summary()==reed,"retry and redraft")
	replay(reed,false)
	choose()
	key(KEY_G)
	key(KEY_ENTER)
	check(g.stage.id==1 and not g.glint.active and summary()==bridge,"back to unchanged bridge")

func guard_saves():
	replay(CROW_BARE,false)
	check(g.pair==[g.CROW,g.FOX] and g.deck.is_empty(),"bare crow and fox")
	choose()
	key(KEY_ENTER)
	var state=Save.snapshot(g)
	var old=state.duplicate(true)
	old.erase("glint")
	restore_glint(old,false)
	check(summary()==FERRY,"0.54 reed checkpoint")
	var r=g.Trial.summary(g)
	r.erase("glint")
	check(g.Trial.valid_result(r) and Ledger.encode(r)==FERRY,"0.54 reed report")
	restore_glint(state,true)
	check(summary()==CROW_BARE,"new reed checkpoint")
	state.glint=1
	r.glint="yes"
	check(not Save.valid(state) and not g.Trial.valid_result(r) and Ledger.encode(r)=="","bad rule type")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	key(KEY_ENTER)
	check(g.glint_enabled and not g.glint.active,"new hunt")
	glint_codes()
	type_collision()
	for code in ["J222-2422-5","J222-2422-42","J222-2452-LZ3",CAVE,"J222-245A-YVCHY",GLADE]:
		replay(code,code==CAVE)
		check(not g.glint_enabled,"old rule "+code)
	round_trip(OLD_BRIDGE,FERRY,false)
	round_trip(BRIDGE,CROW_BARE,true)
	replay(FOX_BARE,false)
	check(g.pair==[g.FOX,g.CROW] and g.deck.is_empty(),"bare fox and crow")
	for starter in [
		["J222-2456-QYRHMZ",g.FOX,g.WOLF,g.FUSE,g.SHADE],
		["J222-245C-QYRHMK",g.WOLF,g.FOX,g.SHADE,g.FUSE],
		["J222-245U-QYMHMX",g.CROW,g.STAG,g.THROW,g.FIRE],
		["J222-2452-QYRHMM",g.STAG,g.CROW,g.FIRE,g.THROW]]:
		replay(starter[0],false)
		check(g.reed_selected and g.glint_enabled and g.pair==starter.slice(1,3) and g.collection==starter.slice(3),"published starter "+starter[0])
	guard_saves()
	daily()
	var state=Save.snapshot(g)
	var report=g.Trial.summary(g)
	check(not g.glint_enabled and not g.glint.active and not report.has("glint"),"trial isolation")
	state.glint=true
	report.glint=true
	check(not Save.valid(state) and not g.Trial.valid_result(report),"reject daily glint")
	print("glint save failures: ",errors)
	quit(1 if errors else 0)
