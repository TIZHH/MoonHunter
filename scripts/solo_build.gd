extends RefCounted

# Only ranks are permanent within a hunt. A deal is rebuilt from that track's
# counter and history, so opening the menu or loading it cannot reroll it.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_build.json"))
const Weapon=preload("res://scripts/solo_weapon.gd")
var catalog:Dictionary={}
var ranks:Dictionary={}
var _hunter:int
var _seed:int
var _deals=[0,0]
var _seen=[{},{}]
var _pending=-1
var _offered=[]
var _rng=RandomNumberGenerator.new()

# A star can also offer attributes or a mixture of forms and mods.
# Classify each effect independently of the pickup and the hunter.
static func tier(card:Dictionary) -> String:
	if card.has("step"): return "stat"
	return "form" if card.get("evolution",false) else "mod"

func gold_turn() -> int:
	return _deals[1]+1

func _catalog(id:int) -> Dictionary:
	var result={}
	for row in rules.stats+rules.weapons[id]:
		var card=row.duplicate()
		card.kind={"stat":"属性","form":"进化","mod":"专属"}[tier(card)]
		if card.has("step"):
			for group in rules.groups:
				if card.id in rules.groups[group]:
					card.group=group
					break
		card.limit=int(card.limit)
		if card.has("tips"): card.tip=card.tips[id]
		result[card.id]=card
	return result

func reset(id:int,hunt_seed:int):
	_hunter=id
	_seed=hunt_seed
	catalog=_catalog(id)
	ranks.clear()
	_deals=[0,0]
	_seen=[{},{}]
	_pending=-1
	_offered.clear()

func rank(id:String) -> int:
	return ranks.get(id,0)

func stat(key:String) -> float:
	return rank(key)*catalog[key].get("step",0.0) if catalog.has(key) else 0.0

func path_rules():
	return rules.ranger if _hunter==0 else rules.wolf

func evolution_pending() -> bool:
	return not path_rules().forms.any(func(id): return rank(id)>0)

# A hybrid can gain more forms later, but only one specialisation. Apply
# the same exclusions to a restored build, independent of save key order.
func _compatible(card,owned,book,forms) -> bool:
	if owned.has(card.get("excludes","")): return false
	if card.has("requires_any") and not card.requires_any.any(func(key): return owned.has(key)): return false
	if not card.get("branch",false): return true
	if card.has("requires") and not owned.has(card.requires): return false
	if not forms.any(func(key): return owned.has(key)): return false
	for key in owned:
		if key!=card.id and book[key].get("branch",false): return false
	return true

func _available(card:Dictionary) -> bool:
	if card.get("legacy",false): return false
	if card.has("requires") and rank(card.requires)==0: return false
	if card.id=="crit" and rank("headshot")>0:
		if Weapon.rules.crit+Weapon.rules.mods.headshot.crit+stat("crit")>=1.0: return false
	if _hunter==0 and card.id in rules.ranger.forms and not evolution_pending(): return false
	if card.limit>0 and rank(card.id)>=card.limit: return false
	if card.get("after",0)>_deals[1]: return false
	return _compatible(card,ranks,catalog,path_rules().forms)

func _weapon_draft(mods:Array):
	var w=path_rules()
	var turn=gold_turn()
	if turn>=w.evolve_at and evolution_pending():
		# A returning hunter with an older loadout gets the same catch-up
		# choice. Other stars still use the seeded weighted pool below.
		_offered.assign(w.forms)
		return
	if turn<w.evolve_at:
		var visible=mods.filter(func(id): return id in w.visible)
		if not visible.is_empty():
			var key=_pick(visible)
			_offered.append(key)
			mods.erase(key)
		return
	# Wolves get all three options before a hybrid can compete for a slot,
	# even in pre-specialisation saves. Bows can still defer the choice.
	var branches=mods.filter(func(id): return catalog[id].get("branch",false))
	if not branches.is_empty():
		if w.has("mix_at"):
			_offered.assign(branches)
			return
		if mods.size()<=3 or branches.all(func(id): return not _seen[1].has(id)):
			_offered.append_array(branches)
		else:
			_offered.append(_pick(branches))
		for key in branches: mods.erase(key)
	if not w.has("mix_at"): return
	if turn<w.mix_at:
		for key in w.forms: mods.erase(key)
	else:
		# Never replace all the ordinary choices by alternate forms.
		var forms=mods.filter(func(id): return id in w.forms)
		if forms.size()>1:
			var keep=_pick(forms)
			for key in forms:
				if key!=keep: mods.erase(key)

# Prefer fresh options. Once a legal upgrade has been missing for too long,
# draw the oldest first, breaking ties by weight. Locked rounds don't count.
func _pick(pool:Array) -> String:
	var turn=_deals[_pending]
	var seen=_seen[_pending]
	var priority=-1
	var keys=[]
	var weights=PackedFloat32Array()
	for key in pool:
		var row=catalog[key]
		var gap=turn-seen.get(key,int(row.get("after",0)))
		var score=0 if seen.get(key,-1)==turn else 1
		if gap>=rules.pity[_pending]: score=gap+1
		if score<priority: continue
		if score>priority:
			keys.clear()
			weights.clear()
			priority=score
		keys.append(key)
		weights.append(row.weight)
	return keys[_rng.rand_weighted(weights)]

func offer(gold:bool) -> Array[Dictionary]:
	_pending=int(gold)
	_rng.seed=hash([_seed,_hunter,_pending,_deals[_pending]])
	var stats=[]
	var mods=[]
	for key in catalog:
		var card=catalog[key]
		if not _available(card): continue
		if card.has("step"):
			stats.append(key)
		elif gold:
			mods.append(key)
	_offered.clear()
	var result:Array[Dictionary]=[]
	if gold: _weapon_draft(mods)
	# A blue draft always offers three different roles until a role is
	# exhausted. Keep the remaining candidates for gold or capped pools.
	if not gold:
		for group in rules.groups:
			var pool=[]
			for key in rules.groups[group]:
				if key in stats: pool.append(key)
			if not pool.is_empty():
				var choice=_pick(pool)
				stats.erase(choice)
				_offered.append(choice)
	while _offered.size()<3:
		var pool=mods if not mods.is_empty() else stats
		var key=_pick(pool)
		pool.erase(key)
		_offered.append(key)
	for key in _offered:
		result.insert(_rng.randi_range(0,result.size()),catalog[key])
	return result

func apply(id:String) -> bool:
	if not catalog.has(id) or not _available(catalog[id]): return false
	if _pending>=0 and id not in _offered: return false
	var track=_pending if _pending>=0 else int(not catalog[id].has("step"))
	_deals[track]+=1
	for key in _offered: _seen[track][key]=_deals[track]
	ranks[id]=rank(id)+1
	_pending=-1
	_offered.clear()
	return true

func snapshot() -> Dictionary:
	return {"hunter":_hunter,"seed":str(_seed),"ranks":ranks.duplicate(),
		"deals":_deals.duplicate(),"seen":_seen.duplicate(true),"pending":_pending}

func _integer(n,minimum:int,maximum:int) -> bool:
	return (n is int or n is float) and n>=minimum and n<=maximum and int(n)==n

# Validate into local dictionaries so a bad checkpoint leaves the build intact.
func restore(id:int,saved:Dictionary) -> bool:
	if id<0 or id>=rules.weapons.size() or saved.get("hunter")!=id: return false
	if not saved.get("seed") is String or not saved.seed.is_valid_int(): return false
	if not saved.get("ranks") is Dictionary or not _integer(saved.get("pending"),-1,1): return false
	for field in ["deals","seen"]:
		if not saved.get(field) is Array or saved[field].size()!=2: return false
	var book=_catalog(id)
	var deals=[]
	var seen=[{},{}]
	for track in 2:
		if not _integer(saved.deals[track],0,1000000) or not saved.seen[track] is Dictionary: return false
		deals.append(int(saved.deals[track]))
		for key in saved.seen[track]:
			if not book.has(key) or (track==0 and not book[key].has("step")): return false
			var at=saved.seen[track][key]
			if not _integer(at,1,deals[track]): return false
			seen[track][key]=int(at)
	var learned={}
	var total=0
	var mods=0
	for key in saved.ranks:
		if not book.has(key): return false
		var row=book[key]
		var n=saved.ranks[key]
		if not _integer(n,1,row.limit if row.limit>0 else 1000000): return false
		learned[key]=int(n)
		total+=int(n)
		if not row.has("step"): mods+=int(n)
	if total!=deals[0]+deals[1] or mods>deals[1]: return false
	# The old bow could roll bounce and rush independently. Keep those
	# ranks, but never accept a save with two different new crossbows.
	var forms=rules.ranger.forms if id==0 else rules.wolf.forms
	if id==0 and forms.filter(func(key): return learned.has(key)).size()>1: return false
	for key in learned:
		if not _compatible(book[key],learned,book,forms): return false
		var gate=book[key].get("after",0)
		if gate<=0: continue
		var earlier=0
		for other in learned:
			if not book[other].has("step") and book[other].get("after",0)<gate:
				earlier+=learned[other]
		if earlier<gate: return false
	reset(id,int(saved.seed))
	ranks=learned
	_deals=deals
	_seen=seen
	if saved.pending>=0: offer(saved.pending==1)
	return true
