extends "res://tests/roads.gd"

const DT=1.0/60

func frames(n):
	for i in n:
		if g.mode=="fight": g.step(DT)

func reset(pos):
	g.hp=8
	g.start_wave()
	g.enemies.clear()
	g.attack_cd=INF
	g.next_spawn=INF
	g.hero=pos
	g.walking=Vector2.ZERO
	g.invul=0
	g.card_cd=0

func keeper():
	g.wave=4
	g.start_wave()
	g.boss.p=Vector2(485,341)
	g.hero=Vector2(598,341)
	g.bell_index=1
	g.boss.pattern=2
	g.boss.cd=0
	g.update_enemy(g.boss,DT,null)
	check(g.bell_kind==g.STAR and g.bell_roads==[1,16,2],"middle bell")

func ring(n):
	for i in n: g.update_enemy(g.boss,DT,null)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.activate("code")
	for c in "J222245AXVH3": press(c.unicode_at(0))
	await snap("star_code")
	press(KEY_ENTER)
	press(KEY_ENTER)
	g.finish_wave()
	g.activate("skip")
	g.activate("continue")
	g.finish_wave()
	g.activate("skip")
	check(g.wave_name()=="落星荒原","published bare code")
	await snap("star_menu")
	press(KEY_ENTER)
	var s=g.star
	check(s.active and not g.outpost.active and not g.stage.id,"steppe only")
	frames(160)
	await snap("star_track")
	frames(55)
	await snap("star_lock")
	frames(54)
	check(s.impacts==1 and g.hp<8,"natural first star lands")
	g.invul=90
	frames(1518)
	check(s.index==5 and s.phase=="idle" and s.foe==null,"full schedule retires")
	var anchor=g.CENTER+Vector2(234,-90)
	reset(anchor-Vector2(74,0))
	frames(203)
	check(s.phase=="lock" and s.aligned,"locked onto oracle")
	for i in 8:
		var e=g.spawn(0,s.p+Vector2.from_angle((i+0.5)*PI/4)*84)
		e.speed=0
		e.hp=250
	g.walking=Vector2.LEFT
	frames(38)
	await snap("star_escape")
	frames(16)
	check(s.backfires==1 and s.foe.weak>0 and s.hits==6 and g.hp==8,"walking counter, bounded splash")
	await snap("star_impact")
	reset(g.CENTER)
	frames(153)
	s.foe.ice=1
	frames(55)
	check(s.phase=="track","freeze delays tracking")
	g.damage(s.foe,999)
	frames(150)
	check(s.impacts==0 and s.foe==null and g.hp==8,"cancel while tracking")
	reset(g.CENTER)
	frames(205)
	g.damage(s.foe,999)
	frames(58)
	check(s.impacts==1 and g.hp==7 and g.last_hit==s.rules.source,"committed strike after caster death")
	reset(g.CENTER)
	g.collection=[g.WIND,g.BAIT]
	g.deck=[0,1]
	g.slot=0
	g.subtle=true
	frames(204)
	g.walking=Vector2.LEFT
	frames(32)
	g.walking=Vector2.ZERO
	var victim=g.spawn(0,g.hero-Vector2(99,10))
	victim.speed=0
	victim.hp=300
	g.aim=Vector2.LEFT
	check(g.wind_center()==s.p and g.hero.distance_to(s.p)>s.radius,"red ring wind preview")
	await snap("star_wind")
	g.request_card()
	check(victim.p.distance_to(s.p)<=27,"E pulls behind into lock")
	frames(24)
	check(s.hits==1 and g.hp==8,"wind delivery")
	reset(anchor-Vector2(90,0))
	g.slot=1
	frames(192)
	g.request_card()
	g.hero=g.CENTER
	frames(12)
	check(s.lured and s.aligned and s.owner==g.CROW,"decoy aiming and owner")
	g.switch_mask()
	check(s.owner==g.CROW and g.current()==g.FOX,"credit survives switching")
	frames(55)
	check(s.backfires==1 and g.hp==8,"decoy reflection")
	g.subtle=false
	keeper()
	var health=g.boss.hp
	ring(70)
	check(g.bell_star.locked and g.bell_star.aligned,"boss locked")
	g.hero.x+=153
	ring(26)
	await snap("star_bell")
	ring(29)
	check(g.boss.hp<health and g.boss.weak>0 and g.boss.pattern==3 and g.bell_kind==0 and g.next_bell()==2,"boss reflection then furnace")
	keeper()
	g.hp=8
	g.invul=0
	ring(125)
	check(g.hp==7 and g.last_hit=="落星回响","boss punishes standing still")
	print("star play failures: ",errors)
	quit(1 if errors else 0)
