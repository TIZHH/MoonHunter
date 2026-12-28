extends "res://tests/ferry_play.gd"

var h
var l

func setup(sub):
	g.new_hunt()
	g.pair=[g.FOX if sub==g.CROW else g.CROW,sub]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=3
	g.launch_wave()
	g.next_spawn=INF
	g.attack_cd=INF
	h=g.hunt
	l=h.lantern
	check(h.active() and h.foe.k==g.Hunt.PRIEST and h.ward>0 and h.links.size()==3,"priest and three guards")
	check(l.count==0 and l.steals==0 and not l.cast(g),"no free lights before a theft")

func steal():
	var group=h.links.duplicate()
	var volley={}
	var lead=g.current()
	var sub=g.pair[1-g.hand]
	l.contact(g,group[0],lead,sub,volley)
	check(l.contact(g,group[1],lead,sub,volley),"two linked targets in one volley")
	check(h.ward==0 and h.links.is_empty() and l.count==2 and l.partner==sub,"two lights replace the shield")
	for e in group: check(not e.has("warded"),"all protection removed")

func contacts():
	setup(g.FOX)
	var group=h.links.duplicate()
	var volley={}
	var first=group[0]
	l.contact(g,h.foe,g.CROW,g.FOX,volley)
	l.contact(g,first,g.CROW,g.FOX,volley)
	l.contact(g,first,g.CROW,g.FOX,volley)
	l.contact(g,group[1],g.FOX,g.CROW,volley)
	l.contact(g,group[1],g.CROW,g.FOX,{})
	check(l.count==0 and h.ward>0,"no mixing rounds, swapped pair, repeated guard or priest")
	first.hp=1
	g.damage(first,10,false,g.CROW)
	h.link(g)
	key(KEY_Q)
	check(first.hp<=0 and l.contact(g,group[1],g.CROW,g.FOX,volley),"first guard can die between hits")
	check(l.owner==g.CROW and l.partner==g.FOX and g.current()==g.FOX,"in-flight volley retains original pair")
	check(not l.contact(g,group[2],g.CROW,g.FOX,volley) and l.steals==1,"third guard cannot repeat theft")
	l.tick(g,l.rules.duration+DT)
	check(l.count==0 and l.left==0 and not l.cast(g),"expired lamps cannot fire")

func projectile(at):
	return {"mask":-1,"p":at,"v":Vector2.RIGHT*200,"t":1.0}

func shields():
	setup(g.WOLF)
	steal()
	var tangent=g.hero+Vector2.DOWN*l.rules.radius
	var span=Vector2.RIGHT*125
	var a=tangent-span
	var b=tangent+span
	var shot=projectile(b)
	var special=projectile(b)
	special.gold_tail=true
	var friendly=projectile(b)
	friendly.mask=g.CROW
	check(not l.block(g,special,a,b) and not l.block(g,friendly,a,b),"ordinary hostile rounds only")
	check(not l.block(g,shot,a+Vector2.DOWN,b+Vector2.DOWN),"outside by one pixel")
	check(l.block(g,shot,a,b) and not l.block(g,shot,a,b) and l.count==1,"tangent contact spends once")
	check(l.block(g,projectile(b),a,b) and not l.block(g,projectile(b),a,b),"identical but distinct rounds consume separate lights")
	check(l.blocks==2 and l.count==0 and not l.cast(g) and l.fired==0,"no discharge after two blocks")

func target(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	return e

func discharge(sub):
	setup(sub)
	steal()
	g.enemies=[h.foe]
	key(KEY_Q)
	var r=l.rules.masks[sub]
	var center=h.foe.p.lerp(g.hero,0.1)
	var shared=target(center)
	var side=target(h.foe.p+Vector2.DOWN*115)
	if sub==g.FOX: g.chill(shared,3)
	var hp=h.foe.hp
	check(l.cast(g) and not l.cast(g) and l.count==0 and l.fired==1,"two lamps discharge together")
	var damage=r.damage+(r.shatter if sub==g.FOX else 0)
	var jump=r.jump_damage if sub==g.STAG else 0
	check(hp-h.foe.hp==2*r.priest and shared.maxhp-shared.hp==damage,"double priest hit but one shared victim")
	check(side.maxhp-side.hp==jump and l.hits==1+int(sub==g.STAG),"jump uses one additional target")
	check(g.dealt[sub]==2*r.priest+damage+jump and g.bond.count==0,"reserve owns indirect damage after switch")
	if sub==g.CROW: check(shared.frost==2,"frost lamps")
	if sub==g.FOX: check(shared.ice<=0,"fox shatters once")
	if sub==g.WOLF: check(shared.burn>0 and shared.fire_owner==sub,"wolf ignites")

func lethal():
	setup(g.STAG)
	steal()
	g.enemies=[h.foe]
	var r=l.rules.masks[g.STAG]
	check(l.block(g,projectile(g.hero),g.hero-Vector2.RIGHT,g.hero),"one light left")
	var row=[]
	for i in 8: row.append(target(l.pos(g,0).lerp(h.foe.p,0.2+i*0.08)))
	var side=target(h.foe.p+Vector2.DOWN*110)
	h.foe.hp=r.priest
	check(l.cast(g) and g.kills==1 and g.final_hits[g.STAG]==1,"single lamp kills priest")
	check(l.hits==l.rules.limit and row.filter(func(e):return e.maxhp-e.hp==r.damage).size()==l.rules.limit,"lethal hit keeps bounded penetration")
	check(side.hp==side.maxhp and l.fired==1 and l.count==0,"no seventh target or second cast")

func relight():
	setup(g.FOX)
	var old={}
	l.contact(g,h.links[0],g.CROW,g.FOX,old)
	steal()
	g.elapsed=l.rules.relight_delay
	check(not h.relight(g),"cannot relight with lamps held")
	l.tick(g,l.rules.duration+DT)
	h.silence=1.0
	check(not h.relight(g),"silence prevents relight")
	h.silence=0.0
	check(h.relight(g) and h.relights==1 and h.links.size()>=2,"first relight")
	check(not h.relight(g),"shield already active")
	check(not l.contact(g,h.links[1],g.CROW,g.FOX,old) and l.count==0,"volley cannot straddle shields")
	steal()
	l.tick(g,l.rules.duration+DT)
	g.elapsed=h.last_ward+l.rules.relight_delay-DT
	check(not h.relight(g),"too early for second shield")
	g.elapsed=h.last_ward+l.rules.relight_delay
	check(h.relight(g) and h.relights==2,"second relight at exact deadline")
	steal()
	l.tick(g,l.rules.duration+DT)
	g.elapsed+=l.rules.relight_delay
	check(not h.relight(g) and l.steals==3,"initial shield plus two relights only")

func reinforcements():
	setup(g.FOX)
	steal()
	l.tick(g,l.rules.duration+DT)
	g.elapsed=l.rules.relight_delay
	g.enemies=[h.foe]
	g.hero=h.foe.p+Vector2.RIGHT*12
	check(not h.relight(g) and g.enemies.size()==1 and h.relights==0,"no unsafe escort spawn or wasted relight")
	g.hero=g.CENTER
	check(h.relight(g) and h.links.size()==2 and h.reserved==2,"replace two missing guards as a pair")
	for e in h.links:
		check(e.p.distance_to(g.hero)>=l.rules.safe_spawn and e.warded,"new guard starts safely linked")

func cleanup():
	setup(g.FOX)
	steal()
	g.damage(h.foe,9999,false,g.CROW)
	check(l.count==0 and l.left==0 and not l.cast(g),"priest death removes orbit")
	setup(g.FOX)
	steal()
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(g.hunt.lantern.count==0 and g.hunt.lantern.steals==0 and g.hunt.relights==0,"new stage clears lamps")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	contacts()
	shields()
	for sub in [g.CROW,g.FOX,g.WOLF,g.STAG]: discharge(sub)
	lethal()
	relight()
	reinforcements()
	cleanup()
	print("ward lantern failures: ",errors)
	quit(1 if errors else 0)
