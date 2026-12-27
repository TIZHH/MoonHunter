extends "res://tests/roads.gd"

const DT=1.0/60

func frames(count):
	for i in count:
		if g.mode=="fight": g.step(DT)

func reset_cave(pos):
	g.hp=8
	g.start_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.hero=pos

func keeper():
	g.wave=4
	g.start_wave()
	g.boss.p=Vector2(310,341)
	g.hero=Vector2(690,341)
	g.boss.pattern=2
	g.boss.cd=0
	g.update_enemy(g.boss,DT,null)
	check(g.bell_kind==8 and g.bell_roads==[8,4,2],"cave first bell")

func ring():
	for i in 86: g.update_enemy(g.boss,DT,null)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for c in "J222245ARY9E": press(c.unicode_at(0))
	await snap("cave_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	g.finish_wave()
	g.activate("skip")
	check(g.wave_name()=="回声石窟","published cave code")
	await snap("cave_menu")
	press(KEY_ENTER)
	var c=g.cave
	check(c.active and not g.crab.active and not g.stage.id,"isolated second act")
	frames(114)
	await snap("cave_track")
	frames(79)
	await snap("cave_wave")
	frames(38)
	await snap("cave_return")
	frames(28)
	print("natural reflection ",c.reflections," phase ",c.phase)
	check(c.reflections==1,"opening alignment")
	reset_cave(g.CENTER)
	frames(144)
	var origin=c.source
	check(c.phase=="lock" and c.aligned,"first lock on the stone")
	g.pull(origin+Vector2.DOWN*100,origin)
	check(c.foe.p==origin and c.foe.weak>0,"wind weakens anchored source")
	for i in 6:
		var e=g.spawn(0,c.pillar+Vector2(90+i*30,0))
		e.speed=0
		e.hp=300
	frames(80)
	g.switch_mask()
	frames(31)
	check(c.phase=="stun" and c.owner==g.CROW and c.seen.size()==c.rules.pierce_limit,"bounded return preserves mask")
	await snap("cave_stun")
	frames(95)
	check(c.foe==null and c.seen.is_empty(),"clean retirement")
	frames(155)
	check(c.index==2 and c.source!=origin,"new angle")
	g.enemies=g.enemies.filter(func(e): return e.has("chime"))
	frames(420)
	check(c.index==3 and c.source.y>g.CENTER.y,"third angle")
	frames(420)
	check(c.index==4 and c.source.x<g.CENTER.x,"fourth angle")
	await snap("cave_last")
	reset_cave(Vector2(800,542))
	frames(154)
	check(not c.aligned,"clear line")
	g.hero=g.CENTER
	frames(125)
	check(c.reflections==0 and g.hp==8,"sidestep after lock")
	reset_cave(Vector2(800,542))
	frames(271)
	check(g.hp==7 and g.last_hit==c.rules.source,"unanswered wave hits once")
	reset_cave(Vector2(800,542))
	g.switch_mask()
	g.subtle=true
	frames(215)
	await snap("cave_fox")
	g.manual=true
	g.cursor=c.p
	var before=g.parries
	g.request_card()
	check(g.parries==before+1 and c.owner==g.FOX and c.phase=="return","fox E reflects live wave")
	frames(36)
	check(c.phase=="stun","fox return")
	reset_cave(Vector2(800,542))
	var z=g.zone("bait",g.CENTER,6)
	z.caught=0
	frames(150)
	check(c.lured and c.aligned,"decoy guides wave")
	frames(100)
	check(c.reflections==1 and z.caught==0,"pillar before decoy")
	reset_cave(g.CENTER)
	z=g.zone("bait",Vector2(871,479),6)
	z.caught=0
	frames(247)
	check(z.caught==1 and c.reflections==0,"decoy catches unblocked wave")
	reset_cave(g.CENTER)
	frames(191)
	g.damage(c.foe,999)
	check(c.foe==null and c.phase=="idle","source defeat cancels wave")
	keeper()
	g.subtle=false
	var health=g.boss.hp
	await snap("cave_bell")
	g.hero=g.bell_echo.shelter
	ring()
	check(g.boss.hp<health and g.bell_kind==0 and g.boss.pattern==3 and g.next_bell()==4,"keeper backlash and sequence")
	keeper()
	g.hp=8
	ring()
	check(g.hp==7 and g.last_hit=="石窟回响","red line")
	keeper()
	g.hp=8
	g.hero.y+=145
	health=g.boss.hp
	ring()
	check(g.hp==8 and g.boss.hp==health,"side dodge")
	g.boss.p=g.FIELD.position+Vector2(45,30)
	g.hero=g.FIELD.position
	g.bell_echo.begin(g,g.hero)
	check(g.FIELD.has_point(g.bell_echo.shelter) and g.boss.p.distance_to(g.bell_echo.shelter)<300,"reachable corner reflection")
	print("cave play failures: ",errors)
	quit(1 if errors else 0)
