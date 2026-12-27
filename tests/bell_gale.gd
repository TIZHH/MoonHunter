extends "res://tests/ferry_play.gd"

var echo

func setup(mixed=false,queen=false):
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	var build=g.free_build
	for i in 4: build.advance()
	g.wave=4
	build.roads[1]=9
	build.roads[2]=9 if mixed else 2
	build.roads[3]=7 if mixed else 2
	build.roads[4]=int(queen)
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.boss.speed=0
	g.boss.pattern=2
	g.boss.cd=0
	check(g.gale_selected and not f.active and not echo.active,"pass recorded without a free-running falcon")

func rounds():
	return g.shots.filter(func(b):return b.t>0 and b.get("gale_event",-1)==f.index)

func wait_for(state):
	for i in 250:
		if f.phase==state: return true
		if g.mode!="fight": break
		g.step(DT)
	check(false,"expected "+state+" got "+f.phase)
	return false

func forecast(v,target):
	var path=g.drift.path(g,f.source,v,echo.rules.blow-echo.rules.second)
	if path.size()!=3: return false
	return Geometry2D.get_closest_point_to_segment(target,path[1],path[2]).distance_to(target)<0.02

func start(hero,keeper):
	setup()
	g.hero=hero
	g.boss.p=keeper
	check(g.bell_roads==[g.GALE] and g.next_bell()==g.GALE,"gale alone fills the third attack")
	g.step(DT)
	check(g.bell_kind==g.GALE and f.active and echo.active and f.phase=="step","keeper begins the echo")
	var before=f.left
	frames(4)
	check(is_equal_approx(before-f.left,4*DT),"only one clock advances the step")
	if not wait_for("warn"): return false
	var ready=f.rays.size()==5 and echo.second_rays.size()==5 and f.shots==0
	check(ready and rounds().is_empty() and f.target==hero,"two locked five-shot forecasts")
	check(g.boss.p.is_equal_approx(f.source) and g.bound(f.source)==f.source and g.hp==8,"safe relocation even from point blank")
	check((f.band.get_center().x-hero.x)*(f.band.get_center().x-f.source.x)<0,"wind lies between keeper and hunter")
	check(f.band.position.x>=g.FIELD.position.x and f.band.end.x<=g.FIELD.end.x,"band fits within the arena")
	check(g.bound(echo.second_target)==echo.second_target and echo.second_target==hero+f.wind*echo.rules.shift,"second fan covers the downstream offset")
	if ready:
		check(forecast(f.rays[2],hero) and forecast(echo.second_rays[2],echo.second_target),"both previews pass through their marks after bending")
	return ready

func clear_state():
	check(not echo.active and not f.active and f.phase=="idle" and g.bell_kind==0,"retire the borrowed gale")
	check(not f.band.has_area() and f.rays.is_empty() and echo.second_rays.is_empty(),"no stale wind or forecast")
	check(g.shots.all(func(b):return not b.has("gale_event")),"all event shots gone")

func volley(hero,keeper):
	if not start(hero,keeper) or not wait_for("blow"): return
	var first=rounds()
	check(first.size()==5 and f.shots==1,"one fan on warning expiry")
	if first.size()!=5: return
	# Keep just the middle shot of each batch to attribute each hit unambiguously.
	var shot=first[2]
	check(shot.p==f.source and shot.v.is_equal_approx(f.rays[2]),"actual first launch matches forecast")
	g.shots.assign([shot])
	for i in 140:
		if f.shots>=2: break
		g.step(DT)
	check(shot.get("gale_bent",-1)==f.index and shot.t<=0 and g.hp==7,"first center shot bends onto its mark")
	var second=rounds()
	check(f.shots==2 and second.size()==5,"second fan arrives once")
	if second.size()!=5: return
	shot=second[2]
	check(shot.p==f.source and shot.v.is_equal_approx(echo.second_rays[2]),"second launch matches the offset forecast")
	g.shots.assign([shot])
	g.hero=echo.second_target
	var hp=g.boss.hp
	if not wait_for("idle"): return
	check(shot.get("gale_bent",-1)>0 and shot.t<=0 and g.hp==6,"second center shot reaches the downstream mark")
	clear_state()
	check(g.boss.hp==hp and hp>0 and g.boss.pattern==3 and g.boss.cd>0,"one pattern with a living keeper and no automatic return")

func sidestep():
	if not start(g.CENTER,Vector2(640,156)): return
	var old=f.index
	var target=echo.second_target
	frames(60,Vector2.UP)
	check(f.target==g.CENTER and echo.second_target==target,"walking during the warning cannot redirect either volley")
	if not wait_for("blow"): return
	var n=roundi(echo.rules.second/DT)
	frames(n-1)
	check(f.shots==1,"second fan does not fire early")
	frames(1)
	check(f.shots==2,"second fan fires on schedule")
	g.projectile(g.FIELD.position+Vector2(90,90),Vector2.DOWN*10)
	var unrelated=g.shots.back()
	if not wait_for("idle"): return
	clear_state()
	check(g.hp==8 and g.invul<=0 and unrelated in g.shots,"walk clear of both fans and preserve unrelated shots")
	g.boss.pattern=5
	g.boss.cd=0
	g.step(DT)
	check(f.phase=="step" and f.index!=old and f.shots==0 and rounds().is_empty(),"repeat echo uses a fresh event")

func rotation():
	setup(true)
	check(g.bell_roads==[g.GALE,g.ALLEY,g.WELL],"gale leads the ordered route")
	g.step(DT)
	check(g.bell_kind==g.GALE and g.next_bell()==g.ALLEY,"next echo advances to the alley")
	setup(true,true)
	g.step(DT)
	check(g.bell_roads.is_empty() and g.bell_kind==0 and not echo.active and not f.active,"queen excludes the pass")

func cleanup():
	for outcome in ["restart","keeper","hunter"]:
		if not start(g.CENTER,Vector2(640,156)) or not wait_for("blow"): return
		frames(12)
		check(rounds().size()==5,"airborne volley before cleanup")
		var keeper=g.boss
		var hp=keeper.hp
		if outcome=="restart":
			g.start_wave()
			check(keeper.hp==hp and g.bell_index==0 and g.next_bell()==g.GALE,"retry resets queue without killing prior keeper")
		elif outcome=="keeper":
			g.damage(keeper,hp+1,false,g.CROW)
			g.step(DT)
			check(g.win and g.kills==1,"one lethal interruption")
		else:
			g.hp=1
			frames(100)
			check(g.mode=="free_result" and not g.win and g.hp==0,"lethal gust ends the hunt")
		clear_state()

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.gale
	echo=g.bell_gale
	rotation()
	volley(g.CENTER,g.CENTER+Vector2.RIGHT*20)
	volley(g.FIELD.position,g.FIELD.end-Vector2(50,50))
	volley(g.FIELD.end,g.FIELD.position+Vector2(50,50))
	sidestep()
	cleanup()
	print("bell gale failures: ",errors)
	quit(1 if errors else 0)
