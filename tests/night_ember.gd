extends "res://tests/night_creatures.gd"

func _ember_lane():
	arena(g.CROW,g.STAG)
	g.invul=0
	g.hero=g.glade.patches[0]+Vector2.LEFT*120
	var e=g.spawn(2,g.hero+Vector2.LEFT*120)
	g.start_warning(e,Vector2.RIGHT,false,g.hero)
	return e

func _release_arrow(e):
	for i in 90:
		if e.windup<=0: break
		g.update_enemy(e,DT,null)
	check(g.shots.size()==1,"one arrow released")
	return g.shots.front() if not g.shots.is_empty() else null

func _ember_lock():
	var e=_ember_lane()
	check(g.ember_target(e)==0 and g.grass.left[0]==0,"preview does not light grass")
	g.grass.bolt(g,g.CROW,e.p,g.glade.patches[0])
	key(KEY_Q)
	g.hero.y+=96
	var b=_release_arrow(e)
	if b==null: return
	check(g.current()==g.STAG and b.get("ember_owner",-1)==g.CROW,"owner fixed at warning before Q")
	var speed=b.v.length()
	# At 60 px the arrow is inside the larger frost halo, outside the plant.
	g.update_shots(180.0/speed)
	check(g.grass.left[0]==0 and not g.shots.is_empty(),"no early fire on frost rim")
	g.update_shots(120.0/speed)
	check(g.shots.is_empty() and g.grass.left[0]>0 and g.grass.frost[0]>0,"crossing the plant spends the arrow and preserves frost")
	check(g.grass.owners[0]==g.CROW and g.hp==8,"credit for a sidestepped arrow")

func _occupied():
	for scene in ["core","rim","spider","special"]:
		var bow=_ember_lane()
		var patch=g.glade.patches[0]
		var runner=g.spawn(0,patch+Vector2.DOWN*(45 if scene=="rim" else 0))
		if scene=="special": g.night.creatures.assign(g,runner,"beetle",1.0,1.0)
		if scene=="spider":
			var spider=g.spawn(0,patch+Vector2.RIGHT*96)
			g.night.creatures.assign(g,spider,"spider",1.0,1.0)
			spider.lock=patch
			g.night.snare.begin(g,spider)
		var b=_release_arrow(bow)
		if b==null: return
		g.hero.y+=96
		key(KEY_Q)
		g.update_shots(300/b.v.length())
		check(b.get("lit_patch",-1)==0,"land on the predicted plant "+scene)
		if scene=="core":
			check(g.grass.blasts==1 and g.grass.left[0]==0 and g.grass.rest[0]>0,"one blast consumes the flame")
			check(runner.hp<runner.maxhp and g.dealt[g.CROW]>0 and g.dealt[g.STAG]==0,"damage credited to original mask")
		else:
			check(g.grass.blasts==0 and g.grass.left[0]>0 and runner.hp==runner.maxhp,"save the grass for later "+scene)

func _ember_blocks():
	for reason in ["hunter","bait","rest","lit","wire","panther","ordinary"]:
		var e=_ember_lane()
		var bait=null
		if reason=="ordinary":
			g.projectile(e.p,Vector2.RIGHT*205)
		else:
			if _release_arrow(e)==null: return
		# Change the route after the shot has left the bow.
		match reason:
			"bait":
				bait=g.zone("bait",g.hero,2)
				bait.caught=0
			"rest": g.grass.rest[0]=0.5
			"lit":
				g.grass.left[0]=0.5
				g.grass.owners[0]=g.STAG
			"wire": check(g.grass_wire.charge(g,0),"wire primed during flight")
			"panther":
				g.glade.phase="lock"
				g.glade.patch_index=0
		if reason!="hunter": g.hero.y+=96
		g.update_shots(280.0/g.shots.front().v.length())
		if reason=="hunter": check(g.hp==7 and g.shots.is_empty(),"hunter hit before grass")
		if reason=="bait": check(bait.caught==1 and g.shots.is_empty(),"decoy hit before grass")
		if reason=="wire": check(g.grass_wire.left>0,"do not spend wire")
		if reason=="lit":
			check(g.grass.left[0]==0.5 and g.grass.owners[0]==g.STAG,"do not steal existing flame")
		else: check(g.grass.left[0]==0,"no fire after "+reason)

func _photo_ember(id):
	await snap("n148_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n148_"+id)

func _exclusions():
	for tag in ["night_elite","volley_guard","salvo"]:
		var e=_ember_lane()
		e[tag]=true
		g.start_warning(e,Vector2.RIGHT,false,g.hero)
		check(g.ember_target(e)==-1 and not e.has("ember_owner"),"no borrowed arrow for "+tag)
	var archer=_ember_lane()
	g.interrupt_attack(archer,g.MINT)
	check(g.ember_target(archer)==-1 and not archer.has("ember_owner"),"cancelled aim forgets the arrow")
	archer=_ember_lane()
	var b=_release_arrow(archer)
	if b==null: return
	g.deflect(b.p,1.0)
	g.update_shots(1.5)
	check(g.parries==1 and g.grass.left[0]==0,"parry leaves no arrow to ignite grass")
	archer=_ember_lane()
	b=_release_arrow(archer)
	if b==null: return
	g.hero=g.glade.patches[0]+Vector2.RIGHT*42
	g.update_shots(300/b.v.length())
	check(g.hp==8 and g.grass.left[0]>0,"grass protects a hunter behind it")

func _intro_arrow():
	arena(g.CROW,g.FOX)
	g.elapsed=120.0
	g.night.director.resume(g)
	g.attack_cd=0
	frames(600)
	var shooters=g.enemies.filter(func(e): return e.k==2)
	check(shooters.size()<=3 and shooters.any(func(e): return e.has("ember_intro")),"earlier archers leave a slot for the aimed arrow")

func _chain(dodge,sub):
	arena(g.CROW,sub)
	g.subtle=not dodge
	g.elapsed=126.6
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	frames(204)
	var archers=g.enemies.filter(func(e): return e.has("ember_intro"))
	check(archers.size()==1,"scheduled archer with the previous pack alive")
	if archers.is_empty(): return
	var archer=archers.front()
	check(g.ember_target(archer)==0 and archer.windup>0,"red line through hunter then upper grass")
	await _photo_ember("aim" if dodge else "reduced")
	frames(23,Vector2.UP if dodge else Vector2.ZERO)
	frames(65)
	await _photo_ember("flight" if dodge else "danger")
	frames(91)
	print("arrow ",dodge," ",g.elapsed," health ",g.hp," fire ",g.grass_fire)
	if not dodge:
		check(g.hp<8 and g.grass.left[0]==0,"standing in the lane takes the arrow")
		g.subtle=false
		return
	if sub==g.FOX:
		check(g.parries>0 and g.hp==8 and g.grass.left[0]==0,"reserve fox blocks the arrow before ignition")
		return
	check(g.grass.left[0]>0 and g.grass.owners[0]==g.CROW and g.hp==8,"sidestep lights grass without the wolf")
	await _photo_ember("lit")
	frames(42,Vector2.RIGHT)
	var spiders=g.enemies.filter(func(e): return e.has("spider_intro"))
	check(spiders.size()==1 and spiders.front().intro_patch==0,"jump follows the lit grass")
	if spiders.is_empty(): return
	var spider=spiders.front()
	for i in 90:
		if spider.windup>0 or spider.hp<=0: break
		frames(1)
	check(g.night.snare.kind(g,spider)=="both","real frost arrows and borrowed fire share the landing")
	frames(20,Vector2.DOWN)
	await _photo_ember("trap")
	for i in 58:
		if spider.has("snared_until") or spider.hp<=0: break
		frames(1)
	print("landing ",g.elapsed," health ",g.hp," blasts ",g.grass.blasts)
	check(spider.has("snared_until") and g.grass.blasts==1 and g.grass.blooms==1,"one ice and fire landing")
	await _photo_ember("blast")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	_ember_lock()
	_occupied()
	_ember_blocks()
	_exclusions()
	_intro_arrow()
	await _chain(false,g.STAG)
	await _chain(true,g.FOX)
	await _chain(true,g.STAG)
	print("night ember failures: ",errors)
	quit(int(errors>0))
