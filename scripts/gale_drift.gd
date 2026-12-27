extends "res://scripts/gale_return.gd"

func path(g,p,v,seconds,changed=false):
	var f=g.gale
	var end=p+v*seconds
	if changed or f.phase=="idle": return PackedVector2Array([p,end])
	var t=f.entry(p,end)
	if t>1 or (f.phase!="warn" and seconds*t>f.left): return PackedVector2Array([p,end])
	var corner=p.lerp(end,t)
	var finish=corner+f.bend(v,f.phase=="reverse")*seconds*(1.0-t)
	return PackedVector2Array([p,corner,finish])

func sight(g,p,v,seconds):
	var f=g.gale
	if f.phase=="step": return PackedVector2Array([p,p+v*seconds])
	if f.phase!="warn": return path(g,p,v,seconds)
	if seconds<=f.left: return PackedVector2Array([p,p+v*seconds])
	var q=p+v*f.left
	var route=path(g,q,v,seconds-f.left)
	route[0]=p
	return route

func target_radius(g):
	return g.boss.r if g.bell_kind==g.GALE and g.boss!=null else g.gale.rules.radius

func _contact(g,start,end):
	var q=start if start==end else Geometry2D.get_closest_point_to_segment(g.gale.source,start,end)
	return g.gale.source.distance_to(q)<=target_radius(g)+g.SHOT_RADIUS

func advance(g,b,dt):
	var f=g.gale
	var start=b.p
	var end=start+b.v*dt
	var t=f.entry(start,end)
	if b.mask<0 and f.phase=="reverse" and index==f.index and t<=1 and reflected<rules.limit:
		b.p=start.lerp(end,t)
		var i=g.shots.find(b)
		if i>=0 and _take(g,i): return true
	var hit=false
	if t<=1 and b.get("gale_bent",-1)!=f.index:
		var corner=start.lerp(end,t)
		b.v=f.bend(b.v,f.phase=="reverse")
		b.gale_bent=f.index
		end=corner+b.v*dt*(1.0-t)
		if b.mask>=0: hit=_contact(g,start,corner)
		start=corner
		if not g.subtle: g.fx("ring",corner,g.MINT if b.mask>=0 else g.GOLD,0.14,12)
	b.p=end
	if b.mask>=0 and f.phase=="blow" and b.volley.get("gale_index",-1)==f.index:
		if hit or _contact(g,start,end): counter(g,b.mask,b.volley.gale_partner)
	return false

func _foot(f,p):
	return p.clamp(f.band.position,f.band.end)

func _relay(g,p,dir,w):
	var best=w.get("reach",g.ARC_REACH)
	var at=null
	for z in g.zones:
		if z.k!="post" or z.t<=0 or not g.gale.band.has_point(z.p): continue
		var d=p.distance_to(z.p)
		if d<=best and g.sling.aim_at(g,z.p,28,g.STAG,p,dir,w,g.combo):
			best=d
			at=z.p
	return at

func _aim(g,mask,p,dir,w,combo):
	var f=g.gale
	if mask==g.FOX:
		var half=g.blade_arc(w,combo)*0.5
		var offset=_foot(f,p)-p
		if offset.length()<=w.reach and absf(dir.angle_to(offset))<=half: return true
		for angle in [-half,0,half]:
			if f.entry(p,p+dir.rotated(angle)*w.reach)<=1: return true
		return false
	if mask==g.STAG:
		return _relay(g,p,dir,w)!=null or g.sling.aim_at(g,f.source,target_radius(g),mask,p,dir,w,combo)
	var half_count=int(w.count/2)
	for i in range(-half_count,half_count+1):
		var line=sight(g,p,dir.rotated(i*w.spread)*w.speed,minf(w.reach/w.speed,f.left))
		for j in range(1,line.size()):
			if _contact(g,line[j-1],line[j]): return true
	return false

# Show an upstream aim point only if the current weapon can actually
# reach the falcon before the wind ends. Never steer the player's shot.
func guide_point(g):
	var f=g.gale
	if f.phase!="blow" or g.current() not in [g.CROW,g.WOLF]: return null
	var d=f.heading(g.hero,f.source)
	var at=g.hero+d*g.hero.distance_to(f.source)
	if at.distance_to(f.source)<40: return null
	var w=g.next_weapon()
	if not _aim(g,g.current(),g.hero,d,w,g.combo): return null
	var room=g.FIELD.grow(-10)
	for axis in 2:
		if is_zero_approx(d[axis]): continue
		var bound_at=room.end[axis] if d[axis]>0 else room.position[axis]
		var distance=(bound_at-g.hero[axis])/d[axis]
		if distance<at.distance_to(g.hero): at=g.hero+d*maxf(distance,0.0)
	if at.distance_to(g.hero)<45: return null
	return at

func preview(g):
	return g.manual and g.gale.phase=="blow" and _aim(g,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,combo):
	if g.gale.phase!="blow" or not _aim(g,mask,p,dir,w,combo): return
	var relay_point=null
	if mask==g.STAG:
		relay_point=_relay(g,p,dir,w)
		if relay_point!=null: g.fx("bolt",p,g.MINT,0.25,1,relay_point)
		g.fx("bolt",p if relay_point==null else relay_point,g.HUES[mask],0.28,1,g.gale.source)
	else:
		var q=_foot(g.gale,p)
		g.fx("sever",q-Vector2(0,52),g.HUES[mask],0.25,12,q+Vector2(0,52))
	counter(g,mask,g.pair[1-g.hand],relay_point)

func _spell(g,card,point):
	var f=g.gale
	if card==g.WIND: return g.hero.distance_to(_foot(f,g.hero))<=g.WIND_REACH
	if card!=g.THROW: return false
	return point.distance_to(f.source)<=rules.throw_radius or (g.current()==g.STAG and f.band.has_point(point))

func can_cast(g):
	if g.gale.phase!="blow" or g.card_cd>0: return false
	var card=g.next_card()
	return _spell(g,card,g.aimed_point(card,null if g.manual else g.auto_target(g.hero,g.current())))

func cast(g,card,point):
	if g.gale.phase!="blow" or not _spell(g,card,point): return
	var post=g.current()==g.STAG and card==g.THROW and g.gale.band.has_point(point)
	counter(g,g.current(),g.pair[1-g.hand],point if post else null)
