extends "res://tests/tide_sail_play.gd"

var k
var echo

func reach(state):
	for i in 195:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func camp():
	g.new_hunt()
	g.hunt_seed=11301
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for act in 4:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","growth through act four")
			key(KEY_2 if act==0 and t==9 else KEY_1)
		finish_act()
		if act==1:
			key(KEY_G)
			key(KEY_G)
			check(g.free_road_name()=="荆棘围城","no earlier echo")
		if act==2:
			for i in range(g.free_build.rules.roads[3].size()-9): previous_road()
			check(g.dock_selected and g.free_road_name()=="沉钟渡","fourth act")
		if act<3: key(KEY_ENTER)
	check(g.bell_itinerary()==[g.DOCK],"dock is the first echo")
	await snap("bd113_menu")
	key(KEY_G)
	check(g.queen and g.bell_itinerary().is_empty(),"queen unchanged")
	key(KEY_G)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.bell_itinerary()==[g.DOCK],"resumed final camp")
	key(KEY_ENTER)
	check(g.bell_roads==[g.DOCK] and not g.dock.active,"no stage four enemies")

func natural():
	await camp()
	for i in 550:
		if f.active or g.mode!="fight": break
		var move=Vector2.ZERO
		if g.boss.windup>0: move=Vector2.RIGHT if g.boss.pattern==0 else Vector2.UP
		frames(1,move)
	check(f.active and g.boss.pattern==2 and g.bell_kind==g.DOCK,"third move")
	if not f.active: return
	frames(14)
	await snap("bd113_step")
	if not reach("warn"): return
	await snap("bd113_warn")
	g.cursor=f.bells[0]
	g.manual=true
	g.choose_aim()
	await snap("bd113_aim")
	for i in 76:
		if k.owner[0]>=0: break
		frames(1)
	g.manual=false
	print("natural at ",g.hero," near ",f.bells[0]," far ",f.bells[1]," hp ",g.hp," time ",g.elapsed)
	check(k.owner==[g.CROW,-1] and k.partner[0]==g.FOX,"piercing arrow catches near bell")
	var retreat=Vector2(signf(g.CENTER.x-f.p.x),0)
	var goal=f.bells[1]+retreat*103
	for i in 80:
		if g.hero.distance_to(goal)<6: break
		frames(1,g.hero.direction_to(goal))
	if not reach("ring"): return
	frames(21)
	await snap("bd113_ring")
	if not wait_bell(0): return
	check(echo.speed==echo.rules.speed*echo.rules.rate and k.owner[1]<0,"first success slows the rim")
	frames(6)
	await snap("bd113_near")
	key(KEY_Q)
	check(g.current()==g.FOX and g.next_card()==g.THROW and g.card_cd<=0,"swap to fox throw")
	g.manual=true
	g.cursor=f.bells[1]
	g.choose_aim()
	check(k.skill_target(g)==1,"far bell is still in range")
	await snap("bd113_throw")
	g.request_card()
	g.manual=false
	check(k.owner==[g.CROW,g.FOX] and k.partner==[g.FOX,g.CROW] and g.card_cd>0,"each bell retains its own pair")
	frames(32)
	await snap("bd113_ready")
	if not wait_bell(1): return
	frames(4)
	print("final owners ",k.owner," encore ",k.encore," hp ",g.hp," weak ",g.boss.weak)
	check(k.duet and k.encore and f.phase=="rest" and g.boss.weak>2 and g.hp==8,"swap encore and no contact")
	await snap("bd113_encore")
	if not reach("idle"): return
	check(g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==g.DOCK,"normal attack cycle resumes")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.bell_index==0 and g.next_bell()==g.DOCK and not f.active and not k.encore,"retry clears echo")

func wait_bell(i):
	for j in 200:
		if k.fired[i]: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing bell "+str(i)+" phase "+f.phase)
	return false

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	for i in 4: g.free_build.advance()
	g.wave=4
	g.free_build.roads[2]=2
	g.free_build.roads[3]=9
	if form>=0: check(g.growth.take(mask,form),"shape")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.boss.pattern=2
	g.boss.speed=0
	g.boss.cd=0
	frames(1)
	return reach("warn")

func shoot(point,i):
	g.manual=true
	g.cursor=point
	g.choose_aim()
	check(k.preview(g,i),"aligned "+str(g.current()))
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF

func single_mask():
	if not rig(g.FOX,g.CROW,g.growth.WIDE): return
	shoot(f.bells[0],0)
	check(k.owner==[g.FOX,g.FOX] and k.width(1)==k.rules.wide,"one full moon turns both")
	frames(64,Vector2.LEFT)
	var locked=k.dir[1]
	if not wait_bell(0): return
	check(k.dir[1]==locked and g.boss.frost==2,"far bell keeps aim, first frost")
	var t=g.elapsed
	if not wait_bell(1): return
	var interval=(f.p.distance_to(f.bells[1])-f.p.distance_to(f.bells[0]))/(echo.rules.speed*echo.rules.rate)
	check(absf(g.elapsed-t-interval)<=DT,"actual slowed interval")
	check(k.duet and not k.encore and k.flashes[0]==0 and g.boss.ice>0 and g.hp==8,"solo duet freezes without encore")
	await snap("bd113_solo")

func switched():
	if not rig(g.CROW,g.FOX,g.growth.FOCUSED): return
	shoot(f.bells[0],0)
	check(k.owner[0]<0,"arrow not teleported")
	key(KEY_Q)
	g.attack_cd=INF
	frames(16)
	check(k.owner[0]==g.CROW and k.partner[0]==g.FOX,"Q does not change flying arrow")
	frames(55,Vector2.LEFT)
	if not wait_bell(0): return
	var age=g.elapsed
	check(not k.available(g,0) and k.available(g,1),"turn windows independent")
	frames(56)
	check(not k.spent,"far bell still accepts late move")
	shoot(f.bells[1],1)
	check(k.owner[1]==g.FOX,"physical blade turns far bell in bonus time")
	var a=g.dealt[g.CROW]
	var b=g.dealt[g.FOX]
	if not wait_bell(1): return
	var extra=k.rules.focused_damage*k.rules.encore_scale*1.25
	print("keeper gap ",g.elapsed-age," bonus ",g.dealt[g.CROW]-a," second ",g.dealt[g.FOX]-b)
	check(k.encore and k.flashes[0]>0 and k.flashes[1]>0,"encore visible")
	check(is_equal_approx(g.dealt[g.CROW]-a,extra) and is_equal_approx(g.dealt[g.FOX]-b,k.rules.damage),"encore uses original power, no repeated assist")
	var hp=g.boss.hp
	check(not k.sound(g,0) and not k.sound(g,1) and g.boss.hp==hp,"no duplicate payout")

func skills():
	if not rig(g.STAG,g.WOLF): return
	var post=g.zone("post",f.bells[0]+Vector2.UP*80,4.0)
	post.cd=4
	shoot(post.p,0)
	check(k.owner==[g.STAG,-1],"post relay reaches near bell")
	key(KEY_Q)
	g.deck=[g.WIND]
	key(KEY_E)
	check(k.owner==[g.STAG,g.WOLF] and g.card_cd>0 and g.other_card_cd<=0,"gust chooses unturned bell")
	g.attack_cd=INF
	frames(65,Vector2.LEFT)
	if not wait_bell(0): return
	check(g.boss.burn>0,"reserve wolf ignites")
	if not wait_bell(1): return
	check(k.encore and k.duet and g.hp==8,"mixed relay encore")
	if not rig(g.WOLF,g.STAG): return
	shoot(f.bells[1],1)
	frames(22)
	check(k.owner==[-1,g.WOLF],"pellets can pre-turn far bell")
	frames(94,Vector2.LEFT)
	if not wait_bell(0): return
	check(not k.available(g,0) and echo.speed==echo.rules.speed and k.owner[1]==g.WOLF,"late near bell locked, far bell kept")
	if not wait_bell(1): return
	check(not k.duet and f.phase=="ring" and g.boss.weak<=0,"one return cannot clear the ring")
	if not rig(g.CROW,g.FOX): return
	frames(110,Vector2.LEFT)
	g.subtle=true
	if not wait_bell(0): return
	frames(15)
	await snap("bd113_relock")
	g.subtle=false

func deadlines():
	if not rig(g.CROW,g.FOX): return
	frames(73,Vector2.LEFT)
	if not reach("ring"): return
	check(not k.sound(g,1) and not k.fired[1],"no out of order sound")
	# Fire a deliberate arrow too late to turn the near bell. The far
	# bell still accepts a gust, even if the hunter now stands at bell 1.
	g.hero=g.CENTER+Vector2.UP*135
	for j in 80:
		if f.p.distance_to(f.bells[0])-f.radius<9: break
		frames(1)
	shoot(f.bells[0],0)
	frames(20)
	check(k.owner[0]<0 and k.fired[0] and not k.fired[1],"late arrow cannot turn a closed bell")
	g.hero=g.CENTER+Vector2.RIGHT*80
	check(k.skill_target(g)==1,"E skips spent near bell")
	key(KEY_E)
	check(k.owner==[-1,g.CROW],"far bell remains interactive")
	if not rig(g.FOX,g.CROW,g.growth.WIDE): return
	shoot(f.bells[0],0)
	frames(75,Vector2.LEFT)
	if not reach("ring"): return
	var keeper=g.boss
	keeper.hp=1
	frames(64)
	check(g.win and g.kills==1 and not f.active and not echo.active and k.owner==[-1,-1],"lethal first return cancels the second")
	if not rig(g.FOX,g.CROW,g.growth.WIDE): return
	shoot(f.bells[0],0)
	frames(75,Vector2.LEFT)
	if not reach("ring"): return
	var left=f.p.distance_to(f.bells[0])
	echo.tick(g,left/echo.rules.speed+0.4)
	check(k.fired==[true,false] and absf(f.radius-left-0.4*echo.speed)<0.01,"partial frame uses reduced speed")
	echo.tick(g,1.3)
	check(k.duet and not k.encore and f.phase=="rest","large frame resolves both bells in order")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/dock113-"+DisplayServer.get_name()+".dat"
	f=g.dock
	k=g.chimes
	echo=g.bell_dock
	await natural()
	g.save_path=""
	await single_mask()
	switched()
	await skills()
	deadlines()
	print("bell dock play failures: ",errors)
	quit(int(errors>0))
