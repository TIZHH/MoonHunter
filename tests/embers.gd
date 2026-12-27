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
	root.get_texture().get_image().save_png("res://.build/embers_"+id+".png")

func arena():
	g.begin_hunt()
	g.enemies.clear()
	g.hero=Vector2(390,360)
	g.trained=true
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	g.pair=[g.WOLF,g.CROW]
	await snap("pick")
	arena()
	var center=Vector2(620,346)
	var target=g.spawn(3,center)
	var inner=g.spawn(3,center+Vector2(0,149))
	var outer=g.spawn(3,center+Vector2(180,-95))
	var edge=g.spawn(3,center+Vector2(-154,0))
	var third=g.spawn(3,center+Vector2(252,107))
	g.spawn(1,center+Vector2(305,-100))
	g.ignite(target)
	g.manual=true
	g.cursor=center
	var preview=g.ember_targets(center)
	check(preview==[edge,outer],"nearest two outside radius")
	await snap("preview")
	g.arm_fuse(target,g.FOX,false)
	g.arm_fuse(outer,g.CROW,false)
	g.damage(target,40,true,g.WOLF)
	g.explode(target)
	check(inner.hp==52 and target.hp==12 and third.hp==64,"normal blast once")
	check(edge.hp==58 and outer.hp==58 and outer.stored==0 and not edge.burn,"secondary hits are indirect")
	check(g.dealt[g.FOX]==36 and g.dealt[g.WOLF]==40,"owner and power")
	check(g.impact_time>0 and g.shaken>0,"feedback")
	g.tick_effects(0.055)
	await snap("hit")
	g.subtle=true
	await snap("subtle")
	arena()
	target=g.spawn(3,center)
	outer=g.spawn(3,center+Vector2(200,0))
	edge=g.spawn(3,center+Vector2(320,0))
	g.arm_fuse(target,g.WOLF,true)
	g.ignite(target)
	g.damage(target,99999)
	check(outer.hp==46 and edge.hp==64 and outer.mark>0 and not outer.mark_plus,"cap, range, transfer after lethal blast")
	for burning in [false,true]:
		arena()
		target=g.spawn(3,center)
		outer=g.spawn(3,center+Vector2(180,0))
		g.arm_fuse(target,g.CROW,false)
		if burning: g.ignite(target)
		else: g.damage(target,20)
		g.explode(target)
		check(outer.hp==64,"requires charge and burn")
	arena()
	target=g.spawn(0,g.hero+Vector2(75,0))
	outer=g.spawn(0,g.hero+Vector2(280,0))
	g.cast_card()
	check(target.mark>0 and target.stored==0,"starter marks without damage")
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	for i in 12: g.update_shots(1.0/60)
	g.update_zones(0.01)
	check(g.zones.any(func(z):return z.k=="wall"),"first volley lights wick")
	g.update_enemy(target,0.18,null)
	check(target.hp<=0 and outer.hp<outer.maxhp and g.swaps==1 and g.slot==1,"first volley triggers starter fuse")
	var saved=g.Checkpoint.snapshot(g)
	arena()
	check(g.ember_bursts==0 and g.Checkpoint.restore(g,saved) and g.ember_bursts==1,"counter resume")
	arena()
	target=g.spawn(3,center)
	outer=g.spawn(3,center+Vector2(190,0))
	g.hit(target,10,g.CROW,g.FIRE)
	g.arm_fuse(target,g.STAG,false)
	g.hit(target,30,g.STAG)
	target.mark=0.01
	g.update_enemy(target,0.02,null)
	check(outer.hp==59.5 and g.dealt[g.STAG]==43.5,"fire card and timed fuse")
	g.start_wave()
	g.fx("trail",center,g.GOLD,0.01)
	var first=g.effects.back()
	first.mask=3
	first.flip=true
	g.fx("ring",center,g.WHITE,0.9)
	g.tick_effects(0.05)
	g.fx("spark",center,g.RED)
	check(g.effects[0].k=="ring" and is_same(first,g.effects[1]) and not first.has("mask") and not first.has("flip"),"reuse without stale trail")
	for i in 600: g.fx("spark",center,g.WHITE)
	g.start_wave()
	check(g.effects.is_empty() and g.free_effects.size()==g.MAX_FREE_EFFECTS,"bounded pool")
	g.finish_wave()
	g.choices=[g.FUSE,g.FIRE,g.SILK]
	await snap("reward")
	if DisplayServer.get_name()!="headless":
		var event=InputEventMouseButton.new()
		event.position=Vector2(root.size)/Vector2(1280,720)*g.choice_rect(0).get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=true
		root.push_input(event,false)
		check(g.mode=="deck" and g.collection.back()==g.FUSE,"scaled reward click")
	print("ember failures: ",errors)
	quit(1 if errors else 0)
