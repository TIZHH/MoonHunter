extends "res://tests/night_creatures.gd"

var patch:Vector2
var middle:Vector2
var snare

func _capture(id):
	await snap("n1381_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n1381_"+id)

func _place(landing,element=""):
	arena(g.CROW,g.STAG if element=="wire" else g.WOLF)
	g.hero=landing
	g.invul=0
	g.night.director.next_panther=INF
	if element in ["ice","both"]: g.grass.bolt(g,g.CROW,patch-Vector2.RIGHT*60,patch)
	if element in ["fire","both"]: g.grass.bolt(g,g.WOLF,patch-Vector2.RIGHT*60,patch)
	if element=="wire": check(g.grass_wire.charge(g,0),"wire armed")
	var spider=_spawn("spider",-240)
	spider.hp=200.0
	spider.maxhp=spider.hp
	g.update_enemy(spider,DT,null)
	check(spider.windup>0 and spider.lock==landing,"lock on hunter before takeoff")
	return spider

func _edges():
	var plain=g.glade.rules.radius
	var ice=g.glade.rules.frost_radius
	var width=g.grass_wire.rules.width
	var normal=g.glade.patches[0].direction_to(g.glade.patches[1]).orthogonal()
	# The leap crosses the patch on its way to the right. Only its landing
	# point matters, never the enemy body's radius or the splash circle.
	for row in [[plain,"","grass"],[plain+1,"",""],[ice,"ice","ice"],[ice+1,"ice",""]]:
		var e=_place(patch+Vector2.RIGHT*row[0],row[1])
		check(snare.kind(g,e)==row[2],"patch edge "+str(row))
		_resolve(e)
		check(g.hp==(7 if row[2]=="" else 8),"danger matches patch edge "+str(row))
	for offset in [width-0.1,width+0.1]:
		var e=_place(middle+normal*offset,"wire")
		check(snare.kind(g,e)==("wire" if offset<width else ""),"wire margin "+str(offset))
		_resolve(e)
		check(g.grass_wire.counters==int(offset<width) and g.hp==(8 if offset<width else 7),"wire consumes only inside")
	var e=_place(patch,"wire")
	check(snare.kind(g,e)=="grass","patch takes priority at wire endpoint")
	_resolve(e)
	check(g.grass_wire.left>0 and g.grass_wire.counters==0,"wire not spent twice")

func _elements():
	var trip=species.by_id.spider.trip_damage
	var e=_place(patch)
	key(KEY_Q)
	frames(19,Vector2.DOWN)
	await _capture("grass")
	frames(45)
	check(g.hp==8 and e.p==patch and e.get("snared_until",0)>g.elapsed,"locked grass stops leap after sidestep")
	check(g.dealt[g.CROW]==trip and g.dealt[g.WOLF]==0 and e.weak>0,"credit mask at lock, not after swap")
	check(g.night.recap.event=="spider","record successful trap")
	await _capture("catch")
	frames(14)
	check(e.hp==e.maxhp-trip and e.p==patch,"one landing, no second hit")
	e=_place(patch+Vector2.RIGHT*95,"fire")
	frames(48)
	await _capture("miss")
	frames(18)
	check(g.hp==7 and g.grass.blasts==0 and g.grass.left[0]>0 and g.night.recap.event.is_empty(),"overflight misses, no reward")
	e=_place(patch+Vector2.RIGHT*78,"ice")
	var neighbor=dummy(-120)
	frames(24,Vector2.DOWN)
	await _capture("ice")
	_resolve(e)
	check(g.grass.blooms==1 and g.grass.frost[0]==0 and neighbor.frost>0,"expanded patch slows nearby enemy once")
	for element in ["fire","both"]:
		e=_place(patch,element)
		neighbor=dummy(96)
		frames(24,Vector2.DOWN)
		if element=="fire": await _capture("fire")
		_resolve(e)
		check(g.grass.blasts==1 and g.grass.left[0]==0 and g.grass.blooms==int(element=="both"),"one patch trigger "+element)
		check(g.dealt[g.CROW]==trip and g.dealt[g.WOLF]==2*g.grass.rules.damage,"impact and blast have separate owners "+element)
		check(neighbor.burn>0 and neighbor.fire_owner==g.WOLF,"burn belongs to original fire source")
	e=_place(middle,"wire")
	neighbor=dummy(0)
	neighbor.p=middle.lerp(patch,0.5)
	g.subtle=true
	frames(23,Vector2.DOWN)
	await _capture("wire")
	_resolve(e)
	g.subtle=false
	check(g.hp==8 and g.grass_wire.counters==1 and g.grass_wire.left==0,"wire stops a single landing")
	check(g.dealt[g.STAG]==g.grass_wire.rules.damage+g.grass_wire.rules.shock and g.dealt[g.CROW]==0,"discharge and one bystander credited to stag")

func _reserved():
	# Isolate overlapping commitments without driving the other attacker's
	# clock. A locked pounce owns its resource until the pounce resolves.
	for wire in [false,true]:
		var e=_place(middle if wire else patch,"wire" if wire else "fire")
		var field=g.glade
		var foe=dummy(-320)
		if wire:
			foe.king=true
			field.attack_rules=g.night.king.rules
		else: foe.panther=true
		field.foe=foe
		field.phase="rush" if wire else "lock"
		field.wire_trip=wire
		field.patch_index=-1 if wire else 0
		check(snare.kind(g,e)=="","respect reserved resource")
		_resolve(e)
		check(g.hp==7 and is_same(field.foe,foe) and field.traps==0,"do not take over the pounce")
		check((g.grass_wire.left>0 if wire else g.grass.left[0]>0) and g.night.recap.event.is_empty(),"leave reserved charge untouched")

func _cancel():
	for killed in [false,true]:
		var e=_place(patch,"fire")
		g.grass.left[0]=0.16
		frames(15)
		check(g.grass.left[0]>0 and snare.kind(g,e)=="fire","hold promised charge")
		if killed: g.damage(e,e.hp)
		else: g.interrupt_attack(e,g.MINT)
		frames(14)
		check(g.grass.left[0]==0 and g.grass.blasts==0 and g.night.recap.event.is_empty(),"release on death or interruption")

func _late_ring():
	var e=_place(patch+Vector2.RIGHT*78)
	frames(45)
	check(e.charge>0 and snare.kind(g,e)=="","dangerous landing after takeoff")
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="fight" and g.night.gold==1,"do not interrupt the leap for a pick")
	key(KEY_E)
	check(snare.kind(g,e)=="ice","frost ring changes a red landing in flight")
	await _capture("ring")
	frames(19)
	check(e.has("snared_until") and g.hp==8 and g.mode=="fight","safe landing and time to see catch")
	frames(28)
	check(g.mode=="growth" and g.night.gold==1,"resume held choice once")

func _intro(crowd=false):
	arena(g.CROW,g.WOLF)
	g.hero=g.CENTER
	g.elapsed=129.99 if crowd else 132.99
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	frames(181 if crowd else 1)
	var pack=g.enemies.filter(func(e): return e.has("spider_intro"))
	check(pack.size()==1,"first spider visible at 2:13")
	if pack.is_empty(): return
	var e=pack.front()
	check(e.intro_patch==0,"guide towards upper right from centre")
	frames(14)
	if not crowd: await _capture("intro")
	frames(18,Vector2.RIGHT)
	frames(33,Vector2(1,-1))
	for i in 115:
		if e.windup>0 or e.hp<=0: break
		frames(1)
	print("spider warning ",g.elapsed," hp ",e.hp," kind ",snare.kind(g,e)," mode ",g.mode," group ",g.enemies.size())
	check(e.windup>0 and snare.kind(g,e)!="","walk to the grass before aim locks")
	if e.windup<=0: return
	frames(23,Vector2.DOWN)
	await _capture("crowd" if crowd else "lock")
	for i in 56:
		if e.has("snared_until") or e.hp<=0: break
		frames(1)
	print("spider landing ",g.elapsed," hp ",e.hp," hunter ",g.hp," caught ",e.has("snared_until")," mode ",g.mode)
	check(e.has("snared_until"),"full-speed auto fire leaves time for interception")
	if not crowd: await _capture("land")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	snare=g.night.snare
	patch=g.glade.patches[0]
	middle=patch.lerp(g.glade.patches[1],0.5)
	_edges()
	await _elements()
	_reserved()
	_cancel()
	await _late_ring()
	await _intro()
	await _intro(true)
	print("night snare failures: ",errors)
	quit(int(errors>0))
