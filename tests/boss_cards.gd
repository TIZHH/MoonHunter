extends SceneTree
var g
var errors=0

func check(ok,label):
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func setup(mask,card,strong):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt()
	g.wave=4
	g.road_flags=0 # Original ring ignores the bait. Echo targeting has separate checks.
	g.start_wave()
	g.collection=[card,g.BAIT]
	g.awake=0 if strong else -1
	g.boss.p=g.hero+Vector2(100,0)
	g.cast_card()
	return g.boss

func _initialize():
	call_deferred("run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for m in 4:
		for c in 8:
			for plus in [false,true]:
				var e=setup(m,c,plus)
				g.update_zones(0.01)
				check(g.current()==m and g.slot==1,"mask and card committed")
				match c:
					g.WIND:
						check(e.weak>0 and e.p==g.hero+Vector2(100,0),"wind weakens without moving boss")
						var hp=e.hp
						g.damage(e,40)
						check(is_equal_approx(hp-e.hp,50),"weakness multiplier")
					g.THROW: check(e.hp<e.maxhp,"remote entry hits")
					g.ECHO: check(g.delayed.size()==(2 if plus else 1),"echo count")
					g.SHADE: check(g.zones[0].mask==(m+1)%4 and g.zones[0].follow==plus,"shade")
					g.FIRE,g.ICE:
						check(g.buff==c and e.hp==e.maxhp and e.burn==0 and e.frost==0 and e.ice<=0,"weapon armed without damage")
						g.borrowed.left=0 # Isolate the weapon element from borrowed shatter.
						if c==g.ICE and plus and m==g.CROW: g.chill(e,2)
						g.attack(m,g.hero,Vector2.RIGHT,0,1.0,g.buff,g.buff_plus,false)
						for i in 30: g.update_shots(1.0/60)
						if c==g.FIRE:
							check(e.burn>0,"weapon ignites")
							continue
						if plus and m==g.CROW:
							check(e.immune>0 and e.ice<=0 and is_equal_approx(e.maxhp-e.hp,(g.weapon(m).damage+17)*g.power),"awakened crow freezes and shatters")
						else: check(e.frost>0 or e.ice>0,"weapon chills")
					g.BAIT: check(g.zones[0].k=="bait" and g.delayed.size()==int(plus),"decoy and aftercast")
					g.FUSE:
						check(e.mark>0 and e.stored==0 and e.hp==e.maxhp,"fuse starts empty")
						g.damage(e,20)
						var hp=e.hp
						var direct=e.stored
						g.damage(e,10,false)
						check(direct>0 and e.stored==direct,"only direct damage primes fuse")
						g.explode(e)
						check(is_equal_approx(hp-e.hp-10,direct*(0.45 if plus else 0.3)),"solo explosion")
	var fooled=[]
	for pattern in 3:
		var e=setup(g.FOX,g.BAIT,false)
		var decoy=g.zones[0].p
		e.pattern=pattern
		e.cd=0
		g.hero=e.p+Vector2.DOWN*200
		g.update_enemy(e,0.02,decoy)
		fooled.append(e.dir==Vector2.LEFT)
		check(e.lured==(pattern!=2),"locked target matches telegraph")
		var saved=e.dir
		var rays=e.rays.duplicate()
		g.update_enemy(e,0.12,null)
		check(saved==e.dir and rays==e.rays,"expiration cannot redirect a telegraph")
		g.update_enemy(e,0.64,null)
		if pattern==0: check(e.charge>0 and e.dir==Vector2.LEFT,"charge follows decoy after expiration")
		else: check(g.shots.size()==rays.size(),"volley and ring keep their ray counts")
		e=setup(g.FOX,g.BAIT,false)
		e.pattern=pattern
		g.start_warning(e,Vector2.DOWN)
		g.update_enemy(e,0.12,g.hero)
		check(not e.lured and e.dir==Vector2.DOWN,"late decoy cannot bend active warning")
	check(fooled==[true,true,false],"only charge and volley take the bait")
	print("decoy draws charge / volley / ring: ",fooled)
	print("boss card checks failed: ",errors)
	quit(1 if errors else 0)
