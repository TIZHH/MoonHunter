extends "res://tests/ferry_play.gd"

func setup(form=-1,wolf=true):
	g.new_hunt()
	g.pair=[g.WOLF if wolf else g.FOX,g.CROW]
	g.free_build.roads[0]=1
	if form>=0: check(g.growth.take(g.WOLF,form),"learn wolf form")
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.elapsed=f.rules.times[0]-0.5*DT
	frames(1)
	check(f.active and f.phase=="track" and f.caster!=null,"first lamp tracking")

func mark(form):
	return f.brand(g,f.p+Vector2.LEFT*40,f.p+Vector2.RIGHT*40,{"ferry_aim":true,"wolf_form":form})

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func advance_lamp(n):
	# Hold enemy positions and burn ticks fixed to measure only direct contacts.
	for i in n: f.tick(g,DT)

func shape(form):
	setup(form)
	var start=f.p
	var caster=f.caster
	caster.hp=500
	caster.maxhp=500
	var narrow=target(start+Vector2.RIGHT*224)
	var near=target(start+Vector2(30,70))
	var far=target(start+Vector2(290,70))
	var miss=target(start+Vector2(300,135))
	var deadline=roundi((f.left+f.rules.lock)/DT)
	if form==4: key(KEY_Q)
	check(mark(form) and f.branded and f.brand_form==form and f.friendly,"manual crossing claims lamp")
	if form!=4: key(KEY_Q)
	check(g.current()==g.CROW and f.owner==g.WOLF and f.dir==Vector2.RIGHT,"shot ownership survives either swap timing")
	check(not mark(4 if form!=4 else 0) and f.brand_form==form and f.brands==1,"one brand per lamp")
	check(not f.pull(g,g.hero,g.hero,g.WIND_REACH) and f.p==start,"friendly lamp cannot be moved again")
	var r=f.rules.brand
	check(f.burn_radius(start)==f.radius,"starts narrow")
	if form==0:
		var mid=f.burn_radius(start+Vector2.RIGHT*180)
		check(mid>f.radius and mid<r.cap and f.burn_radius(f.end)==r.cap,"spread grows to cap")
	else: check(f.burn_radius(f.end)==f.radius,"ordinary and piercing lamps stay narrow")
	advance_lamp(deadline-2)
	# Sweep a dash across the planted light on the last frame of the lock.
	f.dashing=true
	g.dash_dir=Vector2.RIGHT
	g.hero=start+Vector2.RIGHT*40
	advance_lamp(1)
	f.dashing=false
	check(f.phase=="lock" and f.p==start and not f.redirected and not mark(form),"no early launch or second claim while locked")
	advance_lamp(1)
	check(f.phase=="fly" and f.owner==g.WOLF and f.captures==0,"on-time launch without dash assistance")
	advance_lamp(60)
	var damage=r.focused_damage if form==4 else f.rules.damage
	for e in [narrow,caster]:
		check(e.maxhp-e.hp==damage and e.burn>0 and e.fire_owner==g.WOLF,"one impact and wolf burn")
		if form==4: check(e.weak>0,"piercing hit also applies weakness")
	check(near.hp==near.maxhp and miss.hp==miss.maxhp,"narrow origin and outer limit")
	check(far.maxhp-far.hp==(damage if form==0 else 0),"only wide form reaches the flank")
	check(g.dealt[g.WOLF]==damage*(3 if form==0 else 2) and g.dealt[g.CROW]==0,"no additional mask shot")
	check(f.phase=="idle" and f.seen.is_empty() and not f.branded and f.brands==1,"retire one flight")

func limit():
	setup(4)
	f.caster.hp=500
	f.caster.maxhp=500
	var row=[f.caster]
	for i in 10: row.append(target(f.p+Vector2.RIGHT*(32+i*31)))
	advance_lamp(roundi(f.rules.track/DT))
	check(f.phase=="lock" and mark(4),"can claim an already locked lamp")
	advance_lamp(110)
	var hits=row.filter(func(e):return e.hp<e.maxhp)
	check(hits.size()==f.rules.limit and hits.size()==8,"eight distinct targets including caster")
	for e in hits: check(e.maxhp-e.hp==f.rules.brand.focused_damage and e.burn>0,"no duplicate piercing damage")
	check(g.bond.count==0 and g.kills==0 and f.captures==0,"no weapon, kill or dash side effects")
	g.elapsed=f.rules.times[1]-DT*0.5
	frames(1)
	check(f.phase=="track" and not f.friendly and not f.branded and f.owner<0 and f.brands==1,"fresh second lamp")
	check(mark(4) and f.brands==2,"next lamp can be branded")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.brands==0 and not f.branded and f.seen.is_empty(),"no brand across waves")

func gates():
	setup(-1,false)
	check(not mark(-1),"wolf required")
	setup()
	check(not f.brand(g,g.hero,f.p,{}) and not f.brand(g,g.hero,f.p,{"ferry_aim":false}),"automatic shots rejected")
	var gap=Vector2.DOWN*(f.rules.brand.radius+1)
	check(not f.brand(g,g.hero+gap,f.p+gap,{"ferry_aim":true,"wolf_form":-1}),"near miss")
	advance_lamp(roundi((f.rules.track+f.rules.lock)/DT)+1)
	check(f.phase=="fly" and not mark(-1) and f.brands==0 and not f.friendly,"too late to shoot a flying lamp")

func lost_target(before):
	setup()
	var caster=f.caster
	var dir=f.p.direction_to(caster.p)
	if not before: check(mark(-1),"claim before kill")
	g.damage(caster,999,false,g.CROW)
	frames(1)
	if before: check(mark(-1),"last known caster position remains usable")
	frames(106,Vector2.DOWN)
	check(f.phase=="fly" and f.friendly and f.dir==dir and f.owner==g.WOLF,"death does not erase or redirect lamp")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.ferry
	for form in [-1,0,4]: shape(form)
	limit()
	gates()
	lost_target(true)
	lost_target(false)
	print("ferry brand failures: ",errors)
	quit(1 if errors else 0)
