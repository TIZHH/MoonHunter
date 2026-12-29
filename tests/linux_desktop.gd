extends SceneTree

# Runs only in the isolated project and XDG directory made by verify.sh.
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event)

func click(point,button=MOUSE_BUTTON_LEFT):
	var event=InputEventMouseButton.new()
	event.button_index=button
	event.position=root.get_final_transform()*point
	for pressed in [true,false]:
		event.pressed=pressed
		root.push_input(event,false)

func capture(label):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	print(label," ",image.get_size()," ",DisplayServer.window_get_mode())
	check(image.save_png("res://.build/linux_"+label+".png")==OK,"save screenshot")

func toggle_fullscreen(full):
	key(KEY_F11)
	var expected=DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED
	for frame in 120:
		await process_frame
		if DisplayServer.window_get_mode()==expected: break
	check(DisplayServer.window_get_mode()==expected,"window mode")
	await create_timer(0.2).timeout

func run():
	var data=OS.get_environment("XDG_DATA_HOME")
	if data!=ProjectSettings.globalize_path("res://").trim_suffix("project/")+"data-linux_desktop" or not OS.get_user_data_dir().begins_with(data+"/"):
		printerr("FAIL run via tests/verify.sh --window with isolated saves")
		quit(1)
		return
	print("Display ",DisplayServer.get_name()," audio ",AudioServer.get_driver_name())
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g=current_scene
	check(g.mode=="title" and g.checkpoint.is_empty(),"fresh title")
	check(g.font is FontFile and g.heavy is FontFile and g.brush is FontFile,"embedded fonts")
	for c in "月影猎手": check(g.brush.has_char(c.unicode_at(0)),"title glyph "+c)
	for c in "萤火林霜鸦烬狼鸣鹿穿霜束火暴击月角王✦":
		check(g.font.has_char(c.unicode_at(0)) and g.heavy.has_char(c.unicode_at(0)),"UI glyph "+c)
	await capture("title")
	await toggle_fullscreen(true)
	await capture("fullscreen")
	click(Vector2(309,400))
	check(g.mode=="free_menu","scaled title click")
	await toggle_fullscreen(false)
	click(Vector2(653,638))
	check(g.trial_room!=null and g.trial_room.showcase,"scaled practice click")
	if g.trial_room!=null:
		await capture("practice")
		click(Vector2(486,682))
		check(g.trial_room.growth.shape_id(g.CROW)==g.growth.FOCUSED,"scaled weapon switch")
		await capture("pierce")
		click(Vector2(913,33))
		check(not g.trial_room.enhanced,"scaled comparison")
		await capture("compare")
		click(Vector2(1139,34))
		check(g.trial_room==null and g.mode=="free_menu" and not FileAccess.file_exists("user://firefly-night.dat"),"back without saving practice")
	await capture("ready")
	click(Vector2(640,90))
	check(g.mode=="creatures","scaled guide entry")
	await capture("creatures")
	var last=g.night.creatures.rows.size()-1
	for button in g.buttons:
		if button[1]=="creature_pick" and button[2]==last:
			click(button[0].get_center())
			break
	check(g.creature_index==last,"scaled last creature")
	key(KEY_RIGHT)
	check(g.creature_index==0,"wrap to first creature")
	await capture("runner")
	click(Vector2(1100,75))
	check(g.mode=="free_menu" and not FileAccess.file_exists("user://firefly-night.dat"),"close guide without save")
	await capture("guide_back")
	click(Vector2(854,88))
	check(g.trial_room!=null and g.trial_room.swap_drill,"open switch drill with mouse")
	if g.trial_room!=null:
		var room=g.trial_room
		var target_before=room.enemies.front()
		key(KEY_E)
		await capture("drill")
		click(Vector2(792,32))
		check(room.current()==g.WOLF and room.other_card_cd>0 and is_same(room.enemies.front(),target_before),"live switch retains opponents and cooldown")
		await capture("drill_swap")
		click(Vector2(971,32))
		check(room.current()==g.CROW and room.card_cd==0,"reset switch drill")
		await capture("drill_reset")
		click(Vector2(608,33))
		check(room.hammer_drill and room.trainer!=null,"open hammer lesson")
		await capture("hammer")
		var guard=room.trainer
		click(Vector2(971,32))
		check(room.hammer_drill and not is_same(room.trainer,guard),"reset hammer lesson")
		await capture("hammer_reset")
		click(Vector2(608,33))
		check(room.pincer_drill and room.trainer==null,"open pincer lesson")
		await capture("pincer")
		click(Vector2(608,33))
		check(room.crossfire_drill and room.drill_archer!=null,"open arrow lesson")
		await capture("crossfire")
		click(Vector2(608,33))
		check(room.clash_drill and room.night.clash.active(),"open clash lesson")
		await capture("clash")
		click(Vector2(608,33))
		check(room.swap_drill and room.trainer==null,"switch back to mask lesson")
		await capture("swap_again")
		click(Vector2(1139,34))
		check(g.trial_room==null and g.mode=="free_menu" and not FileAccess.file_exists("user://firefly-night.dat"),"switch drill uses no save")
	await capture("after_drill")
	click(Vector2(863,635))
	check(g.trial_room!=null and g.trial_room.king_drill,"open king challenge with mouse")
	if g.trial_room!=null:
		await capture("king")
		var king=g.trial_room.night.king
		var first_foe=king.foe
		click(Vector2(971,32))
		check(king.active and not is_same(king.foe,first_foe),"restart challenge")
		await capture("king_retry")
		click(Vector2(1139,34))
		check(g.trial_room==null and g.mode=="free_menu" and not FileAccess.file_exists("user://firefly-night.dat"),"exit without saving challenge")
	key(KEY_M)
	check(not g.sound_on and not g.save_failed,"mute and save settings")
	key(KEY_ENTER)
	check(g.mode=="fight" and not g.save_failed and FileAccess.file_exists("user://firefly-night.dat"),"start and save")
	var target=Vector2(885,285)
	click(target,MOUSE_BUTTON_RIGHT)
	check(g.cursor.distance_to(target)<1 and g.card_cd>0,"scaled right-click cast")
	var first=g.hand
	key(KEY_Q)
	check(g.hand!=first,"switch mask")
	key(KEY_E)
	check(g.card_cd>0,"cast after switching")
	await capture("fight")
	key(KEY_ESCAPE)
	check(g.mode=="pause","pause")
	reload_current_scene()
	await scene_changed
	g=current_scene
	check(not g.sound_on and g.checkpoint.has("night_version"),"reload settings and save")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.night.active,"resume")
	print("linux desktop failures: ",errors)
	quit(int(errors>0))
