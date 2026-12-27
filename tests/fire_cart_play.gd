extends "res://tests/tide_sail_play.gd"

func retry_cart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.phase=="idle" and f.owner<0,"restart clears cart")
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.manual=false

func wait_state(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		frames(1)
	check(false,"missing "+state+" got "+f.phase)
	return false

func play():
	g.new_hunt()
	for i in 2: g.free_build.advance()
	g.wave=2
	g.hunt_seed=7504
	g.growth.take(g.CROW,4)
	g.growth.take(g.FOX,0)
	for i in range(g.free_build.rules.roads[2].size()-6): previous_road()
	check(g.free_road_name()=="烽火驿" and g.free_build.roads[2]==6,"reverse picker")
	await snap("cart_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.cart_selected,"camp saved")
	key(KEY_ENTER)
	check(g.wave==2 and f.active and not g.lance.active and not g.star.active and not g.save_failed,"only cart")
	if not wait_state("delivery"): return
	frames(20)
	await snap("cart_depart")
	g.manual=true
	g.cursor=f.start
	for i in 160:
		if f.phase!="delivery": break
		if f.marks==2 and f.foe!=null:
			await snap("cart_mark")
			break
		frames(1)
	if not wait_state("return"): return
	check(f.owner==g.FOX and f.counters==1,"fox takes over")
	print("natural turn ",g.elapsed," hp ",g.hp," marks ",f.marks," position ",f.p)
	g.manual=false
	var turn_at=f.p
	frames(5)
	check(f.p==turn_at and f.turning>0,"brief takeover before moving")
	await snap("cart_turn")
	frames(11)
	check(f.p.x<turn_at.x,"return leaves along the rail")
	await snap("cart_slash")
	if not wait_state("idle"): return
	print("natural return hits ",f.hits)
	await snap("cart_end")
	retry_cart()
	g.subtle=true
	if not wait_state("delivery"): return
	key(KEY_Q)
	for i in 180:
		if f.hold>0.2: break
		frames(1)
	check(f.hold>0.2 and f.phase=="delivery","block on foot")
	await snap("cart_hold")
	if not wait_state("return"): return
	check(f.owner==g.CROW and f.counters==1 and g.free_build.casts==0,"no-skill interception")
	frames(22)
	await snap("cart_ice")
	if not wait_state("idle"): return
	check(f.hits>0,"return hits an escort")
	retry_cart()
	g.subtle=false
	g.elapsed=10.99
	if not wait_state("delivery"): return
	check(f.dir.x<0,"second rail reverses")
	g.hero=f.start+Vector2.DOWN*180
	for i in 220:
		if g.mode=="growth": break
		frames(1)
	check(g.mode=="growth" and f.phase=="delivery","mid-ride draft")
	var at=f.p
	frames(10)
	check(f.p==at,"paused during draft")
	key(KEY_1)
	check(g.mode=="fight","resume")
	g.hero=f.p+f.dir*122
	frames(1)
	key(KEY_E)
	key(KEY_Q)
	frames(3)
	check(f.phase=="return" and f.owner==g.FOX and g.current()==g.FOX,"wind before switch")
	check(g.card_cd<=0 and g.other_card_cd>0 and g.free_build.casts==1,"separate E")
	await snap("cart_wind")
	if not wait_state("idle"): return
	check(f.counters==1,"no duplicate from echo")
	g.elapsed=20.99
	g.attack_cd=INF
	g.hero=g.CENTER
	if not wait_state("delivery"): return
	frames(230)
	await snap("cart_arrival")
	if not wait_state("idle",200): return
	check(f.misses==1,"one delivery")
	await snap("cart_missed")
	finish_act()
	key(KEY_ENTER)
	check(not f.active and f.phase=="idle" and f.foe==null and g.wave==3,"clean next route")

func prow(sub):
	g.new_hunt()
	g.pair=[g.FOX,sub]
	for i in 2: g.free_build.advance()
	g.wave=2
	for i in range(g.free_build.rules.roads[2].size()-6): previous_road()
	key(KEY_ENTER)
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	if not wait_state("delivery"): return
	if not wait_state("return"): return
	frames(17)
	check(f.owner==sub and f.hits>=1,"other driver and trail")
	await snap("cart_"+("wolf" if sub==g.WOLF else "stag"))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/cart-"+DisplayServer.get_name()+".dat"
	f=g.cart
	await play()
	await prow(g.WOLF)
	await prow(g.STAG)
	print("fire cart play failures: ",errors)
	quit(int(errors>0))
