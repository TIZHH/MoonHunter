extends "res://tests/night_reactions.gd"

func _ice_lane():
	arena(g.CROW,g.WOLF)
	var patch=g.glade.patches[0]
	g.hero=patch+Vector2.LEFT*112
	g.grass.bolt(g,g.CROW,g.hero,patch)

func _fan():
	_ice_lane()
	var fx=g.night.reactions
	var r=fx.rules.shatter
	var left=g.grass.frost[0]
	var front=dummy(124)
	var sides=[dummy(124,68),dummy(124,-68),dummy(124,82),dummy(124,-82)]
	var fifth=dummy(124,100)
	check(is_same(fx.opportunity(g),front) and fx.grass_cue,"blue frame on a clear line through ice")
	key(KEY_Q)
	check(is_same(fx.opportunity(g),front) and fx.grass_cue,"gold frame before the shot")
	_swing()
	check(fx.opportunity(g)==null and not fx.grass_cue,"no second cue in flight")
	var volley=g.shots.front().volley
	g.update_shots(88.0/g.weapon(g.WOLF).speed)
	check(g.shots.any(func(b): return b.has("grass_frost")) and front.hp==front.maxhp,"ice travels on the shot before impact")
	check(g.grass.left[0]>0 and g.grass.owners[0]==g.WOLF and g.grass.frost[0]==left,"light without spending ice")
	g.update_shots(0.6)
	check(volley.hits.count(front)>1 and not volley.has("frost_turn"),"several pellets share a single primer")
	check(_events("grass_shatter").size()==1 and _events("shatter").size()==1 and g.night.recap.event=="grass_shatter","one distinct grass burst")
	check(fx.splash_count==r.limit and fifth.hp==fifth.maxhp,"respect the nearest four limit")
	for e in sides:
		_loss(e,r.damage,"one splash per neighbour")
		check(e.push!=Vector2.ZERO and e.burn==0,"knockback without extra ignition")
	g.tick_effects(1.0)
	_swing()
	g.update_shots(0.6)
	check(_events("shatter").is_empty() and _events("grass_shatter").is_empty(),"second volley cannot borrow again")
	_loss(sides[0],r.damage,"no second splash")

func _exclusions():
	for mode in ["expired","rest","before","tie","off_axis","far","solo","no_swap","miss"]:
		_ice_lane()
		var x=176
		match mode:
			"expired": g.grass.tick(g,g.grass.frost[0]+0.1)
			"rest": g.grass.rest[0]=1.0
			"before": x=52
			"tie": g.hero.x-=80 # Only the central pellet touches the target.
			"off_axis": g.hero.y+=64
			"far": x=224
		var target=dummy(x)
		if mode=="tie":
			target.p.x=g.glade.patches[0].x-g.glade.rules.radius+target.r+g.SHOT_RADIUS
		if mode!="solo": dummy(target.p.x-g.hero.x,90)
		if mode not in ["no_swap","miss"]:
			check(g.night.reactions.opportunity(g)==null,"no misleading suggestion "+mode)
		if mode=="no_swap": g.exchange_decks()
		else: key(KEY_Q)
		if mode=="miss":
			g.attack(g.WOLF,g.hero,Vector2.LEFT,0,1.0,-1,false,true)
			g.update_shots(0.6)
		_swing()
		# One large step exposes pickups incorrectly applied before a blocker.
		g.update_shots(0.6)
		check(target.burn>0 and _events("shatter").is_empty() and g.night.reactions.splash_count==0,"ordinary pellet only "+mode)
		if mode=="before": check(g.grass.left[0]==0,"front enemy blocks all pellets before the plant")
		# The upper pellet crosses the plant. Only the middle pellet hits.
		if mode=="off_axis": check(g.grass.left[0]>0,"one pellet cannot pass ice to another")

func _marked_enemy():
	_ice_lane()
	var target=dummy(176)
	var side=dummy(176,90)
	g.chill(target,1)
	check(is_same(g.night.reactions.opportunity(g),target) and not g.night.reactions.grass_cue,"mark wins in the preview too")
	key(KEY_Q)
	_swing()
	g.update_shots(0.6)
	check(_events("shatter").size()==1 and _events("grass_shatter").is_empty() and g.night.recap.event=="shatter","existing mark takes precedence")
	_loss(side,g.night.reactions.rules.shatter.damage,"no double splash for a marked target")

func _locked_ice():
	_ice_lane()
	var cat=g.glade
	cat._spawn(g,1)
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	var stop=cat.end
	check(cat.phase=="lock" and cat.patch_index==0 and cat.frozen_trip,"panther commits to an icy plant")
	dummy(176)
	dummy(176,90)
	key(KEY_Q)
	_swing()
	g.update_shots(0.6)
	check(_events("grass_shatter").size()==1 and cat.end==stop and cat.frozen_trip,"borrow without moving the locked interception")
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	check(cat.traps==1 and g.grass.blooms==1 and g.grass.blasts==1,"ice and fire still catch the panther once")

func _photo(id):
	await snap("n157_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n157_"+id)

# Actual default opener. Approach the upper plant diagonally and aim the
# bow at the grass. Let automatic targeting take over when Q is pressed.
func _live(reduced):
	g.new_hunt(true)
	g.hunt_seed=12802
	g.launch_wave()
	g.subtle=reduced
	var rx=g.night.reactions
	var cluster=g.enemies.slice(0,3)
	var swap=54 if reduced else 44
	var flight=0
	var suffix="_low" if reduced else ""
	check(g.current()==g.CROW and g.WOLF in g.pair,"default masks")
	for i in 115:
		g.manual=i<swap or (i==swap and not reduced)
		if g.manual: g.cursor=g.glade.patches[0]
		if i==swap:
			check(cluster.all(func(e): return e.frost==0),"no enemy was primed by the bow")
			check(rx.opportunity(g)!=null and rx.grass_cue,"real group shows grass cue")
			await _photo("cue"+suffix)
			g.manual=false
			key(KEY_Q)
		frames(1,Vector2(1,-1).normalized() if i<swap else Vector2.ZERO)
		if g.shots.any(func(b): return b.has("grass_frost") and b.volley.has("frost_turn")):
			flight+=1
			if flight==6: await _photo("flight"+suffix)
		if not _events("grass_shatter").is_empty(): break
	check(flight>0 and g.hp==8 and g.current()==g.WOLF,"live swap, no damage taken")
	check(g.night.recap.event=="grass_shatter" and rx.splash_count==2 and _events("shatter").size()==1,"both pursuers scattered")
	check(g.grass.left[0]>0 and g.grass.frost[0]>0,"panther trap remains ready")
	print("Q frame ",swap," burst ",snappedf(g.elapsed,0.01)," seconds, flight ",flight," frames, splash ",rx.splash_count," hp ",cluster.map(func(e): return e.hp))
	frames(5)
	await _photo("burst"+suffix)
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_fan()
	_exclusions()
	_marked_enemy()
	_locked_ice()
	await _live(false)
	await _live(true)
	print("night grass shatter failures: ",errors)
	quit(int(errors>0))
