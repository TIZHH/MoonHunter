extends "res://tests/night_mouse.gd"

var mouse

func _wall(at):
	var wall=g.zone("wall",at,6.0)
	wall.mouse_wall=true
	wall.axis=Vector2.RIGHT*80
	return wall

# Advance only the runner. Keep wall damage and the player's attacks out
# of the route assertions, including the change of destination mid-step.
func _rejected():
	for reason in ["fire","passive","wrong","expired","lock","rush","spider"]:
		var e=_encounter()
		if e==null: return
		var goal=e.lock
		var index=e.mouse_goal
		var z=_wall(goal)
		check(mouse.sealed(g,e),"live destination wall before "+reason)
		match reason:
			"fire":
				g.zones.clear()
				g.grass_fire[index]=3.0
			"passive": z.erase("mouse_wall")
			"wrong": z.p=e.launch
			"expired": z.t=0.0
			"lock","rush":
				g.glade.phase=reason
				g.glade.patch_index=index
			"spider":
				var spider=_spawn("spider",180)
				spider.lock=goal
				g.night.snare.begin(g,spider)
		check(not mouse.sealed(g,e),"reject "+reason)
		_until(e,"escaped")
		check(not e.mouse_returned and e.p.is_equal_approx(goal),"unmodified exit "+reason)
		if reason=="spider": check(g.night.snare.holds_patch(g,index),"preserve spider landing")

func _turn_back():
	var e=_encounter()
	if e==null: return
	var start=e.launch
	var end=e.lock
	var wall=_wall(end)
	# Frost expands the trap but does not enlarge the mouse trigger.
	g.grass.frost[e.mouse_goal]=3.0
	for i in 360:
		if e.mouse_returned or e.hp<=0: break
		g.update_enemy(e,DT,null)
	check(e.mouse_returned and e.mouse_state=="run" and not e.mouse_turned,"back toward the bend")
	check(e.launch==end and e.lock==start and g.glade.patches[e.mouse_goal]==start,"swap destinations")
	check(e.p.distance_to(end)<=g.glade.rules.radius+0.01 and e.p!=end,"turn on entry, not on the frost rim")
	check(wall.t>0 and g.grass.frost[1-e.mouse_goal]>0,"wall and trap not spent")
	_wall(start)
	check(not mouse.available(g,e) and not mouse.sealed(g,e),"no second turn")
	g.hero=e.mouse_turn
	_until(e,"stumble")
	check(e.mouse_blocked and e.weak>0,"unused interception is still available")
	g.damage(e,e.maxhp+1,true,g.CROW)
	g.damage(e,e.maxhp+1,true,g.WOLF)
	check(g.kills==1 and g.final_hits[g.CROW]==1 and g.night.loot.totals[0]==1+int(species.by_id.mouse.bonus),"one reward for the finishing mask")

func _late_wall():
	var e=_encounter()
	if e==null: return
	g.hero=e.mouse_turn
	_until(e,"stumble")
	_until(e,"hide")
	var start=e.launch
	_wall(e.lock)
	g.update_enemy(e,DT,null)
	check(e.mouse_returned and e.mouse_blocked and e.lock==start,"late wall preserves the spent interception")
	_wall(start)
	var stopped=false
	for i in 360:
		if e.hp<=0: break
		g.update_enemy(e,DT,null)
		if e.mouse_state=="stumble": stopped=true
	check(not stopped and e.mouse_state=="escaped" and e.p.is_equal_approx(start),"one retreat and no second stumble")
	check(g.kills==0 and g.night.loot.active.is_empty(),"retreat pays nothing")

func _capture(id):
	await snap("n147_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n147_"+id)

func _aim():
	for place in ["manual","away","far","indirect","frozen"]:
		arena(g.WOLF,g.FOX)
		g.elapsed=170.99
		g.night.director.resume(g)
		var e=_arrive()
		if e==null: return
		_until(e,"hide")
		g.hero=e.lock+Vector2.RIGHT*75
		g.manual=place in ["manual","away"]
		g.cursor=e.lock if place=="manual" else g.hero+Vector2.RIGHT*100
		if place=="far":
			g.hero=e.launch
			var original=g.fire_wall(g.hero,Vector2.UP,-1)
			check(g.fire_wall(g.hero,Vector2.UP,-1,true)==original,"no redirection when the grass is beyond the wall tip")
		if place=="indirect": g.entry(g.WOLF,g.hero,Vector2.LEFT,g.hero,1.0,-1)
		# KEY_E polls the physical cursor and button, replacing our test inputs.
		elif g.manual: g.request_card()
		else: key(KEY_E)
		check(mouse.sealed(g,e)==(place in ["manual","frozen"]),"wall placement "+place)
		g.update_enemy(e,DT,null)
		check(e.mouse_returned==(place in ["manual","frozen"]),"late cast "+place)
		if place=="frozen":
			g.elapsed=e.mouse_deadline
			e.bound_until=g.elapsed+2
			g.update_enemy(e,DT,null)
			check(e.hp<=0 and g.kills==0 and species.runner==null,"even a bound mouse leaves before the checkpoint")
	g.manual=false

# The hunter misses the original bend, casts from the middle of the glade
# and swaps before the mouse reaches the grass. Keep the prior pack alive.
func _pursuit(sub):
	arena(g.WOLF,sub)
	g.subtle=sub==g.CROW
	g.elapsed=168.2
	g.night.director.resume(g)
	g.attack_cd=0
	for i in 380:
		frames(1)
		if species.runner!=null and species.runner.mouse_turned: break
	var e=species.runner
	check(e!=null and e.mouse_turned and not e.mouse_blocked,"missed the first bend under automatic fire")
	if e==null: return
	frames(10)
	if not g.subtle: await _capture("ready")
	key(KEY_E)
	check(mouse.sealed(g,e),"auto E covers the crystal from the field centre")
	frames(8)
	key(KEY_Q)
	check(g.current()==sub and mouse.sealed(g,e),"wall persists across Q")
	await _capture("wall_"+str(sub))
	for i in 140:
		if e.mouse_returned or e.hp<=0: break
		frames(1)
	print("fold ",sub," time ",g.elapsed," hp ",e.hp)
	check(e.mouse_returned and e.hp>0,"live return before the kill")
	await _capture("turn_"+str(sub))
	for i in 120:
		if e.hp<=0 or e.mouse_blocked: break
		frames(1,g.hero.direction_to(e.mouse_turn) if g.hero.distance_to(e.mouse_turn)>3 else Vector2.ZERO)
	if e.mouse_blocked:
		await _capture("stop_"+str(sub))
		key(KEY_E)
	frames(12)
	check(e.hp<=0 and species.runner==null and g.night.loot.totals[0]==g.kills+int(species.by_id.mouse.bonus),"one ordinary mouse bonus after the pursuit")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	mouse=species.mouse
	_rejected()
	_turn_back()
	_late_wall()
	_aim()
	await _pursuit(g.FOX)
	await _pursuit(g.CROW)
	print("night mouse wall failures: ",errors)
	quit(int(errors>0))
