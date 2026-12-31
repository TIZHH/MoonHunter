extends SceneTree

const DT=1.0/60
var g
var d
var r
var failures=0

func _initialize(): call_deferred("run")

func check(ok,reason):
	if ok: return
	failures+=1
	print("FAIL ",reason)

func seek(at,hero=Vector2(640,351),id=0):
	g.begin_run(id,177)
	g.enemies.clear()
	g.hero=hero
	g.elapsed=float(at)
	d.resume(g)
	g.attack_cd=30.0
	g.card_cd=7.0
	g.next_pick=0.0
	d.tick(g,0.0)

func step(frames):
	for i in frames: g.step(DT)

func frame(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-"+label+".png")

func checkpoint(label):
	var count=r.units.size()
	var snapshot=r.snapshot()
	g.save_boundary()
	check(not g.save_failed,label+" checkpoint")
	if g.save_failed: return
	var data=g.SoloSave.read(g)
	check(data.has("raid"),label+" disk")
	if not data.has("raid"): return
	g.SoloSave.resume(g,data)
	check(r.units.size()==count and r.snapshot()==snapshot,label+" restore")
	data.raid.units[0][2]=NAN
	check(not g.SoloSave.valid(g,data),label+" bad life")
	data.raid.units[0][2]=0.0
	data.raid.units[0][9].raid_index=90
	check(not g.SoloSave.valid(g,data),label+" wrong target index")

func roster():
	var counts=[0,0,0]
	var end=300.0
	for entry in r.rows:
		counts[entry.stage]+=1
		check(entry.at-r.rules.preview>end,"separated clocks "+str(entry.at))
		end=entry.at+entry.span
		for p in [g.CENTER,g.FIELD.position,g.FIELD.end]:
			seek(entry.at,p)
			check(r.act!=null and r.goal>0,"appears "+str(entry.at))
			check(r.valid(g,g.elapsed,r.snapshot()),"valid "+str(entry.at))
			for e in r.units:
				check(e.p.distance_to(g.hero)>=119 and e.p==g.bound(e.p),"entry spacing "+str(entry.at))
	check(counts==[11,8,8] and end<1188,"coverage")
	print("late formations ",counts)
	seek(327)
	check(r.preview and g.enemies.is_empty(),"preview before target")
	g.night.pending=1
	g.night.resolve(g)
	check(g.mode=="fight","defer menu during warning")
	g.save_boundary()
	g.SoloSave.resume(g,g.checkpoint)
	check(r.preview and g.mode=="fight","preview survives pending choice on resume")
	seek(327)
	g.next_spawn=INF
	step(100)
	check(not r.busy(),"frozen clock")
	seek(328)
	var survivor=r.units[0]
	var due=g.next_spawn
	step(392)
	check(r.act==null and not survivor.has("raid_index") and g.next_spawn>due,"timeout returns surviving enemies to regular AI")

func line():
	seek(328)
	var archer=r.units[0]
	var initial=archer.hp
	g.damage(archer,10,true,-1,g.hero)
	var blocked=initial-archer.hp
	g.damage(archer,10,true,-1,archer.p+Vector2.RIGHT*100)
	check(blocked<5 and is_equal_approx(initial-archer.hp-blocked,10.0),"flank beats cover")
	await frame("cover177")
	var cooldown=g.card_cd
	g.damage(archer,100000)
	step(1)
	check(r.act==null and g.card_cd<=cooldown-2 and g.night.loot.totals[1]==0,"win refunds E once")
	check(g.night.loot.active.all(func(item):return item.kind!=0 or item.pull),"win calls crystals")
	g.save_boundary()
	g.SoloSave.resume(g,g.checkpoint)
	step(1)
	check(not r.busy() and g.card_cd>cooldown-2.1,"no duplicate reward")
	seek(349)
	step(12)
	await frame("link177")
	checkpoint("link")
	step(1)
	var guard=r.units[0]
	var lamp=r.units[1]
	check(lamp.has("patient"),"lamp targets guard")
	g.hero=guard.p.lerp(lamp.p,0.5)
	step(3)
	check(guard.weak>0 and r.state.opened==1,"cross green line")
	seek(409)
	step(156)
	check(g.night.creatures.heal_cut.by_arrow and r.state.opened==1,"let the archer sever the heal")
	seek(508)
	step(40)
	var bomb=r.units[2]
	var left=r.units[0]
	var right=r.units[1]
	await frame("bomb177")
	check(bomb.windup>0,"live fuse")
	g.damage(bomb,100000)
	checkpoint("blast before next tick")
	left=r.units[0]
	right=r.units[1]
	step(2)
	check(left.get("shell_until",0)>g.elapsed and right.get("shell_until",0)>g.elapsed and r.act==null,"one blast two shields")

func gate():
	seek(729)
	var line1=r.state.lines[0]
	g.hero.y=111+(line1.gap+0.5)*48
	g.walking=Vector2(r.side,0)
	step(95)
	check(r.act==null and g.hp==g.max_life,"walk through without shooting")
	seek(769,g.CENTER,1)
	var core=r.units[0]
	for i in 6: g.damage(core,2)
	check(r.state.lines[0].plates==2,"one simultaneous burst")
	step(6)
	await frame("gate177")
	g.damage(core,25)
	step(1)
	check(r.act==null and core.weak>0,"heavy hit breaks last plates")
	seek(729)
	for i in 3: g.damage(r.units[i],10000)
	step(1)
	check(r.act==null,"break rank by clearing three soldiers")
	seek(829)
	step(162)
	check(r.state.lines.size()==2 and r.units.size()==18,"opposed ranks")
	await frame("double177")
	seek(949)
	step(330)
	check(r.state.lines.size()==3 and r.units.size()==27,"three staggered ranks")
	var loot=g.night.loot
	for k in 3:
		for i in int(loot.rules.slots[k]):
			loot._place(k,Vector2(95+44*(i%20),143+80*floori(i/20.0)))
	checkpoint("third rank")
	print("Three ranks and full loot checkpoint bytes ",var_to_bytes(g.checkpoint).size()+4)
	step(5)
	await frame("triple177")

func pursuit():
	seek(1009)
	step(69)
	var rider=r.units[0]
	check(rider.raid_phase=="lock","red line locked")
	await frame("charge177")
	checkpoint("charge")
	rider=r.units[0]
	var heavy=r.units[1]
	var end=rider.raid_end
	g.walking=Vector2.DOWN
	step(32)
	g.walking=Vector2.ZERO
	check(rider.raid_end==end,"locked aim stays fixed")
	step(73)
	check(rider.weak>0 and heavy.weak>0 and heavy.hp<heavy.maxhp and rider.hp<rider.maxhp,"enemy collision exposes both")
	await frame("hit177")
	seek(1069)
	step(195)
	check(r.units[1].raid_phase=="track","delayed second charge")
	seek(969)
	step(68)
	g.walking=Vector2.DOWN
	step(95)
	check(r.units[0].raid_swept>0 and r.units[0].raid_swept<=4,"charge sweeps foot soldiers")
	seek(1098)
	var pair=g.enemies.duplicate()
	g.damage(pair[0],100000)
	check(pair[1].weak>0,"early kill exposes ally")
	g.damage(pair[1],100000)
	check(g.night.loot.totals[1]==1,"one elite star")
	seek(1128)
	check(g.night.king.active and not r.busy(),"king owns its window")
	seek(1188)
	check(g.enemies.size()==3 and not r.busy(),"last trio")
	await frame("final177")
	g.invul=20.0
	step(724)
	check(g.win and g.mode=="free_result","survive to dawn")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="user://test-raids.dat"
	d=g.night.director
	r=d.raids
	roster()
	await line()
	await gate()
	await pursuit()
	g.queue_free()
	await process_frame
	print("solo raids failures: ",failures)
	quit(int(failures>0))
