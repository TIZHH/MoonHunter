extends SceneTree

const Build=preload("res://scripts/solo_build.gd")
var failures=0

func _check(ok:bool,label:String):
	if ok: return
	failures+=1
	print("FAIL ",label)

func _ids(cards:Array) -> Array:
	var ids=[]
	for card in cards:
		_check(card.id not in ids and not card.tip.is_empty(),"unique, labelled offers")
		ids.append(card.id)
	_check(ids.size()==3,"three choices")
	return ids

func _stats():
	var b=Build.new()
	b.reset(0,738)
	var seen={}
	var previous=[]
	for i in 10:
		var ids=_ids(b.offer(false))
		for group in Build.rules.groups:
			_check(ids.any(func(key): return key in Build.rules.groups[group]),"distinct stat roles")
		_check(ids.any(func(key): return key not in previous),"rotate choices")
		for key in ids:
			_check(b.catalog[key].kind=="属性","blue pool")
			seen[key]=true
		_check(not b.apply("twin"),"no off-menu upgrade")
		_check(_ids(b.offer(false))==ids,"same choices on reopen")
		_check(b.apply(ids[0]),"spend blue crystal")
		previous=ids
	_check(seen.size()==Build.rules.stats.size(),"no stat starved")
	for key in Build.rules.groups["专精"]:
		while b.apply(key): pass
	_check(_ids(b.offer(false)).size()==3,"replace exhausted role")

func _weapon(hunter:int):
	var b=Build.new()
	b.reset(hunter,9007199254740993)
	var exhausted=false
	for i in 30:
		var cards=b.offer(true)
		var ids=_ids(cards)
		var fresh=Build.new()
		var checkpoint=JSON.parse_string(JSON.stringify(b.snapshot()))
		_check(fresh.restore(hunter,checkpoint),"load mid-draft")
		_check(_ids(fresh.offer(true))==ids,"persist choices and order")
		var mods=[]
		for card in cards:
			_check(card.get("after",0)<=i,"weapon gate")
			if not card.has("step"): mods.append(card.id)
		if i<2: _check(mods.size()==3 and "pierce" not in ids,"early weapons only")
		var choice=ids[0] if mods.is_empty() else mods[0]
		_check(b.apply(choice) and fresh.apply(choice),"pick weapon upgrade")
		_check(b.snapshot()==fresh.snapshot(),"exact resume, including large seed")
		if mods.is_empty():
			exhausted=true
			_check(b.stat(choice)>0,"fallback grants a real stat")
			break
	_check(exhausted,"fallback after all mods")
	if hunter==0:
		_check(b.rank("split")==1 and b.rank("pierce")==3,"bow evolution")
	else:
		_check(b.rank("choke")+b.rank("sawed")==1 and b.rank("blast")==1,"one barrel, late blast")
		for key in ["evade","compact","sunder"]:
			_check(b.rank(key)==1,"wolf mod remains available "+key)

func _ranger():
	var w=Build.rules.ranger
	for form in w.forms:
		var b=Build.new()
		b.reset(0,hash(form))
		for turn in 2:
			var ids=_ids(b.offer(true))
			_check(ids.any(func(id): return id in w.visible),"first two stars change arrow behaviour")
			_check(ids.all(func(id): return id not in w.forms and id not in ["rush","bounce","dual"]),"early bow mods")
			b.apply(ids[0])
		var forms=_ids(b.offer(true))
		_check(forms.all(func(id): return id in w.forms),"third star offers all bows")
		_check(b.apply(form) and not b.evolution_pending(),"evolution acquired")
		for other in w.forms:
			_check(not b.apply(other),"one crossbow per run")
		for turn in 16:
			var ids=_ids(b.offer(true))
			_check(ids.all(func(id): return id not in w.forms and id!="rush"),"no reroll into another bow")
			if form!="star": _check("bounce" not in ids,"bounce ranks only on star")
			b.apply(ids[0])
		_check(b.rank("bounce")== (2 if form=="star" else 0),"exhaust evolution-specific ranks")
	var old=Build.new()
	old.reset(0,173)
	var legacy=old.snapshot()
	legacy.ranks={"rush":1,"twin":1,"heavy":1,"bounce":1,"split":1}
	legacy.deals=[0,5]
	legacy.seen=[{},{"rush":1,"bounce":4}]
	_check(old.restore(0,legacy) and old.rank("rush")==1,"keep legacy upgrades")
	_check(_ids(old.offer(true)).all(func(key): return key in w.forms),"old ranger gets a catch-up choice")
	legacy.ranks.merge({"star":1,"moon":1})
	legacy.deals[1]+=2
	_check(not old.restore(0,legacy),"reject two evolutions")
	var critical=Build.new()
	critical.reset(0,176)
	critical.apply("headshot")
	for i in 17: _check(critical.apply("crit"),"raise crit chance")
	_check(not critical.apply("crit"),"no wasted pick after 100%")

func _branches():
	var paths={"volley":["pin","relay"],"moon":["crescent","lance"]}
	for form in paths:
		var pair=paths[form]
		var b=Build.new()
		b.reset(0,180)
		for key in ["headshot","heavy",form]: _check(b.apply(key),"prepare "+form)
		var legacy=b.snapshot()
		var ids=_ids(b.offer(true))
		var plain=ids.filter(func(key): return not b.catalog[key].get("branch",false))
		_check(pair.all(func(key): return key in ids) and plain.size()==1,"two paths and one ordinary mod")
		if plain.is_empty(): continue
		var draft=b.snapshot()
		for key in pair:
			var copy=Build.new()
			_check(copy.restore(0,draft) and _ids(copy.offer(true))==ids,"same fourth star on resume")
			var other=pair[1-pair.find(key)]
			_check(copy.apply(key) and not copy.apply(other),"commit to one branch")
			_check(_ids(copy.offer(true)).all(func(k): return not copy.catalog[k].get("branch",false)),"no further branches")
			var bad=copy.snapshot()
			bad.ranks.erase(form)
			bad.ranks.star=1
			_check(not b.restore(0,bad),"reject branch on another bow")
			bad=copy.snapshot()
			bad.ranks[other]=1
			bad.deals[1]+=1
			_check(not b.restore(0,bad),"reject conflicting branches")
		_check(b.apply(plain[0]),"postpone specialization")
		var again=_ids(b.offer(true))
		_check(pair.any(func(key): return key in again),"skipping cannot lose both branches")
		# A 0.179 loadout past the fourth star has no branch deal history.
		legacy.ranks.twin=1
		legacy.deals[1]+=1
		_check(b.restore(0,legacy),"old evolved bow")
		var catch_up=_ids(b.offer(true))
		_check(pair.all(func(key): return key in catch_up),"old save gets both choices")

func _wolf():
	var w=Build.rules.wolf
	var paths=["breach","focus","crossfire"]
	for seed_id in 6:
		var b=Build.new()
		b.reset(1,seed_id+173)
		var forms=0
		var path=""
		for turn in range(1,19):
			var ids=_ids(b.offer(true))
			var picks=ids.filter(func(id): return id in w.forms)
			if turn==4:
				_check(paths.all(func(key): return key in ids),"all three specialisations after evolution")
				path=ids[0]
			else:
				_check(ids.all(func(key): return key not in paths),"no early or repeat specialisation")
			if turn<3:
				_check(picks.is_empty() and ids.any(func(id): return id in w.visible),"visible first mods")
			elif turn==3:
				_check(picks.size()==3,"all three evolutions")
			elif turn<6:
				_check(picks.is_empty(),"practice the first form")
			else:
				_check(picks.size()<=1,"keep alternatives to hybrids")
			var chosen=ids[0] if picks.is_empty() else picks[0]
			if chosen in w.forms: forms+=1
			_check(b.apply(chosen),"accept wolf offer")
			if forms==3: break
		_check(forms==3,"all three forms can coexist")
		_check(b.rank(path)==1,"hybrid keeps its specialisation")
	var legacy=Build.new()
	legacy.reset(1,172)
	for k in ["clip","choke","pierce","quick_reload"]: legacy.apply(k)
	_check(_ids(legacy.offer(true)).all(func(key): return key in w.forms),"old wolf gets catch-up choice")
	_check(legacy.apply("slug"),"catch up to heavy shot")
	var old=legacy.snapshot()
	old.pending=1
	var catch_up=_ids(legacy.offer(true))
	_check(paths.all(func(key): return key in catch_up),"old sixth star gets a full choice before hybrids")
	for key in paths:
		var copy=Build.new()
		_check(copy.restore(1,old) and _ids(copy.offer(true))==catch_up,"resume specialisation offer")
		var other=paths[(paths.find(key)+1)%paths.size()]
		_check(copy.apply(key) and not copy.apply(other),"one specialisation per hunt")
		var bad=copy.snapshot()
		bad.ranks[other]=1
		bad.deals[1]+=1
		_check(not copy.restore(1,bad),"reject two wolf specialisations")
		bad=copy.snapshot()
		bad.ranks.erase("slug")
		bad.ranks.last=1
		_check(not copy.restore(1,bad),"reject specialisation without a gun form")
	legacy.reset(1,181)
	_check(legacy.apply("evade") and not legacy.apply("compact"),"keep both starter shells")
	_check(legacy.apply("clip") and legacy.apply("compact"),"shorten an extended clip")
	var malformed=legacy.snapshot()
	malformed.ranks.erase("clip")
	malformed.ranks.bore=1
	_check(not legacy.restore(1,malformed),"short tube needs extra capacity on load too")
	legacy.reset(1,181)
	for key in ["evade","sunder","storm","focus","compact"]:
		_check(legacy.apply(key),"storm allows a short tube "+key)

func _limits():
	var b=Build.new()
	b.reset(1,472)
	_check(not b.apply("twin") and not b.apply("pierce"),"hero lock and gate")
	_check(b.apply("choke") and not b.apply("sawed") and not b.apply("choke"),"exclusive and capped")
	_check(b.apply("damage") and b.apply("damage") and is_equal_approx(b.stat("damage"),0.4),"stack stats")
	var before=b.snapshot()
	var bad=b.snapshot()
	bad.ranks.choke=2
	_check(not b.restore(1,bad) and not b.restore(0,before),"reject broken or foreign save")
	_check(b.snapshot()==before,"failed restore is atomic")
	b.reset(0,472)
	_check(b.ranks.is_empty() and b.stat("damage")==0.0 and not b.catalog.has("choke"),"clean restart")

func _initialize():
	_stats()
	_weapon(0)
	_weapon(1)
	_ranger()
	_branches()
	_wolf()
	_limits()
	print("solo build failures: ",failures)
	quit(int(failures>0))
