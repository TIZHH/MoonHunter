extends "res://tests/tide_sail_play.gd"

var k

func until_state(state,limit=200):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" got "+f.phase+" at "+str(g.elapsed))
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
			check(g.mode=="growth","draft before canyon")
			key(KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[2].size()-8): previous_road()
	check(g.roller_selected and g.free_road_name()=="回岩峡","canyon")
	await snap("rb_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.roller_selected and g.mode=="free_menu","camp saved")
	key(KEY_ENTER)
	check(f.active and g.wave==2 and g.raid.is_empty(),"canyon started")
	if not until_state("track"): return
	await snap("rb_track")
	if not until_state("lock"): return
	await snap("rb_lock")
	frames(27,Vector2.RIGHT)
	if not until_state("charge"): return
	frames(17)
	await snap("rb_charge")
	if not until_state("stun"): return
	g.cursor=f.origin+Vector2(28,0)
	check(k.near(g) and f.hits==0 and k.width(g)==k.rules.wide,"near after sidestep")
	var path=k.preview(g)
	check(path.size()==3,"wide single bounce")
	await snap("rb_aim")
	g.manual=true
	if not until_state("return",65): return
	g.manual=false
	check(k.owner==g.CROW and k.partner==g.FOX and g.card_cd<=0,"manual primary dispatches roller")
	frames(7)
	await snap("rb_launch")
	key(KEY_Q)
	check(g.current()==g.FOX and k.owner==g.CROW,"credit on switch")
	frames(11)
	await snap("rb_bounce")
	if not until_state("idle"): return
	print("first bank at ",g.elapsed," health ",g.hp," ",k.notice," end ",f.p," expected ",path[-1])
	check(k.bounces==1 and k.count>0 and f.p.is_equal_approx(path[-1]),"guideline and contacts")
	await snap("rb_done")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(f.active and f.phase=="idle" and f.index==0 and k.count==0 and k.owner==-1,"clean retry")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=8
	if form>=0: check(g.growth.take(mask,form),"form")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	g.manual=false
	g.enemies.clear()
	g.elapsed=1.999
	frames(1)
	f.tick(g,f.left)
	g.hero=g.CENTER+Vector2.RIGHT*395
	f.tick(g,f.left)
	f.tick(g,f.left)
	g.cursor=f.origin
	check(f.phase=="stun" and not k.near(g),"distant stun")

func dummy(pos):
	var e=g.spawn(0,pos)
	e.hp=400
	e.maxhp=e.hp
	e.speed=0.0
	return e

func partners():
	rig(g.STAG,g.WOLF,g.growth.FOCUSED)
	g.subtle=true
	g.cursor=f.origin+Vector2(203,0)
	var path=k.preview(g)
	check(path.size()==4,"focus double bounce")
	g.manual=true
	g.attack_cd=0
	frames(1)
	check(f.phase=="stun","cannot reach with manual")
	g.attack_cd=INF
	g.manual=false
	await snap("rb_focus")
	g.request_card()
	check(f.phase=="return" and g.card_cd>0 and g.other_card_cd<=0,"E ranged launch and separate cooldown")
	key(KEY_Q)
	check(k.partner==g.WOLF and g.card_cd<=0 and g.other_card_cd>0,"retains wolf")
	if not until_state("idle"): return
	check(k.bounces==2 and f.p.is_equal_approx(path[-1]),"two walls match preview")
	var walls=g.zones.filter(func(z):return z.k=="wall" and z.mask==g.WOLF)
	check(walls.size()==3,"three fire segments")
	var hot=dummy(walls[0].p)
	frames(10)
	check(hot.burn>0 and hot.fire_owner==g.WOLF,"road ignites late arrivals")
	await snap("rb_fire")
	g.subtle=false
	rig(g.FOX,g.CROW)
	key(KEY_E)
	check(f.phase=="return","actual E input")
	frames(2)
	if not until_state("idle"): return
	check(k.owner==g.FOX and k.partner==g.CROW,"E with crow")
	rig(g.FOX,g.CROW)
	var frozen=dummy(g.CENTER)
	k.launch(g,true)
	frames(12)
	check(frozen.ice>0 and k.count==1,"reserve freezes")
	if not until_state("idle"): return
	check(k.count==1 and is_equal_approx(frozen.hp,400.0-k.rules.damage*g.power),"each target once even on return pass")
	rig(g.WOLF,g.STAG)
	var struck=dummy(g.CENTER)
	var side=dummy(g.CENTER+Vector2(120,0))
	k.launch(g,true)
	frames(11)
	check(k.jumps==1 and side.hp<400 and struck.hp<400 and g.dealt[g.STAG]>0,"side arc")
	await snap("rb_lightning")
	rig(g.CROW,g.FOX)
	var sidekick=dummy(f.origin+Vector2(114,0))
	k.launch(g,true)
	frames(17)
	check(k.bounces==1 and sidekick.push.length()>1,"fox pulls on bounce")
	frames(5)
	check(sidekick.p.x<f.origin.x+90,"fox moves enemy into next pass")

func frozen_burst():
	rig(g.FOX,g.CROW,g.growth.FOCUSED)
	check(g.growth.take(g.CROW,1) and g.growth.take(g.CROW,2),"reserve ice upgrades")
	g.hero=f.p+Vector2(190,-12)
	var victim=g.spawn(0,g.CENTER)
	var neighbor=dummy(g.CENTER+Vector2(-90,0))
	g.attack_cd=0
	g.manual=true
	frames(1)
	g.manual=false
	g.attack_cd=INF
	check(f.phase=="return" and k.partner==g.CROW,"fox thrust sends ice roller")
	for i in 20:
		frames(1)
		if k.count>0: break
	print("ice bank shards ",g.growth.active.size()," splash ",400-neighbor.hp)
	check(victim.hp<=0 and k.count==1 and g.growth.active.size()==4 and neighbor.hp<400,"bank kill triggers ice burst and four shards")
	frames(4)
	await snap("rb_crystals")

func corners():
	rig(g.WOLF,g.FOX,g.growth.FOCUSED)
	var room=f.arena(g)
	for i in 4:
		f.dir=Vector2(f.rules.directions[i][0],f.rules.directions[i][1])
		f.p=room.get_center()+f.dir*room.size*0.5
		for point in [room.position,room.end,Vector2(room.end.x,room.position.y),Vector2(room.position.x,room.end.y),f.p,f.p+f.dir*47]:
			g.cursor=point
			var path=k.preview(g)
			check(path.size()==4,"corner segment count")
			for j in range(1,path.size()):
				check(room.grow(0.01).has_point(path[j]) and path[j].distance_to(path[j-1])>0,"finite and bounded")

func last_second():
	rig(g.WOLF,g.FOX,g.growth.FOCUSED)
	f.begin(true)
	g.invul=40
	g.elapsed=f.rules.events[0]-DT
	for event in 4:
		if not until_state("track"): return
		if not until_state("stun"): return
		g.cursor=f.p+Vector2(450,0)
		frames(roundi(f.left/DT)-1)
		check(f.phase=="stun","still aiming on last frame")
		k.launch(g,true)
		if not until_state("idle"): return
		check(k.bounces==2,"both wall hits at deadline")
	print("late launch test finished at ",g.elapsed)
	check(g.elapsed<30 and f.index==4,"all four focused shots complete in time")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/roller-play-"+DisplayServer.get_name()+".dat"
	f=g.roller
	k=g.bank
	await play()
	g.save_path=""
	await partners()
	await frozen_burst()
	corners()
	last_second()
	print("roller play failures: ",errors)
	quit(int(errors>0))
