extends RefCounted

# Collision order must follow the flight path, not the spawn order. Reuse the
# lists between pellets. Only combat.update_shots iterates this result.
var _hits=[]
var _depths=[]
var patches=[]
var echoes=[]
var _pool=[]

func reset():
	_hits.clear()
	_depths.clear()
	for list in [patches,echoes]:
		while not list.is_empty(): _release(list,list.size()-1)

func contacts(g,b,old,lifted):
	_hits.clear()
	_depths.clear()
	if b.get("coast",false): return _hits
	var radius=g.SHOT_RADIUS*b.volley.get("scale",1.0)
	var step=b.p-old
	var length=step.length()
	var axis=step.normalized()
	for e in g.enemies:
		if e.hp<=0 or e in b.seen: continue
		var reach=e.r+radius
		var delta=e.p-old
		var lifted_hit=lifted!=null and is_same(e,lifted)
		if not lifted_hit and delta.length_squared()>(reach+length)*(reach+length): continue
		var along=delta.dot(axis)
		var side=delta.cross(axis)
		var margin=reach*reach-side*side
		if not lifted_hit and (margin<0 or along< -reach or along>length+reach): continue
		var half=sqrt(maxf(0,margin))
		if not lifted_hit and (along+half<0 or along-half>length): continue
		var at=_depths.bsearch(along-half,false)
		_hits.insert(at,e)
		_depths.insert(at,along-half)
	return _hits

func bend(g,b,e):
	var next=g.nearest(e.p,g.growth.card(g.CROW,13).retarget,b.seen)
	if next==null or next.p==e.p: return false
	var speed=b.v.length()
	b.p=e.p
	b.v=e.p.direction_to(next.p)*speed
	b.t=g.growth.card(g.CROW,13).retarget/speed
	g.fx("bolt",b.p,g.MINT,0.13,1,next.p)
	return true

func reverse_arrow(g,b):
	var dist=b.p.distance_to(b.volley.origin)
	if dist<1.0: return
	b.returning=true
	b.coast=false
	b.seen.clear()
	b.t=dist/b.v.length()
	b.v=b.p.direction_to(b.volley.origin)*b.v.length()
	g.fx("ring",b.p,g.HUES[g.CROW],0.17,24)

func shell(g,victim,amount):
	var point=victim.p
	var rule=g.growth.card(g.WOLF,12)
	var radius=rule.radius*g.free_build.projectile_size()
	g.fx("pulse",point,g.FLAME,0.26,radius)
	g.fx("ring",point,g.GOLD,0.23,radius)
	g.burst(point,g.FLAME,7)
	g.play_fx("thud")
	var count=0
	if victim.hp>0:
		g.damage(victim,rule.blast*g.power*amount,false,g.WOLF,point)
		count=1
	for e in g.enemies:
		if count>=rule.limit: break
		if e.hp<=0 or is_same(e,victim) or e.p.distance_squared_to(point)>(e.r+radius)**2: continue
		g.ignite(e)
		g.damage(e,rule.blast*g.power*amount,false,g.WOLF,point)
		count+=1

# The two short-lived area effects share a bounded pool. A replaced
# patch expires immediately. Neither one contributes a new weapon round.
func _release(list,i):
	var effect=list.pop_at(i)
	effect.clear()
	_pool.append(effect)

func _acquire(list,limit,p,life):
	if list.size()>=limit: _release(list,0)
	var effect={} if _pool.is_empty() else _pool.pop_back()
	effect.p=p
	effect.left=life
	list.append(effect)
	return effect

func after_cut(g,p,dir,reach,arc,amount):
	var rule=g.growth.card(g.FOX,13)
	var a=_acquire(echoes,g.night.reactions.rules.echo_pool,p,rule.delay)
	a.dir=dir
	a.arc=arc
	a.reach=reach
	a.damage=amount*rule.echo*g.power

func pool_at(g,p,radius,mult):
	var rule=g.growth.card(g.STAG,13)
	var a=_acquire(patches,rule.pool,p,rule.duration)
	a.radius=radius
	a.cd=rule.interval
	a.damage=rule.pulse*g.power*mult

func tick(g,dt):
	for i in range(echoes.size()-1,-1,-1):
		var a=echoes[i]
		a.left-=dt
		if a.left>0.00001: continue
		g.fx("blade",a.p,g.GOLD,g.SWING_TIME,a.reach,Vector2.ZERO,a.dir.angle(),a.arc)
		g.effects.back().stroke=2
		g.play_fx("slash")
		for e in g.enemies:
			if e.hp<=0 or e.p.distance_squared_to(a.p)>(e.r+a.reach)**2: continue
			if e.p.distance_to(a.p)>23 and a.dir.dot(a.p.direction_to(e.p))<cos(a.arc/2): continue
			g.fx("cut",e.p,g.GOLD,0.16,21,Vector2.ZERO,a.dir.angle())
			g.damage(e,a.damage,false,g.FOX,a.p)
		_release(echoes,i)
	for i in range(patches.size()-1,-1,-1):
		var z=patches[i]
		z.left-=dt
		z.cd-=dt
		if z.left<=0:
			_release(patches,i)
			continue
		if z.cd>0.00001: continue
		var rule=g.growth.card(g.STAG,13)
		z.cd+=rule.interval
		var hits=0
		for e in g.enemies:
			if e.hp<=0 or z.p.distance_squared_to(e.p)>(z.radius+e.r)**2: continue
			g.fx("bolt",z.p,g.HUES[g.STAG],0.16,1,e.p)
			g.damage(e,z.damage,false,g.STAG,z.p)
			hits+=1
			if hits>=rule.limit: break

func draw(g):
	for a in echoes:
		var angle=a.dir.angle()
		g.draw_arc(a.p,a.reach,angle-a.arc/2,angle+a.arc/2,24,Color(g.GOLD,0.6),2)
		for edge in [-1,1]:
			g.diamond(a.p+a.dir.rotated(edge*a.arc/2)*a.reach,4,g.GOLD)
	for z in patches:
		var hue=g.HUES[g.STAG]
		var t=clampf(z.cd/g.growth.card(g.STAG,13).interval,0.0,1.0)
		g.draw_circle(z.p,z.radius,Color(hue,0.08))
		g.draw_arc(z.p,z.radius,0,TAU,24,Color(hue,0.62),2)
		for j in 4:
			var axis=Vector2.from_angle(j*PI/2)
			g.diamond(z.p+axis*z.radius,5,hue)
			if not g.subtle: g.diamond(z.p+axis*z.radius*t,3,g.WHITE)
		g.diamond(z.p,7,hue)

func round_art(g,b):
	var shape=b.weapon.get("shape",0)
	var axis=b.v.normalized()
	var side=axis.orthogonal()
	var tint=g.GOLD if b.get("returning",false) else g.HUES[b.mask]
	var size=b.volley.get("scale",1.0)
	if b.mask==g.WOLF and shape==12:
		g.draw_circle(b.p,10*size,g.INK)
		g.diamond(b.p,10*size,g.FLAME)
		g.diamond(b.p,6*size,g.GOLD)
	elif shape in [12,13]:
		for sign in [-1,1]:
			var tip=b.p-axis*14+side*sign*size*(9 if shape==12 else 6)
			g.draw_line(tip,b.p,tint,4)
			g.draw_line(tip,b.p,g.WHITE,1)
	if b.has("ember_source"):
		g.draw_line(b.p-axis*37,b.p,g.FLAME,7)
		g.draw_line(b.p-axis*22,b.p,g.GOLD,3)
		g.diamond(b.p,8,g.FLAME)
		g.diamond(b.p,4,g.WHITE)
