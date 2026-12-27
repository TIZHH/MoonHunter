extends RefCounted

func ready(f):
	return f.phase=="pour" or f.phase=="settle"

func on_segment(p,a,b):
	return a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)

# For a capsule-shaped trail use the closest point on the attacking segment.
# Degenerate segments are normal on the first frame and for circular spells.
func touch(a,b,p,q,radius):
	var v
	var w
	if a==b:
		v=a
		w=on_segment(v,p,q)
	elif p==q:
		v=on_segment(p,a,b)
		w=p
	else:
		var pair=Geometry2D.get_closest_points_between_segments(a,b,p,q)
		v=pair[0]
		w=pair[1]
	return v if v.distance_squared_to(w)<=radius*radius else null

func _line(f,start,end,pad):
	if touch(start,end,f.a,f.p,f.rules.width+pad)!=null: return true
	return f.p.distance_to(on_segment(f.p,start,end))<=f.rules.radius+pad

func _strike(g,mask,p,dir,w,index):
	var f=g.resin
	if not ready(f): return false
	var reach=w.get("reach",g.ARC_REACH)
	if mask==g.FOX:
		var half=g.blade_arc(w,index)*0.5
		for point in [f.a,f.p,on_segment(p,f.a,f.p)]:
			if g.sling.aim_at(g,point,f.rules.width,mask,p,dir,w,index): return true
		for angle in [-half,half,0]:
			if _line(f,p,p+dir.rotated(angle)*reach,0): return true
		return false
	if mask==g.STAG:
		return _line(f,p,p+dir*reach,w.width if w.beam else 0)
	var half_count=int(w.count/2)
	for i in range(-half_count,half_count+1):
		if _line(f,p,p+dir.rotated(i*w.spread)*reach,g.SHOT_RADIUS): return true
	return false

func preview(g):
	return g.manual and _strike(g,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func _inside(g,mask,p,axis):
	if mask==g.WOLF: return _line(g.resin,p-axis,p+axis,g.crossing.wall_half_width)
	return _line(g.resin,p,p,g.Book.technique(mask,-1).radius)

func can_cast(g):
	if not ready(g.resin) or g.next_card()>=0 or g.card_cd>0: return false
	var mask=g.current()
	if mask==g.WOLF:
		var wall=g.fire_wall(g.hero,g.aim,-1)
		return _inside(g,mask,wall[0],wall[1])
	var center=g.hero
	if mask==g.STAG: center=g.aimed_point(-1,null if g.manual else g.auto_target(g.hero,mask))
	return _inside(g,mask,center,Vector2.ZERO)
