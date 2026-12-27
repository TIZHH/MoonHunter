extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/borrow_"+id+".png")

func dummy(offset):
	var e=g.spawn(3,g.hero+offset)
	e.hp=2000
	e.maxhp=e.hp
	e.speed=0
	return e

func setup(old,active):
	g.pair=[active,old]
	g.begin_hunt(true)
	g.collection=[g.WIND,g.ECHO,g.ICE]
	g.deck=[2,0,1]
	g.start_wave()
	g.enemies.clear()
	g.cast_card()
	g.zones.clear()
	g.tick_effects(1)
	g.announcement=0
	check(g.borrowed.source==old and g.borrowed.left==3,"reward empowers three weapon hits")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.hunt_seed=16
	g.activate("pick")
	g.activate("variant")
	await snap("pick")
	g.begin_hunt(true)
	g.cast_card()
	check(g.borrowed.left==1,"starter has one")
	g.finish_wave()
	g.preview_choice=0
	await snap("draft")
	var bag=g.collection.duplicate()
	bag.append(g.choices[0])
	var expected=g.build_power(g.wave,g.order_with_card(2),bag)
	g.activate("pick_reward",0)
	await snap("deck")
	g.activate("continue")
	check(is_equal_approx(g.power,expected),"draft preview matches real power")
	g.gems=9999
	g.collection=[g.WIND,g.ICE]
	g.deck=[0,1]
	check(is_equal_approx(g.build_power(4),1.45),"automatic power cap")
	g.collection.append(g.WIND)
	check(g.borrowed.count_for(g,0)==3 and g.borrowed.count_for(g,1)==1,"duplicates empower starter")
	setup(g.CROW,g.FOX)
	var target=dummy(Vector2.RIGHT*93)
	var side=dummy(Vector2(169,18))
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	check(g.combo_hits[g.FOX]>0 and side.ice>0 and target.ice==0,"freeze before blade, shatter once")
	await snap("ice")
	setup(g.FOX,g.CROW)
	target=dummy(Vector2(320,0))
	side=dummy(Vector2(330,79))
	g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	g.projectile(side.p,Vector2.ZERO)
	for i in 25: g.update_shots(1.0/60)
	check(g.parries==1 and side.hp<2000 and g.borrowed.left==2,"ranged blade parries")
	await snap("blade")
	setup(g.WOLF,g.STAG)
	target=dummy(Vector2(210,0))
	side=dummy(Vector2(240,72))
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	check(g.borrowed.left==2 and side.burn>0 and target.burn>0,"one blast per staff arc")
	setup(g.STAG,g.WOLF)
	target=dummy(Vector2(68,0))
	side=dummy(Vector2(68,167))
	g.ignite(target)
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	for i in 10: g.update_shots(1.0/60)
	check(g.borrowed.left==2 and side.burn>0 and g.dealt[g.STAG]>0,"one lightning transfer per volley")
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,0.5,-1,false,false)
	for i in 10: g.update_shots(1.0/60)
	check(g.borrowed.left==2,"shadow cannot spend")
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1,-1,false,false)
	g.card_cd=0
	g.cast_card()
	for i in 10: g.update_shots(1.0/60)
	check(g.borrowed.source==g.STAG and g.borrowed.left==1,"old volley cannot spend new charges")
	g.start_wave()
	check(g.borrowed.left==0 and g.borrowed.source==-1,"wave reset")
	print("borrow failures: ",errors)
	quit(1 if errors else 0)
