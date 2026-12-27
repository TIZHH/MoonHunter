extends "res://tests/tide_sail_play.gd"

var k

func until_state(state):
	for i in 205:
		if f.phase==state: return true
		frames(1)
	check(false,"missing "+state+" at "+str(g.elapsed)+" in "+g.mode)
	return false

func play():
	g.new_hunt()
	g.hunt_seed=10107
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 2:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","draft before alley")
			key(KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[2].size()-9): previous_road()
	check(g.alley_selected and g.free_road_name()=="断垣巷","alley")
	await snap("ba107_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.alley_selected and g.mode=="free_menu","camp saved")
	key(KEY_ENTER)
	check(f.active and g.raid.is_empty(),"alley started")
	if not until_state("track") or not until_state("lock"): return
	await snap("ba107_lock")
	if not until_state("stun"): return
	frames(7)
	g.manual=true
	g.cursor=f.foe.p
	g.choose_aim()
	await snap("ba107_gap")
	for i in 66:
		frames(1)
		if k.spent: break
	check(k.spent and k.partner==g.FOX,"manual assist")
	await snap("ba107_hit")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.index==0 and not k.spent and f.pieces.is_empty(),"clean retry")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=9
	if form>=0: check(g.growth.take(mask,form),"form")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	g.manual=false
	g.enemies.clear()
	g.elapsed=1.999
	frames(1)

func wall():
	rig(g.FOX,g.WOLF)
	g.projectile(f.wall+Vector2.RIGHT*58,Vector2.LEFT*300)
	frames(45,Vector2.RIGHT)
	check(g.shots.is_empty() and g.hero.x<=f.wall.x-f.rules.half-g.PLAYER_RADIUS,"wall blocks bullets and hunter")
	g.walking=Vector2.RIGHT
	key(KEY_SPACE)
	frames(12,Vector2.RIGHT)
	check(g.hero.x<f.wall.x,"dash stops at wall")
	if not until_state("stun"): return
	frames(17,Vector2.RIGHT)
	check(k.spent and k.partner==g.WOLF and g.hero.x>f.wall.x,"walk into breach")

func volley():
	for mask in 4:
		for form in [g.growth.WIDE,g.growth.FOCUSED]:
			var sub=(mask+1)%4
			rig(mask,sub,form)
			frames(25,Vector2.RIGHT)
			if not until_state("stun"): return
			g.manual=true
			g.cursor=f.foe.p
			if form==g.growth.FOCUSED: f.foe.hp=1
			g.attack_cd=0
			frames(1)
			key(KEY_Q)
			g.attack_cd=INF
			g.manual=false
			frames(20)
			check(g.current()==sub and k.owner==mask and k.partner==sub and k.form==form and not k.pending and not k.notice.is_empty(),"volley "+str([mask,form,k.owner,k.partner,k.form]))

func wind():
	rig(g.CROW,g.STAG)
	g.deck=[g.WIND]
	var enemy=g.spawn(0,g.hero+Vector2.LEFT*36)
	enemy.hp=500
	enemy.speed=0
	if not until_state("stun"): return
	frames(33)
	check(k.hits==1 and enemy.hp<500 and not k.spent,"flying debris")
	key(KEY_E)
	frames(2)
	check(k.gust_used and k.gust_hits>0 and not k.spent,"wind works independently of assist")
	await snap("ba107_wind")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/alley-play-"+DisplayServer.get_name()+".dat"
	f=g.alley
	k=g.rubble
	await play()
	g.save_path=""
	wall()
	volley()
	await wind()
	print("breach alley play failures: ",errors)
	quit(int(errors>0))
