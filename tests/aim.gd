extends SceneTree
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		errors+=1
		printerr("FAIL ",message)

func test_cards():
	g.pair=[g.FOX,g.STAG]
	for manual in [false,true]:
		g.begin_hunt()
		g.collection=[g.FUSE,g.FUSE]
		g.enemies.clear()
		g.manual=manual
		var near=g.spawn(3,g.hero+Vector2(95,0))
		var far=g.spawn(3,g.hero+Vector2(360,0))
		g.cursor=far.p+Vector2(7,0)
		var preview=g.fuse_target()
		check(is_same(preview,far if manual else near),"auto or cursor target")
		g.cast_card()
		check(preview.mark==3 and preview.fuse_owner==g.FOX,"mark follows preview")
		check((near if manual else far).mark<=0,"one victim only")
	g.begin_hunt()
	g.enemies.clear()
	var first=g.spawn(g.BOSS,g.hero+Vector2(55,0))
	var fragile=g.spawn(0,first.p+Vector2(30,0))
	fragile.hp=20 # Pre-wounded so the 30-point detonation kills it before transfer.
	var marked=g.spawn(3,first.p+Vector2(75,0))
	var survivor=g.spawn(3,first.p+Vector2(155,0))
	g.arm_fuse(first,g.FOX,true)
	g.arm_fuse(marked,g.STAG,false)
	g.damage(marked,5)
	g.damage(first,100)
	g.explode(first)
	check(fragile.hp<=0 and survivor.mark>0 and survivor.fuse_owner==g.FOX and not survivor.mark_plus,"transfer once to survivor")
	check(marked.stored==5 and marked.fuse_owner==g.STAG,"transfer skips existing fuse")
	g.damage(survivor,10)
	var before=g.dealt[g.FOX]
	g.arm_fuse(survivor,g.STAG,false)
	check(g.dealt[g.FOX]>before and survivor.mark==3 and survivor.stored==0 and survivor.fuse_owner==g.STAG,"resolve old charge before replacing")
	g.enemies.clear()
	check(g.fuse_target()==null,"empty arena")
	g.collection=[g.WIND,g.FUSE]
	g.hero=Vector2(1190,144)
	g.manual=true
	g.cursor=g.hero+Vector2(125,-42)
	g.choose_aim()
	var center=g.wind_center()
	var just_in=g.spawn(3,g.hero-Vector2(g.WIND_REACH-1,0))
	var just_out=g.spawn(3,g.hero-Vector2(g.WIND_REACH,0))
	g.cast_card()
	check(just_in.p.distance_to(center)<26.01 and just_out.p.distance_to(g.hero)==g.WIND_REACH,"wind radius and clamped center")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	test_cards()
	g.begin_hunt()
	g.enemies.clear()
	g.hero=Vector2(345,301)
	g.cursor=Vector2(1100,301)
	var near=g.spawn(3,Vector2(611,304))
	var far=g.spawn(3,Vector2(1095,302))
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(near.hp<near.maxhp and far.hp==far.maxhp,"do not lock beyond lightning range")
	var post=g.zone("post",Vector2(874,301),8)
	g.cursor=post.p
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(far.hp<far.maxhp,"relay from selected post")
	for mask in [g.WOLF,g.STAG]:
		for i in 16:
			g.pair=[mask,g.CROW]
			g.begin_hunt()
			g.manual=true
			g.collection=[g.THROW,g.BAIT]
			g.awake=0
			g.hero=Vector2(1160,127)
			g.cursor=g.hero+Vector2.from_angle(i*TAU/16)*720
			var expected=g.cast_point(mask,g.THROW,g.cursor)
			g.cast_card()
			check(g.zones.size()==2,"awakened pair")
			if mask==g.STAG:
				check(g.zones[0].p==g.hero and g.zones[1].p==expected,"local and remote post")
			else:
				check(g.zones[1].p.is_equal_approx(g.fire_wall(expected,g.aim,g.THROW)[0]),"wall preview")
				for z in g.zones:
					for s in [-1,1]:
						check(g.FIELD.grow(0.01).has_point(z.p+s*z.axis),"wall bounds")
	g.wave=4
	g.road_flags=0 # Exercise the original ring attack.
	g.start_wave()
	var e=g.boss
	e.pattern=2
	g.start_warning(e,Vector2.DOWN)
	g.boss_enraged=true
	g.update_enemy(e,0.75,null)
	check(g.shots.size()==11,"pattern survives phase change")
	for i in g.shots.size(): check(e.rays[i]==g.shots[i].v,"telegraphed direction")
	e.p=Vector2(1154,495)
	g.start_warning(e,Vector2(0.6,0.8))
	g.update_enemy(e,0.75,null)
	var end=e.p+e.dir*e.charge
	for i in 40:
		if e.charge<=0: break
		g.update_enemy(e,1.0/60,null)
	check(e.p.distance_to(end)<0.01,"charge stops at marked boundary")
	print("aim checks failed: ",errors)
	quit(1 if errors else 0)
