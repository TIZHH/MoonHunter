extends "res://tests/tide_sail_play.gd"

var k

func natural():
	g.new_hunt()
	g.hunt_seed=11201
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","early growth")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-9): previous_road()
	check(g.dock_selected and g.free_road_name()=="沉钟渡","fourth road")
	await snap("sd112_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.dock_selected,"restore dock")
	key(KEY_ENTER)
	check(f.active and not g.well.active and g.raid.is_empty(),"isolated dock")
	frames(124)
	check(f.phase=="warn" and g.next_card()==g.WIND and k.skill_target(g)==0,"gust near upper bell")
	await snap("sd112_warn")
	key(KEY_E)
	check(k.owner==[g.CROW,-1] and g.card_cd>0 and g.other_card_cd<=0,"gust turns one bell")
	frames(10)
	g.manual=true
	g.cursor=f.bells[1]
	g.choose_aim()
	await snap("sd112_aim")
	for i in 76:
		if k.owner[1]>=0: break
		frames(1)
	g.manual=false
	check(k.owner==[g.CROW,g.CROW] and k.partner==[g.FOX,g.FOX],"aim completes the pair")
	check(k.end_point(g,0).distance_to(f.bells[0])>k.rules.length,"focused range")
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0,"swap, no extra cast")
	frames(34,Vector2.LEFT)
	for i in 170:
		if f.phase=="ring" and f.radius>235: break
		frames(1)
	await snap("sd112_ring")
	wait_ringing()
	frames(3)
	print("double bells ",k.owner," partner ",k.partner," hp ",g.hp," health ",f.foe.hp if f.foe!=null else -1)
	check(k.duet and f.phase=="rest" and f.foe!=null and f.foe.weak>0 and g.hp==8,"two lanes stop remaining wave")
	await snap("sd112_duet")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and k.owner==[-1,-1] and not k.spent and k.flash==0,"retry has fresh bells")

func wait_ringing():
	for i in 210:
		if k.spent or f.foe==null: break
		frames(1)
	check(k.spent,"striker reached bells")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=9
	if form>=0: check(g.growth.take(mask,form),"unlock shape")
	g.launch_wave()
	g.next_spawn=INF
	g.enemies.clear()
	g.manual=false
	g.attack_cd=INF
	g.elapsed=1.999
	frames(1)
	check(f.phase=="warn" and k.ready(g),"striker ready")

func shoot(at,i):
	g.manual=true
	g.cursor=at
	g.choose_aim()
	check(k.preview(g,i),"valid preview "+str(g.current()))
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF

func partners():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub,g.growth.WIDE)
		if mask==g.FOX: g.hero.y-=92
		shoot(f.bells[0],0)
		if mask in [g.CROW,g.WOLF]: check(k.owner[0]==-1,"wait for real projectile")
		key(KEY_Q)
		g.attack_cd=INF
		frames(30)
		check(k.owner[0]==mask and k.partner[0]==sub and k.width(0)==k.rules.wide,"wide lane survives swap "+str(mask))
		check(k.owner[1]<0 and g.card_cd<=0 and g.other_card_cd<=0,"one deliberate lane without E")
		g.hero=g.CENTER+Vector2.LEFT*360
		var e=g.spawn(0,f.bells[0].lerp(f.p,0.5)+k.dir[0].orthogonal()*48)
		e.speed=0
		e.hp=500
		var other=g.spawn(0,e.p+Vector2.DOWN*112)
		other.speed=0
		other.hp=500
		wait_ringing()
		check(f.phase=="ring" and not k.duet and e.hp<500,"wide impulse and continued rim")
		match sub:
			g.CROW: check(e.frost>0 or e.ice>0,"frost support")
			g.FOX: check(e.hp<500-k.rules.damage,"extra slash")
			g.WOLF: check(e.burn>0,"burn support")
			g.STAG: check(other.hp<500,"lightning support")
		var before=f.foe.hp
		k.ring(g)
		check(f.foe.hp==before,"one impulse per bell")

func fox_pair():
	rig(g.FOX,g.CROW,g.growth.WIDE)
	shoot(f.bells[0],0)
	check(k.owner==[g.FOX,g.FOX] and k.partner==[g.CROW,g.CROW],"one full moon slash turns both bells")
	frames(32,Vector2.LEFT)
	wait_ringing()
	check(k.duet and f.foe.ice>0 and f.foe.weak>0 and g.hp==8,"both crow assists freeze on impact")
	await snap("sd112_fox")
	check(f.left>=k.rules.duet_weak-DT,"striker stays for the weakness window")
	frames(125)
	check(f.phase=="rest" and f.foe.weak>0,"chase window is not cut short")
	frames(115)
	check(f.index==2 and f.phase=="warn" and k.owner==[-1,-1],"next striker restores both lanes")

func hazards():
	rig(g.CROW,g.FOX)
	g.hero=g.CENTER+Vector2.DOWN*173
	g.attack_cd=0
	frames(30)
	check(k.owner==[-1,-1],"automatic attacks never turn bells")
	g.attack_cd=INF
	# Leave the player outside the rim but on the locked upper bell lane.
	g.hero=g.CENTER+Vector2.DOWN*245
	wait_ringing()
	check(f.hits==0 and g.hp==7 and g.last_hit==k.rules.source,"a secondary lane hits independently")
	rig(g.CROW,g.FOX)
	frames(140)
	g.subtle=true
	await snap("sd112_hazard")
	g.subtle=false
	g.hero=g.CENTER+Vector2.LEFT*130
	g.deck=[g.THROW]
	g.manual=true
	g.cursor=f.bells[1]
	check(k.skill_target(g)==1,"throw aims at lower bell")
	g.request_card()
	check(k.owner==[-1,g.CROW],"throw turns one bell")
	g.manual=false
	g.attack_cd=INF
	wait_ringing()
	frames(2)
	await snap("sd112_single")
	frames(40)
	check(f.hit and g.hp==7,"one bell does not clear the ring")

func relay():
	rig(g.STAG,g.WOLF)
	var post=g.zone("post",f.bells[0]+Vector2.RIGHT*78,3.0)
	post.cd=3
	shoot(post.p,0)
	check(k.owner[0]==g.STAG,"sideways post relay")
	key(KEY_Q)
	g.attack_cd=INF
	g.deck=[g.WIND]
	key(KEY_E)
	check(k.owner==[g.STAG,g.WOLF] and k.partner==[g.WOLF,g.STAG],"two different owners")
	var striker=f.foe
	g.hero=g.CENTER+Vector2.LEFT*250
	g.attack_cd=INF
	for i in 220:
		if f.foe==null or (f.phase=="ring" and f.radius>365): break
		frames(1)
	check(striker.hp>1 and not k.spent,"isolate a lethal strike from the earlier spell")
	striker.hp=1
	wait_ringing()
	check(f.phase=="idle" and f.foe==null and k.duet and g.kills==1,"lethal feedback retires once")

func interrupt():
	rig(g.FOX,g.CROW,g.growth.WIDE)
	shoot(f.bells[0],0)
	g.damage(f.foe,9999,false,g.FOX)
	check(f.phase=="idle" and k.owner==[-1,-1] and k.notice_left==0,"no armed bell after interruption")
	rig(g.FOX,g.CROW,g.growth.WIDE)
	shoot(f.bells[0],0)
	g.hp=1
	frames(200)
	check(g.mode=="free_result" and not f.active and k.owner==[-1,-1],"fatal rim before the duet clears the encounter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/dock112-"+DisplayServer.get_name()+".dat"
	f=g.dock
	k=g.chimes
	await natural()
	g.save_path=""
	partners()
	await fox_pair()
	await hazards()
	relay()
	interrupt()
	print("sunken dock play failures: ",errors)
	quit(int(errors>0))
