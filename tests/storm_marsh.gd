extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	g.camp_action("free_road",10-g.free_build.rules.roads[1].size())
	check(g.marsh_selected and g.free_build.roads[1]==10 and g.free_road_name()=="雷雨泽","reverse from reeds reaches storm marsh")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and not g.gale.active and not g.reed.active and g.stage.id==0,"only the marsh runs")
	check(f.index==0 and f.phase=="idle" and f.foe==null,"no early eel")

# Isolate the discharge from escort movement and ordinary contact damage.
func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func start():
	setup()
	frames(1)
	check(f.index==1 and f.phase=="rise" and f.foe==null and f.p==g.CENTER+Vector2.RIGHT*f.rules.offset,"first puddle rises to the right")
	check(not f.launch(g,g.hero),"cannot throw before charge")
	var center=f.p
	advance(f.left)
	var ready=f.phase=="charge" and f.foe!=null
	check(ready and f.foe.has("eel") and f.foe.p==center and f.p==center,"live eel at the warned point")
	if ready: g.enemies.assign([f.foe])
	check(not f.friendly and not f.frozen and f.hits==0,"clean charge state")
	return ready

func discharge(delta,dodge=false):
	if not start(): return
	var eel=f.foe
	g.hero=f.p+Vector2.LEFT*(f.rules.radius+delta)
	advance(f.left-DT)
	check(f.phase=="charge" and g.hp==8,"no early discharge")
	if dodge: g.dash=0.1
	g.invul=0
	advance(DT)
	var hits=1 if delta<=0 and not dodge else 0
	check(f.phase=="shock" and f.hits==hits and g.hp==8-hits,"center on rim, outside and dash cases")
	g.dash=0
	g.invul=0
	g.hero=f.p
	advance(DT)
	check(g.hp==8-hits and f.hits==hits and not f.launch(g,g.CENTER),"a spent pulse cannot damage or be thrown")
	advance(f.left)
	check(f.phase=="rest","brief recovery after shock")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and eel.hp<=0 and g.kills==0,"natural retreat is not a kill")

func freezing():
	if not start(): return
	var eel=f.foe
	advance(0.4)
	var remaining=f.left
	g.chill(eel,2,g.CROW)
	check(not f.frozen and f.left==remaining,"partial frost does not extend the timer")
	g.chill(eel,1,g.CROW)
	var extra=f.left-remaining
	check(f.frozen and eel.ice>0 and is_equal_approx(extra,f.rules.extension),"freezing the eel adds time")
	check(not f.freeze(g) and is_equal_approx(f.left,remaining+extra),"repeated notification cannot stack")
	advance(remaining)
	check(f.phase=="charge" and is_equal_approx(f.left,extra) and g.hp==8,"original deadline is safe")
	advance(f.left)
	check(f.phase=="shock" and f.hits==1 and g.hp==7,"delayed shock still occurs once")

func cancellation():
	if not start(): return
	var eel=f.foe
	advance(f.left-DT)
	g.damage(eel,eel.hp+1,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and g.kills==1 and not f.launch(g,g.hero),"last-frame kill cancels the warning")
	advance(1.0)
	check(g.hp==8 and f.hits==0 and g.kills==1,"no orphan discharge")

func schedule():
	setup()
	for i in f.rules.events.size():
		g.hero=g.FIELD.position if i%2==0 else g.FIELD.end
		g.elapsed=f.rules.events[i]-0.5*DT
		advance(DT)
		check(f.phase=="rise" and f.index==i+1 and not f.frozen and not f.friendly,"one fresh warning per event")
		var room=g.FIELD.grow(-f.rules.radius)
		check(f.p==f.p.clamp(room.position,room.end),"full discharge fits at either corner")
		for phase in ["charge","shock","rest","idle"]:
			advance(f.left)
			check(f.phase==phase,"scheduled "+phase)
		g.enemies.clear()
		check(f.phase=="idle" and f.foe==null and g.hp==8,"corner retreat stays clear")
	check(f.index==4 and g.elapsed<30,"last natural shock finishes before camp")

func cleanup():
	if not start(): return
	g.chill(f.foe,3,g.CROW)
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.foe==null and not f.frozen,"retry clears the extended charge")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	advance(f.left)
	check(f.phase=="charge" and f.foe!=null,"retry produces a new eel")
	var goal=f.p+Vector2.RIGHT*170
	check(f.launch(g,goal) and f.phase=="fly" and f.friendly,"charge can be interrupted once")
	advance(f.left*0.5)
	check(f.foe.p.is_equal_approx(f.p.lerp(goal,0.5)) and not f.launch(g,g.hero),"airborne eel keeps one trajectory")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.foe==null and not f.friendly and f.phase=="idle","leaving mid-flight cancels the landing")
	g.launch_wave()
	check(g.wave==2 and not f.active and f.phase=="idle" and f.foe==null and f.index==0,"third act releases marsh")
	setup()
	g.free_build.roads[1]=0
	g.launch_wave()
	check(g.reed.active and not g.marsh_selected and not f.active and f.foe==null,"original reeds do not inherit the encounter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.marsh
	discharge(0)
	discharge(1)
	discharge(-80,true)
	freezing()
	cancellation()
	schedule()
	cleanup()
	print("storm marsh failures: ",errors)
	quit(1 if errors else 0)
