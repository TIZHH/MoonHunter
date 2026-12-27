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
	root.get_texture().get_image().save_png("res://.build/conduit_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("pick")
	g.activate("variant")
	for k in [KEY_1,KEY_2,KEY_4,KEY_3,KEY_V]: key(k)
	var p=g.practice
	p.set_process(false)
	check(p.pair==[p.STAG,p.WOLF],"opening")
	key(KEY_Q)
	key(KEY_E)
	for i in 246: p.step(1.0/60)
	key(KEY_Q)
	check(p.enemies[4].fire_owner==g.STAG,"borrowed lightning carried fire along the upper branch")
	check(p.enemies[3].burn<=0,"rear target clear of gun and fire forks")
	key(KEY_E)
	for i in 12: p.step(1.0/60)
	check(not p.success.is_empty() and p.enemies[3].fire_owner==g.STAG,"natural auto relay through wall")
	await snap(p,"wall")
	key(KEY_ESCAPE)
	g.pair=[g.STAG,g.CROW]
	g.begin_hunt()
	g.enemies.clear()
	g.manual=true
	g.hero=Vector2(190,345)
	var post=g.zone("post",Vector2(725,345),8)
	g.cursor=post.p
	var donor=g.spawn(3,Vector2(325,345))
	g.chill(donor,1)
	var burning=g.spawn(3,Vector2(515,345))
	g.ignite(burning)
	var row=[]
	for i in 4: row.append(g.spawn(3,Vector2(770+i*95,345)))
	g.forms[g.STAG]=2
	g.projectile(Vector2(408,345),Vector2.LEFT)
	var w=g.Armory.boosted(g.STAG,2)
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true,w)
	check(g.shots.is_empty() and donor.frost==1 and row[0].frost==1 and row[2].frost==1 and row[3].frost==0,"closest frost, limit, block")
	check(row[0].burn==0 and row[3].hp<64,"beam continues")
	g.tick_effects(0.08)
	await snap(g,"frost")
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,0.5,-1,false,true,w)
	check(row[0].frost==1,"shade excluded")
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,g.ICE,false,true,w)
	check(row[0].ice>0 and row[3].frost==1,"chill plus card")
	donor.p.y+=70
	var feed=g.sample_relay(g.hero,post.p)
	check(feed.element==g.FIRE and is_same(feed.source,burning),"moving out reveals second source")
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true,w)
	check(row[0].burn>0 and row[0].fire_owner==g.STAG,"frozen target receives flame")
	g.hero=Vector2(190,100)
	check(g.sample_relay(g.hero,post.p)==null,"no contact")
	g.begin_hunt()
	g.enemies.clear()
	g.hero=Vector2(250,340)
	g.manual=true
	g.cursor=Vector2(630,340)
	g.zone("post",g.cursor,8)
	var source=g.spawn(3,Vector2(430,340))
	g.ignite(source)
	var cluster=[]
	for i in 5: cluster.append(g.spawn(3,g.cursor+Vector2(34+45*i,-40)))
	g.forms[g.STAG]=1
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true,g.Armory.boosted(g.STAG,1))
	check(cluster.filter(func(e):return e.burn>0).size()==3 and cluster.all(func(e):return e.hp<64),"radial limit and damage")
	check(source.fire_owner==g.WOLF,"donor stays intact")
	print("conduit failures: ",errors)
	quit(1 if errors else 0)
