extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if ok: return
	errors+=1
	printerr("FAIL ",reason)

func setup(id):
	g.wave=1 if id==1 else 3
	g.road_flags=id
	g.start_wave()
	g.hp=8
	g.enemies.clear()
	check(g.stage.id==id and g.stage.rects.is_empty(),"route starts clear")
	return g.stage.rules[id]

func at(seconds):
	g.elapsed=seconds
	g.direct_wave(1.0/60)

func danger(id):
	var rule=setup(id)
	var start=rule.hazards[0].at
	var hit=start+rule.warning
	at(start+rule.warning/2)
	check(g.stage.warning and is_equal_approx(g.stage.progress,0.5) and g.hp==8,rule.name+" warning")
	var marked=g.stage.rects.duplicate()
	at(hit+0.01)
	check(not g.stage.warning and g.stage.rects==marked and g.hp==7 and g.last_hit==rule.source,rule.name+" hit")
	check((g.hero.x>g.CENTER.x)==(id==1),"only bridge pushes")
	g.invul=0
	at(hit+0.3)
	check(g.hp==7,rule.name+" only one hit per hazard")
	at(hit+rule.duration+0.01)
	check(g.stage.rects.is_empty() and g.stage.hint.is_empty(),rule.name+" expired")
	setup(id)
	at(start)
	g.hero=g.stage.lanes[0].get_center()
	at(hit+0.1)
	check(g.hp==8,rule.name+" dodge")
	if id==1:
		g.hero=g.FIELD.end
		var lock=rule.hazards[1].at
		at(lock)
		check(g.stage.rects==[g.stage.lanes.back()],"lock at bottom edge")
		g.hero=g.CENTER
		at(lock+rule.warning+0.1)
		check(g.hp==8 and g.stage.rects==[g.stage.lanes.back()],"lock cannot follow after warning")

func undertow():
	var rule=setup(1)
	var start=rule.hazards[0].at
	at(start)
	g.enemies.clear()
	var p=g.CENTER
	g.hero=g.stage.lanes[0].get_center()
	var hook=g.foes.spawn(g,"hook",p)
	hook.cd=0
	g.update_enemy(hook,0.01,null)
	check(hook.windup>0,"hook before tide")
	for i in int(rule.freeze_limit): g.spawn(0,p+Vector2(15*i,0))
	at(start+rule.warning+0.05)
	at(start+rule.warning+0.15)
	check(hook.ice>0 and hook.windup==0 and hook.push.x>0,"tide interrupts and carries")
	check(g.stage.frozen==rule.freeze_limit and g.enemies.back().ice==0,"one freeze budget")
	var before=hook.hp
	g.hit(hook,1,g.FOX)
	check(hook.ice<=0 and hook.hp<before-1,"fox shatters tide ice")

func furnace():
	var rule=setup(2)
	var start=rule.hazards[0].at
	at(start)
	g.enemies.clear()
	var p=g.stage.rects[0].get_center()
	var cold=g.spawn(0,g.stage.lanes[0].get_center())
	var burning=g.spawn(0,p)
	g.ignite(burning,0,g.WOLF)
	for i in int(rule.ignite_limit)+1: g.spawn(0,p+Vector2(i,0))
	at(start+rule.warning+0.1)
	at(start+rule.warning+0.2)
	check(cold.burn==0 and burning.fire_owner==g.WOLF,"safe lane and existing fire owner")
	check(g.enemies[2].burn>0 and g.enemies[2].fire_owner==g.current(),"ignition attributed to current mask")
	check(g.stage.ignited==rule.ignite_limit and g.enemies.back().burn==0,"one ignition budget across frames")

func groups(id):
	var rule=setup(id)
	g.hero=g.FIELD.end
	for group in rule.groups:
		at(rule.hazards[int(group.grate)].at if group.has("grate") else group.at)
		check(g.enemies.size()<=rule.foe_cap and g.raid.is_empty(),"special cap replaces forest raids")
		for breed in rule.breed_caps:
			var n=0
			for e in g.enemies:
				if e.breed==breed: n+=1
			check(n<=rule.breed_caps[breed],"breed cap "+breed)
	check(g.enemies.size()==rule.foe_cap,"fill available slots")
	for e in g.enemies:
		check(g.FIELD.has_point(e.p) and e.p.distance_to(g.hero)>150,"edge spawn "+e.breed)
	at(rule.hazards.back().at+0.1)
	check(g.stage.warning,"final warning before reset")
	g.road_flags=0
	g.start_wave()
	check(g.stage.id==0 and g.stage.lanes.is_empty() and g.stage.rects.is_empty() and not g.stage.warning,"reset terrain")
	check(not g.enemies.any(func(e):return e.has("breed")),"remove route enemies")
	at(g.RAID_TIMES[g.wave][0])
	check(not g.raid.is_empty(),"restore forest raids")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=16
	g.begin_hunt(true)
	for id in [1,2]:
		danger(id)
		groups(id)
	undertow()
	furnace()
	print("terrain failures: ",errors)
	quit(1 if errors else 0)
