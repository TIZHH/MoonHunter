extends "res://tests/tide_sail_play.gd"

func relic_camp(link):
	g.new_hunt()
	g.hunt_seed=8102
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"bare run")
	for act in 2:
		for t in [8.99,20.99]:
			g.elapsed=t
			frames(1)
			check(g.mode=="growth","first two acts")
			key(KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	check(g.star_selected and g.free_build.links==[g.ECHO,g.FIRE],"default links")
	if link==g.FIRE: key(KEY_S)
	if link==g.SHADE: key(KEY_W)
	check(g.free_build.links[0]==link,"select link")
	await snap("sr_menu"+str(link))
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.free_build.links[0]==link,"resume link")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.wave==2 and f.active and f.left==0 and g.star.active,"star road only")

func reset_field():
	g.enemies.clear()
	g.shots.clear()
	g.manual=false
	g.next_spawn=INF
	g.attack_cd=INF

func restart():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.counters==0 and f.left==0 and f.charges==0,"rebuild empty field")
	reset_field()

func wait_star(state,n=300):
	for i in n:
		if g.star.phase==state: return true
		frames(1)
	check(false,"expected "+state+" got "+g.star.phase)
	return false

func impact():
	if not wait_star("lock"): return
	var point=g.star.p
	check(f.left==0,"no shard from a warning")
	frames(35,Vector2.DOWN)
	if not wait_star("impact",30): return
	check(g.star.impacts==1 and f.left>0 and f.p==point,"real locked impact")
	# Normal packs may hit during tracking. Check the actual impact geometry and source.
	check(g.hero.distance_to(point)>g.star.radius and g.last_hit!=g.star.rules.source,"sidestepped the meteor")
	if g.hp<8: print("impact distance ",g.hero.distance_to(point)," last damage ",g.last_hit)
	frames(19)

func enemy_at(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func first():
	await relic_camp(g.ECHO)
	# Keep the normal opening pack. Aim across the other flank while the
	# oracle tracks, leaving the caster alive for this demonstration.
	g.manual=true
	g.cursor=g.hero+Vector2.LEFT*300
	await impact()
	await snap("sr_drop")
	frames(31,Vector2.UP)
	g.manual=false
	key(KEY_E)
	check(g.delayed.size()==1 and f.counters==0 and g.card_cd>0,"E schedules but does not spend")
	key(KEY_Q)
	frames(15,Vector2.DOWN)
	check(g.current()==g.FOX and g.card_cd<=0 and g.other_card_cd>0 and f.left>0,"swap during echo")
	await snap("sr_wait")
	frames(21,Vector2.DOWN)
	check(f.counters==1 and f.owner==g.CROW and f.kind==g.ECHO,"real delayed echo remembers cast site")
	print("field echo ",g.elapsed," targets ",f.hits," hero ",g.hp)
	await snap("sr_pull")
	frames(24)
	await snap("sr_ice")
	restart()
	if not wait_star("track"): return
	g.damage(g.star.foe,999,false,g.CROW)
	check(g.star.phase=="idle" and f.left==0,"cancelled warning drops nothing")
	restart()
	if not wait_star("lock"): return
	var point=g.star.p
	g.damage(g.star.foe,999,false,g.CROW)
	if not wait_star("impact"): return
	check(g.hp==7 and g.last_hit==g.star.rules.source and f.left>0 and f.p==point,"locked meteor still hurts after caster death")
	frames(23)
	check(g.star.phase=="idle" and f.left>0,"shard outlives source")

func fire():
	await relic_camp(g.FIRE)
	reset_field()
	await impact()
	key(KEY_E)
	g.attack_cd=INF
	frames(3)
	check(f.counters==0 and g.elements_tool.trail_count>0,"footprint still outside")
	frames(37,Vector2.UP)
	check(f.charges==3 and f.fire_owner==g.CROW and f.counters==1,"walking fire wakes orb")
	key(KEY_Q)
	g.attack_cd=INF
	frames(3)
	await snap("sr_orb")
	g.enemies.clear()
	var e=enemy_at(g.hero+Vector2.LEFT*112)
	g.projectile(f.orb,Vector2.RIGHT*90)
	frames(1)
	check(f.charges==2 and e.hp<500 and e.burn>0 and e.fire_owner==g.CROW,"capture after swap counterfires")
	await snap("sr_parry")

func shade():
	g.subtle=true
	await relic_camp(g.SHADE)
	reset_field()
	await impact()
	key(KEY_E)
	g.attack_cd=INF
	var e=enemy_at(f.p+Vector2.UP*181)
	frames(24,Vector2.UP)
	check(f.counters==0 and f.left>0,"armed shade needs separation")
	await snap("sr_guide")
	frames(11,Vector2.UP)
	check(f.counters==1 and f.kind==g.SHADE and f.owner==g.FOX and e.hp<500 and e.weak>0,"extended cut from partner")
	await snap("sr_cut")
	restart()
	g.elapsed=13.39
	frames(1)
	frames(36)
	check(g.mode=="growth","third pick still pauses the star")
	key(KEY_1)
	await impact()
	check(g.burrow.forced and g.burrow.foe!=null and g.burrow.foe.hp==g.burrow.rules.hp-g.burrow.rules.damage,"original burrow counter")
	await snap("sr_burrow")
	finish_act()
	key(KEY_ENTER)
	check(not f.active and f.left==0 and f.time==0 and f.charges==0 and g.wave==3,"no relic in fourth act")

func aimed_echo(mask,main):
	g.new_hunt()
	g.pair=[mask,g.FOX]
	for i in 2: g.free_build.advance()
	g.free_build.mains[0]=main
	g.wave=2
	g.launch_wave()
	reset_field()
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*225
	f.drop(g,g.cursor)
	check(g.relic_art._ready(g,f),"targeted spell can reach a distant shard")
	if mask==g.STAG: await snap("sr_aim")
	# The keyboard handler samples the physical mouse. Pass our prepared aim
	# to the same request without moving the user's cursor.
	g.request_card()
	g.cursor=g.hero+Vector2.LEFT*200
	frames(32)
	check(f.counters==1 and f.owner==mask and f.kind==g.ECHO,"stored throw or lightning post collects shard")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/sr-"+DisplayServer.get_name()+".dat"
	f=g.relic
	await first()
	await fire()
	await shade()
	await aimed_echo(g.STAG,g.WIND)
	await aimed_echo(g.WOLF,g.THROW)
	print("star relic play failures: ",errors)
	quit(int(errors>0))
