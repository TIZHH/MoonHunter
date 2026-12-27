extends RefCounted
const Book=preload("res://scripts/card_book.gd")

# Only wave boundaries and completed menu decisions are saved. Live enemies, projectiles,
# partially selected slots and transient effects must never cross a restore.
const FIELDS = ["mode","wave","hunt_seed","starting_pair","starting_variant","pair",
	"collection","deck","choices","awake","hp","power","healed","gems","kills","parries",
	"swaps","survived","dealt","final_hits","combo_hits"]

static func snapshot(game):
	var state={"version":1,"trial_day":game.trial_day,"lit":game.lit}
	state.pool=game.pool_size
	state.weighted=game.weighted_draft
	state.hunt=game.hunt.save()
	state.queen=game.queen
	state.roads=game.road_flags
	state.cave=game.cave_selected
	state.reed=game.reed_selected
	state.star=game.star_selected
	state.wire=game.wire_selected
	state.brute=game.brute_enabled
	state.burrow=game.burrow_enabled
	state.coil=game.coil_enabled
	state.lamp=game.lamp_enabled
	state.wisp=game.wisp_enabled
	state.glint=game.glint_enabled
	state.bells=game.bell_enabled
	state.ferry=game.ferry_enabled
	state.glade=game.glade_selected
	state.shell=game.shell_enabled
	state.thief=game.thief_enabled
	state.valve=game.valve_enabled
	state.pursuit_casts=game.pursuit_casts
	state.thread_hits=game.thread_hits
	state.ember_bursts=game.ember_bursts
	state.forms=game.forms
	state.masteries=game.masteries
	state.other_deck=game.other_deck
	state.edit_hand=game.hand
	if game.mode=="reward" and game.reviewed_wave:
		state.review=Array(game.link_results)
	for field in FIELDS: state[field]=game.get(field)
	return state.duplicate(true)

static func valid_ids(values,minimum,maximum,limit,unique=true):
	if not values is Array or values.size()<minimum or values.size()>maximum: return false
	for v in values:
		if not v is int or v<0 or v>=limit: return false
		if unique and values.count(v)>1: return false
	return true

static func valid(s):
	if not s is Dictionary or s.get("version")!=1 or not s.has_all(FIELDS): return false
	if not s.mode is String or not s.mode in ["fight","reward","awaken","deck"]: return false
	var slots=8 if s.has("other_deck") else 6
	if s.has("review") and (s.mode!="reward" or not valid_ids(s.review,slots,slots,3,false)): return false
	for k in ["wave","hunt_seed","starting_variant","hp","healed","gems","kills","swaps","parries"]:
		if not s[k] is int or s[k]<0 or s[k]>4294967295: return false
	var pool=s.get("pool",Book.LEGACY)
	if not Book.valid_pool(pool): return false
	if not s.get("weighted",false) is bool: return false
	for k in ["pursuit_casts","thread_hits","ember_bursts"]:
		if not s.get(k,0) is int or s.get(k,0)<0 or s.get(k,0)>1000000: return false
	if s.wave>4 or s.starting_variant>(1 if pool==Book.LEGACY else Book.BARE) or s.hp<1 or s.hp>8 or s.healed>2: return false
	var day=s.get("trial_day",0)
	var roads=s.get("roads",0)
	if not roads is int or roads<0 or roads>7 or (day!=0 and roads!=0): return false
	for field in ["cave","reed","star","wire","brute","burrow","coil","lamp","wisp","glint","bells","ferry","glade","shell","thief","valve","queen"]:
		var enabled=s.get(field,false)
		if not enabled is bool or (day!=0 and enabled): return false
	if s.get("cave",false) and (roads&1): return false
	if s.get("reed",false) and (s.get("cave",false) or (roads&1)): return false
	if s.get("star",false) and (roads&4): return false
	if s.get("wire",false) and (roads&2): return false
	if s.get("glade",false) and s.get("ferry",false): return false
	var lit=s.get("lit",0)
	if not day is int or not lit is int or lit<0 or lit>2*s.wave: return false
	if day==0 and lit!=0: return false
	if day!=0 and (day<20000101 or day>99991231 or s.hunt_seed!=preload("res://scripts/trial.gd").seed_for(day)): return false
	if s.wave==0 and s.mode!="fight": return false
	if not valid_ids(s.starting_pair,2,2,4) or not valid_ids(s.pair,2,2,4): return false
	if s.has("forms"):
		if not preload("res://scripts/armory.gd").valid(s.forms,s.pair): return false
		for i in 2:
			var unlock=1 if s.has("other_deck") else 1+2*i
			if s.forms[s.starting_pair[i]] and (s.wave<unlock or (s.wave==unlock and s.mode=="reward")): return false
	if not s.pair.has(s.starting_pair[0]) or not s.pair.has(s.starting_pair[1]): return false
	var initial=0 if s.starting_variant==Book.BARE else 2
	if initial==0 and not s.has("other_deck"): return false
	if not valid_ids(s.collection,initial,initial+1+s.wave,pool,false): return false
	if not preload("res://scripts/elite_hunt.gd").valid(s): return false
	var bonus=int(s.get("hunt",[0,-1,-1])[2]>=0)
	if s.collection.size()>initial+s.wave+bonus: return false
	if not valid_ids(s.deck,initial,4,s.collection.size()): return false
	if s.has("other_deck"):
		if not valid_ids(s.other_deck,initial,4,s.collection.size()): return false
		if not s.get("edit_hand") is int or s.edit_hand not in [0,1]: return false
		if not preload("res://scripts/armory.gd").valid(s.get("masteries"),s.pair): return false
		if s.wave<3 or (s.wave==3 and s.mode=="reward"):
			if s.masteries.max()>0: return false
	if not valid_ids(s.choices,3 if s.mode=="reward" else 0,3,pool): return false
	if s.mode=="reward" and s.collection.size()>initial+s.wave-1+bonus: return false
	if not s.awake is int or s.awake< -1 or s.awake>=s.collection.size(): return false
	if s.mode=="awaken" and (s.wave<2 or (initial>0 and s.wave!=2) or s.collection.is_empty() or s.awake!=-1): return false
	var already_awake=not s.collection.is_empty() and s.mode!="awaken" and (s.wave>2 or (s.wave==2 and s.mode in ["deck","fight"]))
	if already_awake!=(s.awake>=0): return false
	for k in ["power","survived"]:
		if not (s[k] is int or s[k] is float) or not is_finite(s[k]) or s[k]<0 or s[k]>10000: return false
	if s.power<1: return false
	for k in ["dealt","final_hits","combo_hits"]:
		if not s[k] is Array or s[k].size()!=4: return false
		for n in s[k]:
			if not (n is int or (k=="dealt" and n is float)) or not is_finite(n) or n<0 or n>1e10: return false
	return true

static func read_state(path):
	if path.is_empty() or not FileAccess.file_exists(path): return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<8 or f.get_length()>16384: return {}
	var size=f.get_32()
	if size!=f.get_length()-4: return {}
	var data=bytes_to_var(f.get_buffer(size))
	return data if valid(data) else {}

static func write_state(path,data):
	# The empty dictionary invalidates a finished run. Replace only after the full write.
	if path.is_empty() or (not data.is_empty() and not valid(data)): return false
	var temp=path+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f: return false
	var bytes=var_to_bytes(data)
	f.store_32(bytes.size())
	f.store_buffer(bytes)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

static func restore(game,data):
	if not valid(data): return false
	var copy=data.duplicate(true)
	for k in FIELDS: game.set(k,copy[k])
	game.trial_day=copy.get("trial_day",0)
	game.road_flags=copy.get("roads",0)
	game.cave_selected=copy.get("cave",false)
	game.reed_selected=copy.get("reed",false)
	game.star_selected=copy.get("star",false)
	game.wire_selected=copy.get("wire",false)
	game.brute_enabled=copy.get("brute",false)
	game.burrow_enabled=copy.get("burrow",false)
	game.coil_enabled=copy.get("coil",false)
	game.lamp_enabled=copy.get("lamp",false)
	game.wisp_enabled=copy.get("wisp",false)
	game.glint_enabled=copy.get("glint",false)
	game.bell_enabled=copy.get("bells",false)
	game.ferry_enabled=copy.get("ferry",false)
	game.glade_selected=copy.get("glade",false)
	game.shell_enabled=copy.get("shell",false)
	game.thief_enabled=copy.get("thief",false)
	game.valve_enabled=copy.get("valve",false)
	game.queen=copy.get("queen",false)
	game.lit=copy.get("lit",0)
	game.pool_size=copy.get("pool",Book.LEGACY)
	game.weighted_draft=game.pool_size!=Book.LEGACY and copy.get("weighted",false)
	var hunt=copy.get("hunt",[0,-1,-1])
	game.hunt.route=hunt[0]
	game.hunt.source=hunt[1]
	game.hunt.copy_id=hunt[2]
	game.pursuit_casts=copy.get("pursuit_casts",0)
	game.thread_hits=copy.get("thread_hits",0)
	game.ember_bursts=copy.get("ember_bursts",0)
	game.forms=game.Armory.recovered(copy)
	game.masteries=copy.get("masteries",[0,0,0,0])
	game.other_deck=copy.get("other_deck",game.deck.duplicate())
	game.hand=copy.get("edit_hand",0)
	if not copy.has("other_deck"):
		for m in game.pair:
			if copy.wave>1 or (copy.wave==1 and copy.mode!="reward"):
				if not game.forms[m]: game.forms[m]=1
			if copy.wave>3 or (copy.wave==3 and copy.mode!="reward"):
				game.masteries[m]=game.forms[m]
	game.variant_index=game.starting_variant
	game.selected=-1
	game.preview_slot=3
	game.accumulator=0.0
	game.win=false
	game.last_hit=""
	game.start_wave()
	game.mode=copy.mode
	if copy.get("edit_hand",0) and copy.mode!="fight": game.exchange_decks()
	if copy.has("review"):
		if copy.review.size()==8: game.link_results=PackedByteArray(copy.review)
		else:
			for i in game.deck.size(): game.link_results[i]=copy.review[i]
		game.reviewed_wave=true
	return true
