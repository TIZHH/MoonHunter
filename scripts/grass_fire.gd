extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/grass_fire.json"))
# Fixed slots for the two light patches. A continuous fire cannot relight
# the same patch after a pounce until the source has left it.
var left=[0.0,0.0]
var owners=[-1,-1]
var touching=[false,false]
var blasts=0
var hits=0

func clear():
	left.fill(0.0)
	owners.fill(-1)
	touching.fill(false)
	blasts=0
	hits=0

func overlaps(g,point,center,axis):
	var foot=Geometry2D.get_closest_point_to_segment(point,center-axis,center+axis)
	return point.distance_squared_to(foot)<=pow(g.glade.rules.radius+g.crossing.wall_half_width,2)

func _source(g,point):
	var radius=g.glade.rules.radius
	for z in g.zones:
		if z.k!="wall" or z.t<=0: continue
		if overlaps(g,point,z.p,z.axis): return g.WOLF
	var trail=g.elements_tool
	for i in trail.trail_count:
		var p=trail.points[(trail.head+i)%trail.points.size()]
		if point.distance_squared_to(p)<=pow(radius+trail.rules.fire.radius,2):
			return trail.fire_owner
	return -1

func tick(g,dt):
	for i in g.glade.patches.size():
		left[i]=maxf(0,left[i]-dt)
		var p=g.glade.patches[i]
		var source=_source(g,p)
		if source>=0 and not touching[i] and left[i]<=0:
			left[i]=rules.duration
			owners[i]=source
			g.fx("ring",p,g.FLAME,0.25,g.glade.rules.radius)
			g.fx("note",p+Vector2.UP*48,g.GOLD,0.72,0,Vector2.ZERO,0,0,"萤草引燃")
			g.play_fx("ember")
		touching[i]=source>=0

func _scorch(g,e,owner):
	hits+=1
	g.damage(e,rules.damage,false,owner)
	if e.hp>0: g.ignite(e,0,owner,false)

func trigger(g,source,index):
	if left[index]<=0: return
	left[index]=0.0
	var owner=owners[index]
	owners[index]=-1
	var p=g.glade.patches[index]
	blasts+=1
	hits=0
	if source.hp>0: _scorch(g,source,owner)
	for e in g.enemies:
		if hits>=rules.limit: break
		if is_same(e,source) or e.hp<=0 or e.k>=g.BOSS or e.has("hare"): continue
		if p.distance_squared_to(e.p)<=pow(rules.radius+e.r,2): _scorch(g,e,owner)
	g.fx("pulse",p,g.FLAME,0.30,rules.radius)
	g.fx("ring",p,g.GOLD,0.25,rules.radius*0.66)
	g.burst(p,g.FLAME,12)
	var text="萤草爆燃 × %d"%hits if hits else "萤草爆燃"
	g.fx("note",p+Vector2.DOWN*85 if source.has("wisp") else p,g.GOLD,0.8,0,Vector2.ZERO,0,0,text)
	g.impact_time=maxf(g.impact_time,0.055)
	g.shaken=maxf(g.shaken,0.1)
	g.play_fx("boom")
