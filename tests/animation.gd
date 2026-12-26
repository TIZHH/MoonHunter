extends SceneTree

class Poses extends "res://scripts/view.gd":
	func _draw():
		draw_texture_rect(FOREST,SCREEN,false)
		for mask in 4:
			pair=[mask,(mask+1)%4]
			for i in 8:
				elapsed=0.075*i
				combo=1 if i<4 else 3
				attacking=0.16*(1-(i%4)/3.0)
				stride_distance=i*17.0
				moving=i<4
				look=Vector2.RIGHT
				aim=Vector2.from_angle([0.0,0.0,0.0,0.0,-PI/2,PI/4,PI,3*PI/4][i])
				swing_dir=aim
				actor(mask,Vector2(162+i*136,158+mask*136),aim)

var errors=0
func check(valid,msg):
	if not valid:
		printerr(msg)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for i in 4:
		check(g.run_frames[i].size()==4 and g.arms[i].size()==32,"sprite cache")
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.collection=[g.SHADE,g.WIND]
	g.do_dash()
	g.step(1.0/60)
	g.switch_mask()
	check(g.effects.any(func(f):return f.k=="trail" and f.mask==g.CROW),"previous dash mask")
	g.manual=true
	g.cursor=g.hero+Vector2.UP*310
	g.enemies.clear()
	g.spawn(3,g.hero+Vector2(220,0))
	g.step(1.0/60)
	check(g.zones[0].facing.x>0.99 and g.aim.y< -0.99,"independent shadow aim")
	g.mode="pause"
	var t=g.clock_time
	g._process(1.0)
	check(t==g.clock_time,"pause animation time")
	g.pair=[g.FOX,g.CROW]
	g.begin_hunt()
	g.enemies.clear()
	var center=g.spawn(3,g.hero+Vector2(53,0))
	var edge=g.spawn(3,g.hero+Vector2(150,0))
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(g.effects[0].stroke==1 and g.effects[0].r==137 and g.effects[0].life==g.SWING_TIME,"instant slash radius")
	check(center.hp==39 and edge.hp==30.25,"blade tip multiplier unchanged")
	check(g.effects[1].c==g.WHITE and g.effects[2].c==g.GOLD and g.effects[2].p==g.hero+Vector2(137,0),"contact glints")
	for i in [1,2]:
		g.effects.clear()
		g.attack(g.FOX,g.hero,Vector2.RIGHT,i,1.0,-1,false,false)
		check(g.effects[0].stroke==(i+1)%3,"backhand and spin")
	check(g.blade_angle(1,0.2)==-g.blade_angle(2,0.2),"mirrored swings")
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.collection=[g.THROW,g.SHADE]
	g.manual=true
	g.cursor=g.hero+Vector2(270,0)
	g.switch_mask()
	var cast=g.effects.filter(func(f):return f.k=="blade")[0]
	check(cast.p==g.cursor and cast.r==136 and cast.stroke==0 and g.attacking>0,"remote ring and actor")
	g.swap_cd=0
	g.switch_mask()
	g.effects.clear()
	g.enemies.clear()
	g.spawn(3,g.hero+Vector2(82,0))
	g.update_zones(1.0/60)
	check(g.effects[0].k=="blade" and g.effects[0].stroke==1,"departed fox swing")
	g.hide()
	if DisplayServer.get_name()!="headless":
		var poses=Poses.new()
		root.add_child(poses)
		poses.prepare_view()
		poses.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.build/poses.png")
	print("animation checks failed: ",errors)
	quit(1 if errors else 0)
