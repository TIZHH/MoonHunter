extends RefCounted

# Trim only the flight past the target. Clamping the endpoint directly
# near a wall could turn the entire warning away from the locked point.
func _finish(g,target:Vector2,aim:Vector2,extra:float):
	var tip=target+aim*extra
	var clipped=g.bound(tip)
	if clipped.x!=tip.x: extra=minf(extra,(clipped.x-target.x)/aim.x)
	if clipped.y!=tip.y: extra=minf(extra,(clipped.y-target.y)/aim.y)
	return g.bound(target+aim*extra)

func _swoop(g,e,r,dt):
	var start=e.p
	e.charge=maxf(0,e.charge-dt)
	e.p=e.launch.lerp(e.lock,1-e.charge/r.duration)
	# Sweep just the segment flown this frame. Passing through an invulnerable
	# hunter also spends the attack, so it cannot hit again on the way out.
	if not e.get("bat_hit",false) and g.elapsed>=e.get("contact_after",0):
		var near=start if start==e.p else Geometry2D.get_closest_point_to_segment(g.hero,start,e.p)
		var radius=e.r+g.PLAYER_RADIUS
		if near.distance_squared_to(g.hero)<=radius*radius:
			e.bat_hit=true
			g.hurt(r.name,start-g.hero)
	if e.charge<=0:
		e.erase("bat_hit")
		e.bound_until=g.elapsed+r.rest
		e.cd=r.cooldown

func update(g,e,r,dt,target:Vector2,lured,speed,permit:bool):
	if e.charge>0:
		_swoop(g,e,r,dt)
		return
	if e.windup>0:
		e.windup=maxf(0,e.windup-dt)
		if e.windup<=0:
			e.lured=false
			e.charge=r.duration
			g.play_fx("dash")
		return
	target=g.bound(target)
	var dist=e.p.distance_to(target)
	var aim=e.p.direction_to(target) if dist>0 else e.dir
	if permit and e.cd<=0 and dist<=r.reach:
		e.dir=aim
		e.launch=e.p
		e.lock=_finish(g,target,aim,r.overshoot)
		e.lured=lured
		e.push=Vector2.ZERO
		e.bat_hit=false
		e.windup=r.windup
		g.play_fx("raise")
		return
	# An occupied warning slot leaves the bat outside the hunter's body.
	e.dir=aim.rotated(r.turn*sin(g.elapsed*r.frequency+e.phase))
	e.p=g.bound(e.p+e.dir*clampf(dist-r.hold,-speed*dt,speed*dt))
