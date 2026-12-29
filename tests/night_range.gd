extends "res://tests/night_reactions.gd"

func _workshop():
	g.new_hunt(true)
	await snap("n132_menu")
	for pair in [[g.CROW,g.WOLF],[g.FOX,g.STAG]]:
		g.pair=pair.duplicate()
		g.free_build.edit=1
		var owned=g.growth.owned.duplicate(true)
		var saved=g.checkpoint.duplicate(true)
		key(KEY_V)
		var room=g.trial_room
		check(room!=null and room.showcase and room.current()==pair[1],"preview starts on selected mask")
		for mask in [pair[1],pair[0]]:
			check(room.current()==mask,"Q changes practice mask")
			for id in g.growth.SHAPES:
				var tag="%s_%s"%[mask,id]
				check(room.enhanced and room.offer==[mask,id] and room.growth.owned[mask]==[id],"practice single shape "+tag)
				var target=room.enemies.front().p
				var burning=room.enemies.front().burn>0
				room.manual=true
				room.cursor=room.hero+Vector2.RIGHT*405
				var steps=38 if id==12 else 16 if mask==g.CROW and id==0 else 13
				for i in steps: room.step(DT)
				if mask==g.CROW:
					check(room.opening_count()>0,"arrow landed "+tag)
					# Both side dummies are farther away than the first centre target.
					if id==0: check(room.opening_count()==3,"fan demonstrates three targets")
					if id==4: check(room.opening_count()>=2,"piercing demonstration")
				room.queue_redraw()
				await snap("n132_range_"+tag)
				key(KEY_TAB)
				check(not room.enhanced and room.growth.shape_id(mask)<0 and room.enemies.front().p==target and (room.enemies.front().burn>0)==burning,"matching baseline "+tag)
				key(KEY_R)
				check(room.elapsed==0 and not room.enhanced,"reset preserves comparison")
				key(KEY_TAB)
				check(room.growth.shape_id(mask)==id,"restore preview "+tag)
				key(KEY_RIGHT)
			key(KEY_Q)
		key(KEY_LEFT)
		check(room.offer==[pair[1],g.growth.SHAPES.back()],"reverse wrap")
		key(KEY_ESCAPE)
		check(g.trial_room==null and g.mode=="free_menu" and g.checkpoint==saved,"leave preview without writing")
		check(g.pair==pair and g.free_build.edit==1 and g.growth.owned==owned and g.night.level==1 and g.night.gold==0,"no carryover")
		key(KEY_ENTER)
		check(g.mode=="fight" and g.current()==pair[1] and g.growth.owned==owned,"clean hunt")
		g.new_hunt(true)
	arena(g.CROW,g.WOLF)
	g.night.level=int(g.growth.night_rules.shape_level)
	g.growth.night_level=g.night.level
	study(g.CROW,[5])
	g.night.add_gold(g)
	g.night.resolve(g)
	var offer=f.offers.duplicate(true)
	check(g.growth.is_shape(offer[0][1]),"early shape offered")
	await snap("n132_gold")
	key(KEY_V)
	key(KEY_LEFT)
	check(not g.trial_room.showcase and g.trial_room.offer==offer[0],"normal gold preview restricted to its own offer")
	key(KEY_V)
	check(f.offers==offer and g.night.gold==1,"return to same three choices")

func _arrow_feedback():
	for low in [false,true]:
		g.subtle=low
		g.shake_on=false
		_form(g.CROW,4)
		var foes=[]
		for i in 5: foes.push_front(dummy(120-2*i))
		_swing()
		g.update_shots(0.15)
		var hits=_events("arrow_hit")
		check(hits.size()==5 and g.shots.is_empty(),"five piercing hits")
		for i in hits.size():
			check(hits[i].p==foes[i].p and is_equal_approx(hits[i].t-hits[i].life,i*g.night.forms.art.pierce.step),"near to far flashes")
		g.tick_effects(1.0)
		check(_events("arrow_hit").is_empty(),"temporary flashes expire")
		g.fx("ring",g.hero,g.GOLD,0.1)
		check(g.effects.back().t==g.effects.back().life and g.effects.back().to==Vector2.ZERO,"flash delay cleared on reuse")
		for id in g.growth.SHAPES:
			_form(g.CROW,id)
			if id==0:
				for i in 3:
					var v=Vector2.RIGHT.rotated((i-1)*g.weapon(g.CROW).spread)*260
					dummy(v.x,v.y)
			elif id==4:
				for i in 5: dummy(82+i*69)
			elif id==12: dummy(385)
			else:
				dummy(112)
				dummy(194,-89)
				dummy(254,23)
			_swing()
			_flight(38 if id==12 else 13 if id==0 else 16)
			if id==0: check(g.shots.size()==3 and g.shots[1].v.y<0 and g.shots[2].v.y>0,"fan lanes")
			if id==12: check(_events("arrow_turn").size()==1 and g.shots.front().v.x<0,"return marker")
			if id==13: check(not _events("arrow_bend").is_empty(),"retarget marker")
			await snap("n132_arrow_%s_%s"%[id,int(low)])

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	await _workshop()
	await _arrow_feedback()
	print("night range failures: ",errors)
	quit(int(errors>0))
