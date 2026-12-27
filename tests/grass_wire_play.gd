extends "res://tests/tide_sail_play.gd"

func restart_forest():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.current()==g.STAG and f.active and f.left==0 and f.counters==0,"restore unarmed opening")
	g.manual=false
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func until_phase(phase,limit=170):
	for i in limit:
		if g.glade.phase==phase: return true
		frames(1)
	check(false,"expected "+phase+" got "+g.glade.phase)
	return false

func play():
	key(KEY_ENTER)
	for i in 4: key(KEY_TAB)
	key(KEY_Q)
	g.hunt_seed=7701
	await snap("gw_menu")
	key(KEY_ENTER)
	check(g.current()==g.STAG and g.pair[0]==g.FOX and g.deck.is_empty() and f.active,"bare fox and stag glade")
	frames(10)
	await snap("gw_open")
	g.manual=true
	g.cursor=g.glade.patches[0]
	frames(27)
	check(f.left>0 and f.source==0 and f.form==-1 and g.free_build.casts==0,"manual relay")
	await snap("gw_aim")
	g.manual=false
	if not until_phase("track",300): return
	await snap("gw_track")
	if not until_phase("lock"): return
	check(g.glade.wire_trip,"natural lock")
	frames(12)
	await snap("gw_lock")
	if not until_phase("stun"): return
	print("natural trip ",g.elapsed," hp ",g.hp," collateral ",f.hits," panther ",g.glade.foe.hp if g.glade.foe else 0)
	check(f.counters==1 and g.glade.traps==1 and f.rest>0 and not g.glade.hit,"wire intercepted pounce")
	frames(5)
	await snap("gw_trip")
	for i in 180:
		if g.mode=="growth": break
		frames(1)
	check(g.mode=="growth" and g.free_build.offers[1]==[g.STAG,g.growth.FOCUSED],"first choice")
	key(KEY_RIGHT)
	await snap("gw_draft")
	key(KEY_ENTER)
	check(g.growth.FOCUSED in g.growth.owned[g.STAG],"beam chosen")
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=20.99
	frames(1)
	key(KEY_1)
	g.cursor=g.glade.patches[1]
	g.manual=true
	g.attack_cd=0
	frames(2)
	check(f.form==g.growth.FOCUSED and f.left>0,"new charge uses chosen form")
	g.attack_cd=INF
	g.manual=false
	if not until_phase("lock"): return
	check(g.glade.wire_trip,"second pounce reaches the beam")
	await snap("gw_beam")
	if not until_phase("stun"): return
	check(f.counters==2 and not g.glade.hit,"second capture")
	restart_forest()
	g.subtle=true
	g.elapsed=8.6
	g.cursor=g.glade.patches[0]
	g.manual=true
	g.attack_cd=0
	frames(26)
	check(g.mode=="growth" and f.form==-1 and f.left>0,"armed before the first pick")
	var charge_time=f.left
	key(KEY_1)
	g.manual=false
	g.attack_cd=INF
	frames(3)
	check(f.form==g.growth.WIDE and f.left<charge_time and f.counters==0,"draft reshapes an active wire without a free recharge")
	await snap("gw_fork")
	restart_forest()
	var plant=g.glade.patches[0]
	var e=g.spawn(0,plant)
	e.speed=0
	key(KEY_E)
	g.attack_cd=INF
	check(g.card_cd>0 and f.left>0 and f.source==0 and g.zones.any(func(z):return z.k=="post" and z.p==plant),"actual E plants a post")
	key(KEY_Q)
	frames(11)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"post and separate cooldowns")
	await snap("gw_post")
	restart_forest()
	key(KEY_Q)
	g.manual=true
	g.cursor=plant
	frames(8,g.hero.direction_to(plant))
	g.attack_cd=0
	frames(3)
	check(f.left>0 and f.source==0 and g.free_build.casts==0,"fox blade with reserve stag")
	await snap("gw_blade")
	g.manual=false
	g.subtle=false
	finish_act()
	key(KEY_ENTER)
	check(g.wave==1 and not f.active and f.left==0 and not g.glade.active,"other road has no wire")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/gw-"+DisplayServer.get_name()+".dat"
	f=g.grass_wire
	await play()
	print("grass wire play failures: ",errors)
	quit(int(errors>0))
