extends RefCounted

const Flight=preload("res://scripts/night_forms.gd")
const EPS=0.000001
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_weapons.json"))

var bullets:Array=[]
var _pool:Array=[]
var _blast_pool:Array=[]
var _volley_pool:Array=[]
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
var _repeat_manual=false
var pin_foe=null
var pin_count=0
var _pin_left=0.0
var breach_primed=false
var wave_point=Vector2.ZERO
var focus_level=0
var focus_left=0.0
var casing=null

func _clear_pin():
	pin_foe=null
	pin_count=0
	_pin_left=0.0

func reset(g):
	_clear_pin()
	breach_primed=false
	wave_point=Vector2.ZERO
	focus_left=0.0
	focus_level=0
	casing=null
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
	_repeat_manual=false
	profile={}
	refresh(g)

func magazine_size(build) -> int:
	var m=rules.mods
	var base=int(rules.weapons[1].capacity)
	var extra=m.clip.extra*build.rank("clip")+m.storm.capacity*build.rank("storm")
	return maxi(base,base+int(extra-m.compact.cost*build.rank("compact")))

func _crossbow(build,w,m):
	w.count+=2*build.rank("twin")
	w.spread=m.twin.spacing*(w.count-1)
	w.bounce=build.rank("bounce")
	w.rapid+=m.rush.seconds*build.rank("rush")
	w.split=build.rank("split")>0
	w.repeater=build.rank("repeater")>0
	w.heavy=build.rank("heavy")>0
	w.dual=build.rank("dual")>0
	w.headshot=build.rank("headshot")>0
	w.feather=build.rank("feather")>0
	w.volley=build.rank("volley")>0
	w.star=build.rank("star")>0
	w.moon=build.rank("moon")>0
	w.pin=w.volley and build.rank("pin")>0
	w.relay=w.volley and build.rank("relay")>0
	w.crescent=w.moon and build.rank("crescent")>0
	w.lance=w.moon and build.rank("lance")>0
	w.arrow_slots=w.count*(2 if w.dual else 1)
	if w.heavy:
		w.damage*=m.heavy.damage
		w.radius*=m.heavy.radius
		w.interval*=m.heavy.interval
	if w.headshot:
		w.crit=minf(1.0,w.crit+m.headshot.crit)
		w.crit_bonus+=m.headshot.crit_bonus
	if w.feather:
		w.speed*=1.0+m.feather.speed*build.rank("feather")
		w.reach*=1.0+m.feather.reach*build.rank("feather")
	if w.volley:
		# The saved trigger count is also the burst phase. A new evolution
		# starts on the first bolt, regardless of the previous bow's rhythm.
		if not profile.is_empty() and not profile.volley: _count=0
		w.damage*=m.volley.damage
		w.interval*=m.volley.interval
		w.rapid_rate*=m.volley.rounds
	if w.star:
		w.bounce+=int(m.star.jumps)
	if w.moon:
		w.damage*=m.moon.damage
		# An old save may already have bought bounces. Convert those along
		# with pierce rather than steering the return away from the player.
		w.return_damage+=m.moon.pierce_bonus*(w.pierce+w.bounce)
		w.bounce=0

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
	w.dual=false
	w.headshot=false
	w.feather=false
	w.volley=false
	w.star=false
	w.moon=false
	w.pin=false
	w.relay=false
	w.crescent=false
	w.lance=false
	for key in ["breach","focus","crossfire","sunder","evade","compact"]:
		w[key]=g.solo_id==1 and build.rank(key)>0
	w.return_damage=1.0
	w.count=int(w.count)
	if g.solo_id==0:
		_crossbow(build,w,m)
	else:
		w.capacity=magazine_size(build)
		w.storm=build.rank("storm")>0
		w.cannon=build.rank("slug")>0
		w.demolition=build.rank("blast")>0
		w.bore=build.rank("bore")
		w.reload/=haste*(1.0+m.quick_reload.rate*build.rank("quick_reload"))
		if w.compact: w.reload*=m.compact.reload
		if w.breach and (profile.is_empty() or not profile.breach): breach_primed=true
		w.breach_damage=m.breach.damage*power
		w.double_shot=build.rank("double")>0
		w.last=build.rank("last")>0
		var skill_power=power*(1.0+m.shock.bonus*build.rank("shock"))
		w.shock.damage*=skill_power
		w.shock.reach*=1.0+build.stat("reach")
		w.casing_damage=m.crossfire.blast*skill_power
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
		if w.focus:
			w.shock.spread*=m.focus.shock_spread
			w.shock.reach*=m.focus.shock_reach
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
			# A shorter tube removes empty space first. Never discard a
			# remaining shot or start a reload just by picking an upgrade.
			ammo=mini(ammo+maxi(0,w.capacity-capacity),w.capacity)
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
	if b.group!=null:
		var group=b.group
		b.group=null
		group.refs-=1
		if group.refs==0:
			group.foes.clear()
			group.hits.clear()
			_volley_pool.append(group)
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

# The projectile pool is shared across hunters and previews. Every launch,
# including secondary arrows and shrapnel, overwrites all trajectory flags.
func _flight_flags(b,source):
	b.breach=false
	b.wave_damage=0.0
	b.focused=false
	b.echo=false
	b.core=false
	b.group=null
	b.pivot=b.origin
	b.prev_pivot=b.origin
	b.volley=source.volley
	b.star=source.star
	b.moon=source.moon
	b.feather=source.feather
	b.headshot=source.headshot
	b.return_damage=source.return_damage
	b.returning=false
	b.fork=false
	# Only the main string earns a branch. Fans, secondary strings and
	# recycled fragments must never build marks or multiply kill chains.
	b.pin=false
	b.relay=false
	b.crescent=false
	b.lance=false
	b.charged=false
	b.rapid=false
	b.hops=0
	b.charge_at=0.0

func _launch(origin,dir,w,amount,skill,blast=null,barrel=0):
	if bullets.size()>=rules.capacity: return
	var b={"seen":[]} if _pool.is_empty() else _pool.pop_back()
	b.p=origin
	b.origin=origin
	_flight_flags(b,profile)
	b.fork=b.star and rapid_left>0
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
	# Keep both centre bolts parallel, close enough to hit small targets.
	var m=rules.mods
	for i in (2 if profile.dual else 1):
		var origin=g.hero+axis.orthogonal()*m.dual.offset*i
		var amount=profile.damage*(m.dual.damage if i else 1.0)
		var main=_launch(origin,axis,profile,amount,false,null,i)
		if i==0:
			main.pin=profile.pin
			main.relay=profile.relay
			main.crescent=profile.crescent
			main.lance=profile.lance
			main.rapid=rapid_left>0
			if main.lance: main.charge_at=profile.reach*m.lance.threshold
		for pair in int(profile.count/2.0):
			for side in [-1,1]:
				var dir=axis.rotated(deg_to_rad((1+pair)*side*m.twin.spacing))
				_launch(origin,dir,profile,amount*m.twin.side_damage[pair],false,null,i)
	g.solo_fire("shot",axis)

func _bow_gap() -> float:
	if rapid_left>0: return profile.interval/profile.rapid_rate
	if not profile.volley: return profile.interval
	var size=int(rules.mods.volley.rounds)
	var short=profile.interval/profile.rapid_rate
	return profile.interval-(size-1)*short if _count%size==0 else short

func _repeat(g):
	if bullets.size()+profile.arrow_slots>rules.capacity: return
	var axis=g.aim
	if not _repeat_manual:
		var foe=target_in_range(g,g.hero,profile.reach+EPS)
		if foe==null: return
		axis=g.hero.direction_to(foe.p)
	_arrows(g,Vector2.RIGHT if axis.is_zero_approx() else axis.normalized())

func breach_ready() -> bool:
	return profile.breach and reload_left<=0 and breach_primed

func shot_spread() -> float:
	if breach_ready(): return profile.spread*rules.mods.breach.spread
	return profile.spread*lerpf(1.0,rules.mods.focus.spread,focus_level*0.5)

func _focus_reach() -> float:
	return profile.reach*lerpf(1.0,rules.mods.focus.reach,focus_level*0.5)

# This ledger belongs to a single trigger, even with both barrels firing.
# Its references live only as long as the main pellets, never the fragments.
func _volley():
	if not profile.sunder: return null
	var group={"foes":[],"hits":[]} if _volley_pool.is_empty() else _volley_pool.pop_back()
	group.refs=0
	group.bonus=profile.damage*(rules.mods.sunder.slug if profile.cannon else rules.mods.sunder.damage)
	return group

func _fan(origin,axis,w,amount,skill,blast=null,barrel=0,group=null,echo_reach=0.0):
	var echo=echo_reach>0
	var count=mini(int(w.count),int(rules.mods.crossfire.count)) if echo else int(w.count)
	var primary=not skill and not echo
	var opening=primary and barrel<=0 and breach_ready()
	var focused=primary and focus_level==2
	var spread=shot_spread() if opening or (primary and profile.focus) else w.spread
	if echo: spread*=rules.mods.crossfire.spread*w.reach/echo_reach
	var half=deg_to_rad(spread)/2
	for i in count:
		# Two outer pellets cover the flanks. The central group can land on
		# one moving target. The rescue blast deliberately stays uniform.
		var lane=2.0*i/maxi(1,count-1)-1.0
		if not skill: lane=signf(lane)*pow(absf(lane),w.cluster)
		var dir=axis.rotated(lane*half)
		var b=_launch(origin,dir,w,amount,skill,blast,barrel)
		b.echo=echo
		if echo:
			b.left=echo_reach
			b.speed=maxf(b.speed,echo_reach/rules.mods.crossfire.max_time)
		b.breach=opening
		b.focused=focused
		if group!=null:
			b.group=group
			group.refs+=1
		if primary and profile.focus:
			b.left=_focus_reach()
			if b.cannon: b.speed*=lerpf(1.0,rules.mods.focus.speed,focus_level*0.5)
		if (opening or focused) and i*2==count-1:
			b.core=true
			if opening: b.wave_damage=profile.breach_damage
			b.pierce+=int(rules.mods.breach.pierce if opening else rules.mods.focus.pierce)

func _breach(g,b,at):
	var r=rules.mods.breach
	var axis=b.dir
	var damage=b.wave_damage
	b.wave_damage=0.0
	wave_point=b.origin
	if b.cannon:
		# Catch both shoulders of the pack even at rifle range.
		wave_point+=axis*maxf(0,(at-b.origin).dot(axis)-r.slug_offset)
	var edge=cos(deg_to_rad(r.angle*0.5))
	var side=axis.orthogonal()
	g.solo_fire("breach",axis)
	for e in g.enemies:
		var delta=e.p-wave_point
		if e.hp<=0 or delta.length_squared()>(r.reach+e.r)**2: continue
		if not delta.is_zero_approx() and delta.normalized().dot(axis)<edge: continue
		# Separate the front rank to open a lane instead of pushing a wall
		# straight ahead. The central projectile can still pierce that lane.
		var out=side if delta.dot(side)>=0 else -side
		g.solo_hit(e,damage,false,out,r.push,"breach")

func _crossfire(g,axis,target):
	var at=casing
	casing=null
	var mark=g.hero+axis*profile.reach
	if target!=null: mark=target.p
	elif "cursor" in g and g.cursor.distance_to(g.hero)>4: mark=g.cursor
	# Running during a full reload can put the casing farther from the
	# target than the gun's range. Cover the move, never extra range
	# beyond the player's shot just because the mouse is far away.
	mark=g.hero.move_toward(mark,profile.reach)
	var dir=at.direction_to(mark) if mark!=at else axis
	var distance=maxf(profile.reach,at.distance_to(mark))
	_fan(at,dir,profile,profile.damage*rules.mods.crossfire.damage,false,null,0,null,distance)
	g.solo_fire("crossfire",at)

func _detonate(g,axis):
	var at=casing
	casing=null
	var r=rules.mods.crossfire
	g.solo_fire("detonate",at)
	for e in g.enemies:
		if e.hp<=0 or at.distance_squared_to(e.p)>(r.radius+e.r)**2: continue
		var out=at.direction_to(e.p) if e.p!=at else -axis
		g.solo_hit(e,profile.casing_damage,false,out,r.push,"blast")

func _shotgun(g,axis,cost,target) -> float:
	var blast=_fuse(false)
	var group=_volley()
	var focused=false
	barrels=cost
	for i in cost:
		var last=rules.mods.last.damage if profile.last and ammo==1 else 1.0
		# Only the drawing is offset. Both barrels still use the same aim.
		_fan(g.hero,axis,profile,profile.damage*last,false,blast,2*i-1 if cost==2 else 0,group)
		ammo-=1
		if profile.focus:
			focused=focus_level==2
			focus_level=mini(2,focus_level+1)
	g.solo_fire("shot",axis)
	if profile.breach: breach_primed=false
	elif profile.focus:
		if focused: g.solo_fire("focus",axis)
		var window=rules.mods.focus.window+(reload_time if ammo==0 else 0.0)
		focus_left=maxf(focus_left,window)
	elif casing!=null: _crossfire(g,axis,target)
	if ammo>0: return profile.interval
	if profile.crossfire: casing=g.hero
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
		if profile.breach: breach_primed=true
		g.solo_fire("loaded",g.aim)

func auto_reach() -> float:
	# Only the opening shot waits for an effective spread. Once fired, keep
	# tracking enemies pushed outside that arc until the magazine is empty.
	if profile.focus and focus_level>0:
		var reach_now=_focus_reach()
		if (ammo>0 and ammo<capacity) or profile.cannon: return reach_now
		return minf(reach_now,profile.trigger_reach*profile.spread/shot_spread())
	if ammo>0 and ammo<capacity: return profile.reach
	if breach_ready() and not profile.cannon: return minf(profile.trigger_reach,rules.mods.breach.reach)
	return profile.trigger_reach

# Break close ties in the front rank without drawing fire away from a
# point-blank threat. Ricochets and mouse aim still use their own rules.
func target_in_range(g,p,reach):
	var first=g.nearest(p,reach)
	if first==null or first.get("leader",false): return first
	if pin_foe!=null and pin_foe.hp>0 and not is_same(pin_foe,first):
		var lock=rules.mods.pin
		var near=p.distance_to(first.p)
		if near>lock.danger and p.distance_to(pin_foe.p)<minf(reach,near+lock.aim_margin):
			return pin_foe
	if not first.has("surge"): return first
	var distance=p.distance_to(first.p)
	if distance<2*(g.PLAYER_RADIUS+first.r): return first
	var limit=minf(distance+rules.leader_bias,reach)
	for e in g.enemies:
		if e.hp>0 and e.get("leader",false) and p.distance_squared_to(e.p)<limit*limit:
			return e
	return first

func shoot(g,controlled) -> float:
	g.attack_fired=false
	_sync_reload(g)
	if reload_left>0: return reload_left
	var target=null if controlled else target_in_range(g,g.hero,auto_reach()+EPS)
	if not controlled and target==null: return rules.retry
	var cost=0
	if g.solo_id==1:
		cost=mini(ammo,2 if profile.double_shot else 1)
		# Reserve room for a rescue blast even in a very fast build. Never
		# spend a shell for a partial volley at the projectile pool ceiling.
		var slots=cost*profile.count+profile.shard_slots+profile.skill_slots
		if casing!=null: slots+=mini(profile.count,int(rules.mods.crossfire.count))
		if bullets.size()+_reserved_shards+slots>rules.capacity: return rules.retry
	elif bullets.size()+profile.arrow_slots>rules.capacity:
		return rules.retry
	var axis=Vector2.RIGHT if g.aim==Vector2.ZERO else g.aim.normalized()
	if target!=null and (profile.volley or profile.crossfire) and target.p!=g.hero:
		axis=g.hero.direction_to(target.p)
	g.attack_fired=true
	_count+=1
	# combat.step carries sub-frame overshoot. Avoid rounding a 21-tick
	# interval up to 22 ticks when a subtraction leaves a tiny residue.
	if g.solo_id==1: return maxf(0,_shotgun(g,axis,cost,target)-EPS)
	_arrows(g,axis)
	var gap=_bow_gap()
	if profile.repeater and _count%int(rules.mods.repeater.every)==0:
		_repeat_manual=controlled
		_repeat_left=minf(rules.mods.repeater.delay,gap*0.5)
	return maxf(0,gap-EPS)

func cast(g) -> bool:
	if g.card_cd>EPS: return false
	if g.solo_id==1 and bullets.size()+_reserved_shards+profile.skill_slots>rules.capacity: return false
	g.card_cd=profile.cooldown
	var axis=Vector2.RIGHT if g.aim==Vector2.ZERO else g.aim.normalized()
	if g.solo_id==0:
		if profile.moon:
			for b in bullets:
				if not b.returning: _recall(g,b,true)
		if rapid_left<=0 and g.attack_cd>0:
			if profile.volley: g.attack_cd=minf(g.attack_cd,profile.interval/profile.rapid_rate)
			else: g.attack_cd/=profile.rapid_rate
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
		_fan(g.hero,axis,profile.shock,profile.shock.damage,true,blast)
		g.solo_fire("skill",axis)
		if profile.breach: breach_primed=true
		elif profile.focus:
			focus_level=2
			focus_left=rules.mods.focus.hold
		elif casing!=null: _detonate(g,axis)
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
	_flight_flags(child,b)
	if b.returning: child.moon=false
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
	child.barrel=b.barrel if not shard else 0
	child.pierce=0
	child.bounce=0
	child.split=false
	child.close=false
	child.explosive=false
	child.fragment=not shard
	bullets.append(child)
	return child

# Optional effects may not use the last space needed to fire one complete
# primary salvo. Both fragments spawn or neither does.
func _room(extra) -> bool:
	return bullets.size()+extra+profile.arrow_slots<=rules.capacity

func _fragment(at,b):
	var r=rules.mods.split
	b.split=false
	if not _room(2): return
	for side in [-1,1]:
		var dir=b.dir.rotated(deg_to_rad(r.angle*side))
		_child(at,b,dir,r.reach,b.r*r.radius,b.speed,b.damage*r.damage,false)

func _fork(g,at,b):
	b.fork=false
	if not _room(2): return
	var m=rules.mods
	# Steer the two sparks to different neighbours where possible, then
	# let each find one more host. The parent retains its own bounce budget.
	var first=null
	for side in [-1,1]:
		if first!=null: b.seen.append(first)
		var other=g.nearest(at,m.bounce.reach,b.seen)
		if first!=null: b.seen.pop_back()
		if side<0: first=other
		var dir=b.dir.rotated(deg_to_rad(m.split.angle*side))
		if other!=null and at!=other.p: dir=at.direction_to(other.p)
		var child=_child(at,b,dir,m.bounce.reach,b.r*m.split.radius,b.speed,b.damage*m.star.fork_damage,false)
		child.bounce=int(m.star.fork_jumps)

func _recall(g,b,manual=false):
	b.moon=true
	b.returning=true
	b.prev_pivot=b.pivot
	b.pivot=b.p
	b.seen.clear()
	b.damage*=b.return_damage
	b.speed*=rules.mods.moon.return_speed
	b.left=b.p.distance_to(g.hero)*rules.mods.moon.return_limit
	b.dir=b.p.direction_to(g.hero)
	if b.crescent:
		var r=rules.mods.crescent
		var strong=manual or b.rapid
		b.r+=r.rapid_radius if strong else r.radius
		b.push+=r.rapid_push if strong else r.push
		g.solo_fire("crescent",b.p)
	elif b.lance and b.charged:
		b.r+=rules.mods.lance.radius
		b.damage*=rules.mods.lance.recall_damage if manual else rules.mods.lance.damage
		g.solo_fire("lance",b.p)
	else: g.solo_fire("return",b.p)

func _pin(g,b,foe) -> float:
	var r=rules.mods.pin
	if not is_same(foe,pin_foe):
		pin_foe=foe
		pin_count=0
	pin_count+=1
	_pin_left=r.window
	if pin_count<(r.rapid_hits if b.rapid else r.hits): return 1.0
	_clear_pin()
	g.solo_fire("pin",foe.p)
	return r.damage

func _transfer(g,b,at) -> bool:
	var r=rules.mods.relay
	if b.hops>=(r.rapid_hops if b.rapid else r.hops): return false
	var next=g.nearest(at,r.reach,b.seen)
	if next==null: return false
	if b.hops==0: b.damage*=r.damage
	b.hops+=1
	b.prev_pivot=b.pivot
	b.pivot=at
	b.p=at
	if next.p!=at: b.dir=at.direction_to(next.p)
	b.left=r.reach
	g.solo_fire("relay",at)
	return true

func _sunder(g,b,foe) -> float:
	var group=b.group
	if b.cannon:
		if not group.foes.is_empty(): return 0.0
		group.foes.append(foe)
	else:
		var index=0
		while index<group.foes.size() and not is_same(foe,group.foes[index]): index+=1
		if index==group.foes.size():
			group.foes.append(foe)
			group.hits.append(0)
		group.hits[index]+=1
		if group.hits[index]!=rules.mods.sunder.hits: return 0.0
	g.solo_fire("sunder",foe.p)
	return group.bonus

func _contact(g,b,foe) -> bool:
	var at=foe.p
	b.seen.append(foe)
	if b.shard: b.blast.claimed.append(foe)
	var crit=g.solo_rng.randf()<b.crit
	var amount=b.damage*(b.crit_bonus if crit else 1.0)
	if b.close and at.distance_squared_to(b.origin)<=rules.mods.sawed.near**2:
		amount*=rules.mods.sawed.damage
	var source="shard" if b.shard else ("skill" if b.skill else "shot")
	if b.group!=null: amount+=_sunder(g,b,foe)
	if b.pin and b.seen.size()==1: amount*=_pin(g,b,foe)
	var impact=b.dir
	if b.crescent and b.returning:
		# A defensive sweep knocks enemies away from the hunter, even
		# after a sidestep has changed the direction of the return path.
		impact=g.hero.direction_to(at) if at!=g.hero else -b.dir
	g.solo_hit(foe,amount,crit,impact,b.push,source)
	if pin_foe!=null and pin_foe.hp<=0: _clear_pin()
	if b.explosive and not b.blast.spent: _blast(g,b,at)
	# Apply the opening impulse after the centre hit so the weapon
	# cannot push its own target out of the path of the first round.
	if b.wave_damage>0: _breach(g,b,at)
	if b.fork: _fork(g,at,b)
	if b.split: _fragment(at,b)
	if b.moon:
		if b.crescent and not b.returning and b.seen.size()==1:
			b.left=minf(b.left,rules.mods.crescent.overrun)
		return true
	if b.relay and foe.hp<=0 and _transfer(g,b,at): return true
	if b.star and b.pierce>0 and not b.fragment:
		# Let the original arrow bounce immediately. One straight remnant
		# inherits the unused flight distance and all piercing ranks.
		if b.left>EPS and _room(1):
			var line=_child(b.p,b,b.dir,b.left,b.r,b.speed,b.damage,false)
			line.pierce=b.pierce-1
		b.pierce=0
	if b.pierce>0:
		b.pierce-=1
		return true
	if b.bounce>0:
		var next=g.nearest(at,rules.mods.bounce.reach,b.seen)
		if next!=null:
			b.p=at
			b.prev_pivot=b.pivot
			b.pivot=at
			if at!=next.p: b.dir=at.direction_to(next.p)
			b.left=rules.mods.bounce.reach
			if b.star and not b.fragment and b.seen.size()==1:
				b.damage*=rules.mods.star.jump_damage
			b.bounce-=1
			g.solo_fire("ricochet",at)
			return true
	return false

func _advance(g,b,dt) -> bool:
	if not b.moon:
		var live=_fly(g,b,dt)
		if b.wave_damage>0 and not b.cannon and b.origin.distance_squared_to(b.p)>=rules.mods.breach.reach**2:
			_breach(g,b,b.p)
		return live
	if not b.returning:
		var outward=minf(dt,b.left/b.speed)
		var start=b.p
		if _fly(g,b,outward): return true
		if b.crescent: outward=minf(outward,start.distance_to(b.p)/b.speed)
		_recall(g,b)
		dt-=outward
	# Follow the hunter's moving position without crossing through it.
	# The separate distance budget bounds even an unreachable return.
	var distance=b.p.distance_to(g.hero)
	if distance<=EPS: return false
	b.dir=b.p.direction_to(g.hero)
	return _fly(g,b,minf(dt,distance/b.speed)) and distance>b.speed*dt+EPS

func _fly(g,b,dt) -> bool:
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
		if b.lance and not b.charged and not b.returning:
			b.charged=b.origin.distance_squared_to(b.p)+EPS>=b.charge_at*b.charge_at
		b.left-=step
		travel-=step
		if first==null: break
		if not _contact(g,b,first): return false
	return b.left>EPS

func tick(g,dt):
	if focus_left>0:
		focus_left=maxf(0,focus_left-dt)
		if focus_left==0: focus_level=0
	if pin_foe!=null:
		_pin_left-=dt
		if _pin_left<=0 or pin_foe.hp<=0: _clear_pin()
	if rapid_left>0:
		rapid_left=maxf(0,rapid_left-dt)
		if rapid_left<=EPS:
			rapid_left=0
			if g.attack_cd>dt:
				var scale=_bow_gap()*profile.rapid_rate/profile.interval
				g.attack_cd=dt+(g.attack_cd-dt)*scale
	_sync_reload(g)
	if _repeat_left>0:
		_repeat_left-=dt
		if _repeat_left<=EPS:
			_repeat_left=0
			_repeat(g)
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
