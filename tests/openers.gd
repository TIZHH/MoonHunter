extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func snap(scene,id):
	if DisplayServer.get_name()=="headless": return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/openers_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.hunt_seed=16
	g.begin_hunt(true)
	g.finish_wave()
	key(KEY_1)
	await snap(g,"forge")
	var saved=g.Checkpoint.snapshot(g).duplicate(true)
	key(KEY_V)
	var p=g.practice
	p.set_process(false)
	key(KEY_RIGHT)
	check(p.forms[0]==2 and p.deck==g.deck and p.collection==g.collection,"try existing deck")
	key(KEY_Q)
	for i in 220: p.step(1.0/60)
	key(KEY_Q)
	check(p.next_weapon().get("frost",0)==3,"starter shade triggers piercing freeze")
	await snap(p,"practice")
	key(KEY_TAB)
	check(p.pair==[1,0] and p.swaps==0,"try reversed")
	key(KEY_ESCAPE)
	check(g.practice==null and g.mode=="deck" and saved==g.Checkpoint.snapshot(g),"leave unchanged")
	for m in 4:
		for form in [1,2]:
			g.pair=[(m+1)%4,m]
			g.begin_hunt()
			g.forms[m]=form
			g.collection=[g.ICE if form==1 else g.FIRE,g.THROW]
			g.enemies.clear()
			g.manual=true
			g.hero=Vector2(270,355)
			g.cursor=g.hero+Vector2.RIGHT*650
			check(g.opener_name(m,g.FIRE if form==1 else g.ICE)=="","mismatch")
			g.switch_mask()
			g.zones.clear()
			g.tick_effects(1)
			g.attack_cd=0
			g.buff=-1
			g.manual=false
			g.step(1.0/60)
			check(g.combo==0 and g.next_weapon().has("title"),"wait for a target")
			g.manual=true
			g.attack_cd=0
			var targets=[]
			for j in 8:
				# Keep the shotgun shockwave (86 px) out of the lightning-only target.
				var spacing=94 if m==g.WOLF else 82
				var d=Vector2.from_angle(j*PI/4)*187 if form==1 else Vector2.RIGHT*(110+spacing*j)
				targets.append(g.spawn(3,g.hero+d))
			if m==g.FOX: g.projectile(g.hero+Vector2.LEFT*175,Vector2.LEFT)
			check(g.next_weapon().has("title"),"matching style")
			g.step(1.0/60)
			check(g.combo==1 and not g.next_weapon().has("title") and not g.weapon(m).has("title"),"spent once")
			if form==1:
				match m:
					g.CROW: check(g.shots.size()==9,"nine arrows")
					g.FOX: check(g.parries==1 and targets[4].hp<64,"wide parry")
					g.WOLF: check(g.shots.size()==15,"radial pellets")
					g.STAG: check(targets.all(func(e):return e.hp<64),"eight strikes")
				for i in 7: g.update_shots(1.0/60)
				await snap(g,"ring"+str(m))
				if m==g.WOLF:
					for i in 13: g.update_shots(1.0/60)
					check(targets[0].burn>0,"single pellet lights target")
			else:
				for i in 36: g.update_shots(1.0/60)
				match m:
					g.CROW: check(targets[4].ice>0 and targets[5].hp==64,"freeze five")
					g.FOX: check(targets[3].hp<64 and targets[4].hp==64,"extended slash")
					g.WOLF:
						check(g.shots.is_empty() and g.dealt[g.WOLF]>0 and targets[2].hp<64,"piercing gun")
						check(targets[3].hp==64-g.MaskPass.rules.effects[g.STAG].damage and targets[4].hp==64,"only borrowed lightning reaches fourth")
					g.STAG: check(targets[7].hp<64,"full row")
	print("opener failures: ",errors)
	quit(1 if errors else 0)
