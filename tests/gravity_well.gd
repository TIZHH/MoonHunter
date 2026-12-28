extends "res://tests/ferry_play.gd"

func setup(keep_escorts=false):
	g.new_hunt()
	for i in 3: g.free_build.advance()
	g.wave=3
	g.camp_action("free_road",7-g.free_build.rules.roads[3].size())
	check(g.free_build.roads[3]==7 and g.well_selected,"reverse from wire reaches the well")
	g.launch_wave()
	g.free_build.picks=g.free_build.rules.rewards[3].size()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.wire.active and not g.lake.active and g.stage.id==0,"well is the only terrain")
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.foe==null and f.index==0,"no early warning")
	frames(1)
	var ready=f.phase=="track" and f.foe!=null and f.foe.has("astrologer")
	check(ready and f.index==1 and f.members.is_empty(),"caster arrives without immediate capture")
	if ready and not keep_escorts:
		g.enemies.clear()
		g.enemies.append(f.foe)
	return ready

# Advance the well separately for exact deadlines and stationary targets.
func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func pull():
	advance(f.left)
	check(f.phase=="lock" and f.members.is_empty(),"no capture during lock")
	advance(f.left)
	check(f.phase=="pull","suction begins after lock")

func tracking():
	if not setup(): return
	g.hero+=Vector2.UP*50
	advance(DT)
	check(f.p==g.hero and not f.lured,"warning follows moving hunter")
	var z=g.zone("bait",g.CENTER+Vector2.LEFT*180,4.0)
	z.caught=0
	advance(f.left)
	var point=z.p
	check(f.phase=="lock" and f.lured and f.p==point,"decoy wins final lock")
	g.zones.clear()
	g.hero=g.CENTER
	advance(f.left-DT)
	check(f.phase=="lock" and f.p==point and g.hero==g.CENTER,"no suction or retarget during lock")
	advance(f.left)
	advance(0.1)
	check(g.hero.x<g.CENTER.x and f.p==point,"suction draws toward the fixed point")
	advance(f.left)
	check(f.phase=="open" and f.hits==0 and g.hp==8,"outer ring alone deals no damage")

func boundary(offset):
	if not setup(): return
	pull()
	advance(f.left-0.001)
	check(f.phase=="pull" and g.hp==8,"danger waits until the pull ends")
	g.hero=f.p+Vector2.LEFT*(f.rules.core+offset)
	g.invul=0
	advance(f.left)
	var expected=1 if offset==0 else 0
	check(f.phase=="open" and f.hits==expected and g.hp==8-expected,"core includes its edge but not the next pixel")
	g.invul=0
	g.hero=f.p
	advance(0.2)
	check(g.hp==8-expected and f.hits==expected,"open well cannot hit again")

func escape():
	if not setup(): return
	pull()
	frames(ceili(f.left/DT)+1,Vector2.DOWN)
	check(f.phase=="open" and g.hero.distance_to(f.p)>f.rules.core and g.hp==8,"walking out against suction is possible")
	if not setup(): return
	pull()
	advance(f.left-DT)
	g.walking=Vector2.UP
	g.do_dash()
	frames(2,Vector2.UP)
	check(f.phase=="open" and g.hero.distance_to(f.p)<f.rules.core and g.hp==8 and f.hits==0,"last-frame dash protects inside the core")

func capture():
	if not setup(): return
	var outside=g.spawn(0,f.p+Vector2.LEFT*(f.rules.radius+1))
	var rim=g.spawn(0,outside.p+Vector2.RIGHT)
	var spent=g.spawn(0,f.p)
	spent.well_fired=true
	var special=g.spawn(0,f.p)
	special.breed="hook"
	check(f.capture(g)==0,"no grabs during tracking")
	pull()
	check(f.members.size()==1 and rim.get("orbiting",false),"capture uses center distance and excludes spent and special enemies")
	check(is_equal_approx(rim.p.distance_to(f.p),f.rules.orbit),"captured target moves into orbit")
	var row=[]
	for i in range(5,0,-1): row.push_front(g.spawn(0,f.p+Vector2.RIGHT*30*i))
	advance(DT)
	check(f.members.size()==f.rules.capacity and f.capture(g)==0,"pull fills free slots once")
	for i in row.size(): check(row[i].get("orbiting",false)==(i<3),"nearest available bodies take priority")
	g.hero=f.p+Vector2.DOWN*230
	advance(f.left)
	var used=f.pop_member()
	check(used!=null and not used.has("orbiting") and used not in f.members,"popped body is detached")
	if used==null: return
	used.well_fired=true
	advance(DT)
	check(f.members.size()==3 and not outside.has("orbiting"),"open phase does not automatically refill")
	check(f.capture(g)==1 and row[3].get("orbiting",false) and f.capture(g)==0,"explicit refill skips already fired bodies")
	var slots=[]
	for e in f.members:
		check(e.well_slot not in slots,"refill reuses only vacant orbit slots")
		slots.append(e.well_slot)
	var team=f.members.duplicate()
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and f.members.is_empty() and g.kills==0,"natural retirement grants no kills")
	check(team.all(func(e):return e.hp>0 and not e.has("orbiting") and e.get("bound_until",0)>g.elapsed),"survivors resume as ordinary enemies after recovery")

func cancellation():
	if not setup(true): return
	pull()
	var team=f.members.duplicate()
	check(team.size()==f.rules.capacity,"default escort can fill the well")
	g.damage(f.foe,9999,false,g.CROW)
	check(f.phase=="idle" and f.foe==null and f.members.is_empty() and g.kills==1,"caster kill cancels suction immediately")
	check(team.all(func(e):return e.hp>0 and not e.has("orbiting")),"killing the caster frees the entire group")
	advance(f.rules.pull+DT)
	check(g.hp==8 and f.hits==0 and f.pop_member()==null,"cancelled well leaves no late damage or captive")
	g.elapsed=f.rules.events[1]-DT*0.5
	advance(DT)
	check(f.phase=="track" and f.index==2 and not f.lured and f.members.is_empty(),"next event starts clean")
	pull()
	team=f.members.duplicate()
	g.activate("title")
	check(not f.active and f.foe==null and f.members.is_empty(),"returning to title stops the next well")
	check(not team.is_empty() and team.all(func(e):return not e.has("orbiting") and not e.has("well_slot")),"title releases surviving escorts")

func cleanup():
	if not setup(true): return
	pull()
	var team=f.members.duplicate()
	g.start_wave()
	check(f.active and f.phase=="idle" and f.index==0 and f.foe==null and f.members.is_empty(),"retry clears active well")
	check(team.all(func(e):return not e.has("orbiting")),"retry strips old orbit flags")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	pull()
	team=f.members.duplicate()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.foe==null and f.members.is_empty() and f.hits==0,"boss act leaves no well")
	check(not team.is_empty() and team.all(func(e):return not e.has("orbiting")),"act change frees old captives")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.well
	tracking()
	boundary(0)
	boundary(1)
	escape()
	capture()
	cancellation()
	cleanup()
	print("gravity well failures: ",errors)
	quit(1 if errors else 0)
