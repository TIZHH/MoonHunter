extends SceneTree

# Exact weapon tests without scene load, input devices or profile writes.
const DT=1.0/60
var gun=preload("res://scripts/solo_weapon.gd").new()
var solo_rng=RandomNumberGenerator.new()
var solo_id=0
var hero=Vector2.ZERO
var aim=Vector2.RIGHT
var attack_cd=0.0
var card_cd=0.0
var attack_fired=false
var enemies=[]
var events=[]
var hits=[]
var bursts=[]
var errors=0

class TestBuild:
	var stats={}
	var ranks={}
	func stat(key): return stats.get(key,0.0)
	func rank(key): return ranks.get(key,0)

var build=TestBuild.new()

func check(ok,msg):
	if ok: return
	errors+=1
	print("FAIL ",msg)

func solo_hit(e,amount,critical,dir,push,source):
	e.hp-=amount
	hits.append([e.p,amount,critical,dir,push,source])

func solo_fire(kind,_dir): events.append(kind)
func solo_blast(at,radius): bursts.append([at,radius])

func nearest(p,limit,skip=[]):
	var best=null
	for e in enemies:
		if e.hp<=0 or e in skip: continue
		var d=p.distance_to(e.p)
		if d<limit:
			best=e
			limit=d
	return best

func target(x,y=0):
	var e={"p":Vector2(x,y),"hp":1000.0,"r":13}
	enemies.append(e)
	return e

func setup(id,ranks={}):
	solo_id=id
	hero=Vector2.ZERO
	solo_rng.seed=132
	build.ranks=ranks.duplicate()
	build.stats={"crit":-0.05}
	attack_cd=DT
	card_cd=0.0
	aim=Vector2.RIGHT
	enemies.clear()
	events.clear()
	hits.clear()
	bursts.clear()
	gun.reset(self)

func cadence(frames):
	var rounds=[]
	for i in frames:
		attack_cd-=DT
		if attack_cd<=0:
			var extra=attack_cd if attack_cd>-DT else 0.0
			attack_cd=gun.shoot(self,true)
			if attack_fired:
				rounds.append(i)
				attack_cd=maxf(0,attack_cd+extra)
		gun.tick(self,DT)
	return rounds

func advance(dt):
	# Like combat.step, update the shared cooldown before the weapon tick.
	attack_cd-=dt
	gun.tick(self,dt)

func timing():
	setup(0)
	check(cadence(91)==[0,30,60,90],"crossbow half-second interval")
	setup(0)
	attack_cd=0
	check(gun.cast(self) and card_cd==10 and not gun.cast(self),"rapid cooldown")
	check(cadence(121)==[0,15,30,45,60,75,90,105,120],"two seconds of double fire")
	check(gun.rapid_left==0,"rapid expires")
	setup(1)
	check(cadence(97)==[0,21,96],"double barrel 0.35 then 1.25 seconds")
	check(events==["shot","shot","reload","loaded","shot"],"one ejection and one refill")
	setup(1)
	target(261)
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==2,"auto skips out of range")
	gun.shoot(self,true)
	check(attack_fired and gun.ammo==1,"mouse can fire into empty space")
	setup(1)
	target(205)
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==2,"auto keeps shells until close")
	gun.shoot(self,true)
	gun.tick(self,0.4)
	check(attack_fired and hits.size()==1,"manual keeps full range")

func shotgun():
	setup(1)
	target(26)
	attack_cd=gun.shoot(self,false)
	gun.tick(self,0.03)
	check(hits.size()==5 and enemies.front().hp==972.5,"five distinct close pellets")
	attack_cd=gun.shoot(self,false)
	advance(0.24)
	var fraction=gun.reload_left/gun.reload_time
	build.ranks={"clip":1,"quick_reload":1,"slug":1,"shock":1}
	gun.refresh(self)
	check(gun.ammo==0 and gun.capacity==3 and gun.reload_time==1.0,"clip cannot bypass reload")
	check(is_equal_approx(gun.reload_left,fraction),"reload fraction preserved")
	var wait=gun.reload_left
	hits.clear()
	check(gun.cast(self) and gun.bullets.size()==11 and gun.reload_left==wait and gun.ammo==0,"shock cone and cannon core without interrupting reload")
	advance(0.05)
	check(hits.size()==11 and hits[0][1]==24 and hits.slice(1).all(func(h): return h[1]==6 and h[4]==90 and h[5]=="skill"),"shock damage and knockback")
	advance(1)
	check(gun.ammo==3 and gun.reload_left==0,"upgraded magazine fills")
	setup(1,{"pellets":1,"choke":1,"slug":1,"double":1,"last":1,"blast":1})
	var victim=target(75)
	target(75,50)
	attack_cd=gun.shoot(self,false)
	var slug=5.5*7*0.88*1.15
	check(gun.bullets.size()==2 and gun.ammo==0 and is_equal_approx(gun.reach(self),338*1.7),"two concentrated shells")
	gun.tick(self,0.25)
	check(is_equal_approx(victim.hp,1000-2.7*slug-8) and enemies.back().hp==992 and bursts.size()==1,"last applies once and one blast per trigger")
	setup(1,{"sawed":1})
	victim=target(26)
	gun.shoot(self,false)
	gun.tick(self,0.1)
	check(victim.hp==958.75,"close shotgun bonus")

func extended_magazine():
	setup(1)
	cadence(1)
	build.ranks.clip=1
	gun.refresh(self)
	gun.refresh(self)
	check(gun.capacity==3 and gun.ammo==2,"mid-clip expansion adds exactly one new shell")
	check(cadence(42)==[20,41] and gun.ammo==0,"three-shell cadence")
	check(is_equal_approx(gun.reload_left,attack_cd),"reload and shot clocks start together")
	build.ranks.clip=2
	gun.refresh(self)
	check(gun.capacity==4 and gun.ammo==0,"second expansion waits for active reload")
	check(cadence(74).is_empty() and gun.ammo==0 and gun.reload_left>0,"no premature full clip")
	check(cadence(1)==[0] and gun.ammo==3 and events.count("loaded")==1,"no missed shot after refill")

	setup(1,{"clip":1,"double":1,"last":1,"slug":1})
	target(26)
	var slug=gun.profile.damage
	check(cadence(33)==[0,32] and hits.size()==3 and gun.ammo==0,"odd clip fires pair then single")
	check(hits[0][1]==slug and hits[1][1]==slug and is_equal_approx(hits[2][1],slug*1.7),"last-shell bonus once")

	setup(1,{"clip":3,"double":1,"quick_reload":3})
	build.stats.haste=0.54
	gun.refresh(self)
	attack_cd=DT
	check(cadence(1)==[0] and gun.bullets[0].barrel==-1 and gun.bullets[5].barrel==1,"double draws both barrels")
	check(cadence(69)==[13,27,55,68] and gun.ammo==1,"five rounds with double shot and haste")
	var art=preload("res://scripts/solo_art.gd").new()
	art.shoot({"hero":hero,"firearm":gun,"subtle":false},"reload",aim)
	check(art._live.size()==gun.capacity,"ejected brass matches extended clip")

	# With only one pellet slot left, the whole salvo must wait.
	for i in int(gun.rules.capacity)-gun.bullets.size()-1:
		gun._launch(hero,aim,gun.profile,1,false)
	gun.shoot(self,true)
	check(not attack_fired and gun.ammo==1 and gun.reload_left==0,"full projectile pool cannot eat the last shell")
	check(not gun.cast(self) and card_cd==0,"no skill cooldown on a blocked rescue blast")
	advance(1)
	attack_cd=gun.shoot(self,true)
	check(attack_fired and gun.bullets.size()==5 and gun.bullets.all(func(b): return b.barrel==0),"recycled pellets show one barrel for odd shell")

func auto_magazine():
	setup(1,{"clip":1})
	var foe=target(132)
	var second=target(210)
	attack_cd=gun.shoot(self,false)
	check(attack_fired and gun.ammo==2,"opener keeps two shells")
	foe.p.x=155
	advance(0.35)
	attack_cd=gun.shoot(self,false)
	check(attack_fired and gun.ammo==1 and gun.reload_left==0,"follow up after knockback")
	foe.hp=0
	advance(0.35)
	attack_cd=gun.shoot(self,false)
	check(attack_fired and gun.ammo==0 and gun.reload_left>0,"finish clip against next target")
	advance(1.25)
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==3,"fresh clip waits for close target")
	second.p.x=92
	attack_cd=gun.shoot(self,false)
	advance(0.35)
	second.p.x=280
	gun.shoot(self,false)
	check(not attack_fired and gun.ammo==2 and gun.reload_left==0,"hold shells outside real reach")

func wolf_forms():
	setup(1,{"storm":1})
	check(gun.capacity==4 and gun.profile.count==7 and gun.profile.storm,"storm drum and density")
	check(cadence(33)==[0,11,21,32] and gun.reload_left>0,"four-round storm keeps half-frame cadence")
	var reload=gun.reload_left
	check(gun.cast(self) and gun.ammo==0 and reload==gun.reload_left,"storm E during reload")
	var fan=gun.bullets.filter(func(b):return b.skill)
	check(fan.size()==16 and is_equal_approx(rad_to_deg(fan.front().dir.angle_to(fan.back().dir)),105),"wide storm rescue cone")
	check(fan.all(func(b):return b.storm and b.damage==3 and not b.cannon),"storm rescue per-pellet budget")

	setup(1,{"slug":1})
	for x in [438,370,240,155,65]: target(x)
	attack_cd=gun.shoot(self,false)
	check(attack_cd>0.52 and gun.bullets.size()==1 and gun.bullets[0].cannon,"cannon trades rate for one heavy round")
	advance(0.6)
	check(hits.map(func(h):return int(h[0].x))==[65,155,240,370],"cannon passes through three enemies then stops")
	check(hits.all(func(h):return is_equal_approx(h[1],5.5*5*1.15) and h[4]==36),"concentrated damage and push")
	hits.clear()
	enemies.clear()
	target(400)
	gun.cast(self)
	advance(0.6)
	check(hits.size()==1 and hits[0][1]==16 and hits[0][5]=="skill","cannon rescue core reaches past fan")

	setup(1,{"bore":1})
	attack_cd=gun.shoot(self,true)
	check(gun.bullets.all(func(b):return b.r==6 and b.damage==6.875 and b.push==24),"large bore size, damage and impulse")

func breach():
	setup(1,{"storm":1,"breach":1,"double":1})
	target(90)
	target(76,-26)
	target(76,26)
	var rear=target(-50)
	attack_cd=gun.shoot(self,true)
	var first=gun.bullets.filter(func(b): return b.breach)
	check(first.size()==gun.profile.count and first.filter(func(b): return b.core and b.pierce>0).size()==1,"breach only on first barrel")
	check(absf(first.front().dir.angle())>deg_to_rad(gun.profile.spread/2),"wider opening fan")
	advance(attack_cd)
	for side in [-1,1]:
		check(hits.any(func(h): return h[0].y*side>0 and h[3].y*side>0 and h[4]>gun.profile.push),"breach clears flank "+str(side))
	check(rear.hp==1000 and not gun.breach_ready(),"no back blast or second charge")
	check(gun.cast(self) and gun.breach_ready() and gun.ammo==2,"E primes the next trigger mid-clip")
	attack_cd=gun.shoot(self,true)
	check(events.count("breach")==1,"wait for impact before pushing a target out of the shot")
	advance(0.2)
	check(events.count("breach")==2 and gun.ammo==0 and not gun.breach_ready(),"one fresh wave despite two barrels")
	advance(attack_cd)
	check(gun.breach_ready(),"first shell primed on refill")
	setup(1,{"slug":1,"breach":1})
	var front=target(306)
	var side=target(290,51)
	gun.shoot(self,false)
	advance(0.4)
	check(front.hp<1000-gun.profile.damage and side.hp<1000 and events.count("breach")==1,"distant slug splits the pack on first contact")
	setup(1,{"clip":1,"breach":1})
	gun.shoot(self,true)
	build.ranks.compact=1
	gun.refresh(self)
	check(gun.ammo==2 and not gun.breach_ready(),"a shorter tube does not refresh breach")

func focus_fire():
	setup(1,{"storm":1,"focus":1})
	var angle=PI
	var distance=0.0
	for i in 3:
		check(gun.focus_level==i,"focus advances once per shell")
		attack_cd=gun.shoot(self,true)
		var edge=gun.bullets.back()
		check(absf(edge.dir.angle())<angle and edge.left>distance,"spread contracts and reach grows")
		angle=absf(edge.dir.angle())
		distance=edge.left
		advance(attack_cd)
	check(events.count("focus")==1,"first two shots warm up the gun")
	advance(1.2)
	check(gun.focus_level==0,"stopped firing loses focus")
	check(gun.cast(self) and gun.focus_level==2,"E jumps to full focus")
	var shock=gun.bullets.back()
	var base=gun.rules.weapons[1].shock
	var wide=base.spread*gun.rules.mods.storm.shock.spread
	check(shock.left>base.reach and absf(shock.dir.angle())<deg_to_rad(wide/2),"long narrow shock")
	advance(1.2)
	check(gun.focus_level==2,"E holds focus longer")

	setup(1,{"slug":1,"focus":1,"double":1})
	attack_cd=gun.shoot(self,true)
	advance(attack_cd)
	check(gun.focus_level==2 and gun.ammo==2,"two-shell focus survives full reload")
	gun.shoot(self,true)
	check(gun.bullets.size()==2 and gun.bullets.all(func(b): return b.core and b.focused and b.speed>gun.profile.speed and b.pierce==gun.profile.pierce+2),"both full-pressure slugs pierce and accelerate")

func crossfire():
	setup(1,{"crossfire":1,"evade":1,"blast":1})
	cadence(22)
	hero=Vector2(0,360)
	advance(attack_cd)
	var flank=target(120,360)
	gun.shoot(self,false)
	var line=gun.bullets.filter(func(b): return b.echo and b.dir.is_equal_approx(Vector2.ZERO.direction_to(flank.p)))
	check(line.size()==1 and line[0].left>=flank.p.length(),"a full reload sprint still gets a crossing shot")
	setup(1,{"blast":1,"crossfire":1,"double":1})
	attack_cd=gun.shoot(self,true)
	var origin=hero
	hero=Vector2(0,80)
	advance(attack_cd)
	gun.shoot(self,false)
	check(not attack_fired and gun.casing==origin,"no target keeps the casing")
	# Leave room for both barrels, the shock and shrapnel, but not the extra fan.
	var slots=2*gun.profile.count+gun.profile.shard_slots+gun.profile.skill_slots
	for i in int(gun.rules.capacity-slots): gun._launch(Vector2(-1000,0),aim,gun.profile,1,false)
	gun.shoot(self,true)
	check(not attack_fired and gun.casing==origin and gun.ammo==2,"no partial crossfire when the pool is full")
	advance(1)
	var foe=target(116,80)
	attack_cd=gun.shoot(self,false)
	var echo=gun.bullets.filter(func(b): return b.echo)
	check(echo.size() in range(1,6) and echo.all(func(b): return b.origin==origin and not b.explosive),"one bounded fan from the previous position")
	check(echo.any(func(b): return b.dir.is_equal_approx(origin.direction_to(foe.p))),"secondary aims at the same auto target")
	check(gun.casing==hero and events.count("crossfire")==1,"double shot spends old casing before dropping a new one")
	advance(0.4)
	check(bursts.size()==1,"only the main volley explodes")
	var close=target(-40,80)
	hero=Vector2(0,-90)
	var wait=gun.reload_left
	check(gun.cast(self) and gun.casing==null and close.hp<1000,"E bursts behind the player")
	check(wait==gun.reload_left and events.count("detonate")==1,"detonation does not refill")
	advance(attack_cd)
	gun.shoot(self,true)
	check(events.count("crossfire")==1 and gun.bullets.all(func(b): return not b.echo),"detonated casing cannot also shoot")

func wolf_mods():
	setup(1,{"clip":1,"double":1})
	attack_cd=gun.shoot(self,true)
	build.ranks.compact=1
	gun.refresh(self)
	check(gun.capacity==2 and gun.ammo==1 and is_equal_approx(gun.reload_time,0.9),"shortening a magazine never eats the final round")
	advance(attack_cd)
	attack_cd=gun.shoot(self,true)
	check(gun.barrels==1 and gun.reload_left>0,"single last shot still starts reload")
	setup(1,{"sunder":1,"double":1})
	var close=target(26)
	attack_cd=gun.shoot(self,true)
	advance(0.1)
	check(events.count("sunder")==1 and is_equal_approx(1000-close.hp,gun.profile.damage*12),"ten pellets pay one two-pellet bonus")
	check(not gun._volley_pool.is_empty() and gun._volley_pool.all(func(v): return v.refs==0 and v.foes.is_empty() and v.hits.is_empty()),"spent salvos release victim references")
	gun.cast(self)
	advance(0.1)
	check(events.count("sunder")==1,"E cannot trigger sunder")
	setup(1,{"sunder":1,"slug":1})
	var front=target(65)
	var back=target(166)
	attack_cd=gun.shoot(self,true)
	advance(0.4)
	check(is_equal_approx(1000-front.hp,1.3*gun.profile.damage) and is_equal_approx(1000-back.hp,gun.profile.damage),"only the first pierced target earns the slug bonus")
	setup(0)
	gun.shoot(self,true)
	var b=gun.bullets.front()
	check(gun.casing==null and gun.focus_level==0 and not (b.breach or b.focused or b.core or b.echo),"bow never inherits wolf flags")

func blast_ring():
	setup(1,{"blast":1})
	var victim=target(45)
	attack_cd=gun.shoot(self,false)
	check(gun._reserved_shards==6,"ring reserved at trigger")
	advance(0.1)
	check(bursts==[[victim.p,72.0]] and is_equal_approx(victim.hp,1000-5*5.5-8),"one five-pellet explosion")
	check(gun.bullets.size()==6 and gun.bullets.all(func(b):return b.shard and not b.explosive and not b.split and b.pierce==0),"six nonrecursive physical shards")
	var overlap=target(50)
	advance(0.4)
	check(victim.hp==964.5 and overlap.hp==996,"no shrapnel on epicentre, max one extra hit on nearby enemy")
	check(hits.back()[5]=="shard" and bursts.size()==1 and gun._reserved_shards==0,"shrapnel source without extra fuse")
	check(gun.bullets.is_empty() and gun._blast_pool.size()==1 and gun._blast_pool[0].claimed.is_empty(),"release victim references")
	enemies.clear()
	attack_cd=gun.shoot(self,true)
	advance(0.6)
	check(gun._reserved_shards==0 and gun._blast_pool.size()==1 and bursts.size()==1,"miss returns reserved slots")

func hybrid():
	setup(1,{"storm":1,"slug":1,"blast":1,"double":1,"bore":1,"clip":3,"pellets":1})
	check(gun.magazine_size(build)==7 and gun.ammo==7,"storm and extended magazine stack")
	# Fill every slot except two shells, the E lance and cone, and both fuses.
	var filler=int(gun.rules.capacity)-2-6-17-6
	for i in filler: gun._launch(Vector2(-1000,0),aim,gun.profile,1,false)
	attack_cd=gun.shoot(self,true)
	check(gun.ammo==5 and gun.barrels==2 and gun._reserved_shards==6,"paired barrels share one ring")
	var b=gun.bullets.back()
	check(b.storm and b.cannon and b.explosive and b.r==13.5 and b.push==48,"stacked projectile signature")
	check(gun.cast(self) and gun._reserved_shards==12 and gun.bullets.size()==filler+19,"reserve complete rescue and two rings at capacity")
	target(55)
	build.stats.damage=1.0
	gun.refresh(self)
	advance(0.1)
	check(bursts.size()==2 and bursts[0][1]==72 and bursts[1][1]==96,"one rifle fuse, one independent E fuse")
	var fragments=gun.bullets.filter(func(v):return v.shard)
	check(fragments.size()==12 and fragments.all(func(v):return v.damage==4 and not v.cannon and not v.storm),"both rings keep launch stats")
	check(gun.bullets.size()<=gun.rules.capacity and gun._reserved_shards==0,"hard pool limit")
	setup(0)
	check(gun._blast_pool.all(func(f):return f.claimed.is_empty() and f.refs==0) and gun._reserved_shards==0,"reset releases live fuses")
	gun.shoot(self,true)
	b=gun.bullets.back()
	check(not b.explosive and not b.cannon and not b.shard and not b.storm and b.blast==null,"no stale wolf properties on bow")

func arrows():
	setup(0,{"pierce":1,"bounce":1,"split":1})
	target(170)
	target(45)
	target(170,75)
	gun.shoot(self,false)
	gun.tick(self,0.5)
	check(hits.map(func(h): return h[0])==[Vector2(45,0),Vector2(170,0),Vector2(170,75)],"swept entry order, then one bounce")
	check(gun.bullets.size()==2 and gun.bullets.all(func(b): return b.fragment and b.damage==4.5),"split only at first impact")
	gun.tick(self,1)
	check(gun.bullets.is_empty() and enemies[1].hp==990,"no repeat hit on split origin")
	setup(0,{"heavy":1,"repeater":1,"twin":1,"rush":1})
	check(cadence(92)==[0,39,78] and events.count("shot")==4,"extra volley does not consume the next trigger")
	check(gun.bullets.size()==6 and gun.bullets.front().damage==18,"two fans of three heavy bolts")
	setup(0)
	build.stats={"crit":0.95,"crit_bonus":0.25,"damage":0.2}
	gun.refresh(self)
	target(155)
	gun.shoot(self,false)
	build.stats.clear()
	gun.refresh(self)
	gun.tick(self,0.4)
	check(hits.size()==1 and hits[0][1]==21 and hits[0][2],"projectile retains launch stats")
	check(gun._pool.all(func(b): return b.seen.is_empty() and b.blast==null),"recycled shots release references")

func bow_parts():
	setup(0,{"twin":1,"dual":1,"feather":2,"headshot":1})
	var w=gun.profile
	check(w.count==3 and w.dual and w.feather and w.headshot,"two bows with three lanes each")
	check(is_equal_approx(w.reach,630) and w.speed==960 and w.crit==0.1 and w.crit_bonus==2,"feathers and critical headshots")
	var distant=target(620)
	distant.r=6
	gun.shoot(self,false)
	check(gun.bullets.map(func(b):return b.damage)==[10.0,4.5,4.5,5.0,2.25,2.25],"lighter side lanes and half-power second bow")
	check(gun.bullets[3].barrel==1 and gun.bullets[3].origin!=hero,"distinct second muzzle")
	advance(0.7)
	check(hits.size()==2 and gun.bullets.is_empty(),"both centre lanes hit even a distant small enemy")
	setup(0,{"star":1,"twin":3,"dual":1,"split":1})
	var count=int(gun.rules.capacity)
	for i in count-13: gun._launch(Vector2(-900,0),aim,gun.profile,1,false)
	gun.shoot(self,true)
	check(not attack_fired and gun._count==0 and gun.bullets.size()==count-13,"no partial fan or lost trigger at pool cap")
	advance(1)
	gun.shoot(self,true)
	check(gun.bullets.size()==14 and gun.bullets.all(func(b):return b.star and not b.returning),"maximum spread after reuse")

func volley():
	setup(0,{"volley":1})
	check(cadence(55)==[0,5,9,27,32,36,54],"three staggered bolts every 0.45s")
	check(gun.bullets.all(func(b):return b.volley and b.damage==5),"lighter tracking bolts")
	setup(0,{"volley":1,"repeater":1})
	gun.cast(self)
	check(cadence(28)==[0,5,9,14,18,23,27] and events.count("shot")==9,"rapid removes rests and still grants repeat shots")
	setup(0,{"volley":1})
	var first=target(25)
	first.hp=4
	var second=target(0,-25)
	attack_cd=gun.shoot(self,false)
	advance(attack_cd)
	attack_cd=gun.shoot(self,false)
	advance(attack_cd)
	check(first.hp<=0 and second.hp==995,"remaining bolt retargets after the first kill")
	aim=Vector2.LEFT
	attack_cd=gun.shoot(self,true)
	check(gun.bullets.back().dir==Vector2.LEFT and attack_cd>0.29,"manual aim takes precedence")
	gun.cast(self)
	check(is_equal_approx(attack_cd,0.075),"rapid clears the long rest immediately")

func star():
	setup(0,{"star":1})
	for pos in [Vector2(40,0),Vector2(40,70),Vector2(120,70),Vector2(120,160),Vector2(220,160)]:
		target(pos.x,pos.y)
	gun.shoot(self,false)
	advance(0.10)
	var bolt=gun.bullets.front()
	check(bolt.star and bolt.prev_pivot==hero and bolt.pivot==enemies[0].p,"first ricochet records the turning point")
	advance(0.7)
	check(hits.map(func(h):return h[1])==[10.0,7.5,7.5,7.5] and events.count("ricochet")==3,"three jumps without revisits or repeated falloff")
	setup(0,{"star":1,"bounce":2,"pierce":2,"split":1})
	var start=target(40)
	target(40,-60)
	target(40,60)
	target(150)
	target(260)
	check(gun.profile.bounce==5,"legacy and new jumps stack")
	gun.cast(self)
	gun.shoot(self,false)
	advance(0.06)
	var children=gun.bullets.filter(func(b):return b.fragment)
	check(children.size()==5 and children.all(func(b):return not b.fork and not b.split),"star pair, split pair and one piercing remnant, none recursive")
	var sparks=children.filter(func(b):return b.bounce==1)
	check(sparks.size()==2 and sparks[0].dir!=sparks[1].dir and sparks[0].damage==4.5,"extra jumping arrows seek separate targets")
	check(gun.bullets.front().bounce==4 and gun.bullets.front().pierce==0,"pierce does not delay first jump")
	advance(2)
	check(gun.bullets.is_empty() and start.hp==990,"all descendants terminate without hitting first host again")
	check(enemies[3].hp<=990 and enemies[4].hp<=990,"straight branch hits two more enemies")

func moon():
	setup(0,{"moon":1,"pierce":1,"bounce":1})
	target(120)
	target(300)
	gun.shoot(self,false)
	advance(0.75)
	var bolt=gun.bullets.front()
	check(bolt.returning and bolt.pivot==Vector2(450,0) and events.count("return")==1,"turn at maximum reach")
	advance(1)
	check(hits.map(func(h):return int(h[0].x))==[120,300,300,120] and gun.bullets.is_empty(),"one hit per target on each leg")
	check(hits[0][1]==8 and is_equal_approx(hits.back()[1],11.2),"piercing and legacy bounces upgrade the return")
	setup(0,{"moon":1})
	gun.shoot(self,true)
	advance(0.5)
	var catch=target(150,100)
	check(gun.cast(self) and gun.bullets.front().returning and gun.rapid_left==2,"instant recall before natural turnaround")
	hero=Vector2(0,200)
	advance(0.8)
	check(catch.hp==992 and gun.bullets.is_empty(),"move after casting to sweep a new path")
	setup(0,{"moon":1,"split":1})
	target(100)
	gun.shoot(self,true)
	advance(0.25)
	gun.cast(self)
	check(gun.bullets.size()==3 and gun.bullets.all(func(b):return b.returning),"recall includes airborne fragments")
	hero=Vector2(-10000,0)
	advance(1)
	check(gun.bullets.is_empty() and events.count("return")==3,"return has a finite budget and cannot split twice")
	setup(1)
	gun.shoot(self,true)
	check(gun.bullets.all(func(b):return not b.moon and not b.returning and not b.star and not b.volley and b.pivot==hero and b.seen.is_empty()),"no arrow state in reused shells")

# Opt-in fixed range. Four gold picks per loadout, no crit, E or blue
# upgrades. Allow shots already fired to finish after the firing window.
func range_report():
	for form in ["volley","moon","star"]:
		var paths=["pin","relay"] if form=="volley" else ["crescent","lance"]
		var kits=[{form:1,"twin":3}]
		if form!="star":
			for branch in paths:
				kits.append({form:1,branch:1,"twin":2})
				kits.append({form:1,branch:1,"heavy":1,"repeater":1})
		for kit in kits:
			setup(0,kit)
			var boss=target(240)
			cadence(240)
			for i in 120: advance(DT)
			var single=1000-boss.hp
			setup(0,kit)
			for x in [140,230,320]:
				for y in [0,-56,56,-112,112]:
					target(x,y).hp=18.0
			for frame in 240:
				attack_cd-=DT
				if attack_cd<=0:
					var next=nearest(hero,gun.auto_reach())
					if next!=null: aim=hero.direction_to(next.p)
					attack_cd=gun.shoot(self,false)+maxf(-DT,attack_cd)
				gun.tick(self,DT)
			for i in 120: advance(DT)
			var dead=enemies.filter(func(e): return e.hp<=0).size()
			print("RANGE ",kit,"  single ",snappedf(single,0.1),"  group ",dead,"/15")

# Same four stars, same five targets. Stationary dummies do not move when
# pushed, so report the lateral impulses separately from damage.
func wolf_range():
	for form in ["storm","slug","blast"]:
		for path in ["breach","focus","crossfire"]:
			setup(1,{"quick_reload":1,"evade":1,form:1,path:1})
			var front=target(110)
			for point in [Vector2(94,51),Vector2(94,-51),Vector2(205,0),Vector2(315,0)]:
				target(point.x,point.y)
			cadence(240)
			for i in 60: advance(DT)
			var total=0.0
			for e in enemies: total+=1000-e.hp
			var pushes=hits.filter(func(h): return h[5]=="breach" and h[0].y!=0).size()
			print("WOLF ",form," ",path,"  front ",snappedf(1000-front.hp,0.1),
				"  all ",snappedf(total,0.1),"  flanks ",pushes)

func _initialize():
	if "wolf-range" in OS.get_cmdline_user_args():
		wolf_range()
		quit()
		return
	if "range" in OS.get_cmdline_user_args():
		range_report()
		quit()
		return
	timing()
	shotgun()
	extended_magazine()
	auto_magazine()
	wolf_forms()
	blast_ring()
	hybrid()
	breach()
	focus_fire()
	crossfire()
	wolf_mods()
	arrows()
	bow_parts()
	volley()
	star()
	moon()
	print("solo weapon failures: ",errors)
	quit(int(errors>0))
