extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",8-g.free_build.rules.roads[1].size())
	check(g.free_build.roads[1]==8 and g.river_selected,"reverse from reed reaches the river")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.next_spawn=INF
	g.attack_cd=INF
	g.enemies.clear()
	check(f.active and not g.reed.active and not g.shoal.active and g.stage.id==0,"river only")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early archer")

func start():
	setup()
	frames(1)
	var ready=f.index==1 and f.phase=="drift" and f.foe!=null
	check(ready and f.foe.get("river_archer",false) and f.dir==Vector2.LEFT,"right bank fires first")
	check(f.shots==0 and f.blocks==0 and g.lantern.stock==0,"empty boat at launch")
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func point_at(i):
	return f.start.lerp(f.end_pos,f.rules.shots[i]/f.duration)

func follow():
	if not start(): return
	var archer=f.foe
	var hp=archer.hp
	check(f.boat.x==g.hero.x+135 and f.source.x>f.boat.x,"boat starts between hunter and archer")
	for i in 3:
		# Walk with the boat only after it passes the initial position.
		if i>0: frames(17,Vector2.DOWN)
		for j in 120:
			if f.shots>i: break
			g.step(DT)
		check(f.shots==i+1 and f.blocks==i+1 and f.sweep_flash>0,"following the lane catches volley "+str(i+1))
		check(f.covered(g.hero) and g.hp==8 and g.shots.is_empty(),"protected from the instantaneous sweep")
		if i<2:
			check(g.lantern.stock==i+1 and archer.hp==hp,"no automatic release until the third arrow")
	check(f.phase=="open" and g.lantern.stock==0 and archer.hp<hp,"three catches immediately spend the stock on the archer")
	check(g.lantern.releases==1 and g.lantern.returned==3 and g.lantern.owner==g.CROW and g.lantern.partner==g.FOX,"one full-boat counter uses both equipped masks")
	var after=archer.hp
	advance(f.left-DT)
	check(f.phase=="open" and archer.hp==after and f.shots==3 and g.lantern.releases==1,"no repeated counter during the follow-up window")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0 and g.lantern.stock==0,"normal departure without a kill")

func edges():
	if not start(): return
	for sign_y in [-1,1]:
		var rim=Vector2(g.FIELD.position.x,f.boat.y+sign_y*f.rules.cover)
		check(f.covered(rim) and not f.covered(rim+Vector2.DOWN*sign_y),"cover includes the far edge but not the next pixel")
	check(f.covered(f.boat) and not f.covered(f.boat-f.dir),"one pixel toward the shooter is exposed")
	var contact=point_at(0)
	g.hero=contact+Vector2.DOWN*f.rules.cover
	advance(f.until_shot()-DT)
	check(f.shots==0 and is_equal_approx(f.until_shot(),DT),"countdown does not fire early")
	advance(DT)
	check(f.shots==1 and f.blocks==1 and g.lantern.stock==1,"tangent at actual firing time blocks")
	advance(DT*2)
	check(f.flash_boat.is_equal_approx(contact) and f.boat!=f.flash_boat and f.sweep_flash>0,"flash stays on the sampled lane")
	g.hero=point_at(1)-f.dir
	advance(f.until_shot())
	check(g.hp==7 and f.blocks==1 and f.shots==2,"same height in front of boat takes damage")
	g.invul=0
	g.hero=point_at(2)+Vector2.UP*(f.rules.cover+1)
	advance(f.until_shot())
	check(f.phase=="open" and g.hp==6 and f.blocks==1 and g.lantern.stock==1,"outside band stays dangerous and leaves partial stock")
	advance(f.left)
	check(f.foe==null and g.lantern.stock==0,"unused arrows expire with the boat")

func dodge():
	if not start(): return
	g.hero=point_at(0)-f.dir*60
	advance(f.until_shot()-DT)
	g.walking=Vector2.UP
	g.do_dash()
	g.invul=0
	frames(1,Vector2.UP)
	check(f.shots==1 and g.hp==8 and f.blocks==0 and g.lantern.stock==0,"dashing through an exposed sweep grants no arrow")
	g.dash=0
	g.invul=2
	g.hero=point_at(1)-f.dir*60
	advance(f.until_shot())
	check(g.hp==8 and f.blocks==0 and g.lantern.stock==0,"invulnerability alone cannot bank arrows")
	g.hero=point_at(2)+f.dir*40
	advance(f.until_shot())
	check(f.blocks==1 and g.lantern.stock==1,"invulnerable hunter behind the boat still catches")

func corners():
	setup()
	for i in f.rules.events.size():
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.index==i+1 and f.phase=="drift" and f.blocks==0 and f.shots==0,"fresh boat each event")
		check(f.start==g.bound(f.start) and f.end_pos==g.bound(f.end_pos) and f.start.x==f.end_pos.x,"vertical route inside arena")
		check((g.hero.x-f.boat.x)*f.dir.x>0 and (f.source.x-f.boat.x)*f.dir.x<0,"moving cover faces the correct bank")
		# The edge shortens the route. At the corner only the first sweep is covered.
		check(absf(g.hero.y-point_at(0).y)<=f.rules.cover and absf(g.hero.y-point_at(1).y)>f.rules.cover,"first volley remains reachable at a corner")
		g.invul=0
		advance(f.left)
		check(f.phase=="open" and f.shots==3 and f.blocks==1 and g.lantern.stock==1,"one long frame samples three separate firing positions")
		check(f.boat.is_equal_approx(f.end_pos) and f.foe.p==f.source and f.source.y==f.boat.y,"boat and shooter finish level")
		advance(f.left)
	check(f.index==4 and f.phase=="idle" and g.elapsed<30.0,"final boat retires before camp")

func cleanup():
	if not start(): return
	advance(f.until_shot())
	check(g.lantern.stock==1,"first arrow caught from the spawn point")
	g.damage(f.foe,9999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and g.kills==1 and g.lantern.stock==0,"killing the archer cancels remaining sweeps and stock")
	frames(140)
	check(g.hp==8 and g.kills==1 and g.lantern.stock==0,"no posthumous damage or repeat kill")
	if not start(): return
	advance(f.until_shot())
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and f.sweep_flash<=0 and g.lantern.stock==0,"retry discards boat and flash")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	advance(f.until_shot())
	check(f.blocks==1 and g.lantern.stock==1,"retry starts an independent collection")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.sweep_flash<=0 and g.lantern.stock==0,"next act clears the river")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.river
	follow()
	edges()
	dodge()
	corners()
	cleanup()
	print("lantern river failures: ",errors)
	quit(1 if errors else 0)
