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
				var marked=event.has("leader") and event.leader[0]==waves
				var leaders=g.enemies.filter(func(e): return e.get("leader",false))
				check(leaders.size()==int(marked) and (not marked or leaders[0].wing==event.leader[1]),"one leader only in a marked wave")
				for e in g.enemies:
					check(e.wave==waves and e.open_role=="pup" and e.contact_after>now,"marked shadow beast with grace")
					if wave.size()>3:
						check((e.p.y-g.FIELD.get_center().y)*wave[3]>0,"leave the opposite half open")
				peak=maxi(peak,g.enemies.size())
				g.enemies.clear()
				waves+=1
			if d.early_returns:
				check(now>=event.at+event.span and g.enemies.all(func(e): return e.get("reinforcement",false)),"only early pursuers can enter recovery")
			else:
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
	bad=data.duplicate(true)
	bad.surge.sides=[1,1]
	check(not g.SoloSave.valid(g,bad),"duplicate approach refused")
	if before.has("gap"):
		bad=data.duplicate(true)
		bad.surge.gap[1]=g.elapsed+10.0
		check(not g.SoloSave.valid(g,bad),"extended scatter refused")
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

func directions():
	# Cross the wall threshold inside the last warning, then resume before
	# the spawn. The player must never get hit from the unannounced side.
	seek(106.4)
	d.tick(g,DT)
	check(s.preview(g)==[-1] and s.leader_side(g)==0,"first lesson comes from the left")
	g.hero.x=507
	g.elapsed=106.98
	d.tick(g,DT)
	checkpoint()
	check(s.preview(g)==[-1],"locked direction survives movement and resume")
	g.elapsed=107.0
	d.tick(g,DT)
	check(not g.enemies.is_empty() and g.enemies.all(func(e): return e.wing==-1 and e.p.x<g.hero.x and not e.get("leader",false)),"single flank never flips at the last instant")
	seek(206.5,Vector2(90,354))
	d.tick(g,DT)
	check(s.preview(g)==[1] and s.leader_side(g)==1,"wall folds the leader to the open side")
	var normal=g.speed_index
	g.speed_index=g.run_rules.speeds.find(2.0)
	g.accumulator=0.0
	g.subtle=true
	for i in 14: g._process(DT)
	check(g.enemies.is_empty() and s.preview(g)==[1],"wall warning survives to the last frame at double speed")
	await frame("wall-low")
	g._process(DT)
	g.speed_index=normal
	g.subtle=false
	check(g.enemies.all(func(e): return e.wing==1 and e.p.x-g.hero.x>=s.rules.distance-e.speed*DT-0.01),"wall arrival matches warning")
	check(g.enemies.filter(func(e): return e.get("leader",false)).size()==1,"one leader after folding")

func legacy():
	# A 0.178.0 surge had only four fields per body and no leader bonus.
	var old=g.checkpoint.duplicate(true)
	var bodies=[]
	for body in old.surge.bodies:
		bodies.append([body[0],body[1],minf(body[2],s.row.hp),body[3]])
	old.surge={"event":s.index,"kills":s.kills,"pools":old.surge.pools,"bodies":bodies}
	check(g.SoloSave.valid(g,old),"0.178.0 surge accepted")
	g.enemies.clear()
	g.SoloSave.resume(g,old)
	check(g.enemies.size()==bodies.size() and s.sent==1,"old bodies restored without replay")
	checkpoint()

func breakout():
	seek(206.5,g.CENTER,1)
	d.tick(g,DT)
	var wing=s.leader_side(g)
	check(s.preview(g)==[-1,1] and wing!=0,"double flank shows the target side")
	await frame("leader-tell")
	g.elapsed=207.0
	d.tick(g,DT)
	for i in 54: g.step(DT)
	checkpoint()
	var leaders=g.enemies.filter(func(e): return e.get("leader",false))
	check(leaders.size()==1 and leaders[0].wing==wing,"one marked target on the announced flank after resume")
	if leaders.size()!=1: return
	var leader=leaders[0]
	var bad=g.checkpoint.duplicate(true)
	bad.surge.returned=true
	check(not g.SoloSave.valid(g,bad),"early pursuit cannot suppress a live warning on reload")
	bad=g.checkpoint.duplicate(true)
	for body in bad.surge.bodies:
		if not body[5]:
			body[5]=true
			break
	check(not g.SoloSave.valid(g,bad),"duplicate leader refused")
	await frame("leader")
	# Empty the normal drop allowance first. A leader must still open
	# the lane without awarding an extra crystal, star roll or kill.
	for e in g.enemies:
		if e.wing!=wing and s.kills<s.row.drops: g.damage(e,1000)
	check(s.gap_until<=g.elapsed,"ordinary kills do not open a lane")
	var paid=g.night.loot.totals.duplicate()
	var rolls=g.night.loot.gold_wait
	g.damage(leader,1000)
	g.damage(leader,1000)
	check(s.kills==s.row.drops+1 and s.kills==g.kills,"leader dies once")
	check(paid[0]==s.row.drops and paid==g.night.loot.totals and rolls==g.night.loot.gold_wait,"no payout beyond shared allowance")
	var until=s.gap_until
	check(s.gap_side==wing and until>g.elapsed,"break opens on the targeted side")
	for e in g.enemies:
		if e.hp>0: check((e.get("scatter_until",0.0)>g.elapsed)==(e.wing==wing),"only the broken flank scatters")
	g.firearm.ammo=0
	g.attack_cd=g.firearm.reload_time
	g.firearm.reload_left=g.attack_cd
	for i in 16: g.step(DT)
	check(g.enemies.all(func(e): return e.wing!=wing or absf(e.p.y-g.hero.y)>e.r+g.PLAYER_RADIUS),"the opening physically clears the hunter's lane")
	await frame("gap")
	checkpoint()
	check(s.gap_side==wing and is_equal_approx(s.gap_until,until),"resume neither erases nor extends escape")
	bad=g.checkpoint.duplicate(true)
	bad.surge.gap[1]+=2.0
	check(not g.SoloSave.valid(g,bad),"overlong scatter refused")
	# Disable resume protection to test the actual path through the line.
	g.invul=0.0
	g.walking=Vector2(wing,0)
	for i in 46: g.step(DT)
	check(g.hp==g.max_life and g.firearm.reload_left>0 and (g.hero.x-g.CENTER.x)*wing>160,"cross the broken wing unharmed while reloading")
	seek(207,g.CENTER,1)
	d.tick(g,DT)
	for i in 70: g.step(DT)
	checkpoint()
	legacy()
	g.invul=0.0
	g.walking=Vector2(wing,0)
	for i in 46: g.step(DT)
	check(g.hp<g.max_life,"the same route through an intact line costs health")

func crossfire():
	for at in [670,983]:
		seek(at-0.5)
		d.tick(g,DT)
		var half=s.lane()
		check(half==(-1 if at==670 else 1),"preview the correct half")
		g.elapsed=at*1.0
		d.tick(g,DT)
		check(s.lane()==-half,"show the next crossing, not the active batch")
		for e in g.enemies:
			check((e.p.y-g.FIELD.get_center().y)*half>0,"first rush obeys the forecast")
		await frame("cross-"+str(at))

func auto_focus():
	for hunter in 2:
		seek(207,g.CENTER,hunter)
		d.tick(g,DT)
		var front=g.enemies.filter(func(e): return e.get("leader",false)).front()
		var other=g.enemies.back()
		front.p=g.hero+Vector2(-114,0)
		other.p=g.hero+Vector2(105,0)
		check(is_same(g.choose_aim(),front) and g.aim.x<0,"either hunter can focus the horn in a near tie")
		other.p=g.hero+Vector2(28,0)
		check(is_same(g.choose_aim(),other),"immediate danger beats a distant horn")
		g.manual=true
		g.cursor=g.hero+Vector2.UP*75
		g.choose_aim()
		check(g.aim==Vector2.UP,"mouse direction is authoritative")
		g.manual=false
		# Play the approach with the actual starting weapon, no scripted damage.
		seek(207,g.CENTER,hunter)
		g.attack_cd=0.0
		d.tick(g,DT)
		for i in 112:
			g.step(DT)
			if s.gap_side!=0: break
		check(s.gap_side==-1 and g.hp==g.max_life,"starting weapon opens the first marked wing in time "+str(hunter))

func recovery():
	var row=s.rules.events[0]
	var end=row.at+row.span+s.rules.breath
	for clear in [false,true]:
		seek(row.at)
		d.tick(g,DT)
		var survivor=null
		while g.elapsed<end-DT:
			for e in g.enemies:
				if not e.has("surge"): continue
				if not clear and survivor==null and e.wave==row.waves.size()-1: survivor=e
				if not is_same(e,survivor): g.damage(e,1000)
			g.step(DT)
			if d.early_returns: break
		if not clear:
			check(not d.early_returns and g.enemies.size()==1 and is_same(g.enemies[0],survivor),"one survivor keeps the full respite")
			continue
		var due=row.at+row.span+d.pressure.rules.return_after
		check(d.early_returns and absf(g.elapsed-due)<DT and g.elapsed<end,"quick clear shortens recovery only after a pause")
		check(not g.enemies.is_empty() and g.enemies.all(func(e): return e.get("reinforcement",false) and e.rank_drops.left==0),"early returns have no drop allowance")
		var paid=g.night.loot.totals.duplicate()
		for e in g.enemies: g.damage(e,1000)
		check(paid==g.night.loot.totals,"early pursuers add no loot")
		checkpoint()
		check(d.early_returns,"return status survives reload")
		while g.elapsed<end-DT: g.step(DT)
		check(g.enemies.is_empty(),"no second refill after saving")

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
	await directions()
	await breakout()
	await crossfire()
	auto_focus()
	recovery()
	await combat()
	g.queue_free()
	await process_frame
	print("solo surge failures: ",failures)
	quit(int(failures>0))
