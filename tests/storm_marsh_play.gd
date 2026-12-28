extends "res://tests/tide_sail_play.gd"

var s

func reach(state,limit=185):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=11601
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","first act draft")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-10): previous_road()
	check(g.marsh_selected and g.free_road_name()=="雷雨泽","storm marsh from reeds")
	await snap("sm116_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.marsh_selected,"camp reloaded")
	key(KEY_ENTER)
	check(f.active and g.next_card()==g.WIND and not g.gale.active,"fixed wind")
	if not reach("rise"): return
	frames(16)
	await snap("sm116_rise")
	if not reach("charge"): return
	frames(10)
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	check(s.preview(g).x>f.p.x and s.skill_goal(g).x<f.p.x,"attack and pull aim at opposite shores")
	await snap("sm116_aim")
	if not reach("fly",45): return
	g.manual=false
	frames(9)
	await snap("sm116_fly")
	if not reach("shock"): return
	print("natural hits ",s.hits," hp ",g.hp," time ",g.elapsed," goal ",s.goal," end ",s.end)
	check(f.friendly and s.hits>=1 and s.owner==g.CROW and s.partner==g.FOX and g.free_build.casts==0,"crow / fox counter on the first group")
	check(s.end.x>s.goal.x and f.foe==null and g.hp==8,"focused electricity, no hunter harm")
	await snap("sm116_shock")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.index==0 and not f.friendly and s.owner==-1 and s.notice.is_empty(),"retry clears airborne data")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=g.free_build.rules.roads[1].find("marsh")
	if form>=0: check(g.growth.take(mask,form),"form")
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.free_build.picks=2
	g.elapsed=f.rules.events[0]-0.001
	frames(1)
	if not reach("charge"): return false
	g.enemies.assign([f.foe])
	return true

func body(offset):
	var e=g.spawn(0,f.p+offset)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func manual_shot():
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	var projected=s.preview(g)
	check(projected!=Vector2.ZERO,"valid launch preview "+str(g.current()))
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF
	return projected

func masks():
	for m in 4:
		var sub=(m+1)%4
		var wide=m%2==1
		if not rig(m,sub,g.growth.WIDE if wide else g.growth.FOCUSED): return
		var projected=manual_shot()
		if m==g.CROW:
			check(f.phase=="charge","arrow still in flight")
			key(KEY_Q)
		if not reach("fly",30): return
		check(s.goal.is_equal_approx(projected) and s.owner==m and s.partner==sub,"actual impact matches original pair")
		g.shots.clear()
		var center=body(Vector2(65,10))
		var side=body(Vector2(195,72))
		var far=body(Vector2(295,0))
		var outer=body(Vector2(65,170))
		if m==g.FOX: await snap("sm116_wet")
		if not reach("shock",30): return
		if m==g.FOX: await snap("sm116_stun")
		check(s.hits==2 and center.bound_until>g.elapsed,"two hits and one stun")
		check((side.get("bound_until",0)>g.elapsed)==wide,"wide bank")
		check((far.get("bound_until",0)>g.elapsed)==(not wide),"focused bank")
		check(not outer.has("bound_until"),"outside the water")
		match sub:
			g.FOX: check(is_equal_approx(center.hp,500-s.rules.shock-s.rules.slash),"one fox strike in overlap")
			g.WOLF: check(center.burn>0 and center.fire_owner==sub,"ignition")
			g.STAG: check(side.hp<500 or outer.hp<500,"relay outside lane")
			g.CROW: check(center.ice>0,"freeze")
		var hp=center.hp
		s.resolve(g)
		check(center.hp==hp and f.hits==0,"no second discharge")

func skills():
	if not rig(g.CROW,g.FOX): return
	var dest=s.skill_goal(g)
	key(KEY_E)
	check(g.card_cd>0 and g.free_build.casts==1 and f.phase=="fly" and s.goal==dest and dest.x<g.hero.x,"wind toward hunter")
	key(KEY_Q)
	check(g.other_card_cd>0 and g.card_cd<=0 and s.owner==g.CROW,"reserve keeps its own E")
	frames(8)
	await snap("sm116_pull")
	if not reach("shock",30): return
	if not rig(g.CROW,g.FOX): return
	key(KEY_Q)
	g.manual=true
	g.cursor=f.p+Vector2.UP*90
	check(s.skill_goal(g)==Vector2.ZERO,"throw misses")
	g.cursor=f.p
	g.choose_aim()
	dest=s.skill_goal(g)
	await snap("sm116_throw")
	g.request_card()
	g.manual=false
	check(f.phase=="fly" and s.owner==g.FOX and s.goal==dest and dest.x>f.p.x,"throw toward far shore")
	if not reach("shock",30): return
	if not rig(g.CROW,g.FOX): return
	g.free_build.mains[0]=g.BAIT
	g.free_build.apply(g)
	key(KEY_E)
	check(f.phase=="charge" and not f.friendly,"decoy cannot launch")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	frames(15)
	check(f.phase=="charge" and f.foe.hp<f.rules.hp,"automatic hit only damages")

func danger():
	if not rig(g.CROW,g.FOX): return
	g.subtle=true
	frames(27)
	g.chill(f.foe,3,g.CROW)
	frames(27)
	await snap("sm116_frost")
	frames(205)
	check(f.phase=="charge" and f.frozen and f.left<0.7,"late warning after frost extension")
	await snap("sm116_danger")
	if not reach("shock",50): return
	check(g.hp==7 and f.hits==1 and not f.friendly,"unanswered shock hurts once")
	await snap("sm116_red")
	g.subtle=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/marsh116-"+DisplayServer.get_name()+".dat"
	f=g.marsh
	s=g.marsh_surge
	await natural()
	g.save_path=""
	await masks()
	await skills()
	await danger()
	print("storm marsh play failures: ",errors)
	quit(int(errors>0))
