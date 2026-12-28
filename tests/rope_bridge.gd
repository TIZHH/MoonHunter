extends "res://tests/ferry_play.gd"

func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func setup():
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	g.camp_action("free_road",11-g.free_build.rules.roads[3].size())
	check(g.free_build.roads[3]==11 and g.span_selected and g.free_road_name()=="悬桥渡口","reverse from wire to rope bridge")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.invul=0
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.active and f.phase=="idle" and f.index==0 and not g.saw.active and not g.wire.active,"only the bridge is enabled")
	frames(1)
	var ready=f.phase=="warn" and f.index==1 and f.foe!=null
	check(ready and f.slot==1 and f.rect==f.segment(1) and f.rect.get_center()==g.CENTER,"center span under threat")
	# Isolate the deck hazard from the separate falling-enemy chain.
	if ready: g.enemies.assign([f.foe])
	return ready

func fall():
	if not setup(): return
	var gap=f.rect
	advance(f.left-DT)
	check(f.phase=="warn" and not f.hit and g.hero==g.CENTER and g.hp==8,"no hazard before the timer expires")
	advance(f.left)
	check(f.phase=="gap" and f.hit and f.hits==1 and g.hp==7 and not gap.has_point(g.hero),"fall costs one heart and pushes hunter out")
	g.hero=gap.get_center()
	g.invul=0
	advance(DT)
	check(g.hp==7 and f.hits==1 and not gap.has_point(g.hero),"reentry pushes out without a second hit")
	advance(f.left)
	g.hero=gap.get_center()
	advance(DT)
	check(f.phase=="idle" and g.hero==g.CENTER and g.hp==7 and g.kills==0,"planks restored without a free kill")

func edges():
	for side in [0,1]:
		if not setup(): return
		var edge=Vector2(f.rect.end.x-side,g.CENTER.y)
		g.hero=edge
		advance(f.left)
		check(f.slot==1 and f.phase=="gap" and f.hits==side and g.hp==8-side,"right edge belongs to adjacent span")
		check(not f.rect.has_point(g.hero),"never left in the open gap")

func protection():
	if not setup(): return
	g.invul=0.5
	advance(f.left)
	check(f.phase=="gap" and f.hits==0 and g.hp==8 and not f.rect.has_point(g.hero),"invulnerability saves health but not footing")
	if not setup(): return
	advance(f.left-3.5*DT)
	g.walking=Vector2.UP
	g.do_dash()
	g.invul=0
	frames(4)
	check(f.phase=="gap" and g.dash>0 and f.rect.has_point(g.hero) and not f.hit,"dash crosses missing planks without forced movement")
	frames(7)
	check(g.dash<=0 and not f.rect.has_point(g.hero) and g.hp==8 and f.hits==0,"dash lands on the bank without delayed damage")

func rescue():
	if not setup(): return
	var gap=f.rect
	var enemy=f.foe
	advance(f.left-DT)
	g.damage(enemy,enemy.hp+1,false,g.CROW)
	check(f.phase=="saved" and g.kills==1,"last-frame kill saves the span")
	advance(DT)
	check(g.hero==gap.get_center() and g.hp==8 and f.hits==0,"rescued planks remain safe")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==1,"saved encounter retires once")
	for i in range(1,f.rules.events.size()):
		g.enemies.clear()
		var slot=[1,0,2,1][i]
		g.hero=f.segment(slot).get_center()
		g.elapsed=f.rules.events[i]-DT*0.5
		advance(DT)
		check(f.phase=="warn" and f.index==i+1 and f.slot==slot and f.rect==f.segment(slot),"next warning picks the nearest span")
		if f.foe==null: return
		g.enemies.assign([f.foe])
		g.hero=f.segment((slot+1)%3).get_center()
		advance(f.left)
		check(f.phase=="gap" and f.slot==slot and not f.hit and g.hp==8,"walking to an intact span avoids the fall")
		advance(f.left)
		check(f.phase=="idle" and f.foe==null and g.kills==1,"ordinary retirement grants no kill")

func cleanup():
	if not setup(): return
	advance(f.left)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.foe==null and not f.hit and f.hits==0,"restart clears gap and fall history")
	g.enemies.clear()
	advance(f.rules.events[0]+DT)
	check(f.phase=="warn" and f.slot==1 and f.index==1,"retry starts on center span")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and g.wave==4,"camp clears the warning")
	g.launch_wave()
	check(not f.active and f.index==0 and f.foe==null,"no bridge in the keeper arena")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.rope_span
	fall()
	edges()
	protection()
	rescue()
	cleanup()
	print("rope bridge failures: ",errors)
	quit(1 if errors else 0)
