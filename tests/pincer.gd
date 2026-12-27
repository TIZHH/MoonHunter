extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/pincer_"+id+".png")

func ready_shadow(old,new_mask,follow=false):
	g.pair=[new_mask,old]
	g.begin_hunt()
	g.enemies.clear()
	g.collection=[g.SHADE,g.WIND]
	if follow: g.awake=0
	g.cast_card()
	g.tick_effects(1)
	var z=g.pending_pincer()
	# Isolate the two entry techniques from normal attacks.
	z.cd=2.8
	g.attack_cd=2.8
	return z

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.activate("pick")
	g.activate("variant")
	await snap("picker")
	g.begin_hunt()
	g.cast_card()
	for i in 244: g.step(1.0/60)
	g.cast_card()
	g.walking=Vector2.RIGHT
	for i in 20: g.step(1.0/60)
	await snap("starter")
	for i in 16: g.step(1.0/60)
	check(g.swaps==2 and g.effects.any(func(e):return e.text=="留身夹击"),"default walk out")
	g.walking=Vector2.ZERO
	for old in [g.FOX,g.CROW]:
		var z=ready_shadow(old,1-old,old==g.CROW)
		var center=z.anchor
		var foe=g.spawn(3,center+Vector2.RIGHT*68)
		var side=g.spawn(3,center+Vector2.UP*177)
		g.hero=center+Vector2.RIGHT*79
		g.update_zones(0.4)
		check(z.armed and foe.hp==64,"wait for crossing")
		if old==g.FOX: await snap("ready")
		g.hero=center+Vector2.RIGHT*g.shade_rules.radius
		g.update_zones(0.1)
		check(not z.armed and g.pending_pincer()==null and side.hp==64,"direction and one charge")
		check(g.combo_hits[g.FOX]==1 and g.dealt[g.CROW]==15 and g.dealt[g.FOX]==37.5,"frost then shatter either order")
		check(g.swaps==1 and g.previous_card==g.SHADE and g.slot==1,"no card consumed")
		if old==g.FOX: await snap("cast")
		g.hero=center
		g.update_zones(0.1)
		g.hero=center-Vector2.RIGHT*145
		g.update_zones(0.1)
		check(foe.hp==11.5 and g.swaps==1,"no second pincer")
	var expired=ready_shadow(g.CROW,g.FOX)
	g.update_zones(3.1)
	check(not expired in g.zones and g.pending_pincer()==null,"expired while inside")
	var shadow=ready_shadow(g.WOLF,g.STAG)
	g.walking=Vector2.RIGHT
	g.do_dash()
	for i in 10: g.step(1.0/60)
	var walls=g.zones.filter(func(z): return z.k=="wall")
	var posts=g.zones.filter(func(z): return z.k=="post")
	check(not shadow.armed and walls.size()==1 and posts.size()==1,"dash adds fire path and relay")
	check(posts.back().p==shadow.anchor and posts.back().charged,"post at other end")
	check(walls[0].axis.x>0 and walls[0].mult==g.shade_rules.pincer_share,"wall direction and power")
	await snap("relay")
	print("pincer failures: ",errors)
	quit(1 if errors else 0)
