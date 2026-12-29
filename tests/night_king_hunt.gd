extends "res://tests/night_weapons.gd"

var n
var k

func _start():
	arena(g.CROW,g.WOLF)
	for side in 2:
		n.add_gold(g)
		n.resolve(g)
		key(KEY_R)
		if side==1: key(KEY_Q)
		key(KEY_1+side)
	g.hero=g.CENTER
	g.hp=6
	g.invul=0
	g.elapsed=1127.75
	n.next_save=1140
	n.director.resume(g)
	g.next_spawn=INF # Isolate the elite schedule from ordinary packs.
	frames(14)
	check(not k.active,"no early visit")
	frames(2)
	check(k.active and k.phase=="approach" and g.enemies.size()==1,"second elite group replaced at 18:48")
	check(g.hp==6 and g.hand==0 and f.ranks==[1,1] and f.mains[1]==g.THROW,"keep life and both skills")

func _until(phase):
	for i in 420:
		if k.phase==phase: return true
		if not k.active or g.mode!="fight": break
		frames(1)
	check(false,"expected "+phase+", got "+k.phase+" in "+g.mode)
	return false

func _capture(id):
	await snap("n1361_"+id)
	if g.mode=="pause": key(KEY_ESCAPE)

func _counter(kill,lethal=false):
	_start()
	if not _until("hammer"): return
	check(k.foe.p.x>g.hero.x and k.slam==g.hero,"first attack from the right")
	frames(35,Vector2.UP)
	if not _until("track"): return
	for i in 150:
		if k.phase!="track": break
		var field=g.glade
		var dir=Vector2.ZERO
		if not field.aligned and field.guide_index>=0: dir=g.hero.direction_to(field.guide)
		frames(1,dir)
	check(k.phase=="lock" and g.glade.aligned,"bait the pounce across grass")
	frames(15,Vector2.DOWN)
	if lethal:
		k.foe.hp=1
		g.card_cd=3.0
		frames(90)
		check(not k.active and k.rewarded and n.gold==1 and g.card_cd<=0,"lethal interception still earns its counter")
		check(g.kills==1 and n.loot.totals[1]==1,"lethal interception pays exactly one elite drop")
		return
	if kill: await _capture("lock")
	g.card_cd=3.0
	g.other_card_cd=3.0
	if not _until("stun"): return
	frames(8)
	check(g.hp==6 and g.card_cd<=0 and g.other_card_cd>0,"avoid both attacks and recover only active E")
	check(k.rewarded and n.gold==1 and n.loot.totals[1]==0 and g.kills==0,"counter star bypasses drop pity")
	check(n.recap.event=="grass","recap credits real interception")
	check(g.mode=="fight" and k.defer_choices(),"opening is playable before choosing")
	if kill:
		await _capture("stun")
		var runner=dummy(115)
		check(is_same(g.auto_target(g.hero,g.CROW),k.foe),"focus exposed king in reach")
		runner.p=g.hero+Vector2.RIGHT*12
		check(is_same(g.auto_target(g.hero,g.CROW),runner),"keep close protection")
		runner.hp=0
		var point=k.foe.p
		g.damage(k.foe,1e6,false,g.current())
		var stars=n.loot.active.filter(func(item): return item.kind==1)
		check(g.kills==1 and n.loot.totals[1]==1 and stars.size()==1 and stars[0].p==point,"one elite star at the kill")
		frames(2)
	else:
		if not _until("retreat"): return
		check(g.mode=="fight" and k.defer_choices(),"no interruption while leaving")
		frames(180)
		check(g.kills==0 and n.loot.totals[1]==0,"retreat awards no kill or extra drop")
	check(not k.active and g.mode=="growth" and n.gold==1,"single deferred pick at exit")
	key(KEY_1)
	check(g.mode=="fight" and n.gold==0,"resume hunt")

func _miss_and_resume():
	_start()
	if not _until("rest"): return
	check(g.hp==4 and not k.rewarded,"standing still takes both hits and misses the star")
	frames(300)
	check(not k.active and g.mode=="fight" and n.gold==0 and g.kills==0,"one attack cycle then retreat")
	g.elapsed=1139.99
	g.impact_time=0
	g._process(DT)
	var saved=g.RunSave.read(g,g.save_path)
	check(saved.get("elapsed",0)>=1140 and not g.save_failed,"19:00 checkpoint")
	if saved.is_empty(): return
	n.restore(g,saved)
	g.attack_cd=INF
	frames(245)
	check(not k.active and n.director.next_elite==1158 and f.ranks==[1,1],"resume without repeating the king")
	var field=g.glade
	check(field.foe!=null and field.foe.has("panther") and field.phase=="flank" and field.attack_rules==field.rules,"normal 19:04 panther")
	g.elapsed=1199.99
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_result" and g.win,"dawn still ends the hunt")

func _crowd():
	arena(g.CROW,g.WOLF)
	g.elapsed=1123.95
	g.hero=g.CENTER
	g.invul=0
	n.director.resume(g)
	frames(8)
	var panther=g.glade.foe
	if panther==null:
		check(false,"18:44 panther present")
		return
	frames(237)
	check(k.active and panther.get("retired_panther",false) and panther.hp>0,"previous panther stays in combat")
	if not k.active: return
	g.attack_cd=0
	if not _until("hammer"): return
	frames(28,Vector2.UP)
	await _capture("hammer")
	frames(30,Vector2.UP)
	if not _until("track"): return
	for i in 140:
		var field=g.glade
		if k.phase!="track": break
		var dir=g.hero.direction_to(field.guide) if not field.aligned and field.guide_index>=0 else Vector2.ZERO
		frames(1,dir)
	print("crowd lock ",g.elapsed," enemies ",g.enemies.size()," hp ",g.hp," aligned ",g.glade.aligned)
	check(g.glade.aligned and k.phase=="lock","normal packs allow walking into position")
	await _capture("crowd")
	frames(14,Vector2.DOWN)
	if not _until("stun"): return
	check(k.rewarded and g.mode=="fight","counter with pursuers")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/night1361-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	n=g.night
	k=n.king
	await _counter(true)
	await _counter(false)
	await _counter(true,true)
	_miss_and_resume()
	await _crowd()
	print("night king hunt failures: ",errors)
	quit(int(errors>0))
