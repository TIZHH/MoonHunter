extends SceneTree

const DT=1.0/60
var g
var lamp
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,note):
	if ok: return
	errors+=1
	printerr("FAIL ",note)

func setup(fox=false):
	g.new_hunt()
	var f=g.free_build
	for i in 3: f.advance()
	g.wave=f.stage
	f.roads[3]=3
	f.edit=1 if fox else 0
	if fox: check(g.growth.take(g.FOX,1),"learn flying blade")
	else: f.select(0,false,g.BAIT)
	g.launch_wave()
	check(g.mode=="fight" and g.wave==3 and lamp.active and not g.wire.active and g.stage.id==0,"corridor only")
	g.enemies.clear()
	g.next_spawn=99
	g.attack_cd=99
	# Jump between the three encounters without opening an unrelated draft.
	f.picks=f.rules.rewards[3].size()
	g.elapsed=2.0-DT*1.5
	g.step(DT)
	check(lamp.phase=="idle" and lamp.foe==null,"no early spawn")
	g.step(DT)
	check(lamp.phase=="track" and lamp.foe!=null and lamp.index==1,"first spawn")

func until_phase(phase,frames=150):
	for i in frames:
		if lamp.phase==phase: return true
		g.step(DT)
	check(lamp.phase==phase,"expected "+phase+" got "+lamp.phase)
	return lamp.phase==phase

func dummy(pos):
	var e=g.spawn(0,pos)
	e.speed=0
	e.hp=500
	e.maxhp=e.hp
	return e

func missed():
	setup()
	var hp=g.hp
	check(not lamp.cut(g,lamp.p,lamp.p,0,g.CROW,"冲刺"),"cannot cut while tracking")
	g.hero+=Vector2.DOWN*80
	if not until_phase("lock"): return
	var fixed=lamp.p
	check(fixed==g.hero and lamp.ball==fixed,"lock follows hunter")
	var outside=fixed+Vector2.UP*(lamp.rules.core+2)
	check(not lamp.cut(g,outside,outside,0,g.CROW,"远投"),"outside core misses")
	g.hero+=Vector2.LEFT*25
	g.step(DT)
	check(lamp.p==fixed and g.hp==hp,"target freezes during warning")
	if not until_phase("impact"): return
	check(g.hp==hp-1 and lamp.impacts==1 and lamp.counters==0,"missed warning costs one heart")
	check(not lamp.cut(g,fixed,fixed,0,g.CROW,"远投"),"cannot save an impact retroactively")
	for i in 28:
		g.invul=0
		g.step(DT)
	check(lamp.phase=="idle" and g.hp==hp-1,"no repeat damage even without invulnerability")
	var original=lamp.foe
	g.elapsed=12.0-DT*0.5
	g.step(DT)
	check(lamp.index==2 and lamp.phase=="track" and is_same(lamp.foe,original),"survivor starts second round")
	g.cast_card()
	g.attack_cd=99
	var decoy=g.hero
	g.hero+=Vector2.RIGHT*235
	if not until_phase("lock"): return
	check(lamp.p==decoy and lamp.p.distance_to(g.hero)>lamp.rules.radius,"decoy draws the warning")
	if not until_phase("idle"): return
	check(g.hp==hp-1 and lamp.impacts==2,"moving away avoids the drop")

func dash_return():
	setup()
	if not until_phase("lock"): return
	var locked=lamp.p
	var caster=lamp.foe
	var hp=g.hp
	var row=[]
	for i in range(1,8): row.append(dummy(locked.lerp(lamp.source,i/8.0)))
	var off_line=dummy(locked+Vector2.RIGHT*125)
	g.hero=locked+Vector2.DOWN*77
	g.walking=Vector2.UP
	g.do_dash()
	g.walking=Vector2.ZERO
	if not until_phase("return",12): return
	check(lamp.owner==g.CROW and lamp.from_point==locked and lamp.counters==1,"dash claims one lamp")
	g.switch_mask()
	check(not lamp.cut(g,locked,locked,0,g.FOX,"剑气"),"cannot steal a claimed lamp")
	if not until_phase("idle"): return
	var hits=0
	for e in row:
		if e.hp==e.maxhp: continue
		hits+=1
		check(is_equal_approx(e.maxhp-e.hp,lamp.rules.damage),"one hit per enemy")
	check(hits==lamp.rules.limit and off_line.hp==off_line.maxhp,"bounded return corridor")
	check(is_equal_approx(caster.maxhp-caster.hp,lamp.rules.backlash),"single backlash")
	var expected=lamp.rules.backlash+lamp.rules.damage*hits
	check(g.current()==g.FOX and is_equal_approx(g.dealt[g.CROW],expected) and g.dealt[g.FOX]==0,"credit stays with original mask")
	check(g.hp==hp and lamp.counters==1 and lamp.impacts==0,"counter replaces drop")

func sword_return():
	setup(true)
	if not until_phase("lock"): return
	g.hero=lamp.p+Vector2.RIGHT*215
	dummy(g.hero+Vector2.LEFT*80)
	g.attack(g.current(),g.hero,Vector2.LEFT,0,1.0,-1,false,true)
	check(lamp.phase=="lock" and not g.growth.active.is_empty(),"short slash launches flying blade")
	g.switch_mask()
	if not until_phase("return",32): return
	check(g.current()==g.CROW and lamp.owner==g.FOX and lamp.counters==1,"flying blade still belongs to fox")
	if not until_phase("idle"): return
	check(lamp.foe!=null and lamp.foe.hp<lamp.foe.maxhp and lamp.impacts==0,"growth attack countered")

func blade_and_cord():
	setup()
	if not until_phase("lock"): return
	g.hero=lamp.p+Vector2.RIGHT*125
	g.manual=true
	g.cursor=lamp.p+Vector2.LEFT*125
	g.free_build.select(0,false,g.THROW)
	g.free_build.returns[0]=true
	g.free_build.apply(g)
	g.cast_card()
	check(lamp.phase=="lock" and g.blade.phase=="aim","outbound throw misses lamp")
	check(g.pendulum_art._counter_tip(g,lamp).begins_with("回刃"),"arrival fits")
	var original=lamp.left
	lamp.left=g.blade.left+0.02
	check(not g.pendulum_art._counter_tip(g,lamp).begins_with("回刃"),"no false cue if too late")
	lamp.left=original
	if not until_phase("return",80): return
	check(lamp.counters==1 and lamp.notice.begins_with("回刃"),"return blade crossing")
	setup()
	if not until_phase("lock"): return
	g.pair[1]=g.STAG
	g.switch_mask()
	for id in [1,2]: check(g.growth.take(g.STAG,id),"learn lightning cord")
	for side in [-1,1]:
		var enemy=dummy(lamp.p+Vector2.RIGHT*side*150)
		g.growth.strike(g,g.STAG,enemy,g.hero,Vector2.RIGHT*side)
		for i in 21: g.step(DT)
	check(lamp.phase=="return" and lamp.owner==g.STAG and lamp.notice.begins_with("雷索"),"cord between delayed lightning hits")

func cleanup():
	setup()
	if not until_phase("lock"): return
	var dead=lamp.foe
	var hp=g.hp
	g.damage(dead,dead.hp+1,false,g.CROW)
	check(dead.hp<=0 and lamp.foe==null and lamp.phase=="idle","kill cancels lock")
	for i in 115: g.step(DT)
	check(g.hp==hp and lamp.impacts==0 and g.kills==1,"no ghost impact or duplicate kill")
	g.elapsed=12.0-DT*0.5
	if not until_phase("lock"): return
	check(lamp.index==2 and not is_same(lamp.foe,dead),"replacement caster")
	check(lamp.cut(g,lamp.p,lamp.p,0,g.CROW,"远投"),"point at core works")
	var doomed=lamp.foe
	g.damage(doomed,doomed.hp+1,false,g.CROW)
	check(lamp.phase=="idle" and lamp.foe==null and g.kills==2,"kill also aborts return")
	g.elapsed=22.0-DT*0.5
	if not until_phase("lock"): return
	check(lamp.index==3 and lamp.foe!=null,"third round")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(g.wave==4 and not lamp.active and lamp.foe==null and lamp.phase=="idle","boss wave clears the corridor")
	check(lamp.impacts==0 and lamp.counters==0 and lamp.notice_left<=0,"wave clears counters and hint")
	check(not lamp.cut(g,lamp.p,lamp.p,0,g.FOX,"剑气"),"disabled outside corridor")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	lamp=g.pendulum
	missed()
	dash_return()
	sword_return()
	blade_and_cord()
	cleanup()
	print("pendulum failures: ",errors)
	quit(1 if errors else 0)
