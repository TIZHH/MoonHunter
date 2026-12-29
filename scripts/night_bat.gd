extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")

# Trim only the flight past the target. Clamping the endpoint directly
# near a wall could turn the entire warning away from the locked point.
func _finish(g,target:Vector2,aim:Vector2,extra:float):
	var tip=target+aim*extra
	var clipped=g.bound(tip)
	if clipped.x!=tip.x: extra=minf(extra,(clipped.x-target.x)/aim.x)
	if clipped.y!=tip.y: extra=minf(extra,(clipped.y-target.y)/aim.y)
	return g.bound(target+aim*extra)

# Re-sample moving shields on every frame. A bat passing through the back
# must not break the front on its way out of the same overlap.
func _first_shield(g,e,start:Vector2,end:Vector2,before:float):
	var creatures=g.night.creatures
	var facing=cos(creatures.by_id.beetle.angle)
	var first=null
	for foe in g.enemies:
		if foe.hp<=0 or not creatures._armored(g,foe): continue
		var t=Contact.circle(start,end,foe.p,e.r+foe.r)
		if t<0 or t>=before or is_equal_approx(t,before): continue
		if t==0 and (end-start).dot(foe.p-start)<=0: continue
		var normal=foe.p.direction_to(start.lerp(end,t))
		if normal.dot(foe.dir)<facing: continue
		first=foe
		before=t
	return first

# Show the opportunity if the hunter sidesteps, never reserve the target.
func preview(g,e):
	if e.hp<=0 or e.get("bat_hit",false) or (e.windup<=0 and e.charge<=0): return null
	return _first_shield(g,e,e.p,e.lock,INF)

func _swoop(g,e,r,dt):
	var start=e.p
	e.charge=maxf(0,e.charge-dt)
	e.p=e.launch.lerp(e.lock,1-e.charge/r.duration)
	# Sweep just the segment flown this frame. Passing through an invulnerable
	# hunter also spends the attack, so it cannot hit again on the way out.
	if not e.get("bat_hit",false):
		var player=-1.0
		if g.elapsed>=e.get("contact_after",0):
			player=Contact.circle(start,e.p,g.hero,e.r+g.PLAYER_RADIUS)
		var shield=_first_shield(g,e,start,e.p,player if player>=0 else INF)
		if shield!=null:
			e.p=start.lerp(e.p,Contact.circle(start,e.p,shield.p,e.r+shield.r))
			e.charge=0.0
			g.night.creatures._break_shell(g,shield,"bat_shell")
		elif player>=0:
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
		e.erase("pair_turn")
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
	var turn=e.get("pair_turn",r.turn)
	e.dir=aim.rotated(turn*sin(g.elapsed*r.frequency+e.phase))
	e.p=g.bound(e.p+e.dir*clampf(dist-r.hold,-speed*dt,speed*dt))
