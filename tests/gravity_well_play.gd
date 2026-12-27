extends "res://tests/tide_sail_play.gd"

var s

func reach(state):
	for i in 210:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+state+" got "+f.phase+" at "+str(g.elapsed))
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=9801
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare hunter")
	for act in 3:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","early growth")
			key(KEY_1)
		finish_act()
		if act<2: key(KEY_ENTER)
	for i in range(g.free_build.rules.roads[3].size()-7): previous_road()
	check(g.well_selected and g.free_build.roads[3]==7 and g.free_road_name()=="引星井","new fourth road")
	await snap("gw_menu")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.well_selected,"camp restore")
	key(KEY_ENTER)
	check(f.active and not g.wire.active and g.raid.is_empty(),"isolated well")
	if not reach("track"): return
	frames(30)
	await snap("gw_track")
	if not reach("lock"): return
	frames(12,Vector2.UP)
	await snap("gw_lock")
	frames(42,Vector2.UP)
	if not reach("pull"): return
	frames(23)
	print("pull ",f.members.size()," hero ",g.hero," at ",f.p)
	await snap("gw_pull")
	if not reach("open"): return
	print("first well ",g.elapsed," hp ",g.hp," targets ",f.members.size()," hero ",g.hero," enemy ",f.foe.hp)
	check(f.hits==0 and s.launches==0,"walk out and no automatic sling")
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	await snap("gw_open")
	check(f.members.any(func(e):return e.has("star_core")),"ice bursts leave stars")
	check(s.preview(g),"crosshair on blue core")
	for i in 54:
		if s.launches>0: break
		frames(1)
	check(s.launches==1,"real first arrow")
	frames(8)
	await snap("gw_single")
	var total=s.launches
	key(KEY_E)
	print("E ",s.launches," left ",f.members.size()," casts ",g.free_build.casts)
	check(s.launches>total and g.card_cd>0 and g.other_card_cd<=0,"E volley with normal cooldown")
	frames(12)
	await snap("gw_volley")
	g.manual=false
	frames(28)
	print("impacts ",s.hits," pool ",s.pool.size()," hp ",g.hp)
	check(s.hits>0 and s.flights.is_empty(),"hit the astrologer")
	await snap("gw_hit")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and not s.launches and s.flights.is_empty(),"retry clears encounter")

func rig(mask,form):
	g.new_hunt()
	g.pair=[mask,(mask+1)%4]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=7
	if form>=0: check(g.growth.take(mask,form),"take shape")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=1.999
	frames(1)
	if f.phase!="track":
		check(false,"missing caster")
		return false
	for e in g.enemies:
		if e==f.foe: continue
		e.speed=0
		e.hp=600
		e.maxhp=600
	if not reach("lock"): return false
	frames(50,Vector2.UP)
	if not reach("open"): return false
	g.manual=true
	g.cursor=f.p
	g.choose_aim()
	return true

func shape(mask,form):
	if not rig(mask,form): return
	var who=str([mask,form])
	check(s.preview(g),"in reach "+who)
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if mask in [g.CROW,g.WOLF]:
		check(s.launches==0,"needs real contact")
		key(KEY_Q)
		g.attack_cd=INF
	frames(10)
	check(s.launches==1 and s.flights.size()==1 and s.flights[0].owner==mask,"one sling per attack "+who)
	frames(25)
	check(s.hits==1 and s.flights.is_empty() and s.pool.all(func(a):return a.is_empty()),"one hit, clean pool "+who)
	g.manual=false

func last_throw():
	if not rig(g.FOX,g.growth.FOCUSED): return
	var mage=f.foe
	var team=f.members.duplicate()
	check(team.size()==4,"four captives")
	if team.size()!=4: return
	g.cursor=g.hero+Vector2.UP*160
	g.choose_aim()
	check(not s.preview(g),"narrow blade misses behind")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	check(s.launches==0,"miss does not use a body")
	g.chill(team[0],3,g.CROW,false)
	g.ignite(team[1],0,g.WOLF,false)
	g.damage(team[0],9999,false,g.CROW)
	g.damage(team[1],9999,false,g.WOLF)
	var before=g.kills
	check(team[0].has("star_core") and team[1].has("star_core") and f.members.size()==4,"both elements saved")
	var nearby=g.spawn(0,mage.p+Vector2.RIGHT*44)
	nearby.speed=0
	nearby.hp=500
	nearby.maxhp=500
	f.left=DT
	key(KEY_E)
	check(s.flights.size()==4 and s.remaining(f)==0,"four objects per well")
	key(KEY_Q)
	key(KEY_E)
	g.attack_cd=INF
	frames(2)
	check(f.phase=="resolve" and s.launches==4 and s.flights.all(func(a):return a.owner==g.FOX),"late casts keep owner and cap")
	frames(25)
	check(mage.ice>0 and mage.burn>0 and mage.fire_owner==g.FOX,"cold and fire carry over")
	check(s.reaction=="飞焰" and nearby.burn>0 and nearby.fire_owner==g.FOX,"ice then fire spreads to a bystander")
	await snap("gw_elements")
	frames(12)
	check(s.hits==4 and f.phase=="idle" and s.flights.is_empty() and g.kills==before,"no double credit and no lost last shot")
	check(s.pool.size()==4 and s.pool.all(func(a):return a.is_empty()),"bounded pool is scrubbed")
	g.manual=false

func cold_chain():
	if not rig(g.STAG,g.growth.WIDE): return
	var core=f.members[0]
	g.chill(core,3,g.CROW,false)
	g.damage(core,9999,false,g.CROW)
	g.ignite(f.foe,0,g.WOLF,false)
	var nearby=g.spawn(0,f.foe.p+Vector2.RIGHT*48)
	nearby.speed=0
	nearby.hp=500
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	frames(23)
	check(s.reaction=="群冻" and nearby.ice>0,"return frost into a burning caster to freeze nearby pursuers")
	g.manual=false

func refill():
	if not rig(g.WOLF,g.growth.WIDE): return
	var held=f.members.duplicate()
	for e in held: e.erase("orbiting")
	f.members.clear()
	for e in held: e.p=f.p+Vector2.RIGHT*145
	key(KEY_E)
	check(s.launches==4 and s.flights.size()==4,"E refills from nearby enemies")
	var bodies=s.flights.map(func(a):return a.body)
	g.activate("title")
	check(s.flights.is_empty() and bodies.all(func(e):return not e.has("well_fired")),"title cleans a volley in flight")
	g.manual=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/gravity-well-"+DisplayServer.get_name()+".dat"
	f=g.well
	s=g.sling
	await natural()
	g.save_path=""
	g.subtle=true
	for mask in 4:
		for form in [-1,g.growth.WIDE,g.growth.FOCUSED]: shape(mask,form)
	await last_throw()
	cold_chain()
	refill()
	print("gravity well play failures: ",errors)
	quit(int(errors>0))
