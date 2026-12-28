extends "res://tests/ferry_play.gd"

var stage
var rule

func setup(sub,enabled=true):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	for i in 3: g.free_build.advance()
	g.wave=3
	g.free_build.roads[3]=1
	g.valve_enabled=enabled
	g.launch_wave()
	g.attack_cd=INF
	g.next_spawn=INF
	g.enemies.clear()
	stage=g.stage
	rule=stage.rules[stage.FORGE]
	# Isolate grate timing without filling the old valve's core slot.
	stage.group_index=rule.groups.size()
	check(stage.id==stage.FORGE and g.valve.active==enabled and not f.active,"clean forge start")

func at(index,offset=0.0):
	g.elapsed=rule.hazards[index].at+offset
	g.direct_wave(DT)

func target(p):
	var e=g.spawn(0,p)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func schedule():
	setup(g.FOX)
	for i in rule.hazards.size():
		at(i)
		check(stage.warning and stage.hazard_index==i,"warning starts on schedule")
		check(f.active==(i in [1,2,4]) and not f.safe,"only double grates without a valve")
		check((g.valve.foe!=null)==(i in [0,3]),"old valve events remain separate")
		if f.active:
			check(f.targets==[stage.rects[0].get_center(),stage.rects[1].get_center()],"two centered gates")
			check(not f.relay(g),"cannot relay before hitting a gate")
		else:
			var p=stage.rects[0].get_center()
			check(not f.hit(g,p,p,0,g.FOX),"no gate during core or triple fire")
		at(i,rule.warning+rule.duration+DT)
		check(not f.active and not f.safe and g.valve.foe==null,"round ends cleanly")
	setup(g.FOX,false)
	at(2)
	check(stage.warning and not f.active,"legacy workshop without valves")
	setup(g.FOX)
	g.foes.spawn(g,"core",g.CENTER)
	at(0)
	check(g.valve.foe==null and not f.active,"occupied core slot does not turn a valve event into a gate")

func geometry():
	setup(g.FOX)
	at(1)
	var left=f.targets[0]
	var right=f.targets[1]
	var pad=7.0
	var tangent=right+Vector2.UP*(f.radius+pad)
	check(not f.hit(g,tangent+Vector2.UP,tangent+Vector2.UP,pad,g.FOX),"one pixel outside including padding")
	check(f.hit(g,tangent,tangent,pad,g.FOX) and f.lane==stage.rects[1],"point contact on padded edge")
	check(not f.hit(g,left,left,0,g.FOX) and f.hot==stage.rects[0],"other gate cannot reverse the choice")
	# Skip directly to the next warning, without a separate cleanup frame.
	at(2)
	check(f.active and not f.safe and not f.relayed and f.partner==-1,"no stale choice after long frame")
	left=f.targets[0]
	right=f.targets[1]
	var edge=Vector2.RIGHT*(f.radius+20)
	check(f.hit(g,right+edge,left-edge,0,g.FOX) and f.lane==stage.rects[1],"first gate along a right-to-left sweep")
	at(4)
	var missed=f.targets[0]
	g.hero=missed
	at(4,rule.warning+DT)
	check(g.hp==7 and not f.active and not f.hit(g,missed,missed,0,g.FOX),"unclaimed grates ignite and close")

func terrain():
	setup(g.FOX)
	at(1)
	var p=f.targets[0]
	check(f.hit(g,p,p,0,g.FOX),"disconnect left lane")
	var cold=target(f.lane.position)
	var hot=target(f.hot.end)
	g.hero=f.lane.get_center()
	at(1,rule.warning+DT)
	check(f.active and g.hp==8 and cold.burn==0 and hot.burn>0,"disconnected lane protects hero and mobs only there")
	g.hero=f.hot.get_center()
	at(1,rule.warning+2*DT)
	check(g.hp==7 and g.last_hit==rule.source and not f.relay(g),"hot lane stays dangerous")
	g.hero=f.lane.end+Vector2.RIGHT
	check(not f.relay(g),"one pixel beyond safe strip")
	g.hero=f.lane.end
	check(f.relay(g) and f.relayed and not f.relay(g),"safe corner accepts one relay during live fire")
	at(1,rule.warning+rule.duration+DT)
	check(not f.safe and not f.active and not f.relayed and not f.relay(g),"spent relay removed at expiry")

func shot(p):
	var b={"p":p,"v":Vector2.UP*200,"t":1.0,"mask":-1}
	g.shots.append(b)
	return b

func reaction():
	setup(g.CROW)
	at(2)
	var hot=stage.rects[1]
	var first=Vector2(hot.position.x,hot.get_center().y)
	var second=first+Vector2.DOWN*210
	for p in [first,second]: g.ignite(target(p),0,g.FOX)
	var near=target(first+Vector2.LEFT*30)
	var far=target(second+Vector2.LEFT*30)
	f.hit(g,f.targets[0],f.targets[0],0,g.CROW)
	check(f.hits==2 and near.ice>0 and far.ice==0,"only the first burning target spreads freeze beyond the grate")

func counter(sub):
	setup(sub)
	at(2)
	var r=f.rules.masks[sub]
	var p=f.targets[0]
	var hot=stage.rects[1]
	var center=target(hot.get_center())
	var edge=target(hot.end)
	var outside=target(hot.position+Vector2.LEFT)
	var cold=target(p)
	if sub==g.WOLF: g.ignite(edge,0,g.CROW)
	var special=shot(center.p)
	special.gold_tail=true
	var friendly=shot(center.p)
	friendly.mask=g.CROW
	var distant=shot(p)
	var bullets=[]
	for i in 5: bullets.append(shot(center.p+Vector2.UP*i))
	check(f.hit(g,p,p,0,sub) and f.partner==sub and f.hits==2,"counter uses opposite strip including far edge")
	var bonus=r.bonus if sub==g.WOLF else 0
	check(center.maxhp-center.hp==r.damage and edge.maxhp-edge.hp==r.damage+bonus,"one hit each including burn bonus")
	check(cold.hp==cold.maxhp and outside.hp==outside.maxhp,"target center must be inside hot strip")
	if sub==g.CROW: check(center.ice>0 and edge.ice>0,"crow freezes both targets")
	if sub==g.WOLF: check(center.burn>0 and edge.fire_owner==sub,"wolf ignites and takes fire credit")
	var blocked=r.intercepts if sub==g.FOX else 0
	check(f.cleared==blocked and bullets.filter(func(b):return b.t<=0).size()==blocked,"only fox clears a capped set")
	check(special.t>0 and friendly.t>0 and distant.t>0,"preserve special, allied and safe-lane shots")
	check(g.dealt[sub]==r.damage*2+bonus and g.bond.count==0,"indirect reserve damage")
	key(KEY_Q)
	g.hero=p
	var fresh=target(center.p+Vector2.DOWN*40)
	check(f.relay(g) and f.partner==sub and g.current()==sub and fresh.maxhp-fresh.hp==r.damage,"relay uses original reserve and refreshed targets")
	if sub==g.FOX: check(f.cleared==2 and special.t>0 and distant.t>0,"second sweep skips spent and special rounds")
	var hp=fresh.hp
	check(not f.relay(g) and fresh.hp==hp and f.hits==3,"one relay per warning")

func last_jump():
	setup(g.STAG)
	at(2)
	var gate=f.targets[0]
	var near=f.targets[1]+Vector2.LEFT*80
	var outside=near+Vector2.LEFT*f.rules.masks[g.STAG].jump
	var smith=g.foes.spawn(g,"smith",outside)
	smith.windup=0.5
	var far=g.foes.spawn(g,"smith",outside+Vector2.LEFT*15)
	far.windup=0.6
	var spark=target(near)
	f.hit(g,gate,gate,0,g.STAG)
	check(f.hits==2 and spark.hp<spark.maxhp and smith.hp<smith.maxhp and smith.windup==0,"jump interrupts one charging smith off grate")
	check(far.windup>0 and far.hp==far.maxhp,"no extra jump")
	g.hero=gate
	g.elapsed=rule.hazards[2].at+rule.warning+rule.duration
	check(not f.relay(g),"buffered E cannot use expired furnace before stage tick")

func cap_and_reset():
	setup(g.STAG)
	at(4)
	var p=f.targets[1]
	var row=[]
	for i in range(8,0,-1): row.push_front(target(f.targets[0]+Vector2.DOWN*20*i))
	var upper=target(f.targets[0]+Vector2.UP*25)
	check(f.hit(g,p,p,0,g.STAG) and f.hits==f.rules.limit,"lightning limit")
	check(upper.hp==upper.maxhp,"lightning follows last victim instead of returning to gate")
	for i in row.size():
		var expected=f.rules.masks[g.STAG].damage if i<f.rules.limit else 0
		check(row[i].maxhp-row[i].hp==expected,"nearest links once each")
	g.hero=p
	g.card_cd=1
	g.cast_card()
	check(not f.relayed,"cooldown cannot consume the relay")
	g.card_cd=0
	g.cast_card()
	check(f.relayed,"committed cast relays")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not g.valve.active and not f.active and not f.safe and not f.relayed and f.partner==-1,"boss stage clears both devices")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.kiln
	schedule()
	last_jump()
	geometry()
	terrain()
	reaction()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: counter(sub)
	cap_and_reset()
	print("forge shift failures: ",errors)
	quit(1 if errors else 0)
