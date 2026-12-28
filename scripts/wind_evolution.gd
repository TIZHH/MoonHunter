extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/wind_evolution.json"))
const SHIELD=1
const DRAGON=2

var kind=0
var owner=-1
var p=Vector2.ZERO
var start=Vector2.ZERO
var dest=Vector2.ZERO
var dir=Vector2.ZERO
var duration=0.0
var left=0.0
var progress=0.0
var radius=0.0
var remaining=0
var blocked=0
var pulses=0
var pulse_center=Vector2.ZERO

func reset():
	kind=0
	owner=-1
	p=Vector2.ZERO
	start=Vector2.ZERO
	dest=Vector2.ZERO
	dir=Vector2.ZERO
	duration=0.0
	left=0.0
	progress=0.0
	radius=0.0
	remaining=0
	blocked=0
	pulses=0
	pulse_center=Vector2.ZERO

func landing(g,center,heading) -> Vector2:
	# Truncate on the first boundary. Clamping only the final coordinates
	# would rotate a diagonal cast and change which enemies get swept up.
	# A locked meteor already moves the initial pull to its impact point.
	# Keep enemies there for the impact instead of sweeping them out of it.
	if g.wind_on_star(): return g.star.p
	if g.wind_on_imprint(): return g.imprint.shape.origin
	var origin=g.bound(center)
	if heading.is_zero_approx(): return origin
	var axis=heading.normalized()
	var reach=rules.dragon.reach
	for i in 2:
		if absf(axis[i])<0.00001: continue
		var edge=g.FIELD.end[i] if axis[i]>0 else g.FIELD.position[i]
		reach=minf(reach,(edge-origin[i])/axis[i])
	return g.bound(origin+axis*maxf(0.0,reach))

func launch(g,center,heading) -> bool:
	var build=g.free_build
	if not build.active or build.tier(g.hand)<3 or build.mains[g.hand]!=g.WIND: return false
	var choice=int(build.wind[g.hand])
	if choice!=SHIELD and choice!=DRAGON: return false
	reset()
	kind=choice
	owner=g.current()
	var rule=rules.shield if kind==SHIELD else rules.dragon
	duration=rule.duration
	left=duration
	radius=rule.radius
	if kind==SHIELD:
		start=g.hero
		dest=start
		remaining=int(rule.limit)
	else:
		start=g.bound(center)
		dest=landing(g,start,heading)
		dir=start.direction_to(dest) if not start.is_equal_approx(dest) else heading.normalized()
		if g.wind_on_star():
			g.fx("note",start,g.GOLD,0.62,0,Vector2.ZERO,0,0,"游龙锁星")
		elif g.wind_on_imprint():
			g.fx("note",start,g.MINT,0.62,0,Vector2.ZERO,0,0,"游龙锁影")
		pulse_center=start
	p=start
	return true

func _finish():
	# Preserve the actual endpoint, owner and counts until reset or replacement.
	kind=0
	left=0.0
	progress=1.0
	remaining=0

func consume(g,count:int) -> int:
	# The reed arrow is resolved before the ordinary projectile pass. Both
	# use this same budget even if they reach the shield in the same frame.
	if kind!=SHIELD or count<=0: return 0
	p=g.hero
	dest=p
	var used=mini(remaining,count)
	remaining-=used
	blocked+=used
	if remaining==0: _finish()
	return used

func tick(g,dt):
	if kind==0 or dt<=0: return
	if not g.free_build.active or g.free_build.tier(g.hand)<3:
		reset()
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if kind==SHIELD:
		p=g.hero
		dest=p
		if not g.shots.is_empty():
			consume(g,g.wind_counter.resolve(g,remaining,radius,owner))
	else:
		var old=p
		p=dest if left<=0 else start.lerp(dest,progress)
		if g.saw.active: g.saw_counter.dragon(g,old,p)
		var limit=int(rules.dragon.pulses)
		# Use the last pulse's origin, not the last rendered position. A
		# long step still sweeps each span once and reaches the preview point.
		while pulses<limit and progress*limit+0.000001>=pulses+1:
			pulses+=1
			var next=dest if pulses==limit else start.lerp(dest,float(pulses)/limit)
			g.pull(next,pulse_center,radius,owner)
			pulse_center=next
	if left<=0 and kind!=0: _finish()
