extends RefCounted

const Flight=preload("res://scripts/night_forms.gd")
const EPS=0.000001
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_weapons.json"))

var bullets:Array=[]
var _pool:Array=[]
var _blast_pool:Array=[]
var _reserved_shards=0
var profile:Dictionary={}
var ammo:int=0
var capacity:int=0
var barrels:int=0
var reload_left:float=0.0
var reload_time:float=0.0
var rapid_left:float=0.0
var _count=0
var _repeat_left=0.0
var _repeat_dir=Vector2.ZERO

func reset(g):
	for b in bullets: _recycle(b)
	bullets.clear()
	ammo=0
	capacity=0
	barrels=0
	_reserved_shards=0
	reload_left=0
	reload_time=0
	rapid_left=0
	_count=0
	_repeat_left=0
	_repeat_dir=Vector2.ZERO
	profile={}
	refresh(g)

func magazine_size(build) -> int:
	var m=rules.mods
	return int(rules.weapons[1].capacity+m.clip.extra*build.rank("clip")+m.storm.capacity*build.rank("storm"))

# Keep the values of shots already in flight. Any change of build makes a new
# profile, and the remaining fraction of the current reload stays unchanged.
func refresh(g):
	var build=g.build
	var w=rules.weapons[g.solo_id].duplicate(true)
	var m=rules.mods
	var power=1.0+build.stat("damage")
	var haste=1.0+build.stat("haste")
	w.damage*=power
	w.speed*=1.0+build.stat("speed")
	w.radius*=1.0+build.stat("size")
	w.reach*=1.0+build.stat("reach")
	w.interval/=haste
	w.cooldown/=1.0+build.stat("cooldown")
	w.crit=clampf(rules.crit+build.stat("crit"),0,1)
	w.crit_bonus=rules.crit_bonus+build.stat("crit_bonus")
	w.pierce=build.rank("pierce")
	w.bounce=0
	w.heavy=false
	w.split=false
	w.close=false
	w.blast=0.0
	w.storm=false
	w.cannon=false
	w.demolition=false
	w.bore=0
	w.count=int(w.count)
	if g.solo_id==0:
		w.count+=build.rank("twin")
		w.spread=m.twin.spacing*(w.count-1)
		w.bounce=build.rank("bounce")
		w.rapid+=m.rush.seconds*build.rank("rush")
		w.split=build.rank("split")>0
		w.repeater=build.rank("repeater")>0
		w.heavy=build.rank("heavy")>0
		if w.heavy:
			w.damage*=m.heavy.damage
			w.radius*=m.heavy.radius
			w.interval*=m.heavy.interval
	else:
		w.capacity=magazine_size(build)
		w.storm=build.rank("storm")>0
		w.cannon=build.rank("slug")>0
		w.demolition=build.rank("blast")>0
		w.bore=build.rank("bore")
		w.reload/=haste*(1.0+m.quick_reload.rate*build.rank("quick_reload"))
		w.double_shot=build.rank("double")>0
		w.last=build.rank("last")>0
		var skill_power=power*(1.0+m.shock.bonus*build.rank("shock"))
		w.shock.damage*=skill_power
		w.shock.reach*=1.0+build.stat("reach")
		w.shock.radius=w.radius
		var extra=build.rank("pellets")
		w.count+=int(extra*m.pellets.extra)
		w.damage*=pow(m.pellets.damage,extra)
		if build.rank("choke")>0:
			w.spread*=m.choke.spread
			w.reach*=m.choke.reach
		elif build.rank("sawed")>0:
			w.spread*=m.sawed.spread
			w.close=true
		# Keep the full pellet budget when concentrating a storm into a slug.
		# Shot spread becomes a cone only on E for a cannon.
		if w.storm:
			w.count+=int(m.storm.pellets)
			w.interval*=m.storm.interval
			w.damage*=m.storm.damage
			w.shock.count+=int(m.storm.shock.extra)
			w.shock.spread*=m.storm.shock.spread
			w.shock.damage*=m.storm.shock.damage
		if w.cannon:
			w.heavy=true
			w.damage*=w.count*m.slug.damage
			w.count=1
			w.spread=0
			w.radius*=m.slug.radius
			w.push=m.slug.push
			w.reach*=m.slug.reach
			w.speed*=m.slug.speed
			w.interval*=m.slug.interval
			w.pierce+=int(m.slug.pierce)
		if w.bore>0:
			w.damage*=pow(m.bore.damage,w.bore)
			w.radius*=pow(m.bore.radius,w.bore)
			w.push+=m.bore.push*w.bore
		w.shard_slots=0
		if w.demolition:
			w.blast=m.blast.damage*power
			w.shock.blast=m.blast.shock.damage*skill_power
			w.shards=m.blast.shards.duplicate()
			w.shards.speed*=1.0+build.stat("speed")
			w.shards.reach*=1.0+build.stat("reach")
			w.shards.radius*=1.0+build.stat("size")
			w.shards.damage*=power
			w.shard_slots=int(w.shards.count)
		w.skill_slots=int(w.shock.count)+int(w.cannon)+w.shard_slots
		if reload_left>0:
			g.attack_cd*=w.reload/reload_time
			reload_left=g.attack_cd
		else:
			ammo=clampi(ammo+w.capacity-capacity,0,w.capacity)
		capacity=w.capacity
		reload_time=w.reload
	if reload_left<=0 and not profile.is_empty() and g.attack_cd>0:
		g.attack_cd*=w.interval/profile.interval
	w.trigger_reach=w.reach
	if g.solo_id==1 and w.spread>0:
		var base=rules.weapons[1]
		w.trigger_reach=minf(w.reach,w.auto_distance*base.spread/w.spread*(1.0+build.stat("reach")))
	profile=w

func reach(_g) -> float:
	return profile.reach

# Both barrels share a single fuse. Reserve the entire shard ring until
# first contact, or until the last pellet misses. Reuse the fuse only
# after every pellet and shard referencing it has been recycled.
func _fuse(skill):
	if not profile.demolition: return null
	var f={"claimed":[]} if _blast_pool.is_empty() else _blast_pool.pop_back()
	f.damage=profile.shock.blast if skill else profile.blast
	f.radius=rules.mods.blast.shock.radius if skill else rules.mods.blast.radius
	f.shards=profile.shards
	f.spent=false
	f.refs=0
	_reserved_shards+=profile.shard_slots
	return f

func _recycle(b):
	b.seen.clear()
	if b.blast!=null:
		var f=b.blast
		f.refs-=1
		if f.refs==0:
			if not f.spent: _reserved_shards-=int(f.shards.count)
			f.claimed.clear()
			f.shards=null
			_blast_pool.append(f)
		b.blast=null
	_pool.append(b)

func _launch(origin,dir,w,amount,skill,blast=null,barrel=0):
	if bullets.size()>=rules.capacity: return
	var b={"seen":[]} if _pool.is_empty() else _pool.pop_back()
	b.p=origin
	b.origin=origin
	b.dir=dir
	b.left=w.reach
	b.r=w.radius
	b.speed=profile.speed
	b.damage=amount
	b.push=w.push
	b.crit=profile.crit
	b.crit_bonus=profile.crit_bonus
	b.heavy=not skill and profile.heavy
	b.storm=profile.storm
	b.cannon=not skill and profile.cannon
	b.shard=false
	b.skill=skill
	b.barrel=barrel
	b.pierce=0 if skill else profile.pierce
	b.bounce=0 if skill else profile.bounce
	b.split=not skill and profile.split
	b.close=not skill and profile.close
	b.blast=blast
	if blast!=null: blast.refs+=1
	b.explosive=blast!=null
	b.fragment=false
	bullets.append(b)
	return b

func _arrows(g,axis):
	# Always retain a centre arrow. An even-sized spread centred between
	# two bolts would miss small targets at maximum auto-aim distance.
	var side=1 if _count%2 else -1
	for i in profile.count:
		var lane=ceili(i*0.5)*side*(1 if i%2 else -1)
		_launch(g.hero,axis.rotated(deg_to_rad(lane*rules.mods.twin.spacing)),profile,profile.damage,false)
	g.solo_fire("shot",axis)

func _fan(g,axis,w,amount,skill,blast=null,barrel=0):
	var count=int(w.count)
	var half=deg_to_rad(w.spread)/2
	for i in count:
		# Two outer pellets cover the flanks. The central group can land on
		# one moving target. The rescue blast deliberately stays uniform.
		var lane=2.0*i/maxi(1,count-1)-1.0
		if not skill: lane=signf(lane)*pow(absf(lane),w.cluster)
		var dir=axis.rotated(lane*half)
		_launch(g.hero,dir,w,amount,skill,blast,barrel)

func _shotgun(g,axis,cost) -> float:
	var blast=_fuse(false)
	barrels=cost
	for i in cost:
		ammo-=1
		var last=rules.mods.last.damage if profile.last and ammo==0 else 1.0
		# Only the drawing is offset. Both barrels still use the same aim.
		_fan(g,axis,profile,profile.damage*last,false,blast,2*i-1 if cost==2 else 0)
	g.solo_fire("shot",axis)
	if ammo>0: return profile.interval
	reload_left=reload_time
	g.solo_fire("reload",axis)
	return reload_time

func _sync_reload(g):
	# Combat drains attack_cd before shoot() and ticks bullets afterwards.
	# A second countdown in tick() refilled the clip a frame too early.
	if reload_left<=0: return
	reload_left=maxf(0,g.attack_cd)
	if reload_left==0:
		ammo=capacity
		g.solo_fire("loaded",g.aim)

func auto_reach() -> float:
	# Only the opening shot waits for an effective spread. Once fired, keep
	# tracking enemies pushed outside that arc until the magazine is empty.
	if ammo>0 and ammo<capacity: return profile.reach
	return profile.trigger_reach

func shoot(g,controlled) -> float:
	g.attack_fired=false
	_sync_reload(g)
	if reload_left>0: return reload_left
	if not controlled and g.nearest(g.hero,auto_reach()+EPS)==null: return rules.retry
	var cost=0
	if g.solo_id==1:
		cost=mini(ammo,2 if profile.double_shot else 1)
		# Reserve room for a rescue blast even in a very fast build. Never
		# spend a shell for a partial volley at the projectile pool ceiling.
		var slots=cost*profile.count+profile.shard_slots+profile.skill_slots
		if bullets.size()+_reserved_shards+slots>rules.capacity: return rules.retry
	var axis=Vector2.RIGHT if g.aim==Vector2.ZERO else g.aim.normalized()
	g.attack_fired=true
	_count+=1
	# combat.step carries sub-frame overshoot. Avoid rounding a 21-tick
	# interval up to 22 ticks when a subtraction leaves a tiny residue.
	if g.solo_id==1: return maxf(0,_shotgun(g,axis,cost)-EPS)
	_arrows(g,axis)
	var gap=profile.interval/(profile.rapid_rate if rapid_left>0 else 1.0)
	if profile.repeater and _count%int(rules.mods.repeater.every)==0:
		_repeat_dir=axis
		_repeat_left=minf(rules.mods.repeater.delay,gap)
	return maxf(0,gap-EPS)

func cast(g) -> bool:
	if g.card_cd>EPS: return false
	if g.solo_id==1 and bullets.size()+_reserved_shards+profile.skill_slots>rules.capacity: return false
	g.card_cd=profile.cooldown
	var axis=Vector2.RIGHT if g.aim==Vector2.ZERO else g.aim.normalized()
	if g.solo_id==0:
		if rapid_left<=0 and g.attack_cd>0: g.attack_cd/=profile.rapid_rate
		rapid_left=profile.rapid
		g.solo_fire("rapid",axis)
	else:
		# The shock cone has its own ammunition. It cannot break or reset a reload.
		var blast=_fuse(true)
		if profile.cannon:
			var core=_launch(g.hero,axis,profile,profile.shock.damage*rules.mods.slug.core,true,blast)
			core.cannon=true
			core.heavy=true
			core.push=profile.shock.push
			core.pierce=profile.pierce
		_fan(g,axis,profile.shock,profile.shock.damage,true,blast)
		g.solo_fire("skill",axis)
	return true

func _seen(b,foe) -> bool:
	for other in (b.blast.claimed if b.shard else b.seen):
		if is_same(other,foe): return true
	return false

func _blast(g,b,at):
	var f=b.blast
	f.spent=true
	f.claimed.append(b.seen.back())
	var s=f.shards
	_reserved_shards-=int(s.count)
	g.solo_blast(at,f.radius)
	for e in g.enemies:
		if e.hp>0 and at.distance_squared_to(e.p)<=(e.r+f.radius)**2:
			var away=at.direction_to(e.p) if e.p!=at else b.dir
			g.solo_hit(e,f.damage,false,away,rules.mods.blast.push,"blast")
	for i in int(s.count):
		var dir=b.dir.rotated(TAU*i/s.count)
		_child(at,b,dir,s.reach,s.radius,s.speed,s.damage,true)

func _child(at,b,dir,length,radius,speed,amount,shard):
	var child={"seen":[]} if _pool.is_empty() else _pool.pop_back()
	child.blast=null
	if shard:
		child.blast=b.blast
		child.blast.refs+=1
	else: child.seen.assign(b.seen)
	child.origin=at
	child.p=at
	child.dir=dir
	child.left=length
	child.r=radius
	child.speed=speed
	child.damage=amount
	child.push=0
	child.crit=b.crit
	child.crit_bonus=b.crit_bonus
	child.heavy=false
	child.storm=false
	child.cannon=false
	child.shard=shard
	child.skill=false
	child.barrel=0
	child.pierce=0
	child.bounce=0
	child.split=false
	child.close=false
	child.explosive=false
	child.fragment=not shard
	bullets.append(child)

func _fragment(at,b):
	var r=rules.mods.split
	b.split=false
	for side in [-1,1]:
		if bullets.size()>=rules.capacity: return
		var dir=b.dir.rotated(deg_to_rad(r.angle*side))
		_child(at,b,dir,r.reach,b.r*r.radius,b.speed,b.damage*r.damage,false)

func _contact(g,b,foe) -> bool:
	var at=foe.p
	b.seen.append(foe)
	if b.shard: b.blast.claimed.append(foe)
	var crit=g.solo_rng.randf()<b.crit
	var amount=b.damage*(b.crit_bonus if crit else 1.0)
	if b.close and at.distance_squared_to(b.origin)<=rules.mods.sawed.near**2:
		amount*=rules.mods.sawed.damage
	var source="shard" if b.shard else ("skill" if b.skill else "shot")
	g.solo_hit(foe,amount,crit,b.dir,b.push,source)
	if b.explosive and not b.blast.spent: _blast(g,b,at)
	if b.split: _fragment(at,b)
	if b.pierce>0:
		b.pierce-=1
		return true
	if b.bounce>0:
		var next=g.nearest(at,rules.mods.bounce.reach,b.seen)
		if next!=null:
			b.p=at
			if at!=next.p: b.dir=at.direction_to(next.p)
			b.left=rules.mods.bounce.reach
			b.bounce-=1
			return true
	return false

func _advance(g,b,dt) -> bool:
	# Re-evaluate the remaining segment after every contact. Enemy order
	# does not determine who blocks a shot, even at high projectile speeds.
	var travel=b.speed*dt
	while travel>EPS and b.left>EPS:
		var length=minf(travel,b.left)
		var first=null
		var depth=INF
		for enemy in g.enemies:
			if enemy.hp<=0: continue
			var radius=enemy.r+b.r
			var delta=enemy.p-b.p
			if delta.length_squared()>(length+radius)**2 or _seen(b,enemy): continue
			var entry=Flight.entry_depth(delta,b.dir,length,radius)
			if entry<depth:
				depth=entry
				first=enemy
		var step=length if first==null else maxf(0,depth)
		b.p+=b.dir*step
		b.left-=step
		travel-=step
		if first==null: break
		if not _contact(g,b,first): return false
	return b.left>EPS

func tick(g,dt):
	if rapid_left>0:
		rapid_left=maxf(0,rapid_left-dt)
		if rapid_left<=EPS:
			rapid_left=0
			if g.attack_cd>dt: g.attack_cd=dt+(g.attack_cd-dt)*profile.rapid_rate
	_sync_reload(g)
	if _repeat_left>0:
		_repeat_left-=dt
		if _repeat_left<=EPS:
			_repeat_left=0
			_arrows(g,_repeat_dir)
	# Leave newly split bolts at the impact point until the next physics frame.
	var count=bullets.size()
	var live=0
	for i in count:
		var b=bullets[i]
		if _advance(g,b,dt):
			bullets[live]=b
			live+=1
		else: _recycle(b)
	for i in range(count,bullets.size()):
		bullets[live]=bullets[i]
		live+=1
	bullets.resize(live)
