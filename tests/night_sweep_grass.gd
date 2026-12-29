extends "res://tests/night_creatures.gd"

var sweep
var trap
var patch:Vector2
var middle:Vector2
var blade
var runner

func _capture(id):
	await snap("n143_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n143_"+id)

func _setup_case(element="",distance=110):
	var wire=element=="wire"
	arena(g.CROW,g.STAG if wire else g.WOLF)
	g.invul=0
	g.night.director.next_panther=INF
	g.hero=(middle if wire else patch)+Vector2(-60,distance+20)
	blade=_spawn("mantis",128)
	g.update_enemy(blade,DT,null)
	runner=dummy(60,-20)
	g.hero=blade.p-blade.dir*60
	if wire: check(g.grass_wire.charge(g,0),"wire ready")
	if element in ["ice","both"]: g.grass.bolt(g,g.CROW,patch-Vector2.RIGHT*60,patch)
	if element in ["fire","both"]: g.grass.bolt(g,g.WOLF,patch-Vector2.RIGHT*60,patch)
	check(g.glade.active and blade.windup>0,"lock the fan before sidestepping")

func _path():
	_setup_case()
	var radius=g.glade.rules.radius
	var start=patch+Vector2.DOWN*(radius+60)
	var hit=trap.path.contact(g,start,start+Vector2.UP*120)
	check(hit.y==0 and is_equal_approx(hit.x,0.5),"first crossing, not the far exit")
	check(trap.path.contact(g,patch,start).y==-1,"leaving grass cannot trigger it")
	check(trap.path.contact(g,start,start).y==-1,"no motion")
	var tangent=patch+Vector2.RIGHT*radius
	check(trap.path.contact(g,tangent+Vector2.DOWN*40,tangent+Vector2.UP*40).y==0,"touching the edge")
	check(trap.path.contact(g,start,start+Vector2.UP*59).y==-1,"centre stops one pixel short")
	g.grass.bolt(g,g.CROW,patch,patch)
	var rim=patch+Vector2(58,35)
	check(trap.path.contact(g,rim,rim+Vector2.UP*70).y==0,"inward sweep through an expanded rim")
	check(trap.path.contact(g,rim,rim+Vector2.DOWN*70).y==-1,"outward motion cannot consume frost")

func _contact():
	_setup_case()
	var second=dummy(0)
	second.p=runner.p+Vector2.LEFT*40
	trap.preview(g,blade,sweep.targets(g,blade))
	check(is_same(trap.runner,runner) and trap.site==0,"preview the first runner only")
	var contact=trap.point
	check(contact.distance_to(patch+Vector2.DOWN*g.glade.rules.radius)<0.1,"preview meets the near edge")
	await _capture("preview")
	_resolve(blade)
	check(trap.caught_at==-INF and runner.push.y<0,"swing starts a push without an early catch")
	frames(1)
	check(trap.caught_at==-INF and runner.p.distance_to(patch)>g.glade.rules.radius,"no remote trigger")
	frames(12)
	check(trap.caught_at>=0 and runner.p.distance_to(contact)<0.5,"actual contact stops the runner")
	check(runner.bound_until>second.bound_until and runner.hp==runner.maxhp,"only the first runner gets extra hold, no direct damage")
	check(g.night.recap.event=="sweep_grass","record an actual catch")
	var caught=trap.caught_at
	frames(12)
	check(caught==trap.caught_at,"no duplicate catch")
	g.night.director.resume(g)
	check(trap.caught_at==-INF and trap.runner==null,"no stale catch or preview after restore")

func _elements():
	_setup_case("",155)
	_resolve(blade)
	frames(12)
	check(trap.caught_at==-INF,"a plain patch is too far")
	_setup_case("both",155)
	var nearby=dummy(0)
	nearby.p=patch+Vector2.LEFT*72
	_resolve(blade)
	frames(8)
	check(g.grass.blooms==1 and g.grass.blasts==1 and runner.frost>0,"expanded ice catches and triggers fire once")
	check(nearby.burn>0 and nearby.fire_owner==g.WOLF and g.dealt[g.WOLF]>0 and g.dealt[g.CROW]==0,"original owner gets the burn and damage")
	await _capture("bloom")
	_setup_case("wire",80)
	g.subtle=true
	trap.preview(g,blade,sweep.targets(g,blade))
	check(trap.site==-2 and is_same(trap.runner,runner),"predict a wire crossing")
	_resolve(blade)
	frames(9)
	check(g.grass_wire.counters==1 and g.grass_wire.left==0 and g.dealt[g.STAG]>=g.grass_wire.rules.damage,"one stag discharge")
	await _capture("wire")
	g.subtle=false

func _cancel():
	for mode in ["interrupt","kill","midair"]:
		_setup_case("fire")
		trap.preview(g,blade,sweep.targets(g,blade))
		if mode=="interrupt": g.interrupt_attack(blade,g.MINT)
		elif mode=="kill": g.damage(blade,blade.hp)
		else:
			var second=dummy(0)
			second.p=runner.p+Vector2.LEFT*40
			_resolve(blade)
			frames(1)
			g.damage(runner,runner.hp)
		frames(12)
		check(g.grass.blasts==0 and g.grass.left[0]>0 and trap.caught_at==-INF and trap.runner==null,"no catch on "+mode)

func _reserved():
	for wire in [false,true]:
		for spider in [false,true]:
			_setup_case("wire" if wire else "fire",80 if wire else 110)
			if spider:
				var other=_spawn("spider",-210)
				other.lock=middle if wire else patch
				g.night.snare.begin(g,other)
			else:
				g.glade.phase="rush" if wire else "lock"
				g.glade.patch_index=-1 if wire else 0
				g.glade.wire_trip=wire
			trap.preview(g,blade,sweep.targets(g,blade))
			check(trap.runner==null,"reserved trap is not promised twice")
			_resolve(blade)
			# Advance only the push, leaving the other attacker's lock intact.
			for i in 12: g.update_enemy(runner,DT,null)
			check(trap.caught_at==-INF and (g.grass_wire.left>0 if wire else g.grass.left[0]>0),"respect prior commitment")

func _intro(crowd,ice):
	_reset()
	var axis=Vector2.LEFT if crowd else Vector2.RIGHT
	var step=Vector2.DOWN if crowd else Vector2.UP
	if not ice: g.hero+=axis*40
	g.elapsed=608.55 if crowd else 609.97
	g.night.director.resume(g)
	g.attack_cd=0
	frames(87 if crowd else 1)
	var group=g.enemies.filter(func(foe): return foe.get("mantis_intro",false))
	check(group.size()==1,"a real mantis pack")
	if group.is_empty(): return
	blade=group.front()
	for i in 180:
		if blade.windup>0 or blade.hp<=0 or g.mode!="fight": break
		frames(1)
	check(blade.windup>0,"debut attack telegraph")
	if blade.windup<=0: return
	frames(32,step)
	if ice: key(KEY_E)
	frames(14)
	trap.preview(g,blade,sweep.targets(g,blade))
	print("preview crowd ",crowd," ice ",ice," site ",trap.site," at ",trap.point," frost ",g.grass.frost)
	await _capture("ice" if ice else ("crowd" if crowd else "lane"))
	frames(18)
	print("caught ",trap.caught_at," hp ",g.hp," event ",g.night.recap.event," blooms ",g.grass.blooms)
	check(trap.caught_at>0 and g.night.recap.event=="sweep_grass" and g.hp==8,"sweep into live grass")
	if ice: check(g.grass.blooms==1,"cast E after sidestepping to expand the trap")
	await _capture("frost" if ice else ("crowd_hit" if crowd else "lane_hit"))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	sweep=species.sweep
	trap=sweep.trap
	patch=g.glade.patches[0]
	middle=patch.lerp(g.glade.patches[1],0.5)
	_path()
	await _contact()
	await _elements()
	_cancel()
	_reserved()
	await _intro(false,false)
	await _intro(true,false)
	await _intro(false,true)
	print("night sweep grass failures: ",errors)
	quit(int(errors>0))
