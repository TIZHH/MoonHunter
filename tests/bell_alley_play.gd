extends "res://tests/tide_sail_play.gd"

var k
var w

func reach(state):
	for i in 220:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" at "+str(g.elapsed)+" got "+f.phase)
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=10801
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","draft through act four")
			key(KEY_1)
		finish_act()
		if act==1:
			for i in range(g.free_build.rules.roads[2].size()-9): previous_road()
			check(g.alley_selected and g.free_road_name()=="断垣巷","alley")
		if act<3: key(KEY_ENTER)
	var route=[g.ALLEY,g.WIRE]
	check(g.bell_itinerary()==route,"alley followed by wire")
	await snap("wa108_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen ignores echoes")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==route,"camp saved")
	key(KEY_ENTER)
	check(g.bell_roads==route and not f.active,"no independent ram")
	for i in 580:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.ALLEY,"natural third move")
	if not f.active: return
	frames(13)
	await snap("wa108_step")
	if not reach("track"): return
	frames(26,Vector2.DOWN)
	await snap("wa108_track")
	if not reach("lock"): return
	frames(21)
	await snap("wa108_fan")
	if not reach("charge"): return
	frames(8)
	await snap("wa108_charge")
	if not reach("stun"): return
	var stored=w.count
	check(stored>0 and not k.spent and f.hits==0,"safe cover")
	print("hero ",g.hero," wall ",f.wall," gap ",f.gap," boss ",g.boss.p," stored ",stored," HP ",g.hp)
	frames(18)
	g.manual=true
	g.cursor=g.boss.p
	g.choose_aim()
	await snap("wa108_gap")
	for i in 86:
		if k.spent: break
		frames(1)
	g.manual=false
	check(k.spent and w.returned==stored and w.count==0 and k.partner==g.FOX,"manual return with reserve")
	frames(3)
	await snap("wa108_return")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==g.WIRE and not f.active,"cycle resumes")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.ALLEY and not f.active and w.returned==0,"retry clears counter")

func rig(mask,form):
	g.new_hunt()
	g.pair=[mask,(mask+1)%4]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[2]=9
	if form>=0: check(g.growth.take(mask,form),"shape unlocked")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	return reach("stun")

func counter():
	for mask in 4:
		for form in [g.growth.WIDE,g.growth.FOCUSED]:
			if not rig(mask,form): return
			var n=w.count
			var before=g.boss.hp
			frames(23,Vector2(signf(f.gap.x-g.hero.x),0))
			g.manual=true
			g.cursor=g.boss.p
			g.attack_cd=0
			frames(1)
			g.manual=false
			if mask==g.CROW or mask==g.WOLF: check(not k.spent,"wait for real contact")
			key(KEY_Q)
			g.attack_cd=INF
			frames(15)
			check(w.returned==n and n>0 and w.owner==mask and k.owner==mask and k.form==form and k.partner==g.current(),"shot credit "+str([mask,form,w.returned,k.partner]))
			check(w.count==0 and before-g.boss.hp>=n*w.rules.damage and g.card_cd<=0 and g.other_card_cd<=0,"returned once without E")
			frames(27,Vector2(signf(f.gap.x-g.hero.x),0))
			check(w.returned==n and k.owner==mask,"crossing cannot double spend")

func walk():
	if not rig(g.CROW,-1): return
	var n=w.count
	g.deck=[g.WIND]
	key(KEY_E)
	frames(2)
	check(k.gust_used and w.count==n and not k.spent and g.card_cd>0,"gust saves ammunition")
	key(KEY_Q)
	check(g.current()==g.FOX and g.other_card_cd>0 and g.card_cd<=0,"independent cooldown")
	g.subtle=true
	g.attack_cd=INF
	frames(36,Vector2(signf(f.gap.x-g.hero.x),0))
	check(k.spent and w.returned==n and w.owner==g.FOX and k.partner==g.CROW,"walk through to fire")
	await snap("wa108_walk")
	g.subtle=false
	g.hero=g.boss.p
	frames(ceil((f.left-0.48)/DT))
	check(g.bell_alley_art.waking(g,f),"warn before body contact resumes")
	await snap("wa108_wake")
	var hp=g.hp
	frames(34,Vector2.UP)
	check(g.hp==hp and not f.active,"time to withdraw")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/wall-echo-"+DisplayServer.get_name()+".dat"
	f=g.alley
	k=g.rubble
	w=g.wall_echo
	await natural()
	g.save_path=""
	counter()
	await walk()
	print("bell alley play failures: ",errors)
	quit(int(errors>0))
