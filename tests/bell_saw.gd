extends "res://tests/ferry_play.gd"

var echo
var counter

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[0]=8 if mixed else 0
	build.roads[1]=9 if mixed else 3
	build.roads[2]=9 if mixed else 2
	build.roads[3]=10
	build.roads[4]=int(queen)
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	g.boss.speed=0
	g.boss.cd=0
	g.boss.pattern=2
	check(g.saw_selected and not f.active and not echo.active,"route recorded without a roaming sawyer")

func rotation():
	setup(true)
	check(g.bell_roads==[g.TOMB,g.GALE,g.ALLEY,g.SAW],"saw follows all earlier echoes")
	g.bell_index=3
	g.boss.pattern=11
	g.step(DT)
	check(g.bell_kind==g.SAW and g.next_bell()==g.TOMB,"last echo wraps to the first act")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not echo.active and not f.active,"queen ignores saw hall")

func wait_for(state):
	for i in 270:
		if f.phase==state: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func enter():
	g.hero=g.CENTER
	g.boss.p=g.hero+Vector2.RIGHT*20
	g.step(DT)
	check(g.bell_roads==[g.SAW] and g.bell_kind==g.SAW and f.phase=="step","third attack borrows the blade")
	check(f.active and f.echo and echo.active and is_same(f.foe,g.boss) and not g.boss.has("sawyer"),"borrow keeper without ordinary enemy tag")
	var before=f.left
	frames(4)
	check(is_equal_approx(before-f.left,4*DT),"step advances only once per frame")
	if not wait_for("warn"): return false
	check(g.hp==8 and g.boss.p==f.start,"point-blank relocation is safe")
	g.hero=g.CENTER+Vector2.LEFT*300
	return wait_for("stick")

func clear_state():
	check(not echo.active and not f.active and not f.echo and f.phase=="idle" and f.foe==null and g.bell_kind==0,"keeper safely detached")
	check(not echo.broken and not echo.fired and echo.rays.is_empty() and counter.owner==-1,"no stale volley or capture")

func arrow():
	var direction=f.start.direction_to(f.wall)
	var from=f.p-direction*95
	g.attack(g.CROW,from,direction,0,1.0,-1,false,true)
	var shot=g.shots.pop_back()
	check(shot.volley.get("saw_index",-1)==f.index,"manual shot carries its saw event")
	return shot

func miss_then_capture():
	setup()
	if not enter(): return
	var hp=g.boss.hp
	var index=f.index
	var stale=arrow()
	if not wait_for("back"): return
	check(g.boss.p==f.goal and f.goal.x!=f.start.x and f.p==f.wall,"recall follows the sidestep")
	if not wait_for("volley"): return
	var forecast=echo.rays.duplicate()
	check(not echo.fired and not echo.broken and forecast.size()==echo.rules.count and g.shots.is_empty(),"miss previews one fan")
	# Keep the forecast fixed, including when the player hugs an edge.
	var saved=g.hero
	for corner in [g.FIELD.position,g.FIELD.end,Vector2(g.FIELD.end.x,g.FIELD.position.y),f.goal]:
		g.hero=corner
		var gap=echo.nearest_gap(g)
		check(gap!=null and g.FIELD.grow(-g.PLAYER_RADIUS).has_point(gap),"gap inside wall")
		if gap==null: continue
		for ray in forecast:
			var foot=Geometry2D.get_closest_point_to_segment(gap,f.goal,f.goal+ray*6)
			check(foot.distance_to(gap)>g.SHOT_HIT_RADIUS,"gap clears the entire fan")
	g.hero=saved
	frames(floori(f.left/DT)-1)
	check(f.phase=="volley" and g.shots.is_empty(),"no premature shot")
	if not wait_for("rest"): return
	var rounds=g.shots.filter(func(b):return b.get("saw_event",-1)==index)
	check(echo.fired and rounds.size()==forecast.size(),"whole fan fires at once")
	for i in mini(rounds.size(),forecast.size()):
		check(rounds[i].v.is_equal_approx(forecast[i]) and rounds[i].mask==-1,"launched velocity matches warning")
	if not wait_for("idle"): return
	clear_state()
	check(g.boss.hp==hp and g.boss.pattern==3 and g.boss.cd>0 and g.hp==8,"miss advances one pattern without free damage")
	check(g.boss.contact_after>g.elapsed and g.shots.any(func(b):return b.get("saw_event",-1)==index),"keeper detaches safely while the volley keeps travelling")
	g.shots.clear()
	g.boss.pattern=5
	g.boss.cd=0
	if not enter(): return
	check(f.index>index,"repeated attack gets a fresh identifier")
	# Put both volleys on the very same trajectory. Only their event tags differ.
	var fresh=arrow()
	stale.p=fresh.p
	stale.v=fresh.v
	g.shots.append(stale)
	g.update_shots(95/stale.v.length())
	check(f.phase=="stick" and counter.owner==-1,"expired shot crosses without claiming")
	g.shots.assign([fresh])
	g.update_shots(95/fresh.v.length())
	check(f.phase=="returning" and counter.owner==g.CROW and counter.partner==g.FOX,"fresh arrow captures the same blade")
	g.shots.clear()
	if not wait_for("rest"): return
	var expected=hp-(counter.rules.damage+counter.rules.direct)*g.power-counter.rules.slash*g.other_power
	check(echo.broken and not echo.fired and g.boss.weak>0 and is_equal_approx(g.boss.hp,expected),"one return hit, one fox slash and weakness")
	check(not echo.break_guard(g),"cannot break a second time")
	if not wait_for("idle"): return
	clear_state()
	check(g.shots.is_empty() and g.boss.pattern==6 and is_equal_approx(g.boss.hp,expected),"broken guard cancels volley without repeat damage")

func interruptions():
	for outcome in ["retry","title","late_title","keeper","hunter"]:
		setup()
		if not enter(): return
		var keeper=g.boss
		var hp=keeper.hp
		match outcome:
			"retry":
				g.start_wave()
				check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.SAW,"retry resets queue without killing borrowed keeper")
			"title","late_title":
				if outcome=="late_title":
					if not wait_for("rest") or not wait_for("idle"): return
					check(not g.shots.is_empty(),"fan remains in flight after recovery")
				key(KEY_ESCAPE)
				key(KEY_T)
				check(g.mode=="title" and keeper.hp==hp and g.shots.is_empty(),"title safely retires active saw and leftover fan")
			"keeper":
				if not wait_for("rest"): return
				check(echo.fired and g.shots.size()==echo.rules.count,"interrupt a fired volley")
				g.damage(keeper,hp+1,false,g.CROW)
				g.step(DT)
				check(g.win and g.kills==1 and g.shots.is_empty(),"keeper death retires the volley and credits one kill")
			"hunter":
				g.hp=1
				g.hero=f.wall.lerp(f.goal,0.5)
				frames(185)
				check(g.mode=="free_result" and g.hp==0 and not g.win and keeper.hp==hp,"lethal recall leaves keeper alive")
		clear_state()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.saw
	echo=g.bell_saw
	counter=g.saw_counter
	rotation()
	miss_then_capture()
	interruptions()
	print("bell saw failures: ",errors)
	quit(1 if errors else 0)
