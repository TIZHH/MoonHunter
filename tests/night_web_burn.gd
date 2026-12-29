extends "res://tests/night_web.gd"

func _burn_setup():
	arena(g.WOLF,g.CROW)
	g.elapsed=web.rules.start+1
	g.night.director.next_panther=INF
	g.night.director.next_elite=INF
	check(not web.active(g) and web.burn_at==-INF and web.embers.is_empty(),"fresh hunt clears burning silk")

# Cast before placing a web. For geometric edge cases, move the real
# wall without advancing time or applying its independent damage pulse.
func _cast_wall():
	key(KEY_E)
	var z=g.zones.filter(func(item): return item.k=="wall").front()
	check(z.get("charge_wall",false),"active wall is marked")
	return z

func _burn_caps():
	_burn_setup()
	var z=_cast_wall()
	var gap=web.rules.radius+g.crossing.wall_half_width
	z.axis=Vector2.RIGHT*70
	z.p=g.hero+z.axis+Vector2.RIGHT*(gap+1)
	web.spin(g,g.hero)
	check(web.active(g) and web.touch(g,z.p,z.axis)==null and not web.burn(g,z),"one pixel past the round tip")
	z.p.x-=1
	var point=web.touch(g,z.p,z.axis)
	check(point is Vector2 and web.contains(point) and web.active(g),"tip preview lies on the web without spending it")
	check(web.burn(g,z) and not web.active(g),"tangent tip frees the hunter")
	check(web.embers.is_empty() and g.night.recap.event.is_empty(),"empty web grants no hit or highlight")
	var start=g.hero
	frames(1,Vector2.DOWN)
	check(absf(g.hero.distance_to(start)-g.hunter.walk_speed*DT*f.speed())<0.001,"walking speed restored immediately")

func _burn_exclusions():
	for mode in ["passive","expired","other","spent"]:
		_burn_setup()
		var z
		if mode=="passive":
			g.entry(g.WOLF,g.hero,Vector2.RIGHT,g.hero,1.0,-1)
			z=g.zones.back()
		else: z=_cast_wall()
		if mode=="expired": z.t=0
		if mode=="other": z.k="post"
		if mode=="spent": z.p=g.hero+Vector2.RIGHT*400
		var runner=dummy(24)
		if mode!="spent": z.p=g.hero
		web.spin(g,g.hero)
		check(web.active(g),"pre-existing wall rejected "+mode)
		if mode=="spent":
			g.elapsed=web.until
			z.p=g.hero
		check(not web.burn(g,z) and runner.burn==0 and web.burn_at==-INF,"no contact "+mode)

func _burn_order():
	_burn_setup()
	var z=_cast_wall()
	z.p=g.hero+Vector2.RIGHT*300
	z.axis=Vector2.DOWN*90
	web.spin(g,g.hero)
	var radius=web.rules.radius
	var outside=dummy(radius+1)
	var lit=dummy(radius-2)
	g.ignite(lit,0,g.CROW,false)
	var special=_spawn("beetle",radius-3)
	var far=dummy(-radius)
	var near=[]
	# Spawn farthest first so a simple prefix would consume the wrong slots.
	for i in int(web.rules.limit): near.append(dummy(radius*(i+1)/web.rules.limit))
	z.p=g.hero+Vector2.RIGHT*(radius+g.crossing.wall_half_width)
	check(web.burn(g,z) and web.burn_at==g.elapsed and not web.active(g),"spend one web at first contact")
	check(web.embers.size()==web.rules.limit and g.night.recap.event=="web_burn","bounded fire and earned highlight")
	check(far.burn==0 and outside.burn==0 and special.burn==0 and lit.fire_owner==g.CROW,"skip far, outside, special and already burning")
	for e in near:
		check(e.burn>0 and e.fire_owner==g.WOLF and e.hp==e.maxhp and e.p in web.embers,"wolf ignition without extra direct damage")
	check(not web.burn(g,z) and far.burn==0,"one web cannot hit again")

func _burn_preplaced():
	_burn_setup()
	var z=_cast_wall()
	key(KEY_Q)
	var target=g.spawn(0,z.p+z.axis.orthogonal().normalized()*54)
	web.spin(g,z.p)
	check(g.current()==g.CROW and not web.active(g) and web.embers.size()==1,"existing wall meets new web after switching")
	check(target.burn>0 and target.fire_owner==g.WOLF,"burn remains the wolf's after Q")
	_burn_setup()

func _aim():
	_burn_setup()
	web.spin(g,g.hero+Vector2.RIGHT*184)
	dummy(214)
	check(g.web_cast_contact()!=null and web.active(g),"automatic E can catch with the tip")
	check(g.fire_wall(g.hero,Vector2.LEFT,g.THROW,true)==g.fire_wall(g.hero,Vector2.LEFT,g.THROW,false),"throw stays on target")
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*200
	check(g.web_cast_contact()==null,"manual aim away gives no cue")
	# A synthetic key press would resample the desktop mouse buttons.
	g.cast_card()
	check(g.zones.back().charge_wall and web.active(g),"manual cast may keep the web")
	g.manual=false

func _photo(id):
	await snap("n166_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n166_"+id)

func _live_burn(branch):
	arena(g.CROW,g.WOLF)
	g.elapsed=311.0 if branch=="crowd" else 315.31
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	g.subtle=branch=="low"
	if g.subtle: g.hero.x=940
	var expected=4 if branch=="crowd" else (0 if branch=="escape" else 2)
	var retreat=Vector2.LEFT if branch in ["pack","escape"] else Vector2.RIGHT
	var lock=-1
	for i in 555:
		if lock<0 and snare.spider!=null and snare.spider.has("web_intro"): lock=i
		var walking=lock>=0 and i-lock<(19 if branch=="escape" else 48)
		frames(1,retreat if walking else Vector2.ZERO)
		if g.mode in ["night_stat","growth","night_skill"]: key(KEY_1)
		if web.active(g) and web.count>=expected: break
	var cue=g.web_cast_contact()
	check(lock>=0 and cue!=null and web.active(g),"reserve cue "+branch)
	if branch=="pack": await _photo("swap")
	key(KEY_Q)
	check(g.current()==g.WOLF and g.web_cast_contact()==cue,"same contact after Q "+branch)
	if branch=="pack": await _photo("ready")
	key(KEY_E)
	check(not web.active(g) and web.contact==cue and web.embers.size()==expected,"real cast hits preview "+branch)
	check((g.night.recap.event=="web_burn")==(expected>0),"highlight needs fuel "+branch)
	if branch=="pack":
		g.night.add_gold(g)
		g.night.resolve(g)
		check(g.mode=="fight","watch fire before upgrade")
	frames(16)
	await _photo("burn" if branch=="pack" else branch)
	check(g.hp==8 and g.mode=="fight","safe cast "+branch)
	if branch=="pack":
		frames(19)
		check(g.mode=="growth","reward still available")
	print("burn ",branch," targets ",web.embers.size()," hp ",g.hp)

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
	web=g.night.web
	_burn_caps()
	_burn_exclusions()
	_burn_order()
	_burn_preplaced()
	_aim()
	for branch in ["pack","low","escape","crowd"]: await _live_burn(branch)
	print("night web burn failures: ",errors)
	quit(int(errors>0))
