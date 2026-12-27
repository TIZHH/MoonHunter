extends "res://tests/ferry_play.gd"

func setup(sub):
	g.new_hunt()
	g.pair=[g.CROW if sub==g.FOX else g.FOX,sub]
	var build=g.free_build
	build.advance()
	build.roads[1]=4
	g.wave=build.stage
	# Bare E keeps the distant firing line free of unrelated card damage.
	for i in 2: build.select(i,false,-1)
	g.launch_wave()
	check(f.active and not g.reed.active and not g.cave.active and g.stage.id==0,"harbor only")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=f.rules.events[0]-1.5*DT
	frames(1)
	check(f.phase=="idle" and f.foe==null,"before archer")
	frames(1)
	check(f.phase=="track" and f.foe!=null and f.source.x>g.hero.x,"first archer tracks from right")

func wait_for(phase):
	for i in 240:
		if f.phase==phase: return true
		g.step(DT)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func cast():
	key(KEY_E)
	g.attack_cd=INF

func avoid(where):
	setup(g.FOX)
	if not wait_for("lock"): return
	check(f.danger(g.CENTER) and f.covered(f.gate),"locked red and blue lanes")
	match where:
		"blue": frames(16,Vector2.DOWN)
		"outside": frames(48,Vector2.UP)
		"behind": g.hero=f.source+Vector2.RIGHT*60
		"front": g.hero=f.gate+Vector2.RIGHT*80
	var exposed=where in ["red","front"]
	check(f.danger(g.hero)==exposed and f.covered(g.hero)==(where=="blue"),where+" geometry")
	if where=="red":
		cast()
		check(f.owner<0 and g.free_build.casts==1,"casting outside the sail cannot arm it")
	var hp=g.hp
	if not wait_for("idle"): return
	check(g.hp==hp-(2 if exposed else 0),where+" three shots with normal invulnerability")
	check(f.foe==null and f.counters==0 and g.kills==0,"departure is not a kill")

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func response(sub):
	setup(sub)
	if not wait_for("lock"): return
	var source=f.source
	var archer=f.foe
	var hp=archer.hp
	frames(16,Vector2.DOWN)
	cast()
	check(f.owner==sub and f.counters==0 and g.card_cd>0,"E readies reserve")
	key(KEY_Q)
	check(g.current()==sub and f.owner==sub,"switch preserves owner")
	var row=[]
	for t in [0.16,0.38,0.6,0.82]:
		var p=source.lerp(f.gate,t)
		if sub==g.FOX: p+=Vector2.DOWN*56
		row.append(target(p))
	var before=g.dealt.duplicate()
	if not wait_for("salvo"): return
	var damage=f.rules.masks[sub].damage
	var hit=row.filter(func(e):return e.hp<e.maxhp)
	check(f.shots==1 and f.counters==1 and f.hits==4 and hit.size()==3,"archer plus only three neighbors")
	check(is_equal_approx(hp-archer.hp,damage) and is_equal_approx(g.dealt[sub]-before[sub],damage*4),"reserve owns one hit on each")
	for e in hit:
		check(is_equal_approx(e.maxhp-e.hp,damage),"no duplicate damage")
		if sub==g.CROW: check(e.frost==2,"two frost layers")
		if sub==g.WOLF: check(e.burn>0 and e.fire_owner==sub,"burn belongs to wolf")
	if sub==g.STAG: check(hit.has(row[2]),"relay extends beyond first jump")
	if not wait_for("idle"): return
	check(f.counters==f.rules.salvos and f.owner==sub and g.hp==8,"one counter per shot through the last")
	check(f.foe==null and g.bond.count==0,"retire without weapon callbacks")

func late_cast():
	setup(g.FOX)
	if not wait_for("lock"): return
	check(f.owner<0 and f.danger(g.hero),"start outside cover")
	if not wait_for("salvo"): return
	check(g.hp==7 and f.shots==1 and f.counters==0,"first shot unprotected")
	frames(16,Vector2.DOWN)
	cast()
	key(KEY_Q)
	cast()
	check(g.free_build.casts==2 and f.owner==g.FOX,"second mask cannot replace an armed sail")
	if not wait_for("idle"): return
	check(f.counters==2 and g.hp==7,"only remaining shots return")
	g.free_build.picks=g.free_build.rules.rewards[1].size()
	g.elapsed=f.rules.events[1]-0.5*DT
	frames(1)
	check(f.phase=="track" and f.owner<0 and f.shots==0 and f.counters==2,"new archer resets charge")

func freeze():
	setup(g.CROW)
	frames(8,Vector2.UP)
	var gate=f.gate
	var due=f.left+f.rules.lock
	check(is_equal_approx(f.lane_y,g.hero.y) and f.lane_y<g.CENTER.y,"tracking follows movement")
	g.hero.y=gate.y
	check(f.covered(g.hero) and not f.brace(g,g.CROW),"cannot brace during tracking")
	g.chill(f.foe,3)
	frames(1)
	check(f.phase=="lock" and f.gate==gate and is_equal_approx(f.left,due-DT),"freeze locks the old lane without advancing first shot")
	cast()
	check(f.owner==g.CROW,"freeze opens brace window early")
	g.hero+=Vector2.UP*240
	if not wait_for("idle"): return
	check(f.counters==f.rules.salvos and g.hp==8,"armed sail persists after leaving cover")

func cleanup():
	setup(g.CROW)
	if not wait_for("lock"): return
	frames(16,Vector2.DOWN)
	cast()
	g.damage(f.foe,999,false,g.current())
	check(f.foe==null and f.phase=="idle" and g.kills==1,"killing the archer cancels lock")
	g.hero=g.CENTER
	frames(160)
	check(g.hp==8 and f.counters==0,"no residual hits")
	setup(g.FOX)
	if not wait_for("lock"): return
	frames(16,Vector2.DOWN)
	cast()
	f.foe.hp=1
	frames(160)
	check(f.phase=="idle" and f.counters==1 and g.final_hits[g.FOX]==1,"lethal counter cancels remaining salvos")
	setup(g.STAG)
	if not wait_for("lock"): return
	frames(16,Vector2.DOWN)
	cast()
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.owner<0 and f.counters==0,"no armed sail across waves")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.sail
	for where in ["red","blue","front","behind","outside"]: avoid(where)
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: response(sub)
	late_cast()
	freeze()
	cleanup()
	print("tide sail failures: ",errors)
	quit(1 if errors else 0)
