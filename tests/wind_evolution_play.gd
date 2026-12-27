extends "res://tests/reed_play.gd"

func setup():
	key(KEY_P)
	key(KEY_4)
	key(KEY_4)
	key(KEY_4)
	key(KEY_ENTER)
	check(is_equal_approx(g.cooldown(),3.28),"cooldown investment")
	g.finish_wave()
	# Load the fourth-act kit against the old mirror fixture only.
	while g.free_build.stage<3: g.free_build.advance()
	key(KEY_F)
	check(g.free_build.wind==[1,0],"shield selected")

func shield():
	await snap("evo_shield_menu")
	key(KEY_ENTER)
	# Cast before lock, when the wind cannot claim the mirror directly.
	frames(157)
	check(f.phase=="track","first arrow tracks before lock")
	await snap("evo_lock")
	g.enemies.assign([f.foe])
	g.next_spawn=INF
	key(KEY_E)
	frames(16)
	check(g.wind_evo.kind==1 and f.phase=="lock" and not f.claimed,"shield live at lock")
	await snap("evo_guard")
	var hp=g.hp
	check(until("return"),"arrow reflected by shield")
	print("mirror ",g.wind_evo.blocked," blocks ",f.counters," counters owner ",f.owner," hp ",hp," -> ",g.hp)
	check(g.wind_evo.blocked>=1 and f.counters==1 and f.owner==g.CROW and g.hp==hp,"one claim and no hit")
	check(g.glint.forming,"shield activates mirror partner")
	await snap("evo_return")
	frames(26)
	check(f.counters==1 and (g.glint.ready or g.glint.uses>0),"reflection opens follow-up")
	await snap("evo_partner")

func still_target(point):
	var e=g.spawn(0,point)
	e.speed=0
	e.maxhp=1000
	e.hp=1000
	return e

func fire_route():
	key(KEY_ESCAPE)
	key(KEY_T)
	setup()
	key(KEY_F)
	key(KEY_S)
	await snap("evo_dragon_menu")
	key(KEY_ENTER)
	g.next_spawn=INF
	g.attack_cd=INF
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*500
	var e=still_target(g.hero+Vector2.RIGHT*270)
	var second=still_target(g.hero+Vector2(162,-45))
	var fire=g.elements_tool
	frames(1)
	await snap("evo_guide")
	g.cast_card()
	g.attack_cd=INF
	var w=g.wind_evo
	var end=w.dest
	frames(17,Vector2.DOWN)
	await snap("evo_dragon")
	check(fire.trail_count>5 and fire.gust_active,"mobile gust and walking trail coexist")
	frames(16,Vector2.DOWN)
	check(w.kind==0 and not fire.gust_active,"gust ends")
	check(e.burn>0 and e.fire_owner==g.CROW and second.burn>0,"flame sweep")
	check(fire.fire_crossing(end+Vector2.UP*90,end+Vector2.DOWN*90)!=null,"fire feeds crossing at destination")
	check(fire.anchor.distance_to(g.hero)<fire.rules.fire.spacing*2,"no diagonal teleport of walking trail")
	await snap("evo_fire")
	frames(170)
	check(fire.trail_count==0,"trail expires")
	g.wave=2 # Historical star fixture with the same evolved loadout.
	g.mode="free_menu"

func lock_star():
	key(KEY_W)
	key(KEY_ENTER)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	for i in 250:
		if g.star.phase=="lock": break
		frames(1)
	check(g.star.phase=="lock","oracle locks star")
	var center=g.star.p
	frames(21,Vector2.DOWN)
	var target=still_target(g.hero+Vector2.RIGHT*158)
	key(KEY_E)
	check(g.wind_evo.dest.is_equal_approx(center) and g.delayed.back()[4]==center,"star captures gust and echo")
	g.attack_cd=INF
	g.subtle=true
	frames(17,Vector2.DOWN)
	check(target.p.distance_to(center)<g.star.radius,"hold monster for impact")
	await snap("evo_star")
	frames(20)
	check(g.star.hits>0 and g.star.impacts==1 and g.delayed.is_empty(),"impact and single echo")
	await snap("evo_impact")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.reed
	setup()
	await shield()
	await fire_route()
	await lock_star()
	print("wind evolution play failures: ",errors)
	quit(1 if errors else 0)
