extends SceneTree

var game
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if not ok:
		printerr("FAIL ",note)
		errors+=1

func snap(scene,id):
	if DisplayServer.get_name()=="headless": return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/post_dash_"+id+".png")

func setup(mask):
	game.pair=[mask,game.STAG] if mask!=game.STAG else [mask,game.FOX]
	game.begin_hunt()
	game.enemies.clear()
	game.hero=Vector2(287,351)
	game.walking=Vector2.RIGHT
	game.trained=true
	game.entry(game.STAG,game.hero,Vector2.RIGHT,game.hero+Vector2(120,0),1,game.ECHO)
	game.tick_effects(1)
	return game.zones[0]

func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sound_on=false
	for m in 4:
		var post=setup(m)
		var struck=game.spawn(3,post.p+Vector2(180,0))
		var far=game.spawn(3,post.p+Vector2(412,15))
		var side=game.spawn(3,post.p+Vector2(401,-103))
		var side2=game.spawn(3,post.p+Vector2(352,-207))
		var excluded=game.spawn(3,post.p+Vector2(-80,0))
		game.projectile(post.p+Vector2(275,0),Vector2.LEFT)
		game.projectile(post.p+Vector2(275,-99),Vector2.LEFT)
		if m==game.FOX: await snap(game,"preview")
		game.do_dash()
		check(not post.charged and post in game.zones and game.dash>0,"spends charge only")
		check(struck.hp<64 and far.hp<64 and excluded.hp==64,"lane and behind")
		check(game.dealt[m]>0 and game.dealt.reduce(func(a,b):return a+b)==game.dealt[m],"owner")
		match m:
			game.CROW: check(struck.ice>0 and far.ice>0,"freeze")
			game.FOX: check(game.parries==1 and game.shots.size()==1,"lane parry")
			game.WOLF: check(struck.burn>0 and far.burn>0,"ignite")
			game.STAG: check(side.hp<64 and side2.hp<64 and game.combo_hits[m]==2,"jump")
		game.tick_effects(0.047)
		if m==game.STAG: await snap(game,"jump")
		game.dash_cd=0
		check(game.dash_post(Vector2.RIGHT)==null,"no second use")
	var post=setup(game.FOX)
	post.p+=Vector2(0,39)
	check(game.dash_post(Vector2.RIGHT)==null,"outside")
	post.p-=Vector2(0,39)
	game.entry(game.STAG,game.hero,Vector2.RIGHT,game.hero+Vector2(55,0),1,game.ECHO)
	game.dash_cd=0.1
	game.do_dash()
	check(post.charged and game.zones[1].charged,"cooldown")
	game.dash_cd=0
	game.dash_primed=true
	game.do_dash()
	check(post.charged and not game.zones[1].charged and not game.dash_cast.is_empty(),"first only plus Pursuit")
	game.pair=[game.CROW,game.STAG]
	game.variant_index=0
	game.begin_hunt()
	game.finish_wave()
	game.activate("practice")
	var p=game.practice
	p.set_process(false)
	p.manual=true
	p.cursor=p.hero+Vector2(115,0)
	p.switch_mask()
	p.other_slot=1
	p.slot=1
	p.cast_card()
	for i in 245: p.step(1.0/60)
	p.switch_mask()
	p.cast_card()
	p.tick_effects(0.5)
	p.announcement=0
	check(p.current()==game.CROW and p.dash_post(Vector2.RIGHT)!=null,"swap then discharge")
	await snap(p,"practice")
	var distant=p.enemies[3]
	check(distant.ice<=0 and p.live_decoy()!=null,"outside freeze ring")
	p.do_dash()
	check(distant.ice>0 and p.live_decoy()==null,"freeze beyond ring plus decoy")
	p.leave()
	print("post dash failures: ",errors)
	quit(1 if errors else 0)
