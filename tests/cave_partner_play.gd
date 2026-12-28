extends "res://tests/ferry_play.gd"

func camp(pair):
	g.new_hunt()
	g.hunt_seed=6201
	g.pair=pair
	g.free_build.advance()
	g.wave=1
	key(KEY_G)
	check(g.free_road_name()=="回声石窟","camp route")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/echo-partner.dat"
	f=g.cave
	camp([g.CROW,g.FOX])
	await snap("pillar_camp")
	key(KEY_ENTER)
	g.invul=30
	frames(124)
	await snap("pillar_track")
	frames(108)
	check(f.reflections==1 and f.in_range(g),"first reflection behind stone with normal enemies")
	await snap("pillar_ready")
	key(KEY_Q)
	check(f.uses==0 and f.in_range(g),"Q changes choice")
	frames(31)
	await snap("pillar_swapped")
	key(KEY_E)
	frames(6)
	check(f.uses==1 and f.last_mask==g.CROW and g.other_card_cd==0,"fox casts with crow")
	await snap("pillar_frost")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.uses==0 and f.charge_left==0,"no sound carried on restore")
	camp([g.WOLF,g.STAG])
	key(KEY_Q)
	key(KEY_ENTER)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.subtle=true
	frames(245)
	check(f.charge_left>0 and f.foe!=null,"second fixture")
	g.hero=f.pillar+Vector2.LEFT*295
	g.cursor=f.pillar
	g.manual=true
	g.attack_cd=0
	frames(1)
	check(not f.in_range(g) and f.uses==0 and g.attack_cd>0.1,"relay outside release range")
	await snap("pillar_relay")
	frames(27,Vector2.RIGHT)
	check(f.in_range(g),"approach charged stone")
	key(KEY_E)
	check(f.last_mask==g.WOLF and g.zones.any(func(z): return z.k=="wall"),"reserve fire wall")
	frames(7)
	await snap("pillar_fire")
	g.elapsed=8.99
	frames(2)
	check(g.mode=="growth","normal draft")
	key(KEY_1)
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.99
	g.impact_time=0
	g._process(DT)
	key(KEY_ENTER)
	check(g.wave==2 and not f.active and f.charge_left==0 and f.uses==0,"next stage")
	print("cave partner play failures: ",errors)
	quit(int(errors>0))
