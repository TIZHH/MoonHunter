extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if not ok:
		errors+=1
		printerr("FAIL ",note)

func setup(mask,card):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt()
	g.collection=[card,(card+1)%10]
	g.enemies.clear()
	g.trained=true
	g.subtle=false
	g.hero=Vector2(478,354)
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*170
	g.aim=Vector2.RIGHT

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/style_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for mask in 4:
		for card in [g.ICE,g.FIRE]:
			setup(mask,card)
			var wide=card==g.ICE
			var back=g.spawn(3,g.hero-Vector2.RIGHT*95)
			var far=g.spawn(3,g.hero+Vector2.RIGHT*278)
			var side=g.spawn(3,g.hero+Vector2(75,120))
			for i in 3: g.spawn(3,g.hero+Vector2(118+i*60,-74))
			g.projectile(back.p,Vector2.RIGHT)
			g.projectile(far.p,Vector2.LEFT)
			if mask==g.FOX: await snap("aim"+str(card))
			g.cast_card()
			check(g.buff==card and g.dealt[mask]==0 and g.zones.is_empty() and g.shots.size()==2,"imbue without entry")
			# Compare the two technique shapes without relying on enchantment casts.
			g.entry(mask,g.hero,g.aim,g.cursor,1,card,card)
			g.update_zones(0.01)
			g.tick_effects(0.055)
			if mask==g.CROW or mask==g.FOX:
				check((back.hp<64)==wide and (far.hp<64)!=wide,"circle and sector")
			if mask==g.FOX:
				check(g.shots.size()==1 and g.shots[0].p==(far.p if wide else back.p),"matching parry")
			if mask==g.WOLF:
				check((side.burn>0)==wide and (far.burn>0)!=wide,"wall axis")
			if mask==g.STAG:
				check(g.enemies.filter(func(e):return e.hp<64).size()==(4 if wide else 3),"targets")
			await snap(str(mask)+"_"+str(card))
	setup(g.FOX,g.ECHO)
	g.collection.append(g.ECHO)
	var dummy=g.spawn(g.BOSS,g.cursor)
	g.cast_card()
	var initial=g.dealt[g.FOX]
	check(is_equal_approx(initial,41*1.2),"duplicate in reserve")
	g.update_zones(0.1)
	g.elapsed=0.51
	g.update_zones(0.01)
	check(is_equal_approx(g.dealt[g.FOX],initial*1.6) and dummy.hp>0,"echo remembers technique and rank")
	g.collection.append(g.ECHO)
	g.entry(g.FOX,g.hero,g.aim,g.hero,1,g.ECHO)
	check(is_equal_approx(g.dealt[g.FOX],initial*2.6),"third copy capped")
	setup(g.FOX,g.WIND)
	g.finish_wave()
	g.choices=[g.WIND,g.ECHO,g.ICE]
	g.preview_choice=0
	await snap("reward")
	var before=g.Checkpoint.snapshot(g)
	if DisplayServer.get_name()!="headless":
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.position=Vector2(root.size)/Vector2(1280,720)*Vector2(400,164)
		root.push_input(click,false)
		check(g.mode=="deck" and g.deck.size()==2 and g.ranked(g.WIND),"reserve click")
		check(g.Checkpoint.restore(g,before),"restore reward state")
	var event=InputEventKey.new()
	event.pressed=true
	event.ctrl_pressed=true
	event.keycode=KEY_1
	g._input(event)
	check(g.ranked(g.WIND) and g.deck.size()==2,"reserve upgrades without extending deck")
	var save=g.Checkpoint.snapshot(g)
	g.begin_hunt()
	check(g.Checkpoint.restore(g,save) and g.ranked(g.WIND),"restore rank")
	await snap("deck")
	g.activate("library")
	await snap("library")
	g.activate("library")
	g.activate("continue")
	g.activate("pause")
	await snap("pause")
	if "--sample" in OS.get_cmdline_user_args(): sample()
	print("technique failures: ",errors)
	quit(1 if errors else 0)

func sample():
	var rng=RandomNumberGenerator.new()
	rng.seed=1200
	var summary=[]
	for mask in 4:
		var total=[0.0,0.0]
		var peak=[0.0,0.0]
		for i in 25:
			var layout=[Vector2(115,0)]
			for j in 7:
				layout.append(Vector2.from_angle(rng.randf_range(-PI,PI))*rng.randf_range(55,245) if i%2==0 else Vector2(rng.randf_range(60,440),rng.randf_range(-60,60)))
			for style in 2:
				var card=[g.ICE,g.FIRE][style]
				setup(mask,card)
				for p in layout: g.spawn(3,g.hero+p)
				g.entry(mask,g.hero,Vector2.RIGHT,g.cursor,1,card)
				g.update_zones(0.01)
				var amount=g.dealt[mask]
				check(amount>0 and amount<=8*64,"first impact bounds")
				total[style]+=amount
				peak[style]=maxf(peak[style],amount)
		summary.append({"mask":g.MASKS[mask],"mean":[total[0]/25,total[1]/25],"peak":peak})
	print(summary)
	var file=FileAccess.open("res://.build/techniques.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"layouts":100,"styles":["环","贯"],"result":summary},"  "))
	file.close()
