extends "res://tests/night_weapons.gd"

# Take the normal left-hand approach. Advance only the panther clock so the
# runners stay where the case places them until the impact.
func _lane_lock(site="center"):
	arena(g.CROW,g.STAG)
	var cat=g.glade
	g.hero=g.CENTER
	g.invul=0
	if site=="wall": g.hero.y=g.FIELD.position.y+cat.rules.panther_radius
	if site=="grass": g.hero.y=cat.patches[1].y
	if site=="wire": check(g.grass_wire.charge(g,0),"arm grass wire")
	cat._spawn(g,-1)
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	check(cat.phase=="lock" and cat.lane.count==0,"lock fresh lane "+site)
	return cat

func _lane_order():
	var cat=_lane_lock()
	var last=dummy(-60)
	var second=dummy(-150,9)
	var first=dummy(-240,-9)
	var wide=dummy(-280,cat.foe.r+first.r+1)
	var protected_runners=[wide,last]
	for key_name in ["night_elite","retired_panther","species","windup","charge"]:
		var e=dummy(-300)
		if key_name=="species": e.species="beetle"
		else: e[key_name]=1
		protected_runners.append(e)
	var loot=g.night.loot.snapshot()
	var marked=cat.lane.preview(g,cat)
	check(marked.size()==2 and is_same(marked[0],first) and is_same(marked[1],second),"preview in travel order, not spawn order")
	check(first.push==Vector2.ZERO and second.push==Vector2.ZERO,"preview cannot push")
	g.hero.y+=175
	cat.advance(g,cat.left)
	cat.advance(g,cat.left)
	check(cat.lane.count==2 and cat.lane.last_at==g.elapsed,"one long step sweeps only two runners")
	check(first.push.y<0 and second.push.y>0,"open opposite sides")
	check(g.night.recap.event=="panther_lane","credit the dodge, not just the push")
	check(protected_runners.all(func(e): return e.push==Vector2.ZERO),"ignore off-path, immune and over-limit runners")
	check(g.hp==8 and first.hp==200 and second.hp==200 and g.kills==0 and g.night.loot.snapshot()==loot,"no damage or loot for scattering")
	for i in 8:
		for e in [first,second]: g.update_enemy(e,DT,null)
	check(first.p.y<cat.origin.y-40 and second.p.y>cat.origin.y+40,"actual opening after knockback")

func _lane_wall():
	var cat=_lane_lock("wall")
	var runner=dummy(-185,-10)
	var y=runner.p.y
	cat.advance(g,cat.left)
	for i in 60:
		if cat.phase!="rush": break
		cat.advance(g,DT)
	check(cat.lane.count==1 and runner.push.y>0,"repeated contact counts once and pushes away from wall")
	check(g.hp==7 and g.last_hit==cat.rules.source,"standing in the red line still hurts")
	check(g.night.recap.event.is_empty(),"no dodge credit when caught")
	g.update_enemy(runner,DT,null)
	check(runner.p.y>y and g.bound(runner.p)==runner.p,"wall push remains in play")

func _lane_obstacles():
	for site in ["grass","wire"]:
		var cat=_lane_lock(site)
		check(cat.aligned and cat.wire_trip==(site=="wire"),"intercept on "+site)
		var front=dummy(0)
		var behind=dummy(0)
		front.p=cat.end-cat.dir*60
		behind.p=cat.end+cat.dir*6
		var marked=cat.lane.preview(g,cat)
		check(marked.size()==1 and is_same(marked[0],front),"preview stops at "+site)
		cat.advance(g,cat.left)
		cat.advance(g,cat.left)
		check(cat.phase=="stun" and cat.traps==1 and g.hp==8,"original interception survives "+site)
		check(cat.lane.count==1 and front.push!=Vector2.ZERO and behind.push==Vector2.ZERO,"stop at actual "+site+" edge")

func _lane_cancel():
	for reason in ["interrupt","kill","other","inactive"]:
		var cat=_lane_lock()
		var e=dummy(-160)
		match reason:
			"interrupt": cat.foe.ice=1
			"kill":
				g.damage(cat.foe,cat.foe.hp/cat.rules.veil+1)
				check(cat.foe==null,"lethal hit cancels the locked pounce")
			"other": cat.foe.erase("panther")
			"inactive": g.night.active=false
		cat.advance(g,cat.left)
		cat.advance(g,cat.left)
		check(cat.lane.count==0 and e.push==Vector2.ZERO,"no lane after "+reason)
		g.night.active=true

func _photo(id):
	await snap("n155_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n155_"+id)

# Play the real opener including the first XP choice and the six initial
# pursuers. The same keys can escape through either side of the red line.
func _live(main,side):
	g.new_hunt(true)
	g.pair=[main,g.WOLF if main!=g.WOLF else g.CROW]
	g.hunt_seed=12802
	g.launch_wave()
	g.subtle=side<0
	var cat=g.glade
	var start=g.hero
	var locked=-1
	var marked=[]
	var choice=false
	var held=false
	var passed=false
	var photo=main==g.CROW and side==1
	for i in 510:
		if main==g.STAG and i==1: key(KEY_E)
		if cat.phase=="lock" and locked<0:
			locked=i
			marked=cat.lane.preview(g,cat).duplicate()
		var since=i-locked
		var move=Vector2.ZERO
		if locked>=0 and side!=0:
			if since>=10 and since<26: move=Vector2.UP*side
			elif since>=72:
				move=Vector2(1,side).normalized() if (g.hero.y-start.y)*side < -2 else Vector2.RIGHT
			if since==7 and (photo or g.subtle): await _photo("lock" if photo else "low")
			if photo and since in [39,62,86]: await _photo(str(since))
		frames(1,move)
		if g.night.pending>0 and cat.phase in ["lock","rush"]:
			check(g.mode=="fight","no mid-pounce choice")
			held=true
		if g.mode=="night_stat":
			check(cat.phase not in ["lock","rush"],"choose after the pounce")
			choice=true
			key(KEY_1)
		if g.mode!="fight": break
		if locked>=0 and since>85 and (side==0 or g.hero.x>=start.x+191):
			passed=side!=0 and marked.all(func(e): return e.hp<=0 or e.p.x<g.hero.x)
			break
	check(locked>0 and g.mode=="fight","first real pounce resolves")
	if main==g.WOLF:
		check(cat.traps==1 and cat.lane.count==0 and cat.fire_target<0,"burning grass stops the first pounce short")
	elif side==0:
		check(cat.hit and g.hp<8 and g.night.recap.event!="panther_lane","standing in lane earns no dodge")
	else:
		# With the tower, the sixth crystal arrives only in recovery.
		if main!=g.STAG: check(held,"collect XP during lock without a popup")
		check(choice and passed and g.hp==8,"choose an upgrade and pass through the gap untouched")
		check(marked.size()==2 and g.night.recap.event=="panther_lane","mark then clear the real pack")
		if main==g.STAG:
			check(cat.lane.count==1 and marked.any(func(e): return e.hp<=0 and not e.has("lane_until")),"tower kills a marked runner before contact")
		else:
			check(cat.lane.count==2 and marked[0].lane_dir.dot(marked[1].lane_dir)<0,"fan the pair apart")
	print("lane mask ",main," side ",side," moved ",cat.lane.count," hp ",g.hp," time ",snappedf(g.elapsed,0.01))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_lane_order()
	_lane_wall()
	_lane_obstacles()
	_lane_cancel()
	await _live(g.CROW,0)
	await _live(g.CROW,1)
	await _live(g.CROW,-1)
	for main in [g.FOX,g.STAG,g.WOLF]: await _live(main,1)
	print("night panther lane failures: ",errors)
	quit(int(errors>0))
