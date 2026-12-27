extends "res://tests/tide_sail_play.gd"

var s

func reach(state,limit=180):
	for i in limit:
		if f.phase==state: return true
		if g.mode!="fight": break
		frames(1)
	check(false,"missing "+state+" at "+str(g.elapsed)+" got "+f.phase)
	return false

func natural():
	g.new_hunt()
	g.hunt_seed=10901
	for i in range(g.free_build.rules.roads[0].size()-7): previous_road()
	check(g.resin_selected and g.free_road_name()=="松脂坡","first act road")
	await snap("rs109_menu")
	key(KEY_ENTER)
	check(f.active and g.deck.is_empty() and g.other_deck.is_empty(),"bare opening")
	if not reach("warn"): return
	await snap("rs109_warn")
	frames(30,Vector2.DOWN)
	if not reach("pour"): return
	frames(78)
	check(f.phase=="pour" and f.hits==0 and g.hp==8,"sidestep, auto fire saves the trail")
	g.manual=true
	g.cursor=f.p-f.dir*55
	g.choose_aim()
	check(s.preview(g),"line from below")
	await snap("rs109_amber")
	if not reach("turned",74): return
	g.manual=false
	check(s.partner==g.FOX and s.owner==g.CROW and g.card_cd<=0,"fox reserve from bare crow")
	frames(11)
	await snap("rs109_blade")
	print("natural path ",s.a," to ",s.b," enemies cut ",s.hits," hp ",g.hp)
	if not reach("idle"): return
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and f.active and f.index==0 and s.partner==-1,"retry")
	if not reach("pour",200): return
	frames(50)
	key(KEY_E)
	if not reach("idle",200): return
	g.elapsed=8.999
	frames(1)
	check(g.mode=="growth","nine second draft")
	key(KEY_2)
	check(g.growth.FOCUSED in g.growth.owned[g.CROW],"focused pick")
	g.elapsed=9.999
	frames(1)
	check(f.index==2 and f.phase=="warn","next beetle")

func rig(mask,sub,form=-1):
	g.new_hunt()
	g.pair=[mask,sub]
	g.free_build.roads[0]=7
	if form>=0: check(g.growth.take(mask,form),"growth shape")
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.free_build.picks=2
	g.elapsed=1.999
	frames(1)
	g.enemies.clear()
	if not reach("pour"): return
	frames(55)

func body(pos):
	var e=g.spawn(0,pos)
	e.hp=500
	e.maxhp=e.hp
	e.speed=0.0
	return e

func shoot(at):
	g.cursor=at
	g.manual=true
	g.choose_aim()
	check(s.preview(g),"preview before contact "+str(g.current()))
	g.attack_cd=0
	frames(1)
	g.manual=false
	g.attack_cd=INF

func masks():
	for mask in 4:
		for sub in 4:
			if mask==sub: continue
			var form=g.growth.WIDE if mask%2==0 else g.growth.FOCUSED
			rig(mask,sub,form)
			shoot(f.p)
			if mask in [g.CROW,g.WOLF]:
				check(f.phase=="pour","actual flight")
				key(KEY_Q)
				g.attack_cd=INF
			frames(9)
			check(f.phase=="turned" and s.owner==mask and s.partner==sub and s.form==form,"mask pair "+str([mask,sub]))
			if form==g.growth.WIDE: check(s.width>s.rules.width,"wide")
			else: check(s.b.distance_to(f.p)>200,"extended")
			check(g.hp==8 and f.slow(g)==1.0 and not f.turn(g),"stopped without a free second proc")

func basic_skills():
	for mask in 4:
		var sub=(mask+1)%4
		rig(mask,sub)
		g.manual=true
		g.cursor=f.p
		g.choose_aim()
		check(s.can_cast(g),"E overlap "+str(mask))
		g.request_card()
		frames(2)
		check(f.phase=="turned" and s.partner==sub and g.card_cd>0 and g.other_card_cd<=0,"real E "+str(mask))

func paths():
	for sub in 4:
		var mask=g.FOX if sub==g.CROW else g.CROW
		rig(mask,sub)
		var at=f.a.lerp(f.p,0.52)
		var victim=body(at)
		var remote=body(at+f.dir.orthogonal()*119)
		shoot(f.p)
		frames(10)
		check(s.hits==1 and victim.hp<500,"actual path damage "+str(sub))
		match sub:
			g.CROW:
				check(victim.ice>0 and victim.p.distance_to(at)>80,"slide and freeze")
				await snap("rs109_ice")
			g.FOX:
				# Let the triggering arrow finish travelling before isolating the blade.
				frames(40)
				var hp=victim.hp
				g.projectile(at,Vector2.DOWN*220)
				frames(10)
				check(s.parries==1 and victim.hp==hp,"cuts once and stops enemy fire")
			g.WOLF:
				check(victim.burn>0 and victim.sap_fire==1,"burning contact")
				await snap("rs109_fire")
				check(g.shots.any(func(b):return b.mask==g.CROW and b.heated),"arrow borrows fire from the trail")
				frames(100)
				check(remote.hp<500,"heated arrow forks outside the path")
				check(victim.sap_fire==s.rules.fire.ticks,"limited fire pulses")
			g.STAG:
				check(s.arcs==1 and remote.hp<500,"lightning leaves the lane")
				await snap("rs109_arc")
				frames(60)
				check(s.arcs==1,"no feedback loop")
		check(s.hits==1,"no duplicate hits")

func escorts():
	g.new_hunt()
	g.free_build.roads[0]=7
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.manual=false
	g.enemies.clear()
	g.elapsed=1.999
	frames(1)
	check(g.enemies.size()==2 and g.enemies[0].k==2,"ranged escort is part of the wave")
	if not reach("pour"): return
	frames(48)
	check(s.can_cast(g) and g.enemies[0].windup>0,"archer aims down the amber lane")
	key(KEY_E)
	for i in 60:
		frames(1)
		if s.parries>0: break
	print("escort blocked ",s.parries," hp ",g.hp)
	check(s.parries==1 and g.hp==8 and f.hits==0,"blade catches the escort's real arrow")
	await snap("rs109_parry")
	# The next shots cross in one step. Only the remaining four can be cut.
	var mid=s.a.lerp(s.b,0.5)
	for i in 5: g.projectile(mid,Vector2.DOWN*200)
	frames(1)
	check(s.parries==5 and g.shots.filter(func(b):return b.mask<0).size()==1,"one shared parry limit")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/resin-"+DisplayServer.get_name()+".dat"
	f=g.resin
	s=g.sap
	await natural()
	g.save_path=""
	masks()
	basic_skills()
	await paths()
	await escorts()
	print("resin slope play failures: ",errors)
	quit(int(errors>0))
