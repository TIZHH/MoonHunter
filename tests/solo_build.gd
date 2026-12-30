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
	for i in 24:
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

func _wolf():
	var w=Build.rules.wolf
	for seed_id in 6:
		var b=Build.new()
		b.reset(1,seed_id+173)
		var forms=0
		for turn in range(1,19):
			var ids=_ids(b.offer(true))
			var picks=ids.filter(func(id): return id in w.forms)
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
	var legacy=Build.new()
	legacy.reset(1,172)
	for k in ["clip","choke","pierce","quick_reload"]: legacy.apply(k)
	_check(_ids(legacy.offer(true)).all(func(key): return key in w.forms),"old wolf gets catch-up choice")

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
	_wolf()
	_limits()
	print("solo build failures: ",failures)
	quit(int(failures>0))
