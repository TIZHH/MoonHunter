extends "res://tests/tide_sail_play.gd"

var net
var assist

func until_time(seconds):
	for i in 320:
		if g.elapsed>=seconds: return
		frames(1)
	check(false,"stalled at "+str(g.elapsed))

func natural():
	g.new_hunt()
	g.hunt_seed=6603
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare start")
	for t in [9,21]:
		g.elapsed=t-0.001
		frames(1)
		check(g.mode=="growth","opening draft")
		key(KEY_2 if t==9 else KEY_1)
	finish_act()
	key(KEY_G)
	key(KEY_G)
	check(g.free_road_name()=="雾潮栈桥","select bridge")
	await snap("tt_menu")
	key(KEY_ENTER)
	frames(195)
	check(f.valid() and g.crab.protects(g.hero),"live hook and shelter")
	if not f.valid(): return
	g.cursor=f.p
	g.manual=true
	var hook=f.foe
	for i in 45:
		if net.active: break
		frames(1)
	check(net.active and net.latched and net.partner==g.FOX,"first pierce anchors net")
	if not net.active: return
	var p=net.p
	g.cursor=g.hero+Vector2.LEFT*320
	frames(13,Vector2.RIGHT)
	check(net.p.x>p.x+40 and is_equal_approx(net.p.y,p.y),"horizontal tracking")
	await snap("tt_rope")
	print("first tow ",g.elapsed," hero ",g.hero," ice ",hook.ice," hp ",hook.hp," net ",net.targets.size())
	until_time(4.51)
	await snap("tt_freeze")
	check(g.hp==8 and not g.stage.struck and assist.left>0 and not net.active,"shelter earns a response")
	until_time(4.86)
	print("natural ",assist.notice," hits ",assist.counters," hp ",g.hp)
	check(assist.counters==1 and assist.partner==g.FOX,"natural fox response")
	await snap("tt_response")
	g.manual=false
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.wave==1 and f.active and f.counters==0 and not net.active and assist.counters==0,"bridge resume clean")

func rig(mask,partner,card):
	g.new_hunt()
	g.pair=[mask,partner]
	g.free_build.advance()
	g.wave=1
	g.free_build.roads[1]=2
	g.free_build.select(0,false,card)
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.stage.group_index=1
	g.attack_cd=INF
	g.elapsed=3.1
	g.hero=Vector2(635,142)
	g.stage.tick(g,DT)
	var hook=g.foes.spawn(g,"hook",g.hero+Vector2(320,104))
	hook.hp=500
	hook.maxhp=500
	hook.dir=hook.p.direction_to(g.hero)
	g.foes._warn(g,hook,g.foes.rules.hook,g.hero,false)
	g.manual=true
	g.cursor=f.p
	g.attack_cd=0
	frames(1)
	g.attack_cd=INF
	for i in 30:
		if net.active: break
		frames(1)
	g.manual=false
	check(net.active and not net.latched and net.goal!=null,"outside lane "+str(mask))
	return hook

func drag():
	g.subtle=false
	var hook=rig(g.FOX,g.STAG,g.WIND)
	if not net.active: return
	var mob=g.spawn(0,g.hero+Vector2(75,90))
	mob.hp=500
	mob.speed=0
	await snap("tt_off")
	frames(18,Vector2.DOWN)
	check(net.latched and net.caught==1 and mob.p.y==hook.p.y,"drag down and catch a pursuer")
	var anchor=net.p
	key(KEY_Q)
	g.attack_cd=INF
	frames(16,Vector2.UP)
	check(net.p==anchor and g.current()==g.STAG and net.partner==g.STAG,"return to safety without losing net")
	await snap("tt_anchor")
	until_time(4.52)
	check(assist.left>0 and g.stage.frozen==2 and not g.stage.struck,"double tide freeze")
	until_time(4.88)
	check(assist.counters==1 and g.dealt[g.STAG]>0 and assist.partner==g.STAG,"chain once with original partner")
	await snap("tt_chain")
	until_time(5.15)
	check(assist.counters==1 and not net.active,"no double pay")

func skills():
	g.subtle=true
	rig(g.WOLF,g.CROW,g.WIND)
	# Leave less than a second for the fire wall to stack frost before high tide.
	until_time(3.82)
	check(assist.can_wind(g),"can wind to nearby lane")
	key(KEY_E)
	check(net.latched and g.card_cd>0 and g.other_card_cd<=0,"E gust latches and casts")
	frames(5)
	await snap("tt_gust")
	until_time(4.88)
	check(assist.counters==1 and assist.partner==g.CROW and g.dealt[g.CROW]>0,"gust sets up frost pierce")
	rig(g.STAG,g.WOLF,g.THROW)
	var dest=Vector2(781,298)
	check(assist.can_throw(g,dest) and not assist.can_throw(g,g.hero),"only a valid throw to water")
	g.manual=true
	g.cursor=dest
	g.request_card()
	g.manual=false
	check(net.latched and net.p.is_equal_approx(dest) and g.card_cd>0,"actual throw destination")
	frames(3)
	await snap("tt_throw")
	until_time(4.88)
	check(assist.counters==1 and assist.partner==g.WOLF and g.dealt[g.WOLF]>0,"throw sets up flame blast")
	g.subtle=false

func denied():
	var hook=rig(g.FOX,g.STAG,g.WIND)
	frames(18,Vector2.DOWN)
	g.chill(hook,3)
	until_time(4.88)
	check(assist.counters==0 and g.stage.frozen==0,"ordinary freeze cannot arm a tow response")
	rig(g.FOX,g.STAG,g.WIND)
	frames(36,Vector2.DOWN)
	g.invul=2.0
	until_time(4.88)
	check(g.hp==8 and g.stage.frozen==1 and assist.counters==0,"invulnerability alone does not count as shelter")

func hazard():
	rig(g.FOX,g.CROW,g.WIND)
	frames(36,Vector2.DOWN)
	check(net.latched and not g.crab.protects(g.hero) and g.stage._inside(g,g.hero),"exposed in water")
	await snap("tt_risk")
	until_time(4.86)
	check(g.hp==7 and g.stage.struck and g.stage.frozen>0 and assist.counters==0 and not net.active,"hit by water denies partner")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/tide-tow-"+DisplayServer.get_name()+".dat"
	f=g.reversal
	net=g.tow
	assist=g.tow_assist
	await natural()
	g.save_path=""
	await drag()
	await skills()
	await hazard()
	denied()
	print("tide tow play failures: ",errors)
	quit(int(errors>0))
