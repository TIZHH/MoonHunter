extends "res://tests/roads.gd"

const DT=1.0/60
var c

func step(n,walk=Vector2.ZERO):
	g.walking=walk
	for i in n:
		if g.mode=="fight": g.step(DT)
	g.walking=Vector2.ZERO

func bridge(mask,card=-1):
	g.pair=[mask,g.STAG if mask!=g.STAG else g.CROW]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	if card>=0:
		g.collection=[card]
		g.deck=[0]
		g.other_deck=[0]
	g.wave=1
	g.start_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.stage.group_index=g.stage.rules[1].groups.size()
	g.attack_cd=INF
	step(181)
	check(c.shelled and c.protects(g.hero) and g.stage.warning,"opening shelter")

func mob(pos):
	var e=g.spawn(0,pos)
	e.speed=0
	e.hp=300
	e.maxhp=300
	return e

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	c=g.crab
	# The public play code must retain its first reward and the new rules.
	var code="J222-22VA-4ZZ"
	g.activate("code")
	for letter in code: press(letter.unicode_at(0))
	await snap("shell_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	g.finish_wave()
	check(g.choices==[g.ECHO,g.FIRE,g.WIND],"first reward order for published example")
	await snap("shell_reward")
	g.activate("pick_reward",g.choices.find(g.WIND))
	g.activate("continue")
	check(g.wave==1 and g.crab.active and g.next_card()==g.WIND,"draft to live bridge")
	step(202)
	await snap("shell_live")
	press(KEY_ESCAPE)
	await snap("shell_pause")
	press(KEY_ESCAPE)
	bridge(g.CROW)
	var pocket=c.safe
	var mob_in_cover=mob(pocket.end-Vector2(20,40))
	check(c.protects(pocket.position) and c.protects(pocket.end) and not c.protects(pocket.end+Vector2.RIGHT),"inclusive shelter")
	step(96)
	check(g.hp==8 and mob_in_cover.ice>0 and not g.stage.warning,"only player protected from surge")
	await snap("shell_tide")
	step(31)
	check(c.released==1 and not c.shelled,"retreat releases crab")
	var e=g.enemies.back()
	check(e.has("crab") and e.crab_phase=="warn","charge telegraphed")
	await snap("shell_warn")
	step(25,Vector2.UP)
	step(39)
	await snap("shell_rush")
	step(19)
	check(e.crab_phase=="chase" and g.hp==8,"sidestep locked charge")
	bridge(g.CROW)
	step(202)
	check(g.hp==7 and g.last_hit=="冰蟹冲撞","stationary hunter takes one hit")
	bridge(g.CROW,g.WIND)
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*128
	g.choose_aim()
	var mark=c.wind_destination(g)
	await snap("shell_wind")
	g.request_card()
	check(c.shelled and c.p.is_equal_approx(mark) and not c.protects(g.hero),"move pocket with wind")
	step(37,Vector2.RIGHT)
	step(58)
	check(g.hp==8 and c.protects(g.hero),"walk into new pocket")
	await snap("shell_moved")
	bridge(g.FOX)
	var target=mob(c.p-Vector2(115,0))
	await snap("shell_ready")
	press(KEY_E)
	check(c.breaks==1 and not c.shelled and target.ice>0,"fox freezes near shell")
	step(6)
	await snap("shell_break")
	step(130)
	check(c.released==0 and g.hp==7 and g.last_hit=="栈桥涌潮","break loses cover, no crab")
	bridge(g.CROW,g.FIRE)
	target=mob(c.p-Vector2(87,0))
	press(KEY_E)
	check(target.burn>0 and target.fire_owner==g.CROW and c.breaks==1,"fire card overrides mask")
	step(5)
	await snap("shell_fire")
	step(35,Vector2.UP)
	step(95)
	check(g.hp==8 and c.released==0,"leave broken lane")
	bridge(g.WOLF,g.WIND)
	press(KEY_E)
	check(c.breaks==0 and c.shelled,"wind takes priority over wolf")
	bridge(g.WOLF)
	var group=[]
	for i in 7: group.append(mob(c.p+Vector2(i*4-80,0)))
	press(KEY_E)
	check(c.breaks==1,"wolf base cast")
	check(group.filter(func(other): return other.burn>0).size()==6,"fire burst target cap")
	bridge(g.STAG,g.BAIT)
	step(99)
	g.cursor=g.hero+Vector2.UP*132
	g.manual=true
	g.request_card()
	step(32)
	e=g.enemies.back()
	check(e.lured and e.dir.y<0,"decoy sets charge direction")
	await snap("shell_lure")
	g.pull(g.hero,g.hero)
	check(e.crab_phase=="chase","interrupt with pull")
	bridge(g.FOX,g.BAIT)
	step(29)
	press(KEY_E)
	check(c.shelled and c.breaks==0,"fox can place a decoy without shattering cover")
	step(42,Vector2.RIGHT)
	step(61)
	e=g.enemies.back()
	check(e.has("crab") and e.lured and e.crab_phase=="warn","early bait still lures after retreat")
	g.chill(e,3)
	check(e.crab_phase=="chase" and e.ice>0,"freeze interrupts telegraph")
	bridge(g.CROW)
	g.elapsed=7.97
	step(5)
	check(c.direction.x<0 and c.safe.end.x<c.p.x and c.protects(g.hero),"reverse tide shelters left side")
	await snap("shell_reverse")
	g.elapsed=12.96
	step(5)
	check(not c.shelled and g.stage.rects.size()==2,"double lanes have no shelter")
	g.wave=2
	g.start_wave()
	check(not c.active and not c.shelled and c.breaks==0 and c.released==0,"reset on new map")
	print("shell play failures: ",errors)
	quit(1 if errors else 0)
