extends "res://tests/ferry_play.gd"

func setup():
	g.new_hunt()
	g.pair=[g.CROW,g.FOX]
	g.camp_action("free_road",6-g.free_build.rules.roads[0].size())
	check(g.free_build.roads[0]==6 and g.mist_selected,"reverse from glade reaches the grove")
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[0].size()
	check(f.active and not g.glade.active and not g.drum.active,"grove is the only encounter")
	g.elapsed=f.rules.events[0]-DT*1.5
	frames(1)
	check(f.index==0 and f.phase=="idle" and f.caps.is_empty(),"no early caps")
	frames(1)
	var ready=f.index==1 and f.phase=="grow" and f.caps.size()==3
	check(ready and f.caps.all(func(c):return c.state=="wild"),"opening row of three")
	g.enemies.clear()
	return ready

# Step the grove alone to observe individual fuses and unadvanced projectiles.
func advance(seconds):
	g.elapsed+=seconds
	f.tick(g,seconds)

func opening():
	if not setup(): return
	var a=f.caps[0]
	var b=f.caps[1]
	var c=f.caps[2]
	check(a.p==g.hero+Vector2.RIGHT*125 and b.p==g.hero+Vector2.RIGHT*255 and c.p==g.hero+Vector2.RIGHT*385,"opening line in reach")
	check(not f.prime(g,a.duplicate(),g.CROW,g.FOX) and not f.prime(g,a,-1,g.FOX),"invalid source or mask cannot light a cap")
	check(f.prime(g,a,g.CROW,g.FOX) and a.state=="lit" and a.from==g.hero,"first cap records the launch")
	advance(f.rules.fuse-DT)
	var left=a.left
	key(KEY_Q)
	check(not f.prime(g,a,g.FOX,g.CROW) and a.left==left and b.state=="wild","a repeat cannot steal or refresh a fuse")
	advance(left)
	check(a.state=="spent" and b.state=="lit" and c.state=="wild" and f.phase=="grow","one hop without skipping the middle")
	check(b.from==a.p and b.owner==g.CROW and b.partner==g.FOX and is_equal_approx(b.left,f.rules.hop),"hop inherits original masks and origin")
	advance(b.left)
	check(f.phase=="chain" and b.state=="spent" and c.state=="lit" and c.from==b.p,"final cap replaces the hostile timer")
	advance(c.left)
	check(f.phase=="flash" and f.caps.all(func(node):return node.state=="spent" and not node.shot),"all three burst without a hostile shot")
	check(not f.prime(g,a,g.CROW,g.FOX) and g.shots.is_empty(),"spent cap cannot restart a chain")
	advance(f.left)
	check(f.phase=="idle" and f.caps.is_empty(),"flash releases the row")

func boundary():
	if not setup(): return
	var center=f.caps[1]
	var rim=f.caps[0]
	var outside=f.caps[2]
	rim.p=center.p+Vector2.LEFT*f.rules.link
	outside.p=center.p+Vector2.RIGHT*(f.rules.link+1)
	f.prime(g,center,g.CROW,g.FOX)
	advance(center.left)
	check(rim.state=="lit" and outside.state=="wild","link radius includes the edge but excludes another pixel")
	advance(rim.left)
	check(f.phase=="grow" and outside.state=="wild","unreachable cap keeps its clock")
	advance(f.left)
	advance(f.left)
	check(outside.shot and not rim.shot and g.shots.size()==1,"only the isolated cap shoots")

func next_wave(count):
	advance(f.left)
	check(f.phase=="idle" and f.caps.is_empty(),"between formations")
	g.shots.clear()
	g.elapsed=f.rules.events[f.index]-DT*0.5
	advance(DT)
	g.enemies.clear()
	var ready=f.phase=="grow" and f.caps.size()==count
	check(ready and f.caps.all(func(c):return c.state=="wild" and not c.shot),"fresh formation of "+str(count))
	return ready

func formations():
	if not setup(): return
	var old=f.caps.front()
	var z=g.zone("bait",g.hero+Vector2.UP*165,4.0)
	z.caught=0
	advance(f.left)
	check(f.phase=="lock" and f.caps.all(func(c):return c.dir.is_equal_approx(c.p.direction_to(z.p))),"decoy sets all directions at lock")
	g.zones.clear()
	advance(f.left-DT)
	check(g.shots.is_empty() and f.phase=="lock","full locked warning before fire")
	advance(f.left)
	check(f.phase=="flash" and g.shots.size()==3 and old.shot,"each untreated cap fires once")
	for shot in g.shots:
		check(shot.mask==-1 and shot.v.is_equal_approx(shot.p.direction_to(z.p)*f.rules.speed),"locked spores keep direction after bait disappears")
	if not next_wave(4): return
	check(not f.prime(g,old,g.CROW,g.FOX),"retired cap cannot affect a new group")
	advance(f.left)
	advance(f.left)
	check(g.shots.size()==4,"second formation has four independent shots")
	if not next_wave(4): return
	var a=f.caps[0]
	var b=f.caps[1]
	var right=f.caps.slice(2)
	advance(f.left)
	var deadline=f.left
	f.prime(g,a,g.CROW,g.FOX)
	advance(a.left)
	advance(b.left)
	check(f.phase=="lock" and is_equal_approx(f.left,deadline-f.rules.fuse-f.rules.hop),"left cluster does not delay the other side")
	check(a.state=="spent" and b.state=="spent" and right.all(func(c):return c.state=="wild"),"chain stays on its own bank")
	advance(f.left)
	check(g.shots.size()==2 and right.all(func(c):return c.shot),"the other pair still fires")
	if not next_wave(5): return
	advance(f.left)
	advance(f.left)
	check(g.shots.size()==5 and f.index==4,"five caps on the final warning")

func competing_chains():
	if not setup(): return
	var middle=f.caps[1]
	var last=f.caps.back()
	f.prime(g,last,g.CROW,g.FOX)
	f.prime(g,f.caps.front(),g.FOX,g.CROW)
	advance(f.rules.fuse+f.rules.hop*0.5)
	check(middle.state=="lit" and middle.owner==g.CROW and middle.from==last.p,"simultaneous chains honor ignition order instead of array order")
	check(is_equal_approx(middle.left,f.rules.hop*0.5),"new fuse spends only leftover frame time")
	advance(middle.left)
	check(f.phase=="flash" and g.shots.is_empty(),"converging chains spend the middle cap once")

func corner():
	if not setup(): return
	advance(f.rules.grow+f.rules.lock)
	if not next_wave(4): return
	advance(f.rules.grow+f.rules.lock)
	g.hero=g.FIELD.position
	if not next_wave(4): return
	var room=g.FIELD.grow(-f.rules.radius)
	check(f.caps.all(func(c):return c.p==c.p.clamp(room.position,room.end)),"whole caps fit at the shoreline")
	f.prime(g,f.caps.front(),g.CROW,g.FOX)
	advance(f.rules.grow+f.rules.lock)
	check(f.phase=="flash" and g.shots.size()==2,"bank fallback preserves two disconnected pairs")

func last_frame():
	if not setup(): return
	advance(f.left)
	advance(f.left-DT)
	check(f.prime(g,f.caps.front(),g.CROW,g.FOX),"last warning frame is playable")
	advance(f.left)
	check(f.phase=="chain" and g.shots.is_empty(),"pending chain protects connected caps from hostile fire")
	for i in 60:
		if f.phase!="chain": break
		advance(DT)
	check(f.phase=="flash" and f.caps.all(func(c):return c.state=="spent" and not c.shot),"late ignition resolves the whole row only once")

func cleanup():
	if not setup(): return
	var stale=f.caps.front()
	f.prime(g,f.caps.back(),g.CROW,g.FOX)
	g.start_wave()
	check(f.active and f.index==0 and f.phase=="idle" and f.caps.is_empty(),"restart drops the pending fuse")
	g.enemies.clear()
	g.elapsed=f.rules.events[0]-DT*0.5
	advance(DT)
	check(f.phase=="grow" and not f.prime(g,stale,g.CROW,g.FOX),"retry rejects a stale cap")
	if f.caps.is_empty(): return
	f.prime(g,f.caps[1],g.CROW,g.FOX)
	advance(f.rules.fuse)
	check(f.phase=="chain","center ignition reaches both neighbors")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.caps.is_empty() and f.index==0,"act change releases all chain records")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.mist
	opening()
	boundary()
	formations()
	competing_chains()
	corner()
	last_frame()
	cleanup()
	print("mist grove failures: ",errors)
	quit(1 if errors else 0)
