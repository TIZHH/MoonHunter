extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.camp_action("free_road",7-g.free_build.rules.roads[0].size())
	check(g.free_build.roads[0]==7 and g.resin_selected,"reverse from glade reaches the resin slope")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	check(f.active and not g.glade.active and not g.mist.active,"only the slope is enabled")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.index==0 and f.slow(g)==1,"no resin before the first warning")

func start():
	setup()
	frames(1)
	var ready=f.phase=="warn" and f.index==1
	check(ready and f.a.x>f.b.x and f.a.y<f.b.y and f.p==f.a,"first beetle approaches diagonally")
	g.enemies.clear()
	return ready

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func path():
	if not start(): return
	var a=f.a
	var b=f.b
	var middle=a.lerp(b,0.5)
	check(middle.is_equal_approx(g.hero) and not f.turn(g),"warning crosses the hunter but cannot be interrupted")
	g.hero=a
	advance(f.left-DT)
	check(f.phase=="warn" and f.slow(g)==1 and g.hp==8,"warning is harmless even at the beetle")
	g.hero=middle+Vector2.UP*120
	advance(f.left)
	check(f.phase=="pour" and f.a==a and f.b==b,"moving during warning does not redirect the path")
	advance(f.left*0.5)
	check(f.p.is_equal_approx(middle) and g.hp==8,"sidestep avoids contact")
	g.hero=middle.lerp(b,0.5)
	check(f.slow(g)==1,"unpainted half is still clear")
	g.hero=a.lerp(middle,0.5)
	check(f.slow(g)==f.rules.slow,"painted half slows immediately")
	advance(f.left)
	check(f.phase=="settle" and f.p==b,"finished trail remains")
	g.hero=a+Vector2.RIGHT*f.rules.width
	check(f.slow(g)==f.rules.slow,"rounded start includes the rim")
	g.hero.x+=1
	check(f.slow(g)==1,"one pixel outside the cap is clear")
	g.hero=middle
	frames(1,Vector2.RIGHT)
	var distance=g.hunter.walk_speed*g.free_build.speed()*DT
	check(absf(middle.distance_to(g.hero)-distance*f.rules.slow)<0.001,"actual movement uses the slow multiplier")
	advance(f.left)
	check(f.phase=="idle" and f.slow(g)==1 and not f.turn(g),"expired trail is inert")
	var old=g.hero
	frames(1,Vector2.RIGHT)
	check(absf(old.distance_to(g.hero)-distance)<0.001,"walk speed restored after expiry")

func collision(offset):
	if not start(): return
	var side=f.a.direction_to(f.b).orthogonal()
	g.hero=f.a.lerp(f.b,0.5)+side*offset
	advance(f.left)
	if offset==0:
		# Remove the normal cooldown to ensure only this beetle suppresses repeats.
		for i in 180:
			if f.phase!="pour": break
			g.invul=0
			advance(DT)
	else:
		advance(f.left)
	var expected=1 if offset<=f.rules.radius+g.PLAYER_RADIUS else 0
	check(f.phase=="settle" and f.hits==expected and g.hp==8-expected,"one swept hit inside the body, none beyond")
	g.hero=f.b
	g.invul=0
	advance(DT)
	check(g.hp==8-expected,"parked beetle cannot hit again")

func dash():
	if not start(): return
	advance(f.left)
	advance(f.left*0.43)
	var old=g.hero
	var dir=f.b.direction_to(f.a)
	g.walking=dir
	g.do_dash()
	g.invul=0
	frames(6,dir)
	check((g.hero-f.p).dot(dir)>0 and f.hits==0 and g.hp==8,"dash crosses the moving beetle without invulnerability")
	check(absf(old.distance_to(g.hero)-6*g.hunter.dash_speed*DT)<0.002 and f.slow(g)==1,"full dash speed through resin")
	frames(5)
	check(g.dash<=0 and f.slow(g)==f.rules.slow and g.hp==8,"landing back on the trail restores slow")

func corners():
	setup()
	var low=g.FIELD.position
	var high=g.FIELD.end
	var corners_of_field=[low,Vector2(high.x,low.y),high,Vector2(low.x,high.y)]
	var room=g.FIELD.grow(-f.rules.radius)
	for i in corners_of_field.size():
		g.hero=corners_of_field[i]
		g.elapsed=f.rules.events[i]-0.5*DT
		advance(DT)
		check(f.phase=="warn" and f.index==i+1 and f.hits==0,"one clean warning per event")
		for point in [f.a,f.b]:
			check(point==point.clamp(room.position,room.end),"whole beetle fits inside arena")
		check(f.a.distance_to(f.b)>=Vector2(f.rules.run,f.rules.rise).length(),"corner path retains a full approach")
		advance(f.left)
		advance(f.left)
		check(f.phase=="settle" and f.hits==0 and g.hp==8 and f.slow(g)==1,"standing in the exact corner is safe")
		advance(f.left)
	check(f.phase=="idle" and f.index==4 and g.elapsed<30,"four natural waves finish before camp")

func interrupt():
	if not start(): return
	advance(f.left)
	check(f.turn(g) and f.phase=="turned" and f.a.distance_to(f.p)>=f.rules.min_length,"earliest interrupt creates a usable segment")
	check(f.left==f.rules.turned,"first event grants the full conversion window")
	var tip=f.p
	g.hero=tip
	advance(DT)
	var remaining=f.left
	check(f.slow(g)==1 and g.hp==8 and not f.turn(g) and f.left==remaining,"safe segment cannot be refreshed")
	advance(f.left-DT)
	check(f.phase=="turned" and f.p==tip and f.hits==0,"interrupted beetle stays stopped")
	advance(f.left)
	check(f.phase=="idle" and f.slow(g)==1,"turned segment expires")
	g.elapsed=f.rules.events[1]-0.5*DT
	advance(DT)
	g.hero=g.FIELD.position
	advance(f.left)
	advance(f.left)
	advance(f.left-DT)
	check(f.turn(g) and f.phase=="turned" and f.p==f.b,"last settled frame remains interruptible")
	var deadline=f.rules.events[2]
	advance(f.left)
	check(f.phase=="idle" and g.elapsed<=deadline,"late interrupt leaves time for next warning")
	advance(deadline-g.elapsed+DT*0.5)
	check(f.index==3 and f.phase=="warn" and f.hits==0,"next event starts on schedule")

func cleanup():
	if not start(): return
	advance(f.left)
	advance(f.left*0.5)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.hits==0 and f.slow(g)==1,"retry discards a moving beetle")
	g.elapsed=f.rules.events[0]-0.5*DT
	advance(DT)
	advance(f.left)
	check(f.turn(g),"retry allows a new interrupt")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.index==0 and not f.turn(g) and f.slow(g)==1,"act two clears turned resin")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.resin
	path()
	collision(0)
	collision(f.rules.radius+g.PLAYER_RADIUS)
	collision(f.rules.radius+g.PLAYER_RADIUS+1)
	dash()
	corners()
	interrupt()
	cleanup()
	print("resin slope failures: ",errors)
	quit(1 if errors else 0)
