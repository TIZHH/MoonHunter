extends "res://tests/ferry_play.gd"

func setup(mask):
	g.new_hunt()
	g.pair=[mask,g.FOX]
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",9-g.free_build.rules.roads[1].size())
	check(g.free_build.roads[1]==9 and g.gale_selected,"reverse from reed reaches the pass")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.river.active and not g.reed.active and f.phase=="idle" and f.index==0,"pass alone, no early gust")

func start(mask):
	setup(mask)
	frames(1)
	var ready=f.index==1 and f.phase=="warn" and f.rays.size()==5
	check(ready and f.shots==0 and f.wind==Vector2.DOWN and f.target==g.hero,"five locked paths before the first volley")
	g.enemies.clear()
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func rounds():
	return g.shots.filter(func(b):return b.t>0 and b.get("gale_event",-1)==f.index)

func travel(n):
	for i in n: g.update_shots(DT)

func warning():
	if not start(g.CROW): return
	var origin=g.hero+Vector2.UP*110
	var velocity=Vector2.RIGHT*300
	var preview=g.drift.path(g,origin,velocity,0.5)
	var sight=g.drift.sight(g,origin,velocity,0.5)
	check(preview.size()==3 and preview[-1].y>origin.y,"warning shows upcoming deflection")
	g.projectile(origin,velocity)
	var shot=g.shots.back()
	travel(30)
	check(shot.p.is_equal_approx(origin+velocity*0.5) and shot.p.is_equal_approx(sight[-1]) and shot.v==velocity and not shot.has("gale_bent"),"shot finishing before wind matches straight sight")
	g.shots.clear()
	var mark=f.target
	g.hero+=Vector2.LEFT*95
	advance(f.left-DT)
	check(f.target==mark and f.phase=="warn" and rounds().is_empty(),"walking does not move the telegraph")
	advance(f.left)
	check(f.phase=="blow" and f.shots==1 and rounds().size()==5,"first fan on warning expiry")
	advance(f.rules.second-DT)
	check(f.shots==1,"second fan not early")
	advance(DT)
	check(f.shots==2 and rounds().size()==10,"second five-shot fan at its own deadline")
	g.projectile(g.CENTER,velocity)
	var unrelated=g.shots.back()
	advance(f.left)
	check(f.phase=="idle" and not f.band.has_area() and rounds().is_empty() and g.shots==[unrelated],"retire only this fan and its wind")

func crossing():
	if not start(g.CROW): return
	advance(f.left)
	g.shots.clear()
	var point=Vector2(f.band.position.x,g.hero.y-120)
	var velocity=Vector2.RIGHT*300
	var origin=point-Vector2.RIGHT*48
	check(f.entry(origin,point)==1 and f.entry(point,origin)==0,"touching either end of the segment counts")
	check(f.entry(origin,point-Vector2.RIGHT)==INF,"one pixel short of the edge is safe")
	check(f.entry(f.band.end,f.band.end)==0,"the far corner is included")
	var preview=g.drift.path(g,origin,velocity,0.5)
	check(preview.size()==3 and preview[1].is_equal_approx(point),"route turns at the near face of the band")
	g.projectile(origin,velocity)
	var b=g.shots.back()
	travel(9)
	check(b.v==velocity and not b.has("gale_bent"),"upstream projectile has not bent")
	travel(1)
	var bent=(velocity.normalized()+f.wind*f.rules.bend).normalized()*velocity.length()
	check(b.get("gale_bent",-1)==f.index and b.v.is_equal_approx(bent),"first crossing bends once without a speed change")
	var remaining=g.drift.path(g,b.p,b.v,20*DT,true)
	travel(20)
	check(b.v.is_equal_approx(bent) and b.p.distance_to(preview[-1])<0.01,"actual flight follows the forecast after crossing")
	check(b.p.distance_to(remaining[-1])<0.01,"already bent projectile has no second kink")
	var side=Vector2.UP*120
	g.projectile(origin,side)
	var bypass=g.shots.back()
	travel(12)
	check(bypass.v==side and not bypass.has("gale_bent") and bypass.p==origin+side*12*DT,"parallel shot outside band stays straight")

func friendly(mask,reverse):
	if not start(mask): return
	advance(f.left)
	g.shots.clear()
	if reverse:
		check(f.reverse(g) and f.phase=="reverse","wind reverses during active weather")
	g.hero.y-=125
	g.attack(mask,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	var projectiles=g.shots.duplicate()
	check(projectiles.size()==int(g.weapon(mask).count),"real primary volley")
	var paths=[]
	for b in projectiles: paths.append(g.drift.path(g,b.p,b.v,15*DT))
	travel(15)
	for i in projectiles.size():
		var b=projectiles[i]
		check(b.get("gale_bent",-1)==f.index and b.p.distance_to(paths[i][-1])<0.01,"each pellet matches its own forecast")
		check(b.v.y<0 if reverse else b.v.y>0,"forward and reversed gusts have opposite signs")
	if reverse:
		advance(f.left)
		check(f.phase=="idle" and f.shots==1 and rounds().is_empty(),"reversal suppresses the second fan")

func threat():
	if not start(g.CROW): return
	advance(f.left)
	var fan=rounds()
	if fan.size()!=5:
		check(false,"opening volley missing")
		return
	var middle=fan[2]
	g.shots.assign([middle])
	frames(85)
	check(middle.get("gale_bent",-1)==f.index and middle.t<=0 and g.hp==7,"center shot reaches a stationary hunter after bending")

func corners():
	setup(g.CROW)
	var low=g.FIELD.position
	var high=g.FIELD.end
	var points=[low,Vector2(high.x,low.y),high,Vector2(low.x,high.y)]
	for i in points.size():
		g.hero=points[i]
		g.elapsed=f.rules.events[i]-0.5*DT
		advance(DT)
		check(f.index==i+1 and f.phase=="warn" and f.shots==0,"fresh event at each corner")
		check(f.source==g.bound(f.source) and f.band.position.x>=low.x and f.band.end.x<=high.x,"falcon and wind band remain in bounds")
		check((f.band.get_center().x-g.hero.x)*(f.band.get_center().x-f.source.x)<0,"band separates falcon from hunter")
		check(f.wind==(Vector2.DOWN if i<2 else Vector2.UP),"wind points into the arena")
		advance(f.left)
		advance(f.left)
		check(f.phase=="idle" and rounds().is_empty(),"corner event retires")

func cleanup():
	if not start(g.CROW): return
	advance(f.left)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.rays.is_empty() and g.shots.is_empty(),"retry clears trajectories and shots")
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	advance(f.left)
	check(f.index==1 and f.shots==1 and rounds().size()==5,"retry opens with a fresh volley")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and not f.band.has_area() and f.rays.is_empty() and g.shots.is_empty(),"act three clears the gust")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.gale
	warning()
	crossing()
	friendly(g.CROW,false)
	friendly(g.WOLF,true)
	threat()
	corners()
	cleanup()
	print("gale pass failures: ",errors)
	quit(1 if errors else 0)
