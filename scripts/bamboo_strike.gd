extends RefCounted

# The reticle previews the first contact with each grove. A wide volley can
# brush the shelter with one arrow and reach the whistling bush with another.
static func _distance(p,dir,reach,circle,r):
	var delta=circle-p
	var along=delta.dot(dir)
	var side=absf(delta.cross(dir))
	if side>r: return INF
	var offset=sqrt(maxf(0.0,r*r-side*side))
	return maxf(0.0,along-offset) if along+offset>=0 and along-offset<=reach else INF

static func _blade(p,dir,reach,arc,point,r):
	var d=p.distance_to(point)
	return d<=reach+r and (d<=r or arc>=TAU or p.direction_to(point).dot(dir)>cos(arc*0.5))

static func _swing(g,mask,p,dir,w,index):
	var f=g.bamboo
	if mask==g.FOX:
		var arc=g.blade_arc(w,index)
		if not _blade(p,dir,w.reach,arc,f.source,f.radius): return 0
		return 2 if _blade(p,dir,w.reach,arc,f.cover,f.radius) else 1
	var reach=w.get("reach",g.ARC_REACH)
	var r=f.radius+w.get("width",0.0)
	var direct=_distance(p,dir,reach,f.source,r)
	if direct==INF: return 0
	return 2 if _distance(p,dir,reach,f.cover,r)<direct else 1

static func preview(g):
	var w=g.next_weapon()
	if g.current() in [g.FOX,g.STAG]: return _swing(g,g.current(),g.hero,g.aim,w,g.combo)
	var f=g.bamboo
	var half=int(w.count/2)
	var direct=INF
	var via=INF
	for i in range(-half,half+1):
		var ray=g.aim.rotated(i*w.spread)
		direct=minf(direct,_distance(g.hero,ray,w.reach,f.source,f.radius+g.SHOT_RADIUS))
		via=minf(via,_distance(g.hero,ray,w.reach,f.cover,f.radius+g.SHOT_RADIUS))
	if direct==INF: return 0
	return 2 if via<direct else 1

static func melee(g,mask,p,dir,w,index):
	var rank=_swing(g,mask,p,dir,w,index)
	if rank==0: return
	var at=g.bamboo.source
	if g.bamboo.contact(g,mask,g.pair[1-g.hand],rank==2) and mask==g.STAG:
		g.fx("bolt",p,g.HUES[mask],0.22,1,at)

static func projectile(g,shot,start):
	var f=g.bamboo
	var volley=shot.volley
	var r=f.radius+g.SHOT_RADIUS
	if not volley.has("threaded") and Geometry2D.get_closest_point_to_segment(f.cover,start,shot.p).distance_to(f.cover)<=r:
		volley.threaded=true
		g.fx("ring",f.cover,g.MINT,0.22,f.radius)
	if Geometry2D.get_closest_point_to_segment(f.source,start,shot.p).distance_to(f.source)<=r:
		f.contact(g,shot.mask,volley.bamboo_partner,volley.has("threaded"))

static func echo(g,point):
	var f=g.bamboo
	if f.phase!="exposed" or f.echoed or f.foe==null or f.foe.hp<=0 or not f.safe(g.hero): return
	# Only the committed bare E reaches here. Keep the normal cast local.
	f.echoed=true
	var mask=g.current()
	var at=f.foe.p
	# If the normal thunder post already targets the raccoon, bridge the
	# distance instead of stacking identical posts under one sprite.
	if mask==g.STAG and point.distance_to(at)<2*f.radius:
		at=at.lerp(f.cover,0.5)
	var dir=at.direction_to(g.hero)
	var origin=at
	if mask==g.WOLF: origin-=dir*g.Book.technique(mask,-1).offset
	g.fx("bolt",g.hero,g.MINT,0.25,1,f.cover)
	g.fx("ember",f.cover,g.HUES[mask],0.28,0,at)
	f.notice="竹影传招 · "+g.Book.technique(mask,-1).name
	f.notice_left=f.rules.notice
	g.fx("note",at+Vector2.UP*42,g.MINT,0.72,0,Vector2.ZERO,0,0,"传招")
	g.entry(mask,origin,dir,at,1.0,-1)
