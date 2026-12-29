extends RefCounted

static var art=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_arrow_art.json"))
var _pierce_sound_at=-1.0

# Collision order must follow the flight path, not the spawn order. Reuse the
# lists between pellets. Only combat.update_shots iterates this result.
var _hits=[]
var _depths=[]
var patches=[]
var echoes=[]
var _pool=[]

func reset():
	_pierce_sound_at=-1.0
	_hits.clear()
	_depths.clear()
	for list in [patches,echoes]:
		while not list.is_empty(): _release(list,list.size()-1)

const HEAT=-1

# Use the same projected distance for grass and enemy hit circles. Mixing
# a segment fraction with a distance can reverse exact ties on long shots.
static func entry_depth(delta:Vector2,axis:Vector2,length:float,reach:float,lifted=false) -> float:
	var along=delta.dot(axis)
	var side=delta.cross(axis)
	var margin=reach*reach-side*side
	if not lifted and (margin<0 or along< -reach or along>length+reach): return INF
	var half=sqrt(maxf(0,margin))
	if not lifted and (along+half<0 or along-half>length): return INF
	return along-half

# Enemy entries are dictionaries. Terrain entries are patch indices or
# HEAT for a fire wall. Insert after equal-depth hits, so a non-piercing
# arrow stopped at the grass edge never borrows from behind the victim.
func _surface(id,depth):
	var slot=_depths.bsearch(depth,false)
	_hits.insert(slot,id)
	_depths.insert(slot,depth)

func add_terrain(g,b,old,wall):
	if wall!=null: _surface(HEAT,old.distance_to(wall))
	var axis=old.direction_to(b.p)
	var length=old.distance_to(b.p)
	var radius=g.glade.rules.radius
	for i in g.glade.patches.size():
		if g.grass.rest[i]>0: continue
		var delta=g.glade.patches[i]-old
		if delta.length_squared()>(radius+length)**2: continue
		var depth=entry_depth(delta,axis,length,radius)
		if depth!=INF: _surface(i,maxf(0,depth))

func touch_terrain(g,b,old,slot):
	var id=_hits[slot]
	var point=old+old.direction_to(b.p)*_depths[slot]
	if id==HEAT:
		if b.has("grass_ember"):
			b.erase("grass_ember")
			b.fire_spent=true
		b.heated=true
		g.fx("ring",point,g.GOLD,0.16,16)
		return
	if b.mask==g.CROW:
		if g.grass.left[id]>0: g.night.reactions.take_grass(g,b,point)
	elif g.grass.frost[id]>0 and b.volley.has("frost_turn") and not b.has("grass_frost"):
		# Each pellet must pass through the frozen plant itself. Keep the
		# entry point even if the shot takes several frames to cross it.
		b.grass_frost=point
	g.grass._charge(g,id,b.mask)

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
		var depth=entry_depth(delta,axis,length,reach,lifted_hit)
		if depth==INF: continue
		var at=_depths.bsearch(depth,false)
		_hits.insert(at,e)
		_depths.insert(at,depth)
	return _hits

func _arrow_color(g,b):
	if b.get("returning",false): return g.GOLD
	if b.volley.arrow_form==13 or b.lane!=0: return g.MINT
	return g.HUES[g.CROW]

func arrow_hit(g,b,point):
	var form=b.volley.arrow_form
	var life=art.contact_life
	var delay=0.0
	if form==g.growth.FOCUSED:
		life=art.pierce.life
		# The shot's remaining flight time counts down. Space out only the
		# flashes of closely packed contacts, leaving damage on the hit frame.
		delay=maxf(0,b.t-b.get("next_flash",b.t))
		b.next_flash=b.t-delay-art.pierce.step
		if g.elapsed>=_pierce_sound_at:
			g.play_fx("crack")
			_pierce_sound_at=g.elapsed+art.pierce.sound_gap
	elif form==g.growth.WIDE: life=art.fan.life
	g.fx("arrow_hit",point,_arrow_color(g,b),life,form,b.volley.origin,b.v.angle())
	g.effects.back().t+=delay

func bend(g,b,e):
	var next=g.nearest(e.p,g.growth.card(g.CROW,13).retarget,b.seen)
	if next==null or next.p==e.p: return false
	var speed=b.v.length()
	var start=b.get("leg_start",b.volley.origin)
	b.p=e.p
	b.leg_start=b.p
	b.v=e.p.direction_to(next.p)*speed
	b.t=g.growth.card(g.CROW,13).retarget/speed
	g.fx("arrow_bend",b.p,g.MINT,art.wind.turn_life,minf(art.wind.corner,b.p.distance_to(next.p)),start,b.v.angle())
	return true

func reverse_arrow(g,b):
	var dist=b.p.distance_to(b.volley.origin)
	if dist<1.0: return
	b.returning=true
	b.coast=false
	b.seen.clear()
	b.t=dist/b.v.length()
	b.v=b.p.direction_to(b.volley.origin)*b.v.length()
	b.leg_start=b.p
	g.fx("arrow_turn",b.p,g.GOLD,art["return"].turn_life,0,Vector2.ZERO,b.v.angle())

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

# Keep the three fan lanes separate right back to the muzzle. Reuse the
# stroke at impact so a close target doesn't erase a lane on contact.
func fan_trail(g,tip,axis,length,hue,alpha):
	var end=tip-axis*minf(length,art.fan.trail)
	var mid=tip.lerp(end,0.5)
	g.draw_line(end,mid,Color(hue,alpha*0.38),2)
	g.draw_line(mid,tip,Color(hue,alpha*0.84),3)
	g.draw_line(tip.lerp(mid,0.6),tip,Color(g.WHITE,alpha),1)

func chevron(g,p,axis,width,hue):
	var back=p-axis*width*1.4
	var wing=axis.orthogonal()*width
	var ink=Color(g.INK,hue.a)
	g.draw_line(back+wing,p,ink,6)
	g.draw_line(back-wing,p,ink,6)
	g.draw_line(back+wing,p,hue,3)
	g.draw_line(back-wing,p,hue,3)

func _arrow(g,b,axis,size):
	var form=b.volley.arrow_form
	var hue=_arrow_color(g,b)
	var p=b.p.round()
	var length=b.p.distance_to(b.get("leg_start",b.volley.origin))
	var returning=b.get("returning",false)
	if form==g.growth.WIDE:
		fan_trail(g,p,axis,length,hue,1.0)
		if not g.subtle: chevron(g,p,axis,4*size,hue)
	else:
		var trail=art.pierce.trail
		if form==12: trail=art["return"].trail
		if form==13: trail=art.wind.trail
		var end=p-axis*minf(length,trail)
		var shaft=p.lerp(end,0.5)
		var width=(6 if form==g.growth.FOCUSED else 4)*size
		g.draw_line(end,p,Color(hue,0.52),2)
		g.draw_line(shaft,p,g.INK,width+2)
		g.draw_line(shaft,p,hue,width)
		g.draw_line(shaft.lerp(p,0.25),p,g.WHITE,2)
	if form==12:
		chevron(g,p,axis,9*size,hue)
		if returning: chevron(g,p-axis*12,axis,9*size,hue)
	elif form==13:
		chevron(g,p,axis,6*size,hue)
	elif form==g.growth.FOCUSED and not g.subtle:
		var wing=axis.orthogonal()*5*size
		var tail=p-axis*minf(length,26*size)
		g.draw_line(tail+wing,p,hue,2)
		g.draw_line(tail-wing,p,hue,2)
	if b.volley.has("form"): g.crow_art.feather(g,b)
	g.draw_line(p-axis*6*size,p+axis*3*size,g.WHITE,3*size)

# Split the fletching, leaving the shaft and the form's arrowhead readable.
# The ordinary pierce carry and the split from a wall both use a single tail.
func _ember_fletching(g,b,axis,side,size):
	var scale=clampf(size,1.0,1.55)
	var flicker=0 if g.subtle else roundi(2*sin(g.elapsed*31))
	for s in [-1,1]:
		var hue=g.HUES[g.CROW] if s<0 else g.FLAME
		var light=g.WHITE if s<0 else g.GOLD
		var flank=side*s
		var neck=(b.p+(-axis*13+flank*4)*scale).round()
		var wing=(b.p+(-axis*25+flank*10)*scale).round()
		var end=(wing-axis*(13+flicker*s)*scale).round()
		g.draw_line(neck,wing,g.INK,7)
		g.draw_line(wing,end,g.INK,6)
		g.draw_line(neck,wing,hue,5)
		g.draw_line(wing,end,hue,4)
		g.draw_rect(Rect2(wing-Vector2(2,2),Vector2(4,4)),light)
		if not g.subtle:
			var spark=(end-axis*(8+flicker*s)-flank*3).round()
			g.draw_rect(Rect2(spark-Vector2(2,2),Vector2(4,4)),hue)

func round_art(g,b):
	var shape=b.weapon.get("shape",0)
	var axis=b.v.normalized()
	var side=axis.orthogonal()
	var tint=g.GOLD if b.get("returning",false) else g.HUES[b.mask]
	var size=b.volley.get("scale",1.0)
	if b.volley.has("arrow_form"):
		_arrow(g,b,axis,size)
	elif b.mask==g.WOLF and shape==12:
		g.draw_circle(b.p,10*size,g.INK)
		g.diamond(b.p,10*size,g.FLAME)
		g.diamond(b.p,6*size,g.GOLD)
	elif shape in [12,13]:
		for sign in [-1,1]:
			var tip=b.p-axis*14+side*sign*size*(9 if shape==12 else 6)
			g.draw_line(tip,b.p,tint,4)
			g.draw_line(tip,b.p,g.WHITE,1)
	if b.has("grass_ember"):
		_ember_fletching(g,b,axis,side,size)
	elif b.has("ember_source"):
		g.draw_line(b.p-axis*37,b.p,g.FLAME,7)
		g.draw_line(b.p-axis*22,b.p,g.GOLD,3)
		g.diamond(b.p,8,g.FLAME)
		g.diamond(b.p,4,g.WHITE)
