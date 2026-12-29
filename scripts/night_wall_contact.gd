extends RefCounted

# Fractions of this frame's segment, so contacts with walls and the hunter
# can be ordered before any shot or wall state is consumed.
static func circle(a:Vector2,b:Vector2,center:Vector2,radius:float) -> float:
	if a.distance_squared_to(center)<=radius*radius: return 0.0
	if a==b: return -1.0
	return Geometry2D.segment_intersects_circle(a,b,center,radius)

static func capsule(a:Vector2,b:Vector2,center:Vector2,axis:Vector2,radius:float) -> float:
	var span=axis.length_squared()
	if span==0: return circle(a,b,center,radius)
	# Enter the infinite strip first. Keep both projections scaled by
	# the length of the half-axis, including when the wall is diagonal.
	var start=a-center
	var step=b-a
	var side=start.cross(axis)
	var margin=radius*sqrt(span)
	var t=0.0
	if absf(side)>margin:
		var rate=step.cross(axis)
		if rate==0: return -1.0
		t=(signf(side)*margin-side)/rate
		if t<0 or t>1: return -1.0
	var along=start.dot(axis)+t*step.dot(axis)
	if absf(along)<=span: return t
	# Outside either end, the path must meet that round cap before it
	# could reach the straight part of the wall or the opposite cap.
	return circle(a,b,center+axis*signf(along),radius)
