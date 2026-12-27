extends "res://tests/tide_sail_play.gd"

var r

func visible_fish():
	return g.enemies.filter(func(e):return e.hp>0 and e.has("finfish"))

func reach(state):
	for i in 190:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=10003
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","early picks")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	for i in range(g.free_build.rules.roads[1].size()-7): previous_road()
	check(g.shoal_selected and g.free_road_name()=="月下浅滩" and g.free_build.roads[1]==7,"shoal route")
	await snap("ms100_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.shoal_selected,"shoal camp restore")
	key(KEY_ENTER)
	check(f.active and g.raid.is_empty() and not g.honey.active and not g.reed.active,"isolated route")
	if not reach("stalk"): return
	frames(11)
	await snap("ms100_stalk")
	check(r.caught==0 and f.fish.size()==2 and visible_fish().is_empty(),"invisible to automatic targeting")
	g.manual=true
	g.cursor=f.fish[1].p
	g.choose_aim()
	check(r.preview(g,f.fish[0]) and r.preview(g,f.fish[1]),"two ripples in one line")
	check(r.skill_count(g)==1,"only one in gust range")
	await snap("ms100_aim")
	for i in 50:
		if r.caught>=2: break
		frames(1)
	check(f.phase=="idle" and r.caught==2 and r.partner==g.FOX,"piercing shot and fox")
	print("initial catch ",g.elapsed," hp ",g.hp," total ",r.caught," visible ",visible_fish().size()," ",r.notice)
	g.manual=false
	frames(5)
	await snap("ms100_lift")
	frames(20)
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and r.caught==0 and r.notice.is_empty(),"restored fresh ambush")

func rig(mask,partner,card,form=-1,event=1):
	g.new_hunt()
	g.pair=[mask,partner]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=7
	g.free_build.select(0,false,card)
	if form>=0: check(g.growth.take(mask,form),"take attack form")
	g.launch_wave()
	g.free_build.picks=2
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=f.rules.events[event-1]-0.001
	frames(1)
	g.manual=false
	check(f.phase=="stalk" and f.index==event,"spawn ambush")

func shoot(at,swap=false):
	g.manual=true
	g.cursor=at
	g.choose_aim()
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if swap:
		key(KEY_Q)
		g.attack_cd=INF
	g.manual=false

func evade():
	rig(g.FOX,g.CROW,g.WIND,-1,2)
	g.subtle=true
	if not reach("lock"): return
	await snap("ms100_lock")
	frames(44,Vector2.DOWN)
	if not reach("leap"): return
	frames(14)
	await snap("ms100_leap")
	frames(20)
	check(f.hits==0 and g.hp==8 and visible_fish().size()==3,"low effects dodge and land")
	await snap("ms100_land")
	g.subtle=false

func combos():
	rig(g.CROW,g.STAG,g.THROW,g.growth.FOCUSED)
	var mark=f.fish[0].p
	shoot(mark,true)
	check(r.caught==0,"projectile travels before first reveal")
	frames(16)
	check(r.caught==2 and r.owner==g.CROW and r.partner==g.STAG and r.jumps==1 and g.dealt[g.STAG]>0,"one conductive jump after Q")
	await snap("ms100_chain")
	rig(g.FOX,g.CROW,g.WIND,g.growth.FOCUSED)
	frames(42)
	shoot(f.fish[0].p)
	check(r.caught==1 and g.combo_hits[g.FOX]>0,"frost then shatter on actual blade")
	await snap("ms100_ice")
	rig(g.STAG,g.WOLF,g.THROW,g.growth.WIDE,2)
	shoot(g.hero+Vector2.RIGHT*140)
	check(r.caught==0,"radial requires aiming at a ripple")
	shoot(f.fish[0].p)
	check(r.caught==3 and visible_fish().all(func(e):return e.burn>0 and e.fire_owner==g.WOLF),"radial stirs fan and lights fish")
	frames(3)
	await snap("ms100_fire")

func skills():
	rig(g.CROW,g.FOX,g.WIND)
	if not reach("lock"): return
	check(r.skill_count(g)==2,"wind ready")
	key(KEY_E)
	check(r.caught==2 and f.phase=="idle" and g.card_cd>0 and g.other_card_cd<=0,"wind lifts pair and uses only own E")
	frames(5)
	await snap("ms100_wind")
	rig(g.FOX,g.WOLF,g.THROW)
	g.manual=true
	g.cursor=f.fish[1].p
	g.choose_aim()
	check(r.skill_count(g)==1,"throw uses true landing point")
	g.request_card()
	g.manual=false
	check(r.caught==1 and f.fish[0].hidden and not f.fish[1].hidden and g.card_cd>0,"far ripple only")
	frames(3)
	await snap("ms100_throw")

func shape(mask,form):
	rig(mask,(mask+1)%4,g.WIND,form)
	frames(84)
	g.cursor=f.fish[0].p
	g.manual=true
	g.choose_aim()
	check(r.preview(g,f.fish[0]),"shape in reach "+str([mask,form]))
	shoot(g.cursor)
	frames(23)
	check(r.owner==mask and r.caught>0 and r.caught<=2 and not f.fish[0].hidden,"shape "+str([mask,form]))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/moon-shoal-"+DisplayServer.get_name()+".dat"
	f=g.shoal
	r=g.ripple
	await natural()
	g.save_path=""
	await evade()
	await combos()
	await skills()
	for mask in 4:
		for form in [-1,g.growth.WIDE,g.growth.FOCUSED]: shape(mask,form)
	print("moon shoal play failures: ",errors)
	quit(int(errors>0))
