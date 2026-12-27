extends "res://tests/tide_sail_play.gd"

var b

func reach(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=10307
	for i in range(g.free_build.rules.roads[0].size()-6): previous_road()
	check(g.free_road_name()=="雾菇林" and g.mist_selected,"choose grove")
	await snap("mg103_menu")
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty() and f.active,"only basic E")
	if not reach("grow"): return
	frames(23)
	check(f.caps.all(func(c):return c.state=="wild") and b.skill_count(g)==1,"no automatic activation")
	await snap("mg103_open")
	g.manual=true
	g.cursor=f.caps[0].p
	g.choose_aim()
	check(b.preview(g,f.caps[0]) and not b.preview(g,f.caps[1]),"first cap alone is the root")
	await snap("mg103_aim")
	for i in 50:
		if f.caps[0].state=="lit": break
		frames(1)
	g.manual=false
	check(f.caps[0].state=="lit" and f.caps[1].state=="wild","player lights first")
	frames(13)
	await snap("mg103_hop")
	if not reach("flash"): return
	print("natural row ",g.elapsed," hp ",g.hp," ",b.notice)
	check(b.count==3 and b.hits>0 and g.elapsed<9 and f.caps.all(func(c):return c.partner==g.FOX and not c.shot),"opening clear")
	frames(4)
	await snap("mg103_burst")
	if not reach("idle"): return
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and b.count==0 and f.caps.is_empty() and f.index==0,"retry")
	if not reach("grow"): return
	key(KEY_E)
	if not reach("idle"): return
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","nine-second offer")
	key(KEY_2)
	check(g.growth.FOCUSED in g.growth.owned[g.CROW],"focused pick")
	g.elapsed=9.999
	frames(1)
	check(f.index==2 and f.caps.size()==4,"second formation after draft")

func rig(mask,sub,event=1,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.roads[0]=6
	if form>=0: check(g.growth.take(mask,form),"growth shape")
	g.launch_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.free_build.picks=2
	f.index=event-1
	g.elapsed=f.rules.events[event-1]-0.001
	frames(1)
	g.enemies.clear()
	check(f.index==event and f.phase=="grow","formation "+str(event))

func shoot(pos):
	g.cursor=pos
	g.manual=true
	g.choose_aim()
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF

func body(pos):
	var e=g.spawn(0,pos)
	e.hp=400
	e.maxhp=e.hp
	e.speed=0.0
	return e

func split():
	rig(g.CROW,g.STAG,3)
	frames(28)
	await snap("mg103_link")
	shoot(f.caps[2].p)
	key(KEY_Q)
	g.attack_cd=INF
	frames(17)
	check(f.caps[0].state=="lit" and f.caps[0].from==f.caps[2].p,"stag bridges the center from an in-flight arrow")
	await snap("mg103_cross")
	if not reach("flash"): return
	check(b.count==4 and f.caps.all(func(c):return c.owner==g.CROW and c.partner==g.STAG),"bridge retained after Q")
	rig(g.CROW,g.WOLF,3)
	g.subtle=true
	shoot(f.caps[2].p)
	frames(36)
	check(b.count==2 and f.caps[0].state=="wild","split not always linked")
	var hot=body(f.caps[2].p)
	frames(10)
	check(hot.burn>0 and hot.fire_owner==g.WOLF,"late arrival on fire trail")
	await snap("mg103_fire")
	if not reach("lock"): return
	await snap("mg103_lock")
	frames(42,Vector2.DOWN)
	frames(21)
	check(g.shots.filter(func(bullet):return bullet.has("mist_spore")).size()==2,"two spores from unlit cluster")
	await snap("mg103_miss")
	frames(78)
	check(g.hp==8,"sidestep after lock")
	g.subtle=false

func skill(mask):
	rig(mask,(mask+1)%4)
	if mask==g.WOLF: g.hero.x+=12
	g.manual=true
	g.cursor=f.caps[0].p
	g.choose_aim()
	var total=b.skill_count(g)
	check(total>0,"skill preview "+str(mask))
	g.request_card()
	g.manual=false
	g.attack_cd=INF
	frames(1)
	check(total==f.caps.filter(func(c):return c.state=="lit").size(),"E matches range "+str(mask))
	check(g.card_cd>0 and g.other_card_cd<=0 and b.skill_count(g)==0 and g.deck.is_empty(),"bare cooldown")
	frames(36)
	check(b.count==3,"all E shapes ignite "+str(mask))

func combat():
	rig(g.FOX,g.CROW,3,g.growth.WIDE)
	var frozen=body(f.caps[2].p+Vector2(35,0))
	shoot(f.caps[0].p)
	check(f.caps[0].state=="lit" and f.caps[2].state=="lit","full moon both clusters")
	frames(11)
	check(frozen.ice>0,"ice coat")
	await snap("mg103_ice")
	rig(g.CROW,g.FOX)
	var dragged=body(f.caps[0].p+Vector2(0,102))
	var start=dragged.p
	key(KEY_E)
	frames(15)
	check(dragged.p.x>start.x+20 and dragged.p.y<start.y,"fox drags toward next cap")
	rig(g.CROW,g.STAG)
	var far=body(f.caps[0].p+Vector2(0,170))
	key(KEY_E)
	frames(10)
	check(far.hp<400 and g.dealt[g.STAG]>0,"electric arc outside blast")
	rig(g.CROW,g.WOLF,3)
	key(KEY_E)
	frames(32)
	check(b.count==4 and g.card_cd>0,"frost ring lights both clusters")
	rig(g.FOX,g.CROW,4)
	var overlapping=body(f.caps[0].p+Vector2(70,0))
	key(KEY_E)
	frames(43)
	check(b.count==5 and overlapping.mist_hits==2,"five caps with two-hit ceiling")
	await snap("mg103_fork")

func shapes():
	for mask in 4:
		for form in [-1,g.growth.WIDE,g.growth.FOCUSED]:
			rig(mask,(mask+1)%4,1,form)
			shoot(f.caps[0].p)
			frames(56)
			check(b.count==3,"shape "+str([mask,form]))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/mist-grove-"+DisplayServer.get_name()+".dat"
	f=g.mist
	b=g.bloom
	await natural()
	g.save_path=""
	await split()
	for mask in 4: skill(mask)
	await combat()
	shapes()
	print("mist grove play failures: ",errors)
	quit(int(errors>0))
