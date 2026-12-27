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
	root.get_texture().get_image().save_png("res://.build/crossing_"+id+".png")

func setup(mask):
	g.begin_hunt(true)
	g.enemies.clear()
	g.hero=Vector2(340,355)
	g.hand=g.pair.find(mask)
	g.manual=true
	g.cursor=g.hero+Vector2(680,0)
	g.aim=Vector2.RIGHT
	g.trained=true
	g.entry(g.WOLF,g.hero+Vector2(130,0),g.aim,g.hero,1,g.WIND)
	g.tick_effects(1)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.pair=[g.CROW,g.WOLF]
	g.mode="pick"
	await snap("pick")
	setup(g.CROW)
	var pos=g.hero
	var near=g.spawn(3,pos+Vector2(84,0))
	var far=g.spawn(3,pos+Vector2(389,0))
	var upper=g.spawn(3,far.p+Vector2(79,-98))
	var lower=g.spawn(3,far.p+Vector2(42,115))
	var outside=g.spawn(3,far.p+Vector2(168,136))
	g.arm_fuse(upper,g.CROW,false)
	g.attack(g.CROW,pos,g.aim,0,1,-1,false,true)
	for i in 23: g.update_shots(1.0/60)
	check(near.hp==near.maxhp-g.weapon(g.CROW).damage and not near.burn and g.shots[0].heated,"cold before, hot after")
	await snap("arrow")
	for i in 9: g.update_shots(1.0/60)
	check(far.burn and far.frost==1 and far.fire_owner==g.CROW,"fire and frost")
	check(upper.frost==1 and lower.frost==1 and outside.frost==0 and upper.stored==0,"two side targets, no charge")
	await snap("split")
	setup(g.WOLF)
	g.forms[g.WOLF]=2
	var pile=g.spawn(3,pos+Vector2(309,0))
	var side=g.spawn(3,pile.p+Vector2(30,-150))
	g.attack(g.WOLF,pos,g.aim,0,1,g.ICE,false,true)
	for i in 26: g.update_shots(1.0/60)
	check(side.burn>0 and is_equal_approx(side.hp,53.0),"one split per shotgun volley")
	# First pellet and the third pellet's shockwave each apply one layer.
	check(pile.frost==2 and g.combo_hits[g.WOLF]==1,"retains enchantment and shock")
	await snap("gun")
	setup(g.CROW)
	var wall=g.zones[0]
	var off=pos+Vector2(0,195)
	check(g.fire_crossing(off,off+Vector2.RIGHT*610)==null,"miss finite wall")
	wall.axis=Vector2(155,0)
	check(g.fire_crossing(pos,pos+Vector2.RIGHT*465)!=null,"collinear")
	g.projectile(pos+Vector2(135,0),Vector2.RIGHT*200)
	g.update_shots(0.05)
	check(not g.shots[0].has("heated"),"enemy shots unchanged")
	g.update_zones(6.01)
	check(g.fire_crossing(pos,pos+Vector2.RIGHT*465)==null,"expired")
	# Play the advertised route in the actual reward practice scene.
	g.begin_hunt(true)
	g.finish_wave()
	g.activate("practice")
	var p=g.practice
	p.set_process(false)
	p.manual=true
	p.cursor=p.hero+Vector2(155,12) # Mark a dummy within shotgun range.
	p.switch_mask()
	p.cast_card()
	for i in 220: p.step(1.0/60)
	check(p.current()==g.WOLF and p.crossing_notice_at>0,"shotgun from the starting fire lane")
	p.crossing_notice_at=0
	p.switch_mask()
	p.cast_card()
	# Pellet knockback moves the dummies, so wait for the arrow to reach them.
	for i in 60:
		p.step(1.0/60)
		if p.effects.any(func(f):return f.k=="fork" and f.c==g.HUES[g.CROW]): break
	p.queue_redraw()
	check(p.current()==g.CROW and p.effects.any(func(f):return f.k=="fork" and f.c==g.HUES[g.CROW]),"frost fork after swap")
	await snap("practice")
	p.leave()
	print("crossing failures: ",errors)
	quit(1 if errors else 0)
