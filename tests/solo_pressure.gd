extends SceneTree

const DT=1.0/60
var g
var d
var failures=0

func check(ok,reason):
	if ok: return
	print("FAIL ",reason)
	failures+=1

func _initialize(): call_deferred("run")

func frame(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-"+label+".png")

func seek(at):
	g.begin_run(0,176)
	g.enemies.clear()
	g.elapsed=float(at)
	d.resume(g)

func advance(count):
	for i in count:
		g.elapsed+=DT
		d.tick(g,DT)

func reinforce():
	seek(0)
	var state=g.encounter_rng.state
	advance(15)
	check(g.enemies.is_empty(),"short breather after clear")
	var partial=d.pressure.snapshot()
	check(partial.wait>0,"fill timer")
	g.save_boundary()
	g.SoloSave.resume(g,g.checkpoint)
	check(d.pressure.snapshot()==partial,"resume same delay")
	advance(36)
	check(g.enemies.size()==2 and g.next_spawn==4,"early empty field refills without moving the schedule")
	check(g.encounter_rng.state==state,"isolated refill seed")
	var sites=[]
	for e in g.enemies:
		check(e.get("reinforcement",false) and d._role(e)=="runner","only ordinary pursuers")
		check(e.p.distance_to(g.hero)>230 and e.p==g.bound(e.p),"safe entry")
		sites.append(e.p)
	g.save_boundary()
	var saved=g.checkpoint.duplicate(true)
	g.SoloSave.resume(g,saved)
	advance(60)
	check(g.enemies.is_empty() and g.next_spawn==4,"loading cannot buy another early pack")
	saved.pressure.wait=NAN
	check(not g.SoloSave.valid(g,saved),"bad timer")
	saved.erase("pressure")
	check(g.SoloSave.valid(g,saved),"legacy checkpoint")
	seek(0)
	advance(51)
	check(sites==g.enemies.map(func(e):return e.p),"seeded formation")
	seek(0)
	d.next_panther=1.2
	advance(56)
	check(g.enemies.is_empty(),"leave a pounce lane")
	seek(0)
	g.next_spawn=999
	advance(90)
	check(g.enemies.is_empty(),"disabled schedule")
	seek(0)
	g.hero=g.FIELD.end
	advance(54)
	check(g.enemies.size()==2 and g.enemies[0].p.x<g.hero.x,"flip rank near corner")

func sparse_waves():
	seek(80)
	var remnant=d.reinforce(g,"runner",g.CENTER+Vector2(0,180))
	var state=g.encounter_rng.state
	remnant.windup=1.5
	advance(36)
	check(g.enemies.size()==1,"respect a live warning even when sparse")
	remnant.windup=0.0
	advance(1)
	check(g.enemies.size()==5 and g.next_spawn==84,"do not wait for the final straggler")
	var side=signf(g.enemies.back().p.x-g.hero.x)
	g.save_boundary()
	var saved=g.checkpoint.duplicate(true)
	check(saved.pressure.follow_at>g.elapsed,"second approach scheduled")
	var old=saved.duplicate(true)
	old.pressure.erase("follow_at")
	check(g.SoloSave.valid(g,old),"0.177.0 pressure snapshot")
	var bad=saved.duplicate(true)
	bad.pressure.follow_at=85.0
	check(not g.SoloSave.valid(g,bad),"no follow-up past the next pack")
	advance(100)
	check(g.enemies.size()==5,"no follow-up against an uncleared pack")
	g.enemies.clear()
	advance(1)
	var sites=g.enemies.map(func(e): return e.p)
	check(sites.size()==3 and (sites[0].x-g.hero.x)*side<0,"staggered approach from the other side")
	check(state==g.encounter_rng.state,"reinforcements keep encounter rolls intact")
	g.SoloSave.resume(g,saved)
	advance(95)
	check(g.enemies.is_empty(),"resume waits out the stagger")
	advance(6)
	check(sites==g.enemies.map(func(e): return e.p),"resume keeps follow-up sites")
	for e in g.enemies: g.damage(e,1000)
	check(g.kills==3 and g.night.loot.totals[0]==1,"follow-up kills share one drop")
	g.save_boundary()
	g.SoloSave.resume(g,g.checkpoint)
	advance(60)
	check(g.enemies.is_empty() and g.next_spawn==84,"no third approach on reload")
	g.SoloSave.resume(g,old)
	advance(105)
	check(g.enemies.is_empty(),"old filled gap stays filled")

func flanks():
	for at in [g.CENTER,g.FIELD.position,g.FIELD.end]:
		seek(192)
		g.hero=at
		advance(32)
		var foes=g.enemies
		check(foes.size()==7,"two short ranks fit at "+str(at))
		if at==g.CENTER:
			check(foes.any(func(e): return e.p.x<at.x) and foes.any(func(e): return e.p.x>at.x),"split sides")
			await frame("flanks1771")
		for i in foes.size():
			var e=foes[i]
			check(absf(e.p.x-at.x)>=262 and e.p==g.bound(e.p),"leave vertical exits, no wall spawn")
			for j in i: check(e.p.distance_to(foes[j].p)>=44,"folded ranks keep spacing")
		for e in foes: g.damage(e,1000)
		check(g.kills==7 and g.night.loot.totals[0]==2 and g.night.loot.gold_wait==2,"one drop budget across both sides")
	seek(192)
	for i in 5: g.spawn(0,g.CENTER)
	advance(52)
	check(g.enemies.size()==5,"hold the next wave above the sparse threshold")

func stages():
	var previous=0.0
	for at in [0,60,180,299,300,600,900,1199]:
		seek(at)
		var e=d.reinforce(g,"runner",g.CENTER)
		check(e.hp>previous,"health keeps climbing at "+str(at))
		previous=e.hp
		print("runner ",at,"s   ",snappedf(e.hp,0.1))
	for at in [300,600,900,1080]:
		seek(at)
		g.elapsed=g.next_spawn
		d.pack(g)
		var extra=g.enemies.filter(func(e): return e.get("reinforcement",false))
		check(not extra.is_empty(),"late reinforcements at "+str(at))
		for e in extra: check(e.hp==e.maxhp and e.contact_after>g.elapsed,"fresh hunter grace")
	seek(300)
	for i in 32: g.spawn(0,g.CENTER)
	g.elapsed=g.next_spawn
	d.pack(g)
	check(not g.enemies.any(func(e):return e.has("reinforcement")),"no top-up at crowd cap")
	seek(300)
	var cap=int(d.roster.crowd.stop)
	for i in cap: g.spawn(0,g.CENTER)
	var survivors=g.enemies.duplicate()
	g.elapsed=g.next_spawn
	d.pack(g)
	check(g.next_spawn>g.elapsed and g.enemies.slice(0,cap)==survivors,"skip new runners, not survivors or the clock")
	for e in g.enemies.slice(cap): check(d._role(e)!="runner","leave room for named targets")
	seek(300)
	g.elapsed=g.next_spawn
	d.pack(g)
	var due=g.next_spawn
	g.save_boundary()
	g.SoloSave.resume(g,g.checkpoint)
	check(g.next_spawn==due,"late pack not repeated at checkpoint")
	for at in [d.next_elite,d.next_panther]:
		seek(at)
		d.tick(g,DT)
		g.save_boundary()
		g.SoloSave.resume(g,g.checkpoint)
		check(d.next_elite>at and d.next_panther>at,"special spawn consumed at "+str(at))

func economy():
	seek(0)
	var loot=g.night.loot
	for i in 17: loot.drop(g,{"p":g.CENTER})
	check(loot.totals[1]==0,"initial gold delay")
	for i in 7: loot.drop(g,{"p":g.CENTER})
	check(loot.totals[1]==1,"first gold pity")
	for i in 100: loot.drop(g,{"p":g.CENTER})
	check(loot.totals[1]==3,"two further stars")
	for i in 299: loot.drop(g,{"p":g.CENTER})
	check(loot.totals[1]==3,"no pile-up after evolution")
	loot.drop(g,{"p":g.CENTER,"night_elite":true})
	check(loot.totals[1]==4 and loot.gold_wait==0,"elite resets the late guarantee")
	for i in 470: loot.drop(g,{"p":g.CENTER})
	check(loot.totals[1]==5 and loot.valid(loot.snapshot()),"replacement gold if elite missed")
	check(g.night.need(1)==26 and g.night.need(4)==80,"XP curve")

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func interface():
	seek(335)
	d.tick(g,DT)
	check(g.enemies.size()==1 and g.enemies[0].night_elite,"golden elite")
	var foe=g.enemies[0]
	g.damage(foe,foe.hp*0.25)
	g.card_cd=4.3
	g.feedback.upgrade(g,g.build.catalog["damage"])
	await frame("elite176")
	key(KEY_I)
	var at=g.elapsed
	g._process(0.1)
	check(g.elapsed==at and g.mode=="solo_stats","stats from fight pauses time")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	await frame("stats176")
	key(KEY_I)
	check(g.mode=="fight" and g.card_cd==4.3,"return directly to fight")
	key(KEY_ESCAPE)
	key(KEY_I)
	key(KEY_ESCAPE)
	check(g.mode=="pause","stats from pause returns to pause")
	key(KEY_ESCAPE)
	await frame("strip176")
	if DisplayServer.get_name()!="headless":
		var press=InputEventMouseButton.new()
		press.position=Vector2(205,670)
		press.button_index=MOUSE_BUTTON_LEFT
		press.pressed=true
		g._input(press)
		check(g.mode=="solo_stats" and g.ui.status._focus==Vector2i(2,0),"open crit directly from strip")
		press.pressed=false
		g._input(press)
		key(KEY_ESCAPE)
	seek(1098)
	d.tick(g,DT)
	check(g.enemies.size()==2,"final elite pair")
	await frame("pair176")
	for e in g.enemies: g.damage(e,100000)
	check(g.night.loot.totals[1]==1 and g.night.loot.totals[0]==2,"one guaranteed star per final group")
	seek(1128)
	d.tick(g,DT)
	check(g.night.king.active and g.night.king.foe.hp==g.run_rules.king_hp,"late king")
	await frame("moonking176")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path="user://solo-pressure-test.dat"
	g.sound_on=false
	d=g.night.director
	reinforce()
	sparse_waves()
	await flanks()
	stages()
	economy()
	await interface()
	g.queue_free()
	await process_frame
	print("solo pressure failures: ",failures)
	quit(int(failures>0))
