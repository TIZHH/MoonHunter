extends "res://tests/night_reactions.gd"

func _fire_lane(form=-1):
	if form<0: arena(g.CROW,g.FOX)
	else: _form(g.CROW,form)
	var patch=g.glade.patches[0]
	g.hero=patch+Vector2.LEFT*160
	g.grass.bolt(g,g.WOLF,g.hero,patch)
	return g.weapon(g.CROW)

func _plain_ember():
	var w=_fire_lane()
	var target=dummy(265)
	var left=g.grass.left[0]
	_swing()
	var b=g.shots.front()
	g.update_shots(180.0/w.speed)
	check(b.has("grass_ember") and b.volley.get("grass_taken",false) and target.burn==0,"plain arrow carries a seed in flight")
	check(g.grass.left[0]==left and g.grass.frost[0]>0 and g.grass.owners[0]==g.WOLF,"freeze the plant without stealing or spending the flame")
	key(KEY_Q)
	g.update_shots(140.0/w.speed)
	_loss(target,w.damage,"grass adds no direct damage")
	check(target.frost>0 and target.burn>0 and target.fire_owner==g.CROW,"both effects survive Q with the arrow's owner")
	check(not b.has("grass_ember") and b.get("fire_spent",false) and g.night.recap.event=="grass_ember","consume on one real hit")
	check(_events("grass_ember").size()==1 and _events("fork").is_empty(),"distinct feedback without splitting")

func _fire_order():
	# One long step, reverse spawn order. Use the leading edge of the
	# enemy's collision circle, not its centre, for the exact tie.
	for mode in ["before","tie","already_hot"]:
		var w=_fire_lane(4)
		var last=dummy(360)
		var rear=dummy(248)
		var front=dummy(65)
		if mode=="tie": front.p.x=g.glade.patches[0].x-g.glade.rules.radius+front.r+g.SHOT_RADIUS
		if mode=="already_hot": g.ignite(front)
		_swing()
		var b=g.shots.front()
		g.update_shots(464.0/w.speed)
		var carried=mode=="already_hot"
		check((front.burn>0)==carried and rear.burn>0 and last.burn==0,"only one transfer "+mode)
		check(b.get("fire_spent",false) and b.volley.get("grass_taken",false)!=carried,"first fire source wins "+mode)
		check(_events("grass_ember").size()==int(not carried) and _events("carry_fire").size()==int(carried),"no duplicate flame "+mode)

func _fire_shapes():
	var fan=_fire_lane(0)
	var victims=[]
	for i in [-1,0,1]:
		var point=Vector2.RIGHT.rotated(i*fan.spread)*280
		victims.append(dummy(point.x,point.y))
	_swing()
	g.update_shots(0.65)
	check(victims.all(func(e): return e.frost>0) and victims.filter(func(e): return e.burn>0).size()==1,"three arrows share one grass pickup")
	var w=_fire_lane(12)
	var first=dummy(44)
	var second=dummy(92)
	_swing()
	var b=g.shots.front()
	g.update_shots(110.0/w.speed)
	check(b.get("coast",false) and first.burn==0 and second.burn==0,"both outbound contacts precede the plant")
	g.update_shots(1.0)
	check(b.get("returning",false) and not b.volley.get("grass_taken",false),"coasting does not take fire")
	g.update_shots(1.0)
	check(second.burn>0 and first.burn==0 and _events("grass_ember").size()==1,"returning leg can take a single fresh seed")

func _fire_exclusions():
	for mode in ["cold","rest","rim","wall"]:
		_fire_lane()
		match mode:
			"cold": g.grass.clear()
			"rest": g.grass.rest[0]=1.0
			"rim":
				g.grass.frost[0]=1.0
				g.hero.y+=60
			"wall":
				var wall=g.zone("wall",g.hero+Vector2.RIGHT*78,1.0)
				wall.axis=Vector2.UP*60
		var target=dummy(268)
		_swing()
		var b=g.shots.front()
		g.update_shots(0.5)
		check(not b.volley.get("grass_taken",false) and _events("grass_ember").is_empty(),"no borrowed seed "+mode)
		check(target.frost>0 and (target.burn>0)==(mode=="wall"),"retain ordinary arrow or fire wall "+mode)

func _locked_plant():
	_fire_lane()
	var cat=g.glade
	cat._spawn(g,-1)
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	var stop=cat.end
	check(cat.phase=="lock" and cat.patch_index==0 and not cat.frozen_trip,"real fire patch locked")
	var target=dummy(260)
	_swing()
	g.update_shots(0.5)
	check(target.burn>0 and cat.end==stop and g.grass.left[0]>0,"borrow without moving the pounce")
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	check(cat.traps==1 and g.grass.blasts==1 and g.grass.left[0]==0,"reserved grass still catches the panther once")

func _photo(id):
	await snap("n156_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n156_"+id)

# Keep the six actual opening enemies. Aim through the right-hand plant
# at the flanking runner, beyond the wolf's ordinary pellet range.
func _live(reduced):
	g.new_hunt(true)
	g.pair=[g.WOLF,g.CROW]
	g.hunt_seed=12802
	g.launch_wave()
	g.subtle=reduced
	var target=g.enemies.back()
	var carried=0
	for i in 100:
		g.manual=true
		g.cursor=target.p
		if i==23:
			check(g.grass.left[0]>0 and g.grass.owners[0]==g.WOLF and target.burn==0,"wolf lights the plant without reaching the runner")
			if not reduced: await _photo("plant")
			key(KEY_Q)
		frames(1)
		for arrow in g.shots:
			if arrow.has("grass_ember"):
				carried+=1
				if carried==10: await _photo("flight_low" if reduced else "flight")
		if g.night.recap.event=="grass_ember": break
	check(g.current()==g.CROW and carried>0 and g.night.recap.event=="grass_ember","ordinary opener can borrow across Q")
	check(target.burn>0 and target.frost>0 and target.fire_owner==g.CROW,"living flank target takes both effects")
	check(g.grass.left[0]>0 and g.grass.frost[0]>0 and g.grass.owners[0]==g.WOLF,"ready for a later ice and fire trap")
	check(_events("grass_ember").size()==1 and _events("fork").is_empty(),"one visible reaction without a wall")
	print("opener at ",snappedf(g.elapsed,0.01)," seconds, flight ",carried," frames, target ",target.hp," hp")
	frames(4)
	await _photo("hit_low" if reduced else "hit")
	g.manual=false
	g.subtle=false

func _borrow_enemy_arrow():
	arena(g.CROW,g.STAG)
	var patch=g.glade.patches[0]
	g.hero=patch+Vector2.LEFT*165
	g.projectile(patch+Vector2.LEFT*105,Vector2.RIGHT*205)
	g.shots.back().ember_owner=g.CROW
	g.update_shots(0.5)
	check(g.shots.is_empty() and g.grass.left[0]>0,"archer supplies the fire without wolf")
	var target=dummy(283)
	_swing()
	g.update_shots(0.5)
	check(target.frost>0 and target.burn>0 and _events("grass_ember").size()==1,"borrow from a stolen arrow")

func _wall_order():
	for pos in 4:
		_fire_lane()
		var victim=dummy(273)
		var edge=273-victim.r-g.SHOT_RADIUS
		var x=[80,210,edge+g.crossing.wall_half_width*0.5,340][pos]
		var wall=g.zone("wall",g.hero+Vector2.RIGHT*x,1.0)
		wall.axis=Vector2.UP*60
		dummy(282,62)
		_swing()
		var b=g.shots.front()
		g.update_shots(0.6)
		check(b.heated==(pos<3) and victim.burn>0,"wall reachable before impact "+str(x))
		check(_events("grass_ember").size()==int(pos==3) and _events("fork").size()==int(pos<3),"wall and grass exclusive "+str(x))
		check(not b.has("grass_ember"),"no remaining seed after wall or hit")
	_fire_lane()
	var first=dummy(55)
	_swing()
	g.update_shots(0.6)
	check(first.burn==0 and g.grass.frost[0]==0 and _events("grass_ember").is_empty(),"blocked arrow cannot reach grass")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_plain_ember()
	_fire_order()
	_fire_shapes()
	_fire_exclusions()
	_locked_plant()
	_borrow_enemy_arrow()
	_wall_order()
	await _live(false)
	await _live(true)
	print("night grass ember failures: ",errors)
	quit(int(errors>0))
