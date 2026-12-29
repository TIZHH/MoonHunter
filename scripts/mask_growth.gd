extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mask_growth.json"))
static var night_rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_growth.json"))
const WIDE=0
const FOCUSED=4
const SHAPES=[WIDE,FOCUSED,12,13]
const CROW=0
const WOLF=2
var night_level=0
var owned=[[],[],[],[]]
var active=[]
var pool=[]
var _profiles=[null,null,null,null]
var _shots=[]
var _bursting=false
var _shard_hit=false
var _last=null
var _live=0.0
var _ice=false
var _fire=false

func reset():
	night_level=0
	for mask in owned.size():
		owned[mask].clear()
	_profiles.fill(null)
	begin_wave()

func begin_wave():
	while not active.is_empty(): _release(active.size()-1)
	_shots.clear()
	_last=null
	_live=0.0
	_ice=false
	_fire=false
	_bursting=false
	_shard_hit=false

func card(mask:int,id:int) -> Dictionary:
	if night_level>0:
		return night_rules.cards[mask][id]
	return rules.cards[mask][id]

func is_shape(id:int) -> bool:
	return id in SHAPES

func shape_id(mask:int) -> int:
	for id in owned[mask]:
		if is_shape(id): return id
	return -1

func learned(mask:int) -> int:
	return owned[mask].size()-int(shape_id(mask)>=0)

func path(mask:int,id:int) -> String:
	return card(mask,id).get("type","形态" if is_shape(id) else "普攻")

func shape_locked(mask:int) -> bool:
	if night_level<=0 or shape_id(mask)>=0: return false
	return night_level<night_rules.shape_level or learned(mask)<night_rules.shape_upgrades

func options(mask:int) -> Array[int]:
	var result:Array[int]=[]
	if mask<0 or mask>=owned.size(): return result
	var picks=owned[mask]
	var no_shape=shape_id(mask)>=0 or shape_locked(mask)
	var no_passive=night_level>0 and learned(mask)>=night_rules.path_limit
	var order=night_rules.offer_order if night_level>0 else rules.offer_order
	for value in order:
		var id=int(value)
		if id in picks: continue
		if is_shape(id):
			if no_shape: continue
		elif no_passive: continue
		var need=int(card(mask,id).get("need",-1))
		if need<0 or need in picks: result.append(id)
	return result

func take(mask:int,id:int) -> bool:
	if id not in options(mask): return false
	owned[mask].append(id)
	_profiles[mask]=null
	return true

# Read the target's status before this projectile applies its slow or burn.
func arrow_slow():
	return card(CROW,1) if night_level>0 and 1 in owned[CROW] else null

func burn_bonus() -> float:
	return card(WOLF,1).seconds if night_level>0 and 1 in owned[WOLF] else 0.0

func arrow_multiplier(g,e) -> float:
	if night_level<=0 or e.frost<=0: return 1.0
	var scale=1.0
	if 2 in owned[g.CROW]: scale+=card(g.CROW,2).bonus
	var finisher=card(g.CROW,3)
	if 3 in owned[g.CROW] and e.hp<=e.maxhp*finisher.threshold: scale+=finisher.bonus
	return scale

func pellet_multiplier(g,e) -> float:
	if night_level<=0 or e.burn<=0 or 2 not in owned[g.WOLF]: return 1.0
	return 1.0+card(g.WOLF,2).bonus

func pellet_bonus(e,count:int) -> float:
	if night_level<=0 or e.burn<=0 or 3 not in owned[WOLF]: return 0.0
	var brand=card(WOLF,3)
	# The slug and grenade fire a single round, with no third pellet.
	var single=FOCUSED in owned[WOLF] or 12 in owned[WOLF]
	return brand.damage if count==(1 if single else brand.count) else 0.0

# The armory is shared by all scenes. Rebuild only after a pick or weapon change.
func profile(g,mask,w) -> Dictionary:
	if not g.free_build.active or owned[mask].is_empty(): return w
	var cached=_profiles[mask]
	var night=night_level>0
	if cached!=null and cached.night==night and is_same(cached.base,w): return cached.weapon
	var changed=w.duplicate()
	var form=shape_id(mask)
	if form==FOCUSED:
		changed.merge(card(mask,FOCUSED).profile,true)
		changed.focused=true
	elif form==WIDE:
		var rule=card(mask,WIDE)
		match mask:
			g.CROW,g.WOLF:
				changed.count=int(rule.count)
				changed.spread=rule.spread
				if mask==g.WOLF: changed.hit_cap=int(rule.hit_cap)
			g.FOX:
				changed.arc=TAU
				changed.reach=rule.reach
			g.STAG:
				changed.radial=true
				changed.count=int(rule.count)
	elif form>=0 and night:
		changed.merge(card(mask,form).profile,true)
		changed.shape=form
		if changed.has("count"): changed.count=int(changed.count)
	if night_level<=0 and mask==g.CROW and 1 in owned[mask]: changed.frost=int(card(mask,1).layers)
	_profiles[mask]={"base":w,"weapon":changed,"night":night}
	return changed

func swing(g,mask,origin,dir,w):
	if not g.free_build.active or WIDE not in owned[mask] or g.subtle: return
	if mask==g.CROW or mask==g.WOLF:
		var spread=w.spread*(w.count-1)
		g.fx("fan",origin,g.HUES[mask],0.12,39,Vector2.ZERO,dir.angle(),spread)

func _acquire(mask,pos):
	if active.size()>=rules.pool: return null
	var a={} if pool.is_empty() else pool.pop_back()
	a.mask=mask
	a.p=pos
	active.append(a)
	return a

func _release(index):
	var a=active[index]
	active.remove_at(index)
	a.clear()
	pool.append(a)

func sword(g,origin,dir,return_only=false):
	var tip=g.bound(origin+dir.normalized()*card(g.FOX,1).reach)
	var a=_acquire(g.FOX,tip if return_only else origin)
	if a==null: return
	a.dest=g.hero if return_only else tip
	a.back=return_only
	a.seen=[]
	a.parries=0

func strike(g,mask,victim,origin,dir):
	if not g.free_build.active or mask==g.CROW: return
	if mask==g.FOX:
		if 1 in owned[mask]: sword(g,origin,dir)
		elif night_level>0 and 2 in owned[mask]: sword(g,origin,dir,true)
		return
	if night_level>0 or 1 not in owned[mask]: return
	var a=_acquire(mask,victim.p)
	if a==null: return
	a.left=card(mask,1).delay
	if mask==g.STAG:
		a.ice=victim.ice>0 or victim.frost>0
		a.fire=victim.burn>0

func _area(g,mask,p,rule):
	var hue=g.HUES[mask]
	g.fx("frost_ring" if mask==g.CROW else "pulse",p,hue,0.27,rule.radius)
	g.burst(p,hue,6)
	var hits=0
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(p)>rule.radius+e.r: continue
		if mask==g.WOLF: g.ignite(e,0,mask)
		g.damage(e,rule.damage*g.power,false,mask,p)
		hits+=1
		if hits>=rule.limit: break
	if hits>0: g.impact_time=maxf(g.impact_time,0.023)

# A frozen kill belongs to the crow's passive, even if the other mask dealt
# the final blow. Blast kills can't re-enter. A crystal kill may burst once
# but cannot release another generation of crystals.
func death(g,victim,_owner):
	if night_level>0: return
	if victim.ice<=0 and victim.get("growth_ice_at",-1)!=g.elapsed: return
	ice_burst(g,victim.p)

# A shattered, frozen barrel can trigger the same passive without a kill.
func ice_burst(g,p) -> bool:
	if night_level>0 or _bursting or not g.free_build.active or 1 not in owned[g.CROW]: return false
	_bursting=true
	_area(g,g.CROW,p,card(g.CROW,1))
	g.play_fx("crack")
	if not _shard_hit and 2 in owned[g.CROW]: _scatter(g,g.CROW,p)
	_bursting=false
	return true

# Fan out toward distinct targets, keeping the spare rays even in empty space.
func _scatter(g,mask,p):
	var rule=card(mask,2)
	# One primary contact per target per burst. Spare rays can still hit
	# incoming enemies, but can't all detonate inside the same large foe.
	var reserved=[]
	var phase=0.0
	for i in int(rule.count):
		var a=_acquire(mask,p)
		if a==null: break
		var target=g.nearest(p,rule.reach,reserved)
		var dir=Vector2.from_angle(phase+TAU*i/rule.count)
		if target!=null:
			reserved.append(target)
			if target.p!=p: dir=p.direction_to(target.p)
			if i==0: phase=dir.angle()
		a.dir=dir
		a.left=rule.reach
		a.prior=null
		a.target=target
		a.reserved=reserved

func _shot(g,a,dt) -> bool:
	var rule=card(a.mask,2)
	var step=minf(a.left,rule.speed*dt)
	if a.target!=null and a.target.hp>0 and a.target.p!=a.p:
		a.dir=a.p.direction_to(a.target.p)
	var next=a.p+a.dir*step
	var first=INF
	var hit=null
	for e in g.enemies:
		if e.hp<=0 or is_same(a.prior,e): continue
		# Let a shard leave the crowded blast centre toward its own target.
		if a.target!=null and a.target.hp>0 and not is_same(e,a.target): continue
		if not is_same(e,a.target) and e in a.reserved: continue
		var reach=e.r+rule.width
		var t=0.0 if a.p.distance_to(e.p)<=reach else Geometry2D.segment_intersects_circle(a.p,next,e.p,reach)
		if t>=0 and t<first:
			first=t
			hit=e
	a.left-=step
	a.p=next
	if hit==null: return a.left<=0 or not g.FIELD.grow(20).has_point(next)
	if not is_same(hit,a.target): a.reserved.append(hit)
	var extra=3 in owned[a.mask]
	var final=card(a.mask,3)
	g.burst(hit.p,g.HUES[a.mask],3)
	if a.mask==g.CROW:
		_shard_hit=true
		g.chill(hit,int(final.layers if extra else rule.layers),a.mask)
		g.damage(hit,rule.damage*g.power,false,a.mask)
		_shard_hit=false
		if extra and a.prior==null:
			var second=g.nearest(hit.p,final.reach,[hit])
			if second!=null:
				a.p=hit.p
				a.left=final.reach
				a.prior=hit
				a.target=second
				g.fx("ring",hit.p,g.MINT,0.18,16)
				return false
	else:
		var hot=hit.burn>0
		g.ignite(hit,0,a.mask)
		g.damage(hit,rule.damage*g.power,false,a.mask)
		if extra and hot: _area(g,a.mask,hit.p,final)
	return true

func _sword(g,a,dt) -> bool:
	var rule=card(g.FOX,1)
	var speed=card(g.FOX,2).speed if a.back else rule.speed
	var old=a.p
	a.p=old.move_toward(a.dest,speed*dt)
	if g.pendulum.active: g.pendulum.cut(g,old,a.p,rule.width,g.FOX,"剑气")
	for e in g.enemies:
		if a.seen.size()>=rule.limit: break
		if e.hp<=0 or e in a.seen: continue
		var foot=old if old==a.p else Geometry2D.get_closest_point_to_segment(e.p,old,a.p)
		if foot.distance_to(e.p)>rule.width+e.r: continue
		if e.has("puppeteer"): g.sever_puppet(a.seen,g.FOX)
		a.seen.append(e)
		g.fx("cut",e.p,g.HUES[g.FOX],0.18,19,Vector2.ZERO,(a.dest-old).angle())
		g.damage(e,rule.damage*g.power,false,g.FOX,old)
	if a.back and 3 in owned[g.FOX]: _parry(g,a,old,rule.width)
	if a.p!=a.dest: return false
	if a.back or 2 not in owned[g.FOX]: return true
	a.back=true
	a.dest=g.hero
	a.seen.clear()
	return false

func _parry(g,a,old,width):
	var rule=card(g.FOX,3)
	if a.parries>=rule.limit: return
	_shots.clear()
	for b in g.shots:
		if b.mask!=-1 or b.t<=0 or b.has("heavy_coil") or b.has("lamp_spark"): continue
		var foot=old if old==a.p else Geometry2D.get_closest_point_to_segment(b.p,old,a.p)
		if foot.distance_to(b.p)>width: continue
		_shots.append(b)
		if a.parries+_shots.size()>=rule.limit: break
	for b in _shots:
		b.t=0
		g.shots.erase(b)
		a.parries+=1
		g.parries+=1
		if b.get("gold_tail",false): g.reward_banner("回刃截弹")
		g.fx("ring",b.p,g.GOLD,0.17,17)
		if b.has("reaver"):
			g.night.creatures.reaver.reflect(g,b,rule.damage*g.power)
			continue
		if b.has("wing_source") and g.night.creatures.wings.reflect(g,b,rule.damage*g.power): continue
		var e=g.nearest(b.p,rule.reach)
		if e!=null:
			g.fx("bolt",b.p,g.HUES[g.FOX],0.21,1,e.p)
			g.damage(e,rule.damage*g.power,false,g.FOX,b.p)
	if not _shots.is_empty(): g.play_fx("parry")
	_shots.clear()

func _lightning(g,a):
	var rule=card(g.STAG,2)
	var hue=g.HUES[g.STAG]
	g.fx("bolt",a.p+Vector2.UP*170,hue,0.25,1,a.p)
	g.play_fx("zap")
	_area(g,g.STAG,a.p,card(g.STAG,1))
	if 2 not in owned[g.STAG]: return
	if _last!=null and _last!=a.p and _last.distance_to(a.p)<=rule.reach:
		if g.pendulum.active: g.pendulum.cut(g,_last,a.p,rule.width,g.STAG,"雷索")
		g.fx("beam",_last,hue,0.24,rule.width,a.p)
		g.fx("bolt",_last,hue,0.27,1,a.p)
		var hits=0
		for e in g.enemies:
			if e.hp<=0: continue
			var foot=Geometry2D.get_closest_point_to_segment(e.p,_last,a.p)
			if foot.distance_to(e.p)>e.r+rule.width: continue
			if 3 in owned[g.STAG]:
				if _ice or a.ice: g.chill(e,int(card(g.STAG,3).layers),g.STAG)
				if _fire or a.fire: g.ignite(e,0,g.STAG)
			g.damage(e,rule.damage*g.power,false,g.STAG,_last)
			hits+=1
			if hits>=rule.limit: break
	_last=a.p
	_live=rule.window
	_fire=a.fire
	_ice=a.ice

func tick(g,dt):
	if not g.free_build.active or dt<=0: return
	if _last!=null:
		_live-=dt
		if _live<=0: _last=null
	# New fragments appended during a hit start moving next frame.
	for index in range(active.size()-1,-1,-1):
		var a=active[index]
		if a.mask==g.FOX:
			if _sword(g,a,dt): _release(index)
		elif a.has("dir"):
			if _shot(g,a,dt): _release(index)
		else:
			a.left-=dt
			if a.left>0: continue
			if a.mask==g.WOLF:
				_area(g,a.mask,a.p,card(a.mask,1))
				g.play_fx("ember")
				if 2 in owned[g.WOLF]: _scatter(g,a.mask,a.p)
			else: _lightning(g,a)
			_release(index)

func draw(g):
	if not g.free_build.active: return
	if _last!=null:
		g.diamond(_last,8,g.HUES[g.STAG])
		g.diamond(_last,4,g.WHITE)
	for a in active:
		var hue=g.HUES[a.mask]
		if a.mask==g.FOX:
			var axis=a.p.direction_to(a.dest)
			var wing=axis.orthogonal()*card(g.FOX,1).width
			var point=a.p+axis*7
			for side in [-1,1]:
				g.draw_line(a.p+wing*side-axis*9,point,hue,6)
				g.draw_line(a.p+wing*side-axis*9,point,g.WHITE,2)
		elif a.has("dir"):
			var p=a.p.round()
			if not g.subtle: g.draw_line(p-a.dir*20,p,Color(hue,0.6),4)
			g.diamond(p,8,g.INK)
			g.diamond(p,7,hue)
			g.diamond(p,4,g.WHITE)
		else:
			var rule=card(a.mask,1)
			var progress=clampf(1-a.left/rule.delay,0,1)
			g.draw_arc(a.p,rule.radius,0,TAU,24,Color(hue,0.4),2)
			g.draw_arc(a.p,rule.radius,0,TAU*progress,24,hue,3)
			g.diamond(a.p,7+progress*4,hue)
			g.diamond(a.p,4,g.WHITE)
