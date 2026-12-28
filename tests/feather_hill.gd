extends "res://tests/ferry_play.gd"

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func setup():
	g.new_hunt()
	g.camp_action("free_road",10-g.free_build.rules.roads[0].size())
	check(g.plumes_selected and g.free_build.roads[0]==10 and g.free_road_name()=="落羽坡","reverse route from glade")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.invul=0
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.eclipse.active and not g.glade.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare opening on the hill")
	check(f.phase=="idle" and f.index==0 and f.foe==null,"no early sweep")

func start():
	setup()
	frames(1)
	var ready=f.phase=="warn" and f.foe!=null and f.spots.size()==3
	check(ready and f.index==1 and f.dir.y==0 and absf(f.dir.x)==1,"one horizontal volley telegraphed")
	if not ready: return false
	g.enemies.assign([f.foe])
	check(f.spots[1]-f.spots[0]==Vector2.DOWN*f.rules.spacing and f.spots[2]-f.spots[1]==Vector2.DOWN*f.rules.spacing,"first sweep starts at top")
	return true

func launches():
	if not start(): return
	g.hero=f.spots[0]+f.dir*110
	advance(f.left)
	check(f.phase=="sweep" and not f.launched.has(true) and not f.claim(0),"feathers lock before launch")
	advance(f.duration*0.3)
	check(f.launched==[true,false,false] and (f.heads[0]-f.spots[0]).dot(f.dir)>0,"only the upper feather flies first")
	advance(f.duration*0.4)
	check(f.launched==[true,true,false] and f.hit and f.hits==1 and g.hp==7,"crossing between samples hits once")
	g.hero=f.spots[2]+f.dir*130
	g.invul=0
	advance(f.left)
	check(f.phase=="rest" and f.launched==[true,true,true] and not f.spent[2],"last feather still airborne during rest")
	advance(0.6)
	check(f.spent[2] and g.hp==7 and f.hits==1,"third lane cannot repeat the hit after immunity ends")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and f.spots.is_empty() and g.kills==0,"no credit for normal retreat")

func edge(extra):
	if not start(): return
	g.hero=f.spots[0]+f.dir*100+Vector2.DOWN*(f.rules.radius+g.PLAYER_RADIUS+extra)
	advance(f.left)
	advance(f.left)
	var hits=int(extra==0)
	check(f.hits==hits and g.hp==8-hits,"swept tangent counts and one pixel beyond misses")

func safe_lane():
	if not start(): return
	g.hero=f.spots[1]+f.dir*120
	check(not f.claim(-1) and not f.claim(3),"only the three telegraphed slots are valid")
	check(f.claim(1) and not f.claim(1) and f.taken==[false,true,false],"one claim per slot")
	advance(f.left)
	advance(f.duration*0.65)
	check(f.spent[1] and f.launched[1] and not f.claim(2),"stolen center feather cannot travel across the safe lane")
	advance(f.left)
	advance(0.6)
	check(g.hp==8 and not f.hit and f.hits==0,"both adjacent feathers miss the claimed lane")

func dash():
	if not start(): return
	g.hero=f.spots[1]+f.dir*124
	advance(f.left)
	advance(f.duration*0.5)
	g.walking=-f.dir
	g.do_dash()
	g.invul=0
	frames(8)
	check((g.hero-f.heads[1]).dot(f.dir)<0 and g.dash>0 and g.hp==8,"dash passes the feather without invulnerability")
	frames(36)
	check(g.hp==8 and f.hits==0,"no delayed hit after crossing")

func corners():
	setup()
	var room=g.FIELD.grow(-f.rules.foe_radius)
	for i in f.rules.events.size():
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-DT
		advance(DT)
		if f.phase!="warn":
			check(false,"missing corner warning "+str(i))
			return
		var axis=Vector2.DOWN if i%2==0 else Vector2.UP
		check(f.index==i+1 and f.spots[2]-f.spots[0]==axis*2*f.rules.spacing,"sweep reverses on alternate waves")
		for point in [f.start,f.goal]:
			check(point==point.clamp(room.position,room.end),"hawk remains on the field")
		for j in 3:
			var end=f.endpoint(g,j)
			check(end==g.bound(end) and (end-f.spots[j]).dot(f.dir)>0,"corner shots end at the field boundary")
		for state in ["sweep","rest","idle"]:
			advance(f.left)
			check(f.phase==state,"corner wave reaches "+state)
		g.enemies.clear()
	check(g.hp==8 and g.elapsed<30,"all four waves leave room outside the feather rows")

func cleanup():
	for during_sweep in [false,true]:
		if not start(): return
		if during_sweep:
			advance(f.left)
			advance(f.duration*0.3)
		g.damage(f.foe,f.foe.hp+1,false,g.CROW)
		check(f.phase=="idle" and f.foe==null and f.spots.is_empty() and f.heads.is_empty() and g.kills==1,"kill cancels warning or airborne volley")
		advance(1.0)
		check(g.hp==8 and not f.claim(1),"no orphan feather")
	if not start(): return
	advance(f.left)
	advance(f.duration*0.3)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.hits==0 and f.foe==null and f.heads.is_empty(),"restart clears moving feathers")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	check(f.phase=="warn" and f.index==1 and not f.taken.has(true),"fresh warning on retry")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.foe==null and f.spots.is_empty(),"camp removes the flock")
	g.launch_wave()
	check(g.wave==1 and not f.active and f.index==0 and not f.claim(0),"no feathers in next act")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.plumes
	launches()
	edge(0)
	edge(1)
	safe_lane()
	dash()
	corners()
	cleanup()
	print("feather hill failures: ",errors)
	quit(1 if errors else 0)
