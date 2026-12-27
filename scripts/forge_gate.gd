extends RefCounted

# Both the workshop and the keeper use one collision shape and the same
# manual reach preview. The encounter decides what closing a gate does.
static var gate_rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/forge_shift.json"))
var active=false
var safe=false
var lane=Rect2()
var targets:Array[Vector2]=[]
var radius:float=gate_rules.radius
var partner=-1
var serial=0

func reset_gate():
	serial+=1
	active=false
	safe=false
	lane=Rect2()
	targets.clear()
	partner=-1

func pick(a:Vector2,b:Vector2,pad:float=0.0) -> int:
	if not active or safe: return -1
	var reach=radius+maxf(pad,0.0)
	var which=-1
	var first=INF
	for i in targets.size():
		var at=0.0
		if a.distance_squared_to(targets[i])>reach*reach:
			if a==b: continue
			at=Geometry2D.segment_intersects_circle(a,b,targets[i],reach)
			if at<0: continue
		if at<first:
			first=at
			which=i
	return which

func contact(g,mask,p,dir,w,index):
	if mask==g.FOX:
		var arc=g.blade_arc(w,index)
		for i in targets.size():
			var point=targets[i]
			if g.BambooStrike._blade(p,dir,w.reach,arc,point,radius): return i
		return -1
	if mask==g.STAG: return pick(p,p+dir*w.get("reach",g.ARC_REACH),w.get("width",0.0))
	var half=int(w.count/2)
	var best=-1
	for i in range(-half,half+1):
		var hit=pick(p,p+dir.rotated(i*w.spread)*w.reach,g.SHOT_RADIUS)
		if hit>=0 and (best<0 or p.distance_squared_to(targets[hit])<p.distance_squared_to(targets[best])):
			best=hit
	return best
