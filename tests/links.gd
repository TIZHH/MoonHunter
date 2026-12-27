extends SceneTree

var g
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if not ok:
		printerr("FAIL ",reason)
		failures+=1

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/links_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.subtle=false
	g.activate("pick")
	g.activate("variant")
	await snap("pick")
	for first in g.CARDS.size():
		g.pair=[g.FOX,g.CROW]
		g.begin_hunt()
		g.enemies.clear()
		var second=g.ECHO if first==g.SHADE or g.Book.links.by_card[first] in ["pull","freeze"] else g.SHADE
		g.collection=[first,second]
		g.hero=Vector2(180,340)
		g.manual=true
		g.cursor=Vector2(940,340)
		g.cast_card()
		check(g.link_notice=="" and g.previous_card==first,"opening")
		g.tick_effects(1)
		g.hero=Vector2(860,340)
		g.card_cd=0
		g.announcement=0
		var right=g.spawn(3,g.hero+Vector2(95,0))
		var side=g.spawn(3,g.hero+Vector2(95,115))
		var behind=g.spawn(3,g.hero-Vector2(208,0))
		var distant=g.spawn(3,g.previous_site+Vector2(72,0))
		if first==g.SHADE: await snap("ready")
		g.cast_card()
		check(g.previous_card==second and g.CARDS[first] in g.link_notice,"pass once")
		match g.Book.links.by_card[first]:
			"pull": check(side.hp<64 and side.p.distance_to(g.wind_center())<=27,"pull then slice")
			"rear": check(behind.hp<64 and distant.hp==64,"rear slice")
			"shadow": check(distant.hp<64 and behind.hp==64,"old location")
			"freeze": check(g.combo_hits[g.FOX]>0,"freeze before shatter")
			"blast":
				check(right.burn>0 and side.burn>0,"ignite")
				var hp=side.hp
				g.update_zones(0.46)
				check(side.hp<hp and not g.zones.any(func(z):return z.k=="blast"),"timer")
			_: check(false,"invalid link")
		if first==g.SHADE:
			g.tick_effects(0.06)
			await snap("hit")
		g.start_wave()
		check(g.previous_card==-1 and g.link_notice=="","clear on wave")
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.finish_wave()
	g.choices=[g.ECHO,g.WIND,g.ICE]
	g.preview_choice=0
	await snap("reward")
	g.activate("pick_reward",0)
	await snap("deck")
	g.activate("library")
	await snap("library")
	print("link failures: ",failures)
	quit(1 if failures else 0)
