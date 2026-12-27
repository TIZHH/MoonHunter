extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if ok: return
	errors+=1
	printerr("FAIL ",message)

func setup(mask):
	g.pair=[mask,(mask+1)%4]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	g.wave=4
	g.bell_enabled=true
	g.road_flags=g.Outpost.FLAG
	g.start_wave()
	g.boss.pattern=2
	g.start_warning(g.boss,Vector2.DOWN)
	var post=g.bell_post
	check(post.active and post.phase=="open" and g.boss.windup==post.windup,"third attack opens post")
	return post

func sites():
	var post=setup(g.CROW)
	var state=g.encounter_rng.state
	for x in 5:
		for y in 3:
			g.hero=g.FIELD.position+g.FIELD.size*Vector2(x/4.0,y/2.0)
			g.boss.p=g.hero.lerp(g.CENTER,0.38)
			post.begin(g)
			var distance=post.p.distance_to(g.hero)
			check(g.FIELD.encloses(Rect2(post.p-Vector2.ONE*post.radius,Vector2.ONE*post.radius*2)),"whole ring in bounds")
			check(distance>post.radius and distance-post.radius<=g.hunter.walk_speed*(post.rules.window-post.rules.capture),"reachable on foot")
			check(post.p.distance_to(g.boss.p)>=post.rules.clearance,"away from boss")
	check(g.encounter_rng.state==state,"no random site rolls")

func held(mask):
	var post=setup(mask)
	var rule=g.post_shot.rules[mask]
	var original=g.boss.hp
	var start=g.hero
	var axis=post.p.direction_to(g.boss.p)
	# Fill the line ahead of the Keeper. The closer targets cannot displace
	# the reserved hit, and the total damage budget must not grow.
	for i in int(rule.limit)+1:
		var e=g.spawn(0,post.p+axis*(35+25*i))
		e.hp=500
	g.borrowed.left=2
	g.borrowed.armed=true
	g.borrowed.source=g.pair[1]
	var gift=g.borrowed
	g.hero=post.p
	var bait=g.zone("bait",post.p,2)
	bait.caught=0
	g.tick_bell(g.boss,0.2)
	check(is_equal_approx(post.progress,0.2/post.rules.capture),"hero and decoy do not double progress")
	g.hero=start
	bait.p=start
	g.tick_bell(g.boss,0.3)
	check(not post.occupied and is_equal_approx(post.progress,0.2/post.rules.capture),"progress retained")
	bait.p=post.p
	g.tick_bell(g.boss,post.rules.capture-0.2)
	check(post.phase=="held" and post.owner==mask and post.fired==1,"decoy completes capture")
	check(g.boss.windup==0 and g.boss.pattern==3 and g.boss.charge==0,"interrupt exactly once")
	var damage=rule.damage*g.power
	check(is_equal_approx(original-g.boss.hp,damage) and g.dealt[mask]<=damage*rule.limit+0.001,"priority within cap "+rule.name)
	g.switch_mask()
	g.boss.p+=Vector2(120,0)
	g.tick_bell(g.boss,post.rules.interval)
	check(post.fired==2 and post.aim.is_equal_approx(post.p.direction_to(g.boss.p)),"second shot tracks Keeper")
	check(is_equal_approx(original-g.boss.hp,2*damage) and g.dealt[g.current()]==0,"owner retained "+rule.name)
	check(gift.armed and gift.left==2 and g.bond.count==0,"no borrowed or weapon procs")
	g.tick_bell(g.boss,post.rules.support)
	check(not post.active and g.bell_kind==0 and g.boss.pattern==3 and g.shots.is_empty(),"no extra hostile volley")

func hostile():
	var post=setup(g.FOX)
	g.tick_bell(g.boss,post.rules.window-0.2)
	var bait=g.zone("bait",post.p+Vector2.RIGHT*150,2)
	bait.caught=0
	g.tick_bell(g.boss,0.2)
	check(post.phase=="hostile" and post.aim==Vector2.RIGHT and g.shots.is_empty(),"telegraph before attack")
	var rays=post.dirs.duplicate()
	bait.p=post.p+Vector2.DOWN*120
	g.hero=post.p
	g.tick_bell(g.boss,post.warning)
	check(g.boss.pattern==3 and g.bell_kind==0 and post.phase=="idle","hostile resolved once")
	check(g.shots.size()==post.rules.spread.size() and g.shots.size()==rays.size(),"one fan")
	for i in mini(g.shots.size(),rays.size()):
		check(g.shots[i].outpost_arrow and g.shots[i].v.is_equal_approx(rays[i]*post.rules.speed),"locked ray")
	post.tick(g,1.0)
	check(g.shots.size()==rays.size(),"no second volley")
	post.begin(g)
	g.boss.hp=0
	post.tick(g,post.windup)
	check(not post.active and post.dirs.is_empty() and post.hint.is_empty() and g.shots.size()==rays.size(),"cancel on death")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=16
	sites()
	for mask in 4: held(mask)
	hostile()
	print("bell post failures: ",errors)
	quit(1 if errors else 0)
