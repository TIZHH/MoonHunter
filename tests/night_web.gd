extends "res://tests/night_snare.gd"

var web

# Resolve actual leaps without advancing the rest of the encounter.
func _leap(point,offset):
	g.hero=point
	var e=_spawn("spider",-240)
	g.update_enemy(e,DT,null)
	check(e.windup>0 and e.lock==point,"lock on the chosen landing")
	g.hero+=offset
	_resolve(e)
	return e

func _setup_web():
	arena(g.CROW,g.STAG)
	g.elapsed=web.rules.start
	g.invul=0
	g.night.director.next_panther=INF
	g.night.director.next_elite=INF
	check(not web.active(g),"fresh arena has no web")

func _landings():
	var miss=Vector2.DOWN*120
	_setup_web()
	g.elapsed-=DT
	_leap(middle,miss)
	check(not web.active(g) and g.hp==8,"early miss leaves the ground clear")
	_setup_web()
	_leap(middle,Vector2.RIGHT*species.by_id.spider.radius)
	check(not web.active(g) and g.hp==7,"edge of the damage circle is a hit")
	_setup_web()
	var trapped=_leap(patch,miss)
	check(trapped.has("snared_until") and not web.active(g),"grass intercepts instead of laying a web")
	_setup_web()
	check(g.grass_wire.charge(g,0),"arm the wire")
	_leap(middle,miss)
	check(g.grass_wire.counters==1 and not web.active(g),"wire intercept takes priority")
	_setup_web()
	_leap(middle,miss)
	check(web.active(g) and web.p==middle and g.hp==8,"miss leaves a web at the locked point")
	g.elapsed+=0.5
	var next=middle+Vector2.UP*(web.rules.radius+12)
	_leap(next,miss)
	check(web.active(g) and web.contains(next) and not web.contains(middle),"one web replaces the previous web")
	check(is_equal_approx(web.until,g.elapsed+web.rules.duration),"replacement refreshes lifetime")
	_setup_web()

func _stride(e,factor,note):
	var start=e.p
	g.update_enemy(e,DT,null)
	check(absf(start.distance_to(e.p)-e.speed*DT*factor)<0.001,note)

func _movement():
	_setup_web()
	_leap(middle,Vector2.LEFT*180)
	g.enemies.clear()
	var e=g.spawn(0,middle)
	_stride(e,web.rules.runner,"ordinary runner slows inside")
	g.chill(e,1)
	_stride(e,minf(e.slow_factor,web.rules.runner),"frost and web use the stronger slow")
	e.p=middle+Vector2.RIGHT*(web.rules.radius+8)
	_stride(e,e.slow_factor,"leaving the web preserves frost")
	var beetle=g.spawn(0,middle)
	species.assign(g,beetle,"beetle",1.0,1.0)
	_stride(beetle,1.0,"shield beetle walks through at normal speed")
	g.enemies.clear()
	g.hero=middle
	var walk=g.hunter.walk_speed*DT*f.speed()
	frames(1,Vector2.RIGHT)
	check(absf(g.hero.distance_to(middle)-walk*web.rules.hunter)<0.001,"hunter walks slower inside")
	var start=g.hero
	key(KEY_SPACE)
	frames(6,Vector2.RIGHT)
	check(absf(g.hero.distance_to(start)-g.hunter.dash_speed*DT*6)<0.002 and not web.contains(g.hero),"full speed dash escapes")
	frames(6)
	g.hero=middle
	g.elapsed=web.until
	frames(1,Vector2.RIGHT)
	check(not web.active(g) and absf(g.hero.distance_to(middle)-walk)<0.001,"normal walking resumes when web expires")
	_stride(g.spawn(0,middle+Vector2.RIGHT*60),1.0,"runner speed recovers on expiry")

func _photo(id):
	await snap("n165_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n165_"+id)

func _live(branch):
	arena(g.CROW,g.WOLF)
	g.elapsed=315.31
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	g.subtle=branch=="low"
	if g.subtle: g.hero.x=940
	if branch=="wall": g.hero.x=178
	frames(1)
	var group=g.enemies.filter(func(e): return e.has("web_intro"))
	if branch=="wall":
		check(group.is_empty() and g.enemies.size()==3,"keep three ordinary slots if there is no exit")
		return
	check(group.size()==3 and group.front().species=="spider","web formation "+branch)
	if group.size()!=3: return
	var spider=group.front()
	var retreat=Vector2.RIGHT if g.subtle else Vector2.LEFT
	for i in 80:
		if spider.windup>0: break
		frames(1)
	check(spider.windup>0 and spider.dir.dot(retreat)>0,"lock from the open side "+branch)
	var center=spider.lock
	if branch in ["lane","low"]: await _photo("lock_"+branch)
	if branch=="stay":
		frames(65)
		check(g.hp==7 and not web.active(g),"a direct hit does not also create a web")
		return
	if branch=="rim":
		frames(19,retreat)
		frames(47)
		check(web.active(g) and web.contains(g.hero) and g.hp==8,"just beyond the red zone")
		await _photo("rim")
		g.walking=retreat
		key(KEY_SPACE)
		frames(10,retreat)
		check(not web.contains(g.hero) and g.hp==8,"dash out of a live web")
		return
	frames(48,retreat)
	frames(33)
	check(web.active(g) and web.p==center and g.hp==8,"silk stays at the locked point")
	await _photo("laid_"+branch)
	var both=0
	for i in 196:
		frames(1)
		if g.mode in ["night_stat","growth","night_skill"]: key(KEY_1)
		if web.count>=2 and web.catches(g,group[1]) and web.catches(g,group[2]):
			both+=1
			if both==20: await _photo("caught_"+branch)
	check(both>=20 and g.night.recap.event=="web","two pursuers really crossed the web "+branch)
	check(g.hp==8 and not web.active(g) and web.count==0,"web expires cleanly "+branch)
	print("web ",branch," both ",both," frames hp ",g.hp)

func _crowded():
	arena(g.CROW,g.WOLF)
	g.elapsed=311.0
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	var peak=0
	var lock=-1
	for i in 555:
		if lock<0 and snare.spider!=null and snare.spider.has("web_intro"):
			lock=i
			check(snare.spider.launch.x<g.hero.x,"leave the open right side for retreat")
			await _photo("crowd_lock")
		frames(1,Vector2.RIGHT if lock>=0 and i-lock<48 else Vector2.ZERO)
		if g.mode in ["night_stat","growth","night_skill"]: key(KEY_1)
		if web.count>peak:
			peak=web.count
			if peak==4: await _photo("crowd")
	check(lock>0 and peak>=2 and g.hp==8,"withdraw away from the previous group")
	print("crowd peak ",peak," hp ",g.hp)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	snare=g.night.snare
	patch=g.glade.patches[0]
	middle=patch.lerp(g.glade.patches[1],0.5)
	web=g.night.web
	_landings()
	_movement()
	for branch in ["lane","low","stay","rim","wall"]: await _live(branch)
	await _crowded()
	print("night web failures: ",errors)
	quit(int(errors>0))
