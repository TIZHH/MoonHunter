extends "res://tests/ferry_play.gd"

func setup(lead,partner):
	g.new_hunt()
	g.pair=[lead,partner]
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	check(f.active and g.wave==0 and g.current()==lead,"start in the glade")

func strike(dir):
	g.attack(g.current(),g.hero,dir,0,1.0,-1,false,true)
	# Resolve the volley alone, keeping the approach clock and target fixed.
	for i in 30: g.update_shots(DT)
	g.shots.clear()

func paint(i):
	strike(g.hero.direction_to(f.patches[i]))

func approach():
	g.elapsed=3.99
	frames(1)
	check(f.phase=="flank" and f.foe!=null,"first panther")
	frames(52)
	check(f.phase=="track","tracking before lock")

func wait_for(phase):
	for i in 110:
		if f.phase==phase: return true
		frames(1)
	check(f.phase==phase,"expected "+phase+" got "+f.phase)
	return f.phase==phase

func ordinary_attacks():
	setup(g.CROW,g.WOLF)
	check(f.patch_radius(g,0)==44,"ordinary radius")
	strike(Vector2.RIGHT)
	check(g.grass.frost[0]==0,"arrow outside the patch")
	paint(0)
	check(g.grass.frost[0]>0 and g.grass.frost[1]==0 and f.patch_radius(g,0)==86,"arrow expands only its patch")
	g.switch_mask()
	paint(1)
	check(g.grass.left[1]>0 and g.grass.left[0]==0 and g.grass.owners[1]==g.WOLF,"shotgun lights the other patch")
	g.finish_wave()
	g.launch_wave()
	check(not f.active and g.grass.frost==[0.0,0.0] and g.grass.left==[0.0,0.0],"both elements clear at camp")
	check(g.grass.owners==[-1,-1] and f.fire_target==-1 and not f.frozen_trip,"no carry-over owner or lock")
	setup(g.CROW,g.FOX)
	key(KEY_E)
	check(g.deck.is_empty() and g.grass.frost.all(func(t):return t>0),"bare frost ring arms both nearby patches")
	for partner in [g.CROW,g.WOLF]:
		setup(g.FOX,partner)
		g.hero=f.patches[0]+Vector2.LEFT*105
		strike(Vector2.LEFT)
		check(g.grass.left[0]==0 and g.grass.frost[0]==0,"back of first slash cannot reach grass")
		strike(Vector2.RIGHT)
		check((g.grass.frost[0]>0)==(partner==g.CROW) and (g.grass.left[0]>0)==(partner==g.WOLF),"front slash carries partner element")

func ice_trap():
	setup(g.CROW,g.WOLF)
	approach()
	check(not f.aligned,"horizontal pounce misses normal grass")
	paint(0)
	frames(1)
	check(f.aligned and f.patch_index==0 and f.fire_target==-1,"enlarged patch intercepts a horizontal pounce")
	if not wait_for("lock"): return
	var far=g.spawn(0,f.patches[0]+Vector2.LEFT*285)
	far.speed=0
	var group=[]
	for i in 6:
		var near=g.spawn(0,f.patches[0]+Vector2(39*i-98,-60))
		near.speed=0
		group.append(near)
	if not wait_for("stun"): return
	check(f.frozen_trip and f.traps==1 and g.grass.frost[0]==0,"ice consumed by trip")
	check(far.ice<=0 and g.grass.blasts==0,"freeze stays local without grass fire")
	check(f.foe.ice>0 and group.filter(func(e):return e.ice>0).size()==4,"panther takes one of five freeze slots")
	check(g.hp==8 and f.patch_radius(g,0)==44,"interception protects the hunter and restores radius")
	key(KEY_E)
	check(g.grass.frost[0]==0 and g.grass.frost[1]>0,"only the spent patch resists immediate rearming")

func fire_lure():
	setup(g.WOLF,g.CROW)
	approach()
	paint(0)
	g.hero=f.patches[0]+Vector2.LEFT*231
	frames(1)
	check(f.fire_target==-1,"fire outside lure reach")
	g.hero=f.patches[0]+Vector2.LEFT*229
	frames(1)
	check(f.fire_target==0 and f.aligned and f.target==f.patches[0],"nearby fire attracts the panther")
	# A real bait zone is sufficient here. Act one starts without a deck.
	var bait=g.zone("bait",g.CENTER+Vector2.DOWN*130,3.0)
	bait.mask=g.CROW
	bait.caught=0
	bait.plus=false
	bait.axis=Vector2.LEFT
	frames(1)
	check(f.lured and f.target==bait.p and f.fire_target==-1,"decoy wins over nearby fire")
	g.zones.erase(bait)
	frames(1)
	check(not f.lured and f.fire_target==0,"fire draws pursuit again when bait leaves")

func combined():
	setup(g.CROW,g.WOLF)
	approach()
	paint(0)
	g.switch_mask()
	paint(0)
	if not wait_for("lock"): return
	check(f.fire_target==0 and f.patch_index==0 and g.grass.frost[0]>0,"fire and frost can coexist")
	var bystander=g.spawn(0,f.patches[0]+Vector2.UP*48)
	bystander.speed=0
	bystander.hp=500
	bystander.maxhp=500
	if not wait_for("stun"): return
	check(f.frozen_trip and bystander.ice>0 and bystander.burn>0,"same trip freezes and burns")
	check(g.grass.blasts==1 and g.grass.left[0]==0 and g.grass.frost[0]==0,"double trap consumes both effects")
	frames(10)
	check(g.grass.blasts==1 and f.traps==1,"no second detonation")

func late_paint():
	setup(g.CROW,g.WOLF)
	approach()
	if not wait_for("lock"): return
	var path=f.end
	var target=f.target
	check(not f.aligned,"unarmed line locked on hunter")
	paint(0)
	g.switch_mask()
	paint(0)
	frames(3)
	check(g.grass.frost[0]>0 and g.grass.left[0]>0,"both late shots landed")
	check(f.end==path and f.target==target and not f.aligned and f.fire_target==-1,"late paint cannot change locked path")
	if not wait_for("rest"): return
	check(g.hp==7 and f.traps==0 and g.grass.blasts==0,"original charge still reaches stationary hunter")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.glade
	ordinary_attacks()
	ice_trap()
	fire_lure()
	combined()
	late_paint()
	print("grass reaction failures: ",errors)
	quit(1 if errors else 0)
