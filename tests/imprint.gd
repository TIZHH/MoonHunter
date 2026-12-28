extends "res://tests/ferry_play.gd"

func setup(mask):
	g.new_hunt()
	g.pair=[mask,(mask+1)%4]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=7
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.attack_cd=INF
	g.free_build.picks=g.free_build.rules.rewards[2].size()
	check(f.active and not g.star.active and not g.lance.active and not g.cart.active,"imprint stage only")
	g.elapsed=f.rules.events[0]-DT*0.5
	frames(1)
	check(f.phase=="record" and f.foe.scribe and not f.sampled and not f.manual,"fresh scribe recording")

func advance(seconds=DT):
	g.elapsed+=seconds
	f.tick(g,seconds)

func mob(point):
	var e=g.spawn(0,point)
	e.hp=500
	e.maxhp=500
	e.speed=0
	return e

func shapes():
	setup(g.CROW)
	var s=f.shape
	var p=g.CENTER
	var body=g.PLAYER_RADIUS
	for mask in [g.CROW,g.WOLF]:
		s.build(g,mask,p,Vector2.RIGHT,0)
		check(s.rays.size()>1 and s.contains(s.rays[0],body),"wide projectile imprint includes outer ray")
		s.build(g,mask,p,Vector2.RIGHT,4)
		var edge=p+Vector2.RIGHT*120+Vector2.DOWN*(s.width+body)
		check(s.rays.size()==1 and s.contains(edge,body) and not s.contains(edge+Vector2.DOWN,body),"focused ray includes tangent body only")
	s.build(g,g.FOX,p,Vector2.RIGHT,0)
	check(s.contains(p+Vector2.LEFT*90,body),"full circle reaches behind origin")
	s.build(g,g.FOX,p,Vector2.RIGHT,4)
	var tip=p+Vector2.RIGHT*(s.reach+body)
	check(s.contains(tip,body) and not s.contains(tip+Vector2.RIGHT,body),"blade tip includes body radius")
	check(not s.contains(p+Vector2.LEFT*90,body) and not s.contains(p+Vector2.DOWN*100,body),"narrow arc excludes side and rear")
	s.build(g,g.STAG,p,Vector2.RIGHT,-1)
	var n=s.circles.size()
	var rim=p+Vector2.DOWN*(s.radius+body)
	check(n>0 and s.contains(rim,body) and not s.contains(rim+Vector2.DOWN,body),"basic lightning radius includes tangent body")
	s.build(g,g.STAG,p,Vector2.RIGHT,0)
	check(s.circles.size()>n,"split lightning adds side targets")
	for center in s.circles: check(s.contains(center,body),"lightning center is live")
	s.build(g,g.STAG,p,Vector2.RIGHT,4)
	check(s.circles.is_empty() and s.rays.size()==1 and s.contains(p+Vector2.RIGHT*150,body),"focused beam replaces all circles")

func priority():
	setup(g.CROW)
	g.growth.take(g.CROW,4)
	g.hero+=Vector2.DOWN*50
	advance()
	check(not f.sampled and f.shape.origin==g.hero and f.shape.dir.is_equal_approx(g.hero.direction_to(f.foe.p)),"unsampled fallback tracks hero and scribe")
	g.attack(g.CROW,g.hero,Vector2.UP,0,0.5,-1,false,true)
	check(not f.sampled,"secondary attack cannot set the sample")
	g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(f.sampled and not f.manual and f.shape.form==4,"auto attack records growth form")
	g.attack(g.CROW,g.hero,Vector2.LEFT,1,1.0,-1,false,true)
	g.hero+=Vector2.RIGHT*60
	var origin=g.hero
	g.attack(g.CROW,origin,Vector2.UP,2,1.0,-1,false,true)
	key(KEY_Q)
	g.hero=f.foe.p-Vector2.RIGHT*90
	g.attack(g.FOX,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(f.foe.hp<f.foe.maxhp and f.shape.mask==g.CROW,"new automatic hit cannot replace a manual sample")
	advance(f.left)
	check(f.phase=="lock" and f.manual and f.shape.origin==origin and f.shape.dir==Vector2.UP,"last manual aim wins")
	check(f.shape.mask==g.CROW and f.shape.form==4 and f.partner==g.FOX,"swap preserves both recorded masks")
	check(not f.record(g,g.FOX,g.hero,Vector2.RIGHT,0,true),"lock ignores later manual attacks")
	advance(f.left)
	check(f.phase=="flash" and f.counters==0 and g.hp==8,"missing the scribe gives no counter")

func friendly_fire(invulnerable):
	setup(g.WOLF)
	var start=g.hero
	check(f.record(g,g.WOLF,start,Vector2.RIGHT,0,true),"record a wide shot")
	advance(f.left)
	g.hero=start+Vector2.RIGHT*25
	var row=[]
	for i in range(8,0,-1): row.push_front(mob(start+Vector2.RIGHT*i*25))
	if invulnerable: g.invul=0.5
	var scribe=f.foe
	advance(f.left-DT)
	check(f.phase=="lock" and scribe.hp==scribe.maxhp and g.hp==8,"entire lock window is harmless")
	advance()
	check(f.phase=="flash" and g.hp==(8 if invulnerable else 7),"standing on several pellets costs at most one life")
	check(not f.counter and f.counters==0 and g.dealt[g.STAG]==0,"invulnerability cannot fake a geometric dodge")
	check(f.hits==f.rules.limit and scribe.maxhp-scribe.hp==f.rules.damage,"scribe gets one guaranteed slot")
	for i in row.size():
		var expected=f.rules.damage if i<f.rules.limit-1 else 0
		check(row[i].maxhp-row[i].hp==expected,"other slots prefer closest, never per pellet")
	var hp=g.hp
	g.invul=0
	advance()
	check(g.hp==hp and g.dealt[g.WOLF]==f.rules.limit*f.rules.damage,"no second strike during flash")

func counter(mask):
	setup(mask)
	var scribe=f.foe
	var sub=g.pair[1]
	var origin=scribe.p-Vector2.RIGHT*120
	g.hero=origin
	check(f.record(g,mask,origin,Vector2.RIGHT,4,true),"focused sample")
	key(KEY_Q)
	g.hero=origin+Vector2.UP*245
	advance(f.left)
	check(f.shape.contains(scribe.p,scribe.r) and not f.shape.contains(g.hero,g.PLAYER_RADIUS),"locked shapes use the recorded origin")
	advance(f.left)
	var shot=g.post_shot.rules[sub]
	check(f.counter and f.counters==1 and g.hp==8 and f.hits==1,"dodge and tag scribe to counter")
	check(g.dealt[mask]==f.rules.damage and g.dealt[sub]==shot.damage and g.bond.count==0,"imprint and reserve bolt have separate credit")
	check(scribe.maxhp-scribe.hp==f.rules.damage+shot.damage,"one bolt with no extra attack")
	advance(f.left)
	check(f.phase=="idle" and f.foe==null and g.kills==0,"scribe retreat gives no kill")

func lethal():
	setup(g.CROW)
	f.foe.hp=f.rules.damage
	var witness=mob(g.hero+Vector2.RIGHT*125)
	f.record(g,g.CROW,g.hero,Vector2.RIGHT,4,true)
	advance(f.left)
	g.hero+=Vector2.DOWN*145
	advance(f.left)
	check(f.phase=="flash" and f.foe==null and f.counter and f.hits==2,"lethal imprint still completes")
	check(g.kills==1 and g.final_hits[g.CROW]==1 and witness.maxhp-witness.hp==f.rules.damage+g.post_shot.rules[g.FOX].damage,"one bolt redirects to surviving target")

func cleanup():
	for locked in [false,true]:
		setup(g.CROW)
		if locked: advance(f.left)
		g.damage(f.foe,999,false,g.CROW)
		check(f.phase=="idle" and f.foe==null and g.kills==1,"killing the scribe cancels recording or lock")
		advance(2.0)
		check(g.hp==8 and f.counters==0,"no pending strike after death")
	g.elapsed=f.rules.events[1]-DT*0.5
	advance()
	check(f.phase=="record" and not f.sampled and f.index==2,"fresh second recording")
	advance(f.left)
	check(f.phase=="lock" and f.shape.mask==g.CROW,"unsampled fallback still locks")
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.finish_wave()
	g.launch_wave()
	check(not f.active and f.phase=="idle" and f.foe==null and f.counters==0,"new stage discards locked shape")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	f=g.imprint
	shapes()
	priority()
	friendly_fire(false)
	friendly_fire(true)
	for mask in 4: counter(mask)
	lethal()
	cleanup()
	print("imprint failures: ",errors)
	quit(1 if errors else 0)
