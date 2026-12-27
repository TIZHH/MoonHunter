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
	state.pursuit_casts=game.pursuit_casts
	state.thread_hits=game.thread_hits
	state.ember_bursts=game.ember_bursts
	state.forms=game.forms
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
	if s.has("review") and (s.mode!="reward" or not valid_ids(s.review,6,6,3,false)): return false
	for k in ["wave","hunt_seed","starting_variant","hp","healed","gems","kills","swaps","parries"]:
		if not s[k] is int or s[k]<0 or s[k]>4294967295: return false
	var pool=s.get("pool",Book.LEGACY)
	if not Book.valid_pool(pool): return false
	if not s.get("weighted",false) is bool: return false
	for k in ["pursuit_casts","thread_hits","ember_bursts"]:
		if not s.get(k,0) is int or s.get(k,0)<0 or s.get(k,0)>1000000: return false
	if s.wave>4 or s.starting_variant>(1 if pool==Book.LEGACY else 2) or s.hp<1 or s.hp>8 or s.healed>2: return false
	var day=s.get("trial_day",0)
	if not s.get("queen",false) is bool or (day!=0 and s.get("queen",false)): return false
	var lit=s.get("lit",0)
	if not day is int or not lit is int or lit<0 or lit>2*s.wave: return false
	if day==0 and lit!=0: return false
	if day!=0 and (day<20000101 or day>99991231 or s.hunt_seed!=preload("res://scripts/trial.gd").seed_for(day)): return false
	if s.wave==0 and s.mode!="fight": return false
	if not valid_ids(s.starting_pair,2,2,4) or not valid_ids(s.pair,2,2,4): return false
	if s.has("forms"):
		if not preload("res://scripts/armory.gd").valid(s.forms,s.pair): return false
		for i in 2:
			var unlock=1+2*i
			if s.forms[s.starting_pair[i]] and (s.wave<unlock or (s.wave==unlock and s.mode=="reward")): return false
	if not s.pair.has(s.starting_pair[0]) or not s.pair.has(s.starting_pair[1]): return false
	if not valid_ids(s.collection,2,3+s.wave,pool,false): return false
	if not preload("res://scripts/elite_hunt.gd").valid(s): return false
	var bonus=int(s.get("hunt",[0,-1,-1])[2]>=0)
	if s.collection.size()>2+s.wave+bonus: return false
	if not valid_ids(s.deck,2,4,s.collection.size()): return false
	if not valid_ids(s.choices,3 if s.mode=="reward" else 0,3,pool): return false
	if s.mode=="reward" and s.collection.size()>1+s.wave+bonus: return false
	if not s.awake is int or s.awake< -1 or s.awake>=s.collection.size(): return false
	if s.mode=="awaken" and (s.wave!=2 or s.awake!=-1): return false
	var already_awake=s.wave>2 or (s.wave==2 and s.mode in ["deck","fight"])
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
	game.variant_index=game.starting_variant
	game.selected=-1
	game.preview_slot=3
	game.accumulator=0.0
	game.win=false
	game.last_hit=""
	game.start_wave()
	game.mode=copy.mode
	if copy.has("review"):
		game.link_results=PackedByteArray(copy.review)
		game.reviewed_wave=true
	return true
