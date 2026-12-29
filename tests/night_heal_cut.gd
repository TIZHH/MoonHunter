extends "res://tests/night_creatures.gd"

const LEAD_CD=3.5
const RESERVE_CD=4.0
var r
var lamp
var ally

func _capture(id):
	await snap("n1382_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n1382_"+id)

# Keep both endpoints still while testing the playable part of the link.
func _line(height=70.0,offset=0.0,span=230.0):
	_reset()
	lamp=_spawn("lantern",-span*0.5)
	ally=dummy(span*0.5)
	ally.hp=100.0
	g.hero=g.CENTER+Vector2(offset,height)
	g.card_cd=LEAD_CD
	g.other_card_cd=RESERVE_CD

func _expect_cut(swapped=false):
	check(lamp.windup==0 and not lamp.has("patient") and ally.hp==100,"channel stopped without healing")
	check(g.night.recap.event=="heal_cut","record interception")
	var active=RESERVE_CD if swapped else LEAD_CD
	var reserve=LEAD_CD if swapped else RESERVE_CD
	check(is_equal_approx(g.card_cd,active-g.elapsed-r.refund),"one refund to current E")
	check(is_equal_approx(g.other_card_cd,reserve-g.elapsed),"reserve E ticks normally")

func _walk():
	_line()
	frames(7)
	check(lamp.windup>0 and is_same(lamp.get("patient"),ally),"green link before crossing")
	g.night.add_gold(g)
	g.night.resolve(g)
	check(g.mode=="fight" and g.night.gold==1,"keep playing with a pending choice")
	await _capture("link")
	for i in 30:
		if lamp.windup<=0: break
		frames(1,Vector2.UP)
	_expect_cut()
	# Walking cuts the beam before the enemy's cooldown ticks this frame.
	check(lamp.cd>=r.cooldown-DT-0.0001 and lamp.cd<=r.cooldown and g.hp==8,"full recovery on interception, no contact damage")
	frames(6)
	await _capture("cut")
	_expect_cut()
	check(g.mode=="fight","let the break animation play")
	frames(ceili(r.breath/DT))
	check(g.mode=="growth" and g.night.gold==1,"open exactly one delayed choice")

func _dash():
	_line()
	g.subtle=true
	frames(8)
	key(KEY_Q)
	check(g.current()==g.WOLF and lamp.windup>0,"switch masks during channel")
	await _capture("subtle")
	g.walking=Vector2.UP
	key(KEY_SPACE)
	frames(9,Vector2.UP)
	check(g.hero.y<g.CENTER.y-r.width,"dash crossed the whole band")
	_expect_cut(true)
	check(species.heal_cut.refunded_mask==g.WOLF,"show cooldown gain on the actual recipient")
	await _capture("dash")
	g.subtle=false
	# Both sampled positions miss. Only the movement segment crosses.
	_line()
	frames(4)
	g.walking=Vector2.UP
	key(KEY_SPACE)
	g.step(0.1)
	g.walking=Vector2.ZERO
	check(g.hero.y<g.CENTER.y-r.width,"one large step ends beyond the link")
	_expect_cut()

func _moving_target():
	_line(55)
	frames(4)
	ally.p.y+=110
	frames(1)
	_expect_cut()
	_line()
	frames(4)
	ally.p.y-=110
	frames(18,Vector2.UP)
	check(lamp.windup>0 and lamp.lock==ally.p,"follow the injured enemy, ignore the old line")
	frames(ceili(r.windup/DT))
	check(ally.hp==100+r.maximum and g.night.recap.event.is_empty(),"moved link can complete")

func _edges():
	_line(0)
	g.card_cd=r.refund*0.5
	frames(1)
	check(g.card_cd==0 and g.night.recap.event=="heal_cut","standing in the link readies E without banking time")
	var end=115.0-r.margin
	for point in [Vector2.ZERO,Vector2(0,r.width-1),Vector2(end-1,0),Vector2(1-end,0)]:
		_line(point.y,point.x)
		frames(2)
		_expect_cut()
	for row in [[r.width+1,0,230],[0,end+1,230],[0,-end-1,230],[0,0,2*r.margin-1]]:
		_line(row[0],row[1],row[2])
		frames(ceili(r.windup/DT)+3)
		check(ally.hp==100+r.maximum and g.night.recap.event.is_empty(),"unblocked heal "+str(row))
		check(is_equal_approx(g.card_cd,LEAD_CD-g.elapsed),"no reward at edge "+str(row))

func _cancel():
	for cause in ["patient","caster","range","interrupt"]:
		_line()
		frames(6)
		check(lamp.windup>0,"valid channel before "+cause)
		match cause:
			"patient": g.damage(ally,ally.hp)
			"caster": g.damage(lamp,lamp.hp)
			"range": ally.p=lamp.p+Vector2.RIGHT*(r.reach+1)
			"interrupt": g.interrupt_attack(lamp,g.MINT)
		frames(20,Vector2.UP)
		check(ally.hp==(0 if cause=="patient" else 100),"cancel without heal "+cause)
		check(g.night.recap.event.is_empty() and is_equal_approx(g.card_cd,LEAD_CD-g.elapsed),"no stale link "+cause)
		check(not g.night.defer_choices(g),"clear choice hold "+cause)

func _danger():
	_line()
	frames(4)
	var bomb=_spawn("bomb",-20)
	frames(12)
	check(bomb.windup>0 and lamp.windup>0,"a hostile warning may overlap a heal")
	await _capture("danger")
	_line()
	g.card_cd=0
	frames(20,Vector2.UP)
	check(g.card_cd<=0 and species.heal_cut.refunded_mask==-1 and g.night.recap.event=="heal_cut","deny heal with E ready and no banked refund")
	key(KEY_E)
	check(is_equal_approx(g.card_cd,g.cooldown()),"next skill has normal cooldown")

func _intro(crowd=false,upgraded=false):
	arena(g.CROW,g.WOLF)
	if upgraded:
		level_to(5)
		check(g.growth.take(g.CROW,1) and g.growth.take(g.CROW,2),"build with two passive talents")
	g.hero=g.CENTER
	g.elapsed=190.55 if crowd else 192.55
	g.night.director.resume(g)
	g.invul=0
	g.attack_cd=0
	if crowd: frames(120)
	key(KEY_E)
	var spent=g.card_cd
	var start=g.elapsed
	frames(1)
	var found=g.enemies.filter(func(e): return e.has("lantern_intro"))
	check(found.size()==1,"first lantern with a clear path")
	if found.is_empty(): return
	var e=found.front()
	frames(18)
	if not crowd and not upgraded: await _capture("intro")
	frames(31)
	print("intro ",g.elapsed," health ",e.hp," group ",g.enemies.size()," hero ",g.hp," E ",g.card_cd," active ",e.has("patient"))
	check(e.has("patient") and e.patient.has("lantern_patient") and e.heal_duration==r.intro_windup,"guided first heal")
	if not e.has("patient"): return
	var dir=(e.p.lerp(e.patient.p,0.5)-g.hero).normalized().round()
	if not crowd: check(dir.x>0.95,"walk right from centre")
	if not upgraded: await _capture("crowd" if crowd else "move")
	var hp=g.hp
	for i in 64:
		if e.windup<=0 or e.hp<=0: break
		frames(1,dir)
	print("cross at ",g.elapsed," hp ",g.hp," lamp ",e.hp," E ",g.card_cd," event ",g.night.recap.event)
	check(g.hp==hp and e.hp>0 and species.heal_cut.cut_at==g.elapsed,"walk through opening with auto fire and no contact")
	check(spent>0 and is_equal_approx(g.card_cd,spent-(g.elapsed-start)-r.refund),"shorten real frost ring cooldown")
	frames(5)
	if not crowd and not upgraded: await _capture("ending")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	r=species.by_id.lantern
	await _walk()
	await _dash()
	_moving_target()
	_edges()
	_cancel()
	await _danger()
	await _intro()
	await _intro(true)
	await _intro(false,true)
	print("night heal cut failures: ",errors)
	quit(int(errors>0))
