extends SceneTree

var g
var failures=0

func check(ok,reason):
	if ok: return
	failures+=1
	print("FAIL ",reason)

func _initialize():
	call_deferred("run")

func shield():
	seek(62)
	var beetle=null
	for e in g.enemies:
		if e.get("species","")=="beetle": beetle=e
	check(beetle!=null and g.enemies.size()==4,"first shield formation")
	if beetle==null: return
	var axis=beetle.p.direction_to(g.hero)
	check(beetle.dir.is_equal_approx(axis) and beetle.r>g.enemies.back().r,"shield starts facing hunter")
	g.enemies.clear()
	g.enemies.append(beetle)
	g.firearm.profile.crit=0
	g.manual=false
	g.choose_aim()
	var before=beetle.hp
	g.firearm.shoot(g,false)
	g.firearm.tick(g,0.6)
	var front=before-beetle.hp
	check(is_equal_approx(front,g.firearm.profile.damage*g.night.creatures.by_id.beetle.factor),"front blocks part of automatic shot")
	g.hero=beetle.p-axis*115
	g.cursor=beetle.p
	g.manual=true
	g.choose_aim()
	before=beetle.hp
	g.firearm.shoot(g,true)
	g.firearm.tick(g,0.5)
	check(is_equal_approx(before-beetle.hp,g.firearm.profile.damage*1.5),"mouse shot from behind punishes shell")
	g.update_enemy(beetle,0.1,null)
	check(absf(axis.angle_to(beetle.dir))<0.2,"turn leaves time to flank")

func opening_arrow():
	seek(15)
	var archer=null
	for e in g.enemies:
		if e.k==2: archer=e
	check(archer!=null,"archer on opening flank")
	if archer==null: return
	var dt=1.0/60.0
	for i in 120:
		g.step(dt)
		if archer.windup>0: break
	check(archer.windup>0.5 and g.shots.is_empty(),"red arrow line before release")
	var axis=archer.dir
	await shot("foes")
	g.walking=Vector2.UP
	for i in 60: g.step(dt)
	check(g.shots.size()==1 and g.shots[0].v.normalized().is_equal_approx(axis),"sidestep leaves arrow on its locked line")

const Save=preload("res://scripts/solo_save.gd")
const DT=1.0/60
var d
var o

func shot(label):
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if OS.get_environment("SOLO_CAPTURE")=="1":
		root.get_texture().get_image().save_png("res://.build/solo-"+label+".png")

func seek(at,id=0):
	g.begin_run(id,175)
	g.walking=Vector2.ZERO
	g.enemies.clear()
	g.elapsed=float(at)
	d.resume(g)
	d.pack(g)

func resume_play():
	check(Save.write(g),"checkpoint writes at "+str(g.elapsed))
	var saved=Save.read(g)
	check(not saved.is_empty(),"checkpoint loads")
	Save.resume(g,saved)

func schedule():
	g.begin_run(0,175)
	check(g.enemies.size()==6,"six starting pursuers")
	for e in g.enemies: check(d._role(e)=="runner","simple first wave")
	var counts=[6,0,0,0,0]
	var checks={"group":0,"focus":0,"rate":0}
	var seen={}
	var sample=[]
	var old=g.encounter_rng.state
	for row in d.roster.events:
		check(g.next_spawn==row.at,"fixed opening clock")
		# When sampling isolated packs there is no combat loop to finish
		# the previous pounce. Retire the panther with its owning glade.
		g.glade._clear()
		g.enemies.clear()
		g.elapsed=g.next_spawn
		d.tick(g,DT)
		d.pack(g)
		if int(row.at) in [106,110,114,208,212]:
			check(d.surge.row!=null and g.enemies.is_empty(),"surge takes this slot without a backlog at "+str(row.at))
			continue
		var expected=0
		for n in row.units.values(): expected+=int(n)
		check(expected==g.enemies.size(),"formation count at "+str(row.at))
		if row.has("check"): checks[row.check]+=1
		if row.at==204: check(g.enemies[1].hp<g.enemies[1].maxhp,"the lamp has a patient")
		for e in g.enemies:
			var role=d._role(e)
			seen[role]=true
			if row.at<15: check(role=="runner","no preemptive specialist")
			if role!="panther":
				check(g.hero.distance_to(e.p)>210 and g.bound(e.p)==e.p,"safe approach")
			if row.at==157: sample.append([role,e.p,e.hp])
		counts[floori(g.elapsed/60)]+=g.enemies.size()
	check(counts==[44,40,65,66,64],"regular spawns outside surges "+str(counts))
	check(checks=={"group":3,"focus":2,"rate":3},"different checks on one clock")
	check(seen.has_all(["bat","panther","archer","beetle","spider","lantern","mouse","rage","guard","ward","pup","captain"]),"roster")
	check(old==g.encounter_rng.state,"isolated opening formation RNG")
	g.elapsed=300.0
	d.tick(g,DT)
	check(not o.active and d._minute==5 and g.next_spawn>=300 and g.next_spawn<303,"hand off to minute six")
	check(d.next_elite==335 and d.next_panther==304,"legacy clocks restored")
	g.enemies.clear()
	g.elapsed=g.next_spawn
	d.pack(g)
	check(not g.enemies.is_empty(),"ordinary wave resumes")
	seek(157)
	var resumed=[]
	for e in g.enemies: resumed.append([d._role(e),e.p,e.hp])
	check(not sample.is_empty() and sample==resumed,"same seed and formation after seeking")
	for corner in [g.FIELD.position,g.FIELD.end]:
		g.hero=corner
		g.enemies.clear()
		g.elapsed=216
		d.resume(g)
		d.pack(g)
		g.elapsed=220
		d.pack(g)
		check(o.trials.targets.size()==20,"both ranks fit near a wall")
		for e in g.enemies: check(e.p.distance_to(corner)>210,"no corner ambush")
	print("solo first five minutes ",counts)

func group():
	seek(126)
	var t=o.trials
	check(t.mode=="group" and t.goal==14,"two waves share a target")
	for e in t.targets: g.damage(e,1000)
	o.tick(g)
	check(t.progress(g)==9,"cannot finish before second group")
	resume_play()
	check(t.progress(g)==9 and g.next_spawn==129 and g.enemies.is_empty(),"save between groups")
	g.elapsed=129.0
	d.pack(g)
	resume_play()
	check(t.targets.size()==17 and g.enemies.size()==8,"second group spawns only once")
	await shot("swarm175")
	for e in g.enemies: g.damage(e,1000)
	o.tick(g)
	check(t.mode=="" and t.until>g.elapsed,"success cue")
	for item in g.night.loot.active:
		if item.kind==0: check(item.pull,"cleared group attracts XP")
	var until=t.until
	g.elapsed+=1
	o.tick(g)
	check(until==t.until,"reward once")
	seek(26)
	g.elapsed=37
	o.tick(g)
	check(t.mode=="" and g.enemies.size()==9 and g.hp==100 and t.tip.contains("0 / 7"),"timeout is survivable")

func plates():
	seek(157,1)
	var t=o.trials
	var ward=t.targets[0]
	ward.p=g.hero+Vector2.RIGHT*170
	ward.cd=0.0
	g.update_enemy(ward,DT,null)
	g.night.pending=1
	g.night.resolve(g)
	check(g.mode=="fight" and ward.windup>0,"no menu interrupting charge")
	g.night.pending=0
	g.damage(ward,10)
	check(t.progress(g)==1 and t.goal==8,"one hit one plate")
	await shot("ward175")
	for i in 3:
		g.elapsed+=0.1
		g.damage(ward,10)
	resume_play()
	check(t.progress(g)==4 and t.targets[0].rest>0 and t.targets[0].weak>0,"armor and stun survive resume")
	for i in 2:
		g.elapsed+=0.1
		g.damage(t.targets[1],25)
	o.tick(g)
	check(t.mode=="" and g.kills==0,"break all plates without killing")
	var bad=g.checkpoint.duplicate(true)
	bad.opening.trial.rows[0][2]=10
	check(not Save.valid(g,bad),"reject invalid plate count")

func focus():
	seek(74)
	var e=o.trials.targets[0]
	e.p=g.hero+Vector2.LEFT*85
	e.cd=0
	g.update_enemy(e,DT,null)
	check(e.windup>0 and o.busy(g),"single guard slam")
	await shot("guard175")
	g.hero+=Vector2.RIGHT*145
	for i in 100: g.update_enemy(e,DT,null)
	resume_play()
	check(o.trials.targets[0].pattern==1,"no second slam on resume")
	g.damage(o.trials.targets[0],1000)
	o.tick(g)
	check(o.trials.mode=="" and g.night.loot.totals[1]==1,"guard drops one star")
	seek(229)
	var charger=g.enemies[0]
	var armor=g.enemies[1]
	charger.charge=250
	charger.dir=charger.p.direction_to(armor.p)
	for i in 30: g.update_enemy(charger,DT,null)
	check(armor.weak>0 and charger.charge<=0,"a charge can expose armor")

func rage():
	seek(102)
	g.subtle=true
	var e=g.enemies[0]
	e.p=g.hero+Vector2.LEFT*155
	e.cd=0
	g.update_enemy(e,DT,null)
	check(e.windup>0 and e.open_role=="rage","rage rush")
	await shot("rage175")
	g.subtle=false
	for source in g.run_rules.opening_hits:
		g.invul=0
		g.hp=100
		g.hurt(source)
		check(g.hp==100-g.run_rules.opening_hits[source],"damage for "+source)
	g.elapsed=300
	d.tick(g,DT)
	g.invul=0
	g.hp=100
	g.hurt("触碰敌人")
	check(g.hp==88,"late game damage remains unchanged")

func captain():
	seek(260,1)
	var e=o.boss
	g.damage(e,100,true,-1,g.hero)
	check(is_equal_approx(e.hp,e.maxhp-45),"live shield")
	for i in 134: g.step(DT)
	check(e.cap_state=="warn" and o.busy(g),"locked hammer")
	await shot("hammer175")
	var point=e.cap_target
	var health=e.hp
	resume_play()
	e=o.boss
	check(e!=null and e.hp==health and e.cap_target==point and e.cap_state=="warn","resume mid lock")
	g.walking=Vector2.DOWN
	for i in 58: g.step(DT)
	check(g.hp==100 and e.cap_state=="open","walk out of impact")
	await shot("open175")
	var before=g.kills
	g.elapsed=295
	d.tick(g,DT)
	check(o.boss==null and e.hp==0 and g.kills==before and g.night.loot.totals[1]==0,"leave without loot")
	seek(260)
	g.damage(o.boss,10000)
	check(g.kills==1 and g.night.loot.totals[1]==1,"captain reward")
	resume_play()
	check(o.boss==null and g.next_spawn==263,"no duplicate captain at exact spawn")

func run():
	g=load("res://solo.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="user://solo-enemies-test.dat"
	d=g.night.director
	o=d.opening
	schedule()
	shield()
	await opening_arrow()
	await group()
	await plates()
	await focus()
	await rage()
	await captain()
	g.queue_free()
	await process_frame
	print("solo enemies failures: ",failures)
	quit(int(failures>0))
