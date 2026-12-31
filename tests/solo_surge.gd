extends SceneTree

const DT=1.0/60
var g
var d
var s
var failures=0

func _initialize(): call_deferred("run")

func check(ok,reason):
	if ok: return
	print("FAIL ",reason)
	failures+=1

func seek(at,hero=Vector2(640,354),hunter=0):
	g.begin_run(hunter,178)
	g.enemies.clear()
	g.hero=hero
	g.elapsed=float(at)
	d.resume(g)
	g.attack_cd=30.0
	g.invul=0.0
	g.walking=Vector2.ZERO

func frame(label):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-surge-"+label+".png")

func clock():
	var peaks=[]
	var end=0.0
	for event in s.rules.events:
		var start=event.at-s.rules.preview
		check(start>end,"separate surges")
		end=event.at+event.span+s.rules.breath
		for r in d.raids.rows:
			check(r.at+r.span+d.raids.rules.result<=start or r.at-d.raids.rules.preview>=end,"avoid objective "+str(r.at))
		for r in d.roster.events:
			if r.has("check"): check(r.at+r.seconds<=start or r.at>=end,"avoid opening trial")
		seek(start)
		check(d.next_elite>=end,"avoid gold elite "+str(event.at))
		var state=g.encounter_rng.state
		var peak=0
		var waves=0
		var now=start
		while now<end-0.001:
			g.elapsed=now
			d.tick(g,DT)
			if now>=g.next_spawn: d.pack(g)
			check(s.row==event,"same event through recovery")
			if s.sent>waves:
				var wave=event.waves[waves]
				check(is_equal_approx(now,event.at+wave[0]),"absolute wave clock")
				check(g.enemies.size()==int(wave[2]),"every planned slot fits on a clear field")
				for e in g.enemies:
					check(e.wave==waves and e.open_role=="pup" and e.contact_after>now,"marked shadow beast with grace")
				peak=maxi(peak,g.enemies.size())
				g.enemies.clear()
				waves+=1
			check(g.enemies.is_empty(),"no regular spawn or overlapping pounce")
			now+=DT
		check(waves==event.waves.size() and state==g.encounter_rng.state,"surge never spends encounter RNG")
		peaks.append(peak)
		g.elapsed=end+DT
		d.tick(g,DT)
		check(s.row==null and g.next_spawn>=end-0.001,"no queued spawns after surge")
	check(peaks.size()==9 and end<1080,"nine surges before final elites")
	print("clear-field peaks ",peaks)

func space():
	var last=s.rules.events.back()
	for pos in [g.CENTER,g.FIELD.position,g.FIELD.end,Vector2(640,105),Vector2(114,520)]:
		seek(last.at,pos)
		d.tick(g,DT)
		check(g.enemies.size()==56,"full formation even at a wall")
		for i in g.enemies.size():
			var e=g.enemies[i]
			check(e.p==g.bound(e.p) and absf(e.p.x-pos.x)>=s.rules.distance,"open vertical lane")
			for j in i: check(e.p.distance_to(g.enemies[j].p)>=s.rules.pitch,"separated beasts")
		if pos==g.CENTER: await frame("both")
		for wave in last.waves:
			g.elapsed=last.at+wave[0]
			d.tick(g,DT)
			check(g.enemies.size()<=last.cap,"surge stops at limit")
		check(g.enemies.size()==64,"leave room for specials")
	seek(last.at)
	for i in 65: g.spawn(0,g.CENTER)
	d.tick(g,DT)
	check(g.enemies.size()==65,"never delete survivors or pile on a full field")
	g.enemies.clear()
	d.tick(g,DT)
	check(g.enemies.is_empty(),"skipped wave not repeated")
	seek(last.at)
	g.next_spawn=INF
	d.tick(g,DT)
	# The panther follows an independent clock at 1044.
	check(s.row==null and not g.enemies.any(func(e): return e.has("surge")),"disabled pack clock")

func checkpoint():
	g.save_boundary()
	var data=g.SoloSave.read(g)
	check(not g.save_failed and data.has("surge"),"surge checkpoint on disk")
	if not data.has("surge"): return
	var before=s.snapshot(g)
	g.SoloSave.resume(g,data)
	check(s.snapshot(g)==before,"same beasts, timers and drop pools on resume")
	var count=g.enemies.size()
	d.tick(g,0.0)
	check(g.enemies.size()==count,"no duplicate on the boundary")
	var bad=data.duplicate(true)
	bad.surge.pools.append(0)
	check(not g.SoloSave.valid(g,bad),"future wave refused")
	if not before.bodies.is_empty():
		bad=data.duplicate(true)
		bad.surge.bodies[0][1]=Vector2.INF
		check(not g.SoloSave.valid(g,bad),"bad position refused")
		bad=data.duplicate(true)
		bad.surge.kills=999
		check(not g.SoloSave.valid(g,bad),"impossible kill count refused")
		bad=data.duplicate(true)
		bad.surge.pools[0]=999
		check(not g.SoloSave.valid(g,bad),"inflated reward refused")
	data.erase("surge")
	check(g.SoloSave.valid(g,data),"0.177.1 checkpoint accepted")

func combat():
	seek(105.8)
	d.tick(g,DT)
	check(s.busy() and g.enemies.is_empty(),"advance warning")
	await frame("tell")
	checkpoint()
	g.night.pending=1
	g.night.resolve(g)
	check(g.mode=="fight","no upgrade during warning")
	g.night.pending=0
	for i in 72: g.step(DT)
	check(s.sent==1 and g.enemies.size()==30,"first burst at 107 seconds")
	for i in 3: g.damage(g.enemies[i],1000)
	checkpoint()
	for e in g.enemies: g.damage(e,1000)
	check(g.kills==30 and s.kills==30 and g.night.loot.totals[0]==5,"all kills counted with one shared drop allowance across resume")
	for i in 134: g.step(DT)
	check(s.sent==2 and g.enemies.size()==18,"second burst after resume")
	g.subtle=true
	await frame("low")
	g.subtle=false
	g.night.pending=1
	g.elapsed=113.61
	d.tick(g,DT)
	check(not s.busy() and s.row!=null,"breather")
	for item in g.night.loot.active:
		if item.kind==0: check(item.pull,"blue crystals recalled")
	await frame("calm")
	g.night.resolve(g)
	check(g.mode=="improve","choice allowed after the last rush")
	seek(1044,g.CENTER,1)
	d.tick(g,DT)
	for i in 75: g.step(DT)
	check(g.hp==g.max_life and g.enemies.size()==64,"time to move before the first contact")
	await frame("crowd")
	for i in 15: g.step(DT)
	check(g.hp<g.max_life,"staying still eventually takes a hit")
	var loot=g.night.loot
	for k in 3:
		for i in int(loot.rules.slots[k]):
			loot._place(k,Vector2(95+44*(i%20),143+80*floori(i/20.0)))
	checkpoint()
	print("64 beasts and full loot checkpoint bytes ",var_to_bytes(g.checkpoint).size()+4)
	g._trigger()
	var pushed=false
	for i in 12:
		g.step(DT)
		if g.enemies.any(func(e): return e.push.length_squared()>0.1): pushed=true
	check(g.card_cd>0 and pushed,"wolf pushes back the crowd")
	seek(1044,g.CENTER,1)
	g.firearm.ammo=0
	g.attack_cd=g.firearm.reload_time
	g.firearm.reload_left=g.attack_cd
	g.walking=Vector2.UP
	for i in 76: g.step(DT)
	check(g.hp==g.max_life and g.hero.y<110 and g.firearm.ammo>0,"wolf can slip north while reloading")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path="user://test-surge.dat"
	g.sound_on=false
	d=g.night.director
	s=d.surge
	clock()
	await space()
	await combat()
	g.queue_free()
	await process_frame
	print("solo surge failures: ",failures)
	quit(int(failures>0))
