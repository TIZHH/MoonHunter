extends "res://tests/ferry_play.gd"

func setup(sub):
	g.new_hunt()
	g.pair=[g.CROW if sub==g.FOX else g.FOX,sub]
	g.free_build.roads[0]=3
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and not g.glade.active and not g.ferry.active,"ridge only")
	check(f.lit==[true,true] and f.inside==-1 and f.phase=="idle" and f.waves==0,"two ready mills")

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func finish_wavefront():
	# Only advance the wind so burns, enemy movement and the next kite stay separate.
	for i in 90:
		if f.phase=="idle": return
		f.tick(g,DT)
	check(false,"wave did not reach destination")

func crossings():
	setup(g.FOX)
	frames(49,Vector2.LEFT)
	check(f.waves==0 and f.inside==-1,"outside the first ring")
	frames(1,Vector2.LEFT)
	check(f.phase=="wave" and f.inside==0 and f.waves==1 and not f.lit[0],"walking across the edge launches once")
	check(f.start==f.mills[0] and f.end==f.mills[1] and f.dir==Vector2.RIGHT,"outbound direction")
	finish_wavefront()
	frames(4)
	check(f.waves==1 and f.lit==[false,true],"standing still cannot relaunch")
	g.hero=g.CENTER
	frames(1)
	g.hero=f.mills[0]
	frames(1)
	check(f.waves==1,"re-entering a dark mill does nothing")
	key(KEY_E)
	g.attack_cd=INF
	check(f.phase=="wave" and f.waves==2 and g.card_cd>0,"committed E at dark mill sends extra wave")
	finish_wavefront()
	key(KEY_E)
	check(f.waves==2,"E still on cooldown")
	key(KEY_Q)
	g.hero=f.mills[1]
	frames(1)
	check(f.waves==3 and f.dir==Vector2.LEFT and f.owner==g.CROW and not f.lit[0],"return uses new reserve")
	g.hero=f.mills[0]
	frames(1)
	finish_wavefront()
	frames(3)
	check(f.waves==3 and f.lit==[true,false],"arrival relights without auto-looping underfoot")
	g.hero=g.CENTER
	frames(1)
	g.hero=f.mills[0]
	frames(1)
	check(f.waves==4 and not f.lit[0],"leaving and returning consumes restored light")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.waves==0 and f.owner<0,"new act clears in-flight wave")

func sweep(sub):
	setup(sub)
	g.hero=f.mills[0]
	frames(1)
	key(KEY_Q)
	check(f.owner==sub and g.current()==sub,"reserve locked on entry")
	var row=[]
	var side=[]
	for i in 8:
		var p=f.start+Vector2.RIGHT*(100+i*50)
		if sub==g.FOX: p+=Vector2.DOWN*85
		if sub==g.STAG and i%2:
			p=row.back().p+Vector2.UP*85
			side.append(target(p))
			row.append(side.back())
		else: row.append(target(p))
	var outside=target(f.start+Vector2.DOWN*220)
	finish_wavefront()
	var hit=row.filter(func(e):return e.hp<e.maxhp)
	var r=f.rules.masks[sub]
	check(f.hits==f.rules.limit and hit.size()==f.hits and outside.hp==outside.maxhp,"six distinct targets")
	check(is_equal_approx(g.dealt[sub],r.damage*hit.size()) and g.bond.count==0,"reserve damage without weapon callbacks")
	for e in hit:
		check(is_equal_approx(e.maxhp-e.hp,r.damage),"one hit while wave passes")
		if sub==g.CROW: check(e.ice>0,"frozen by wind")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"burn credited to wolf")
	if sub==g.STAG: check(side.filter(func(e):return e.hp<e.maxhp).size()==3,"three side jumps share the cap")

func lock_kite():
	setup(g.FOX)
	g.hero=g.CENTER+Vector2.UP*150
	g.elapsed=f.rules.events[0]-DT*0.5
	frames(1)
	check(f.kite_phase=="track" and f.foe!=null and f.foe.has("kite"),"first kite tracks")
	for i in 90:
		if f.kite_phase=="lock": return true
		g.step(DT)
	check(false,"kite never locked")
	return false

func interrupt():
	if not lock_kite(): return
	var kite=f.foe
	var hp=kite.hp
	var start=f.mills[0] if kite.p.x>g.CENTER.x else f.mills[1]
	var dir=start.direction_to(g.CENTER)
	var row=[]
	for i in 6: row.append(target(start+dir*(45+i*36)))
	g.hero=start
	for i in 60:
		g.step(DT)
		if f.counters>0: break
	check(f.kite_phase=="down" and f.counters==1 and kite.weak>0,"interrupt while locked")
	check(is_equal_approx(hp-kite.hp,f.rules.masks[g.FOX].damage),"first hit before weakness")
	check(f.hits==6 and row.filter(func(e):return e.hp<e.maxhp).size()==5,"kite reserves one target slot")
	frames(42)
	check(g.shots.is_empty() and f.counters==1,"no volley or repeated interrupt")

func late_kite():
	setup(g.CROW)
	g.hero=f.mills[0]
	for i in 6: target(g.hero+Vector2.RIGHT*(40+30*i))
	frames(20)
	check(f.hits==6 and f.foe==null,"wave already spent its hit budget")
	key(KEY_E)
	g.attack_cd=INF
	check(g.card_cd>0 and f.waves==1,"casting during a wave cannot overlap it")
	g.elapsed=f.rules.events[0]-DT*0.5
	frames(1)
	var kite=f.foe
	frames(20)
	check(f.kite_phase=="down" and f.counters==1 and kite.weak>0,"late arrival can still be interrupted")
	check(f.hits==6 and kite.hp==kite.maxhp,"no seventh damage target")

func volley():
	if not lock_kite(): return
	var aim=f.aim
	g.hero=g.CENTER+Vector2.DOWN*160
	for i in 60:
		g.step(DT)
		if not g.shots.is_empty(): break
	check(f.kite_phase=="spent" and f.counters==0 and g.shots.size()==f.rules.angles.size(),"uninterrupted volley")
	for b in g.shots:
		check(b.has("kite") and b.mask==-1 and b.v.dot(aim)>0,"enemy shot keeps locked direction")
	frames(8)
	check(g.shots.size()==f.rules.angles.size(),"no repeated shot")
	if not lock_kite(): return
	g.damage(f.foe,999,false,g.CROW)
	frames(55)
	check(g.kills==1 and f.foe==null and g.shots.is_empty(),"killing a kite cancels its volley")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.mill
	crossings()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: sweep(sub)
	interrupt()
	late_kite()
	volley()
	print("windmill failures: ",errors)
	quit(1 if errors else 0)
