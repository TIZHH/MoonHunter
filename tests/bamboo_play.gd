extends "res://tests/tide_sail_play.gd"

func wait_for(phase,limit=240):
	for i in limit:
		if f.phase==phase: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"expected "+phase+" at "+str(g.elapsed)+" got "+f.phase)
	return false

func camp_grove():
	g.new_hunt()
	g.hunt_seed=9004
	for i in range(g.free_build.rules.roads[0].size()-4): previous_road()
	check(g.free_build.roads[0]==4 and g.bamboo_selected and g.free_road_name()=="听风竹林","grove road")
	await snap("bm_camp")
	key(KEY_ENTER)
	check(f.active and not g.glade.active and not g.mill.active and not g.spiders.active and not g.ferry.active,"separate first act")
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare hunt")

func restart_grove():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.phase=="idle" and f.foe==null and not f.echoed,"restore bare grove")
	g.enemies.clear()
	g.shots.clear()
	g.next_spawn=INF
	g.attack_cd=INF

func natural():
	await camp_grove()
	if not wait_for("rustle"): return
	await snap("bm_rustle")
	frames(34,Vector2.UP)
	g.manual=true
	g.cursor=f.source
	frames(1)
	check(f.safe(g.hero) and g.bamboo_aim()==2,"stand behind cover and align")
	await snap("bm_aim")
	if not wait_for("exposed",125): return
	print("live ",f.reason," at ",g.elapsed," counters ",f.counters," hp ",g.hp," foe ",f.foe.hp if f.foe else 0," hits ",f.hits)
	check(f.owner==g.FOX and f.reason=="via" and f.counters==1,"real through bamboo")
	g.manual=false
	frames(12)
	await snap("bm_fox")
	var beast=f.foe
	if beast==null: return
	key(KEY_E)
	check(f.echoed and g.free_build.casts==1 and beast.ice>0,"frost ring also resolves at raccoon")
	frames(5)
	await snap("bm_echo")
	key(KEY_Q)
	var hp=beast.hp
	key(KEY_E)
	check(g.current()==g.FOX and g.other_card_cd>0 and g.card_cd>0 and g.free_build.casts==2 and beast.hp==hp,"no second echo from Q and E")

func shade():
	restart_grove()
	g.subtle=true
	if not wait_for("rustle"): return
	frames(33,Vector2.UP)
	key(KEY_Q)
	if not wait_for("wave"): return
	frames(35)
	await snap("bm_wave")
	if not wait_for("exposed"): return
	check(g.hp==8 and f.owner==g.CROW and f.foe.ice>0 and f.reason=="shade","shade triggers new reserve")
	var beast=f.foe
	await snap("bm_shade")
	key(KEY_E)
	check(f.echoed and beast.ice==0 and beast.hp<beast.maxhp-f.rules.masks[g.CROW].foe,"remote fox slash shatters crow frost")
	print("shade fox at ",g.elapsed," hp ",g.hp," post-shatter ",beast.hp)
	frames(7)
	await snap("bm_shatter")

func wide():
	restart_grove()
	g.subtle=false
	if not wait_for("wave",315): return
	frames(30)
	await snap("bm_danger")
	frames(24)
	check(f.reason=="hit" and g.hp==7,"one exposed hit")
	await snap("bm_hurt")
	if not wait_for("exposed"): return
	frames(11)
	await snap("bm_foe")
	key(KEY_E)
	check(not f.echoed and g.free_build.casts==1,"outside shadow E stays local")
	frames(160)
	check(g.mode=="growth" and f.phase=="idle" and g.hp==7,"first reward follows resolved wave")
	key(KEY_1)
	g.hero=g.CENTER
	g.attack_cd=INF
	if not wait_for("rustle"): return
	check(f.index==2 and f.source.x<g.hero.x and g.growth.WIDE in g.growth.owned[g.CROW],"left side with triple shot")
	var axis=g.hero.direction_to(f.source)
	g.manual=true
	g.cursor=g.hero+axis.rotated(0.27)*300
	g.choose_aim()
	check(g.bamboo_aim()==2,"different arrows span both groves")
	await snap("bm_wide")
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	key(KEY_Q)
	if not wait_for("exposed",60): return
	print("wide ",f.reason," owner ",f.owner," mask ",g.current())
	check(f.reason=="via" and f.owner==g.FOX and g.current()==g.FOX,"volley remembers partner after switch")
	g.manual=false
	frames(140)
	g.elapsed=20.999
	frames(1)
	check(g.mode=="growth","second draft")
	key(KEY_1)
	if not wait_for("rustle"): return
	check(f.index==3 and not f.echoed,"third ambush reset")
	finish_act()
	key(KEY_ENTER)
	check(g.wave==1 and not f.active and f.foe==null and not f.counters and g.reed.active,"second act clears grove")

func weapon(mask):
	g.new_hunt()
	g.pair=[mask,g.CROW]
	g.free_build.roads[0]=4
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	if not wait_for("rustle"): return
	if mask==g.FOX: g.hero=f.source+Vector2.LEFT*110
	g.manual=true
	g.cursor=f.source
	g.choose_aim()
	check(g.bamboo_aim()==1,"direct reticle")
	g.attack_cd=0
	frames(38)
	check(f.reason=="manual" and f.counters==1 and f.owner==g.CROW,"direct manual "+g.MASKS[mask])
	g.manual=false
	g.hero=f.cover+f.axis*60
	key(KEY_E)
	check(f.echoed and g.free_build.casts==1,"echo from cover "+g.MASKS[mask])
	if mask in [g.WOLF,g.STAG]:
		var kind="wall" if mask==g.WOLF else "post"
		var zones=g.zones.filter(func(z): return z.k==kind and z.mult>0)
		print(kind," positions ",zones.map(func(z):return z.p)," hero ",g.hero," grove ",f.cover," foe ",f.source)
		check(zones.size()==2 and zones[0].p.distance_to(zones[1].p)>2*f.radius,"two distinct active E zones "+kind)
		if mask==g.WOLF:
			check(zones[0].p.distance_to(f.source)<1 and zones[1].p.distance_to(g.hero)<100,"remote wall and normal wall")
		else:
			check(zones[0].p.distance_to(f.source)<zones[0].technique.radius and zones[1].p==f.source,"both posts in reach and original aim preserved")
			await snap("bm_posts")
		if mask==g.WOLF: check(g.traits.road!=null and g.traits.road.mult==0,"passive burn lane remains separate")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/bamboo-"+DisplayServer.get_name()+".dat"
	f=g.bamboo
	await natural()
	await shade()
	await wide()
	g.save_path=""
	for m in [g.FOX,g.WOLF,g.STAG]: await weapon(m)
	print("bamboo play failures: ",errors)
	quit(int(errors>0))
