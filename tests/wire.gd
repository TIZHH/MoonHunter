extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if not ok:
		printerr("FAIL ",note)
		errors+=1

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/wire_"+id+".png")

func plant():
	g.begin_hunt()
	g.enemies.clear()
	g.manual=true
	g.hero=Vector2(640,350)
	g.cursor=Vector2(80,350)
	g.cast_card()
	check(g.next_wire() and g.throw_site==Vector2(340,350),"actual throw landing")
	g.card_cd=0
	g.announcement=0
	g.tick_effects(1)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.trained=true
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	g.activate("variant")
	await snap("pick")
	plant()
	var target=g.spawn(3,Vector2(1130,350))
	var middle=g.spawn(3,Vector2(731,369))
	var off=g.spawn(3,Vector2(720,460))
	var landing=g.spawn(3,Vector2(358,350))
	var side=g.spawn(3,Vector2(347,451))
	g.cursor=target.p
	await snap("aim")
	g.cast_card()
	check(target.has("wire") and target.burn>0 and middle.burn>0 and off.burn==0,"manual lock ignites along line")
	check(landing.hp<64,"rear cast preserved")
	check(g.swaps==2 and g.previous_card==g.FUSE,"regular cycle")
	g.tick_effects(0.6)
	await snap("lit")
	var before=landing.hp
	var side_before=side.hp
	var middle_before=middle.hp
	g.arm_fuse(middle,g.FOX,false)
	g.throw_site=g.CENTER
	g.damage(target,70,true,g.CROW)
	check(not target.has("wire") and landing.hp==before-18 and side.hp==side_before-18,"stored landing explodes once including overlap")
	check(middle.hp==middle_before-18 and middle.stored==0 and off.hp==64,"indirect blast and width")
	g.tick_effects(0.08)
	await snap("boom")
	plant()
	g.manual=false
	var near=g.spawn(3,g.hero+Vector2.RIGHT*100)
	g.awake=1
	g.cast_card()
	var next=g.spawn(3,g.hero+Vector2.RIGHT*260)
	check(near.has("wire") and near.mark>0 and near.stored==0,"auto lock")
	near.mark=0.01
	g.update_enemy(near,0.02,null)
	check(not near.has("wire") and next.mark>0 and not next.has("wire"),"timeout and no transfer of wire")
	plant()
	g.cast_card()
	check("无目标" in g.link_notice and not g.next_wire(),"empty field")
	plant()
	var coincident=g.spawn(3,g.throw_site)
	g.cursor=coincident.p
	g.cast_card()
	var hp=coincident.hp
	coincident.stored=0
	g.explode(coincident)
	check(coincident.hp==hp-18 and not coincident.has("wire"),"same point hits once")
	g.finish_wave()
	g.choices=[g.ICE,g.FUSE,g.THROW]
	g.collection=[g.THROW,g.WIND]
	g.preview_choice=1
	g.preview_slot=1
	await snap("reward")
	g.start_wave()
	check(not g.next_wire() and g.throw_site==Vector2.ZERO,"no carryover")
	print("wire failures: ",errors)
	quit(1 if errors else 0)
