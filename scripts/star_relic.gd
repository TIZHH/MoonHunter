extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/star_relic.json"))
const BASIC_SHOT=["p","v","mask","t"]
var active=false
var p=Vector2.ZERO
var left=0.0
var kind=-1
var owner=-1
var counters=0
var hits=0
var time=0.0
var hint=""
var a=Vector2.ZERO
var b=Vector2.ZERO
var orb=Vector2.ZERO
var orb_time=0.0
var fire_owner=-1
var charges=0
var _old_orb=Vector2.ZERO
var _caught=[]
var _pulled=[]
var _ice_time=0.0
var _ice_point=Vector2.ZERO
var _ice_owner=-1
var _line=[]

func _reset_drop():
	p=Vector2.ZERO
	left=0.0
	kind=-1
	owner=-1
	hits=0
	time=0.0
	a=Vector2.ZERO
	b=Vector2.ZERO
	hint=""

func begin(enabled:bool):
	active=enabled
	counters=0
	_reset_drop()
	orb=Vector2.ZERO
	_old_orb=Vector2.ZERO
	orb_time=0.0
	fire_owner=-1
	charges=0
	_caught.clear()
	_pulled.clear()
	_ice_time=0.0
	_ice_point=Vector2.ZERO
	_ice_owner=-1
	_line.clear()

func drop(g,point:Vector2):
	if not active: return
	# A late pickup can outlive its star. The following drop only replaces
	# the ground marker, never the guardian or a pending freeze.
	_reset_drop()
	p=point
	left=rules.duration
	hint="碎星 · 用回响、余火或留身触发"
	g.fx("ring",p,g.GOLD,0.34,rules.radius)
	g.play_fx("pluck")

func _use(card,mask,seconds,text):
	left=0.0
	kind=card
	owner=mask
	counters+=1
	hits=0
	time=seconds
	hint=text

func can_echo(point:Vector2) -> bool:
	return left>0 and _ice_time<=0 and p.distance_squared_to(point)<=rules.radius**2

func echo(g,point:Vector2,mask:int) -> bool:
	if not can_echo(point): return false
	var r=rules.echo
	_use(g.ECHO,mask,r.delay,"回响拾星 · 聚敌后冰封")
	_ice_owner=mask
	_ice_point=p
	_ice_time=r.delay
	# Stable nearest-first selection before moving any bodies.
	_pulled.clear()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("burrow") or e.has("hare") or e.has("knot") or g.fixed_caster(e): continue
		var distance=p.distance_squared_to(e.p)
		if distance>r.reach*r.reach: continue
		var slot=_pulled.size()
		while slot>0 and distance<p.distance_squared_to(_pulled[slot-1].p): slot-=1
		if slot>=r.limit: continue
		if _pulled.size()>=r.limit: _pulled.pop_back()
		_pulled.insert(slot,e)
	hits=_pulled.size()
	for e in _pulled:
		g.fx("bolt",e.p,g.MINT,0.19,1,p)
		g.interrupt_attack(e,g.MINT)
		e.push=Vector2.ZERO
		e.p=g.bound(p+(e.p-p).limit_length(r.gather))
		e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+r.delay)
	g.fx("ring",p,g.MINT,r.delay,r.gather*2)
	g.play_fx("weave")
	return true

func _freeze(g):
	# Resolve only surviving members of the original group. Enemies that
	# walked in during the delay never receive a free extra freeze.
	for e in _pulled:
		if e.hp>0: g.chill(e,int(rules.echo.layers),_ice_owner,false)
	_pulled.clear()
	g.fx("frost_ring",_ice_point,g.HUES[g.CROW],0.34,rules.radius)
	g.burst(_ice_point,g.MINT,8)
	g.play_fx("frost")

func _footprint(g) -> bool:
	var trail=g.elements_tool
	if trail.fire_time<=0 or trail.fire_owner<0: return false
	var stride=trail.rules.fire.spacing
	for i in trail.trail_count:
		var slot=(trail.head+i)%trail.points.size()
		if trail.fire_time<=trail.expires[slot]: continue
		var point=trail.points[slot]
		if point.distance_squared_to(g.hero)<stride*stride: continue
		if point.distance_squared_to(p)<=rules.radius**2: return true
	return false

func _light(g):
	var r=rules.fire
	fire_owner=g.elements_tool.fire_owner
	_use(g.FIRE,fire_owner,r.duration,"余火拾星 · 火星护卫拦弹反击")
	charges=int(r.charges)
	orb_time=r.duration
	orb=g.bound(g.hero+Vector2.RIGHT*r.orbit)
	_old_orb=orb
	g.fx("ember",p,g.FLAME,0.22,0,orb)
	g.play_fx("ember")

func _extinguish(g):
	orb_time=0.0
	charges=0
	_caught.clear()
	if kind==g.FIRE:
		time=0.0
		hint=""

func intercept(g,shot,old:Vector2) -> bool:
	if charges<=0 or shot.t<=0 or shot.mask!=-1: return false
	if shot.size()!=BASIC_SHOT.size() or not shot.has_all(BASIC_SHOT): return false
	for seen in _caught:
		if is_same(shot,seen): return false
	# Relative sweep catches an incoming shot while the guardian itself moves.
	var start=old-_old_orb
	var finish=shot.p-orb
	var foot=start if start==finish else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,start,finish)
	if foot.length_squared()>rules.fire.radius**2: return false
	_caught.append(shot)
	charges-=1
	if kind==g.FIRE: hits+=1
	g.fx("ring",orb,g.GOLD,0.2,rules.fire.radius)
	g.play_fx("parry")
	var victim=g.nearest(orb,rules.fire.reach)
	if victim!=null:
		g.fx("bolt",orb,g.FLAME,0.19,1,victim.p)
		g.ignite(victim,0,fire_owner,false)
		g.damage(victim,rules.fire.damage,false,fire_owner)
	if charges==0: _extinguish(g)
	return true

func can_shade(anchor:Vector2,end:Vector2) -> bool:
	if left<=0 or anchor==end: return false
	var foot=Geometry2D.get_closest_point_to_segment(p,anchor,end)
	return foot.distance_squared_to(p)<=rules.radius**2

func _extend(g,point,dir):
	var reach=rules.shade.extension
	for axis in 2:
		if absf(dir[axis])<0.000001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-point[axis])/dir[axis])
	return g.bound(point+dir*reach)

func shade(g,anchor:Vector2,end:Vector2,mask:int) -> bool:
	if not can_shade(anchor,end): return false
	var r=rules.shade
	_use(g.SHADE,mask,r.duration,"留身拾星 · 延长夹击，斩出易伤")
	var dir=anchor.direction_to(end)
	a=_extend(g,anchor,-dir)
	b=_extend(g,end,dir)
	# The underground ridge is not an enemy until it surfaces. Include
	# fixed oracles, and reserve their place before the damage callbacks.
	_line.clear()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("knot") or e.has("hare"): continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		if foot.distance_squared_to(e.p)>(r.width+e.r)**2: continue
		if e.has("oracle"):
			if _line.size()>=r.limit: _line.pop_back()
			_line.push_front(e)
		elif _line.size()<r.limit: _line.append(e)
	g.fx("sever",a,g.HUES[mask],r.duration,r.width,b)
	g.play_fx("slash")
	for e in _line:
		if e.hp<=0: continue
		hits+=1
		g.fx("cut",e.p,g.HUES[mask],0.18,22,Vector2.ZERO,dir.angle())
		g.damage(e,r.damage,false,mask)
		if e.hp>0: e.weak=maxf(e.weak,r.weak)
	_line.clear()
	if hits>0: g.impact_time=maxf(g.impact_time,0.035)
	return true

func tick(g,dt):
	if not active: return
	if time>0:
		time=maxf(0.0,time-dt)
		if time<=0.000001:
			time=0.0
			hint=""
	if _ice_time>0:
		_ice_time-=dt
		if _ice_time<=0.000001:
			_ice_time=0.0
			_freeze(g)
	if orb_time>0:
		orb_time-=dt
		if orb_time<=0.000001:
			_extinguish(g)
		else:
			_old_orb=orb
			var angle=(rules.fire.duration-orb_time)*rules.fire.speed
			orb=g.bound(g.hero+Vector2.from_angle(angle)*rules.fire.orbit)
	if left<=0: return
	left-=dt
	if left<=0.000001:
		left=0.0
		hint=""
	elif charges==0 and _footprint(g):
		_light(g)
