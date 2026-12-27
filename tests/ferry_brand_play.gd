extends "res://tests/tide_sail_play.gd"

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.current()==g.WOLF and f.active and f.brands==0 and not f.branded,"reload resets lanterns")
	g.manual=false
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func wait_for(state,limit=130):
	for i in limit:
		if f.phase==state: return true
		frames(1)
	check(false,"expected "+state+" got "+f.phase)
	return false

func aim_lamp():
	g.manual=true
	g.cursor=f.p
	for i in 65:
		if f.branded: break
		frames(1)
	g.manual=false
	check(f.branded and f.friendly and f.owner==g.WOLF and f.brands==1 and f.captures==0,"one lamp, no dash shot")

func third(form,wall=false):
	restart()
	g.elapsed=8.99
	frames(1)
	check(g.mode=="growth" and g.free_build.offers[1]==[g.WOLF,g.growth.FOCUSED],"choice after lamp two")
	if form==g.growth.WIDE:
		await snap("fb_pick")
		key(KEY_1)
	else:
		key(KEY_RIGHT)
		await snap("fb_focus_pick")
		key(KEY_ENTER)
	g.elapsed=20.99
	frames(1)
	key(KEY_1)
	check(g.wolf_links.form_for(g)==form,"growth used by fire lamp")
	g.elapsed=21.99
	frames(1)
	check(f.phase=="track" and g.lamp.foe!=null and not g.lamp.aligned,"moth spawns off line")
	if wall:
		g.manual=true
		g.cursor=f.p
		g.request_card()
		g.manual=false
		g.attack_cd=INF
		frames(65)
		check(f.wall_preview(g)!=null and not f.friendly,"wall predicted between lantern and moth")
		await snap("fb_guard")
		if not wait_for("fly"): return
		frames(15)
		check(f.branded and f.brand_form==form and g.lamp.aligned,"third lamp redirected to moth by wall")
		frames(35)
		check(g.lamp.broken and g.lamp.owner==g.WOLF and g.hp==8,"fire wall powers a safe moth counter")
		return
	g.attack_cd=0
	aim_lamp()
	g.attack_cd=INF
	frames(27)
	check(f.brand_form==form and g.lamp.aligned,"fire lamp finds shell")
	var tag="fb_fan" if form==g.growth.WIDE else "fb_lance"
	await snap(tag)
	if not wait_for("fly"): return
	frames(16)
	await snap(tag+"_fly")
	frames(29)
	check(g.lamp.broken and g.lamp.owner==g.WOLF and g.lamp.shots_fired==0 and g.hp==8,"moth shattered before volley")
	await snap(tag+"_break")

func play():
	key(KEY_ENTER)
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_G)
	g.hunt_seed=7801
	await snap("fb_menu")
	key(KEY_ENTER)
	check(g.current()==g.WOLF and g.CROW in g.pair and f.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare ferry")
	frames(184)
	check(f.phase=="track" and f.brands==0,"auto leaves counterplay open")
	await snap("fb_open")
	aim_lamp()
	check(f.dir.x>0.99 and f.brand_form==-1,"returns to bearer")
	await snap("fb_return")
	if not wait_for("fly"): return
	frames(10)
	check(g.hp==8 and f.brands==1,"safe opening")
	await snap("fb_live")
	print("opening ",g.elapsed," hp ",g.hp," brands ",f.brands)
	restart()
	frames(240)
	if not wait_for("lock"): return
	key(KEY_E)
	check(g.card_cd>0 and g.zones.any(func(z): return z.k=="wall"),"actual E casts wall")
	key(KEY_Q)
	g.attack_cd=INF
	frames(12)
	check(g.current()==g.CROW and g.other_card_cd>0 and g.card_cd<=0 and not f.friendly,"independent cooldowns")
	check(f.wall_preview(g)!=null,"marked E intercept before launch")
	var wall=g.zones.filter(func(z):return z.get("lamp_wall",false)).front()
	var lifetime=wall.t
	wall.t=0.1
	check(f.wall_preview(g)==null,"expiring wall does not promise safety")
	wall.t=lifetime
	await snap("fb_wall")
	if not wait_for("fly"): return
	frames(15)
	check(f.branded and f.owner==g.WOLF and f.dir.x>0.99 and f.brands==1 and g.hp==8,"wall catches lamp after swap")
	await snap("fb_reflect")
	restart()
	key(KEY_Q)
	g.attack_cd=INF
	frames(185)
	g.attack_cd=0
	g.manual=true
	g.cursor=f.p
	frames(4)
	key(KEY_Q)
	g.attack_cd=INF
	g.manual=false
	frames(22)
	check(g.current()==g.WOLF and f.branded and f.owner==g.WOLF and f.brands==1,"crow arrow remembers reserve after swap")
	await snap("fb_arrow")
	# Automatic fire at the keeper must leave the original dash available.
	restart()
	frames(182)
	g.attack_cd=0
	if not wait_for("fly"): return
	check(f.wall_preview(g)==null,"passive route does not signal a wall")
	frames(5)
	check(not f.friendly and f.brands==0,"automatic shot through lamp does not claim it")
	g.walking=Vector2.RIGHT
	key(KEY_SPACE)
	frames(9,Vector2.RIGHT)
	check(f.captures==1 and f.friendly and not f.branded and g.hp==8,"original dash capture still works")
	await third(g.growth.WIDE)
	g.subtle=true
	await third(g.growth.FOCUSED)
	await third(g.growth.WIDE,true)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==1 and not f.active and not f.branded and f.brands==0,"new road reset")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/fb-"+DisplayServer.get_name()+".dat"
	f=g.ferry
	await play()
	print("ferry brand play failures: ",errors)
	quit(int(errors>0))
