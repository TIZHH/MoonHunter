extends "res://tests/ferry_play.gd"

func until(phase,limit=240):
	for i in limit:
		if f.phase==phase: return true
		frames(1)
	check(false,"expected "+phase+" got "+f.phase)
	return false

func forest():
	g.new_hunt()
	g.hunt_seed=8500
	key(KEY_G)
	key(KEY_G)
	check(g.forest_route() and g.free_road_name()=="林间初猎","forest path")
	await snap("net_menu")
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	frames(545)
	check(g.mode=="growth" and g.free_build.offers.front()==[g.CROW,0],"natural first growth")
	key(KEY_1)
	frames(4)
	check(g.spider_art.visible(g),"brief warning after first pick")
	if not until("charge"): return
	check(g.raid.is_empty() and f.index==1,"pair replaces raid")
	g.manual=true
	g.cursor=f.source
	await snap("net_charge")
	if not until("sweep"): return
	print("live sweep ",g.elapsed," s, life ",g.hp," mask ",f.owner," links ",g.crow_links.counters)
	check(f.friendly and f.owner==g.FOX and f.counters==1,"fan arrows claim the net")
	g.manual=false
	frames(13)
	await snap("net_take")
	key(KEY_Q)
	frames(39)
	check(f.owner==g.FOX,"Q preserves launch owner")
	await snap("net_live")
	if not until("idle"): return
	print("live hits ",f.hits," kills ",g.kills)

func retry(fox=false,focused=false):
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and f.owner<0 and f.counters==0,"restart clears net")
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=8.999
	if fox: key(KEY_Q)
	frames(1)
	key(KEY_2 if focused else KEY_1)
	check(g.growth.owned[g.current()]==[4 if focused else 0],"form selected")
	until("charge")

func frost():
	retry()
	g.manual=true
	g.cursor=f.source
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	if not until("sweep"): return
	check(f.friendly and f.expanded and g.crow_links.counters==1,"one volley triggers partner and web")
	var victim=g.spawn(0,g.hero+f.dir*65)
	victim.hp=240
	victim.maxhp=240
	victim.speed=0
	key(KEY_E)
	g.attack_cd=INF
	check(victim.ice>0 and g.card_cd>0,"frost ring sets up fox shatter")
	var cut=f.rules.masks[g.FOX]
	var expected=victim.hp-cut.damage-cut.shatter
	await snap("net_frozen")
	frames(49)
	print("after fox sweep ",victim.hp," ice ",victim.ice," hits ",f.hits)
	check(victim.ice<=0 and victim.hp==expected and f.hits==1 and g.hp==8,"fox web shatters frozen enemy")
	await snap("net_shatter")
	g.manual=false

func moon():
	g.subtle=true
	retry(true)
	g.attack_cd=0
	frames(36,-f.dir)
	check(f.friendly and f.expanded and f.owner==g.CROW,"walk up and slash both with full moon")
	await snap("net_moon")
	frames(40)
	await snap("net_cold")

func evade():
	retry()
	var target=f.a
	g.manual=true
	g.cursor=target
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	frames(34)
	check(f.lit[0] and not f.lit[1] and not f.friendly,"one tip marked")
	await snap("net_one")
	g.manual=false
	frames(35,Vector2.UP)
	if not until("sweep"): return
	await snap("net_evade")
	if not until("idle"): return
	check(g.hp==8 and f.counters==0,"walk outside the lane")
	g.elapsed=20.999
	frames(1)
	check(g.mode=="growth","second upgrade")
	key(KEY_1)
	if not until("charge"): return
	check(f.index==2 and not f.lit.has(true),"second wave has fresh ends")
	if not until("sweep"): return
	frames(22)
	await snap("net_red")
	if not until("idle"): return
	check(g.hp==7 and f.hit_player,"unanswered net hits once")

func pierce():
	retry(false,true)
	var goal=f.a+Vector2.UP*72
	for i in 100:
		if g.hero.distance_to(goal)<4: break
		frames(1,goal-g.hero)
	g.cursor=f.b
	g.manual=true
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	await snap("net_pierce")
	if not until("sweep"): return
	check(f.expanded and f.owner==g.FOX and g.crow_links.counters==1,"one piercing arrow along the thread")
	print("piercing shot claimed at ",g.elapsed)
	frames(12)
	await snap("net_pierced")
	g.manual=false

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/loom-spiders-"+DisplayServer.get_name()+".dat"
	f=g.spiders
	await forest()
	await frost()
	await moon()
	await evade()
	await pierce()
	print("loom spiders play failures: ",errors)
	quit(int(errors>0))
