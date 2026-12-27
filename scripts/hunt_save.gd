extends RefCounted

# Version 2 stores camp decisions and wave starts only. Encounter state, cards
# being offered, cooldowns and projectiles are rebuilt by launch_wave().
const VERSION=2
const MAX_BYTES=16384
const RUN_FIELDS=["wave","pair","hp","hunt_seed","kills","survived"]
const BUILD_FIELDS=["stats","wind","returns","mains","links","roads","edit"]

static func snapshot(g) -> Dictionary:
	# Reject a mid-combat snapshot without using the empty clear command.
	if g.mode=="fight" and g.elapsed!=0: return {"version":VERSION,"mode":g.mode}
	var data={"version":VERSION,"mode":g.mode,"owned":g.growth.owned}
	for key in RUN_FIELDS: data[key]=g.get(key)
	for key in BUILD_FIELDS: data[key]=g.free_build.get(key)
	return data.duplicate(true)

static func _integer(n,low,high) -> bool:
	return n is int and n>=low and n<=high

static func _array(items,count) -> bool:
	return items is Array and items.size()==count

static func _build_valid(s,rules) -> bool:
	if not _array(s.stats,rules.stats.size()) or not _array(s.roads,rules.roads.size()): return false
	var budget=int(rules.opening_points)+int(rules.points_per_stage)*s.wave
	for i in s.stats.size():
		if not _integer(s.stats[i],0,int(rules.stats[i].cap)): return false
		budget-=s.stats[i]
	if budget<0: return false
	for i in s.roads.size():
		if not _integer(s.roads[i],0,rules.roads[i].size()-1): return false
	if not _integer(s.edit,0,1): return false
	for key in ["pair","mains","links","returns","wind"]:
		if not _array(s[key],2): return false
	for i in 2:
		if not _integer(s.pair[i],0,3): return false
		if not s.mains[i] is int or not s.links[i] is int: return false
		if s.mains[i] not in rules.mains or (s.wave==0 and s.mains[i]!=-1): return false
		if s.wave<2:
			if s.links[i]!=-1: return false
		elif s.links[i] not in rules.links: return false
		# Changing the main preserves both evolutions for the next swap.
		if not s.returns[i] is bool or not _integer(s.wind[i],0,2): return false
		if s.wave<3 and (s.returns[i] or s.wind[i]!=0): return false
	return s.pair[0]!=s.pair[1]

static func _growth_valid(s,rules,cards) -> bool:
	if not _array(s.owned,cards.size()): return false
	var picks=0
	for wave in s.wave: picks+=rules.rewards[wave].size()
	for mask in cards.size():
		var ids=s.owned[mask]
		if not ids is Array or ids.size()>cards[mask].size(): return false
		if 0 in ids and 4 in ids: return false
		if mask not in s.pair and not ids.is_empty(): return false
		picks-=ids.size()
		if picks<0: return false
		var seen=[]
		for id in ids:
			if not _integer(id,0,cards[mask].size()-1) or id in seen: return false
			var need=int(cards[mask][id].get("need",-1))
			if need>=0 and need not in seen: return false
			seen.append(id)
	return true

static func valid(g,s) -> bool:
	if not s is Dictionary or s.size()!=RUN_FIELDS.size()+BUILD_FIELDS.size()+3: return false
	if not s.has_all(RUN_FIELDS) or not s.has_all(BUILD_FIELDS) or not s.has_all(["mode","version","owned"]): return false
	if not _integer(s.version,VERSION,VERSION) or not s.mode is String: return false
	var rules=g.free_build.rules
	if not _integer(s.wave,0,int(rules.stages)-1): return false
	if s.mode!="fight" and (s.mode!="free_menu" or s.wave==0): return false
	if not _integer(s.hp,1,8) or not _integer(s.hunt_seed,0,4294967295): return false
	if not _integer(s.kills,0,1000000): return false
	if not (s.survived is int or s.survived is float) or not is_finite(s.survived): return false
	# Each completed 30 s wave may run one simulation step past the limit.
	if s.survived<0 or s.survived>s.wave*30.1: return false
	return _build_valid(s,rules) and _growth_valid(s,rules,g.growth.rules.cards)

static func read(g,path) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path): return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<8 or file.get_length()>MAX_BYTES: return {}
	var size=file.get_32()
	if size!=file.get_length()-4: return {}
	var payload=file.get_buffer(size)
	file.close()
	if payload.size()!=size: return {}
	var data=bytes_to_var(payload)
	return data if valid(g,data) else {}

static func write(g,path,data) -> bool:
	# Only an explicitly empty dictionary clears the checkpoint. A bad
	# snapshot or partial write must leave the previous file untouched.
	if path.is_empty() or not data is Dictionary: return false
	if not data.is_empty() and not valid(g,data): return false
	var payload=var_to_bytes(data)
	if payload.size()<4 or payload.size()+4>MAX_BYTES: return false
	var temp=path+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_32(payload.size())
	file.store_buffer(payload)
	file.flush()
	var ok=file.get_error()==OK and file.get_position()==payload.size()+4
	file.close()
	if not ok: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

static func restore(g,data) -> bool:
	if not valid(g,data): return false
	var saved=data.duplicate(true)
	for key in RUN_FIELDS: g.set(key,saved[key])
	g.free_build.reset()
	g.free_build.active=true
	g.free_build.stage=g.wave
	for key in BUILD_FIELDS: g.free_build.set(key,saved[key])
	g.growth.reset()
	g.growth.owned=saved.owned
	g.starting_pair=g.pair.duplicate()
	g.mode="free_menu"
	return true
