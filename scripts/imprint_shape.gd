extends RefCounted

# Warnings and damage both read the same frozen world-space geometry.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/imprint_shape.json"))
var origin=Vector2.ZERO
var dir=Vector2.RIGHT
var mask=-1
var form=-1
var rays:Array[Vector2]=[]
var circles:Array[Vector2]=[]
var width=0.0
var radius=0.0
var arc=0.0
var reach=0.0

func build(g,id,p,facing,choice):
	origin=p
	dir=facing.normalized() if facing!=Vector2.ZERO else Vector2.RIGHT
	mask=id
	form=choice
	var profile=rules[mask][1 if form==g.growth.WIDE else (2 if form==g.growth.FOCUSED else 0)]
	reach=profile.get("reach",0.0)
	width=profile.get("width",0.0)
	radius=profile.get("radius",0.0)
	arc=deg_to_rad(profile.get("degrees",0.0))
	rays.clear()
	circles.clear()
	if radius>0:
		for xy in profile.centers:
			var center=origin+dir*xy[0]+dir.orthogonal()*xy[1]
			if g.FIELD.has_point(center): circles.append(center)
	elif width>0:
		var n=int(profile.count)
		for i in n:
			var ray=dir.rotated((i-(n-1)*0.5)*profile.get("spread",0.0))
			var length=reach
			for axis in 2:
				if is_zero_approx(ray[axis]): continue
				var edge=g.FIELD.end[axis] if ray[axis]>0 else g.FIELD.position[axis]
				length=minf(length,(edge-origin[axis])/ray[axis])
			rays.append(origin+ray*maxf(length,0))

func _near(point,tip,r):
	var closest=origin if origin==tip else Geometry2D.get_closest_point_to_segment(point,origin,tip)
	return point.distance_squared_to(closest)<=r*r+0.001

func contains(point,body_radius):
	if arc>0:
		var delta=point-origin
		if delta.length()>reach+body_radius: return false
		if arc>=TAU or absf(dir.angle_to(delta))<=arc*0.5: return true
		return _near(point,origin+dir.rotated(-arc*0.5)*reach,body_radius) or _near(point,origin+dir.rotated(arc*0.5)*reach,body_radius)
	for tip in rays:
		if _near(point,tip,width+body_radius): return true
	for center in circles:
		if center.distance_to(point)<=radius+body_radius: return true
	return false
