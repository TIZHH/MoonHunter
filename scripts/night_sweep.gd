extends RefCounted

var _hit=[]
var opened_at=-INF
var trap=preload("res://scripts/night_sweep_grass.gd").new()

func reset():
	_hit.clear()
	opened_at=-INF
	trap.reset()

func defer_choices(g):
	if g.elapsed-opened_at<g.night.creatures.by_id.mantis.breath: return true
	for e in g.enemies:
		if e.hp>0 and e.windup>0 and e.get("species","")=="mantis": return true
	return false

# The hunter and the runners share the same locked sector, including its tip.
func contains(e,p,r):
	var offset=p-e.p
	if offset.length_squared()>r.reach*r.reach: return false
	return offset==Vector2.ZERO or offset.normalized().dot(e.dir)>=cos(r.angle)-0.000001

# Reuse one bounded preview. At impact resample positions, keeping spawn
# order on ties. A runner killed or slowed during the warning may change it.
func targets(g,e):
	_hit.clear()
	var r=g.night.creatures.by_id.mantis
	for foe in g.enemies:
		if not g.night.hammer.ordinary_runner(foe) or not contains(e,foe.p,r): continue
		var distance=e.p.distance_squared_to(foe.p)
		var index=_hit.size()
		while index>0 and e.p.distance_squared_to(_hit[index-1].p)>distance: index-=1
		if index>=r.targets: continue
		if _hit.size()>=r.targets: _hit.pop_back()
		_hit.insert(index,foe)
	return _hit

# Split to either side of the blade axis. Reverse at a wall if there
# isn't enough room to separate the runner from the hunter.
func side(g,e,foe):
	var axis=e.dir.orthogonal()
	if (foe.p-e.p).dot(axis)<0: axis=-axis
	var length=g.night.creatures.by_id.mantis.push
	var end=g.bound(foe.p+axis*length)
	if end.distance_to(foe.p)<foe.r+g.PLAYER_RADIUS and g.bound(foe.p-axis*length).distance_to(foe.p)>end.distance_to(foe.p):
		axis=-axis
	return axis

func open_lane(g,e,r):
	if targets(g,e).is_empty(): return
	trap.preview(g,e,_hit)
	for foe in _hit:
		var axis=side(g,e,foe)
		foe.push=g.bound(foe.p+axis*r.push)-foe.p
		foe.bound_until=maxf(foe.get("bound_until",0.0),g.elapsed+r.stagger)
		var distance=foe.p.distance_to(trap.point) if is_same(foe,trap.runner) else foe.push.length()
		g.fx("sweep_aside",foe.p,g.MINT,r.trail,foe.r,Vector2.ZERO,foe.push.angle(),distance)
	trap.arm()
	_hit.clear()
	opened_at=g.elapsed
	g.night.recap.record(g,"sweep")
	g.play_fx("crack")
	if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
