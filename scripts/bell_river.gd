extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_river.json"))
var active=false
var index=0
var phase="idle"
var foe=null
var dir=Vector2.DOWN
var p=Vector2.ZERO
var source=Vector2.ZERO
var boat=Vector2.ZERO
var start=Vector2.ZERO
var end_pos=Vector2.ZERO
var rays:Array[Vector2]=[]
var left=0.0
var progress=0.0
var duration=0.0
var lured=false
var captured=0
var hint=""
var notice=""
var notice_left=0.0

func _enter(state,seconds,message):
	phase=state
	active=state!="idle"
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func fade(dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""

func _own(b) -> bool:
	return index>0 and b.mask==-1 and b.get("river_event",-1)==index

func _clean(g):
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if _own(b):
			b.t=0
			g.shots.remove_at(i)

func clear(g):
	_clean(g)
	g.lantern.stock=0
	_enter("idle",0.0,"")
	foe=null
	dir=Vector2.DOWN
	p=Vector2.ZERO
	source=Vector2.ZERO
	boat=Vector2.ZERO
	start=Vector2.ZERO
	end_pos=Vector2.ZERO
	rays.clear()
	lured=false
	captured=0
	notice=""
	notice_left=0.0

func _place(g,at:Vector2) -> bool:
	if not g.FIELD.grow(-rules.source_inset).has_point(at): return false
	var middle=at.lerp(p,rules.crossing)
	var span=at.direction_to(p).orthogonal()*rules.span
	var area=g.FIELD.grow(-rules.boat_inset)
	if not area.has_point(middle-span) or not area.has_point(middle+span): return false
	source=at
	dir=at.direction_to(p)
	start=middle-span
	end_pos=middle+span
	return true

func _project(g):
	var distance=p.distance_to(foe.p)
	if distance>=rules.min_range and distance<=rules.max_range and _place(g,foe.p): return
	# Turn the projection toward the field rather than clipping the boat's
	# sweep. Both ends must fit so the entire moving cover stays visible.
	var axis=p.direction_to(foe.p) if distance>0 else Vector2.UP
	var fallback=null
	var widest=-1.0
	for i in 24:
		var angle=ceili(i*0.5)*(1 if i%2 else -1)*PI/12.0
		if not _place(g,p+axis.rotated(angle)*rules.projection): continue
		var gap=foe.p.distance_to(Geometry2D.get_closest_point_to_segment(foe.p,start,end_pos))
		if gap>=rules.clearance: return
		if gap>widest:
			widest=gap
			fallback=source
	if fallback!=null:
		_place(g,fallback)
		return
	# An exact horizontal fits in the central strip. Close to either rim
	# the inward diagonal fits even with the target exactly on a corner.
	var inward=Vector2(1 if p.x<g.CENTER.x else -1,0)
	if minf(p.y-g.FIELD.position.y,g.FIELD.end.y-p.y)<=rules.span+rules.boat_inset:
		inward.y=1 if p.y<g.CENTER.y else -1
	_place(g,p+inward.normalized()*rules.projection)

func _aim(g,target):
	var bait=g.live_decoy()
	lured=bait!=null
	p=g.bound(bait.p if lured else target)
	_project(g)
	boat=start
	rays.clear()
	var middle=start.lerp(end_pos,0.5)
	for i in rules.arrival.size():
		var at=rules.arrival[i]
		var offset=rules.offsets[i]
		var crossing=start.lerp(end_pos,at/rules.rain) if offset==null else middle+dir.orthogonal()*offset
		rays.append(source+(crossing-source)*(rules.rain/at))

func begin(g,target:Vector2) -> float:
	clear(g)
	if g.boss==null or g.boss.hp<=0: return 0.0
	index+=1
	foe=g.boss
	_enter("track",rules.track,"灯船追踪 · 引箭穿船")
	_aim(g,target)
	g.play_fx("raise")
	return rules.track+rules.lock+rules.rain+rules.open

func _rain(g):
	_enter("rain",rules.rain,"让船接箭 · 躲开两翼")
	for i in rays.size():
		g.projectile(source,(rays[i]-source)/rules.rain)
		var b=g.shots.back()
		b.river_event=index
		b.river_lane=i
	g.fx("ring",source,g.GOLD,0.24,36)
	g.play_fx("arrow")

# The warning, target selection and the actual impact use the same
# first intersection in the moving hull's frame. A miss returns 2.
func contact(a:Vector2,b:Vector2,finish:Vector2) -> float:
	var rel=a-boat
	var velocity=(b-a)-(finish-boat)
	var speed2=velocity.length_squared()
	var c=rel.length_squared()-rules.radius*rules.radius
	if c<=0: return 0.0
	if speed2<0.0001: return 2.0
	var dot=rel.dot(velocity)
	var delta=dot*dot-speed2*c
	if delta<0: return 2.0
	var t=(-dot-sqrt(delta))/speed2
	return t if t>=0 and t<=1 else 2.0

func incoming(g):
	if phase!="rain": return 0
	var count=0
	for b in g.shots:
		if _own(b) and b.t>0 and contact(b.p,b.p+b.v*left,end_pos)<=1: count+=1
	return count

func block(g,b,old:Vector2,dt:float) -> bool:
	if phase!="rain" or b.t<=0 or not _own(b): return false
	# Shots advance before tick_bell, so include this step of boat motion.
	var next=start.lerp(end_pos,minf(1.0,progress+dt/duration))
	if contact(old,b.p,next)>1: return false
	b.t=0
	captured+=1
	g.fx("ring",boat,g.MINT,0.19,rules.radius)
	g.lantern.catch_arrow(g)
	return true

func tick(g,dt) -> bool:
	if not active: return true
	if foe==null or foe.hp<=0 or not is_same(foe,g.boss):
		clear(g)
		return true
	fade(dt)
	if phase=="track": _aim(g,g.hero)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="rain": boat=start.lerp(end_pos,progress)
	if left>0: return false
	match phase:
		"track":
			_enter("lock",rules.lock,"沿中路躲箭 · 给灯船让路")
			g.play_fx("warning")
		"lock": _rain(g)
		"rain":
			_clean(g)
			_enter("open",rules.open,"手瞄灯船或按 E 反射" if g.lantern.stock>0 else "灯船停靠")
			if captured==0:
				notice="灯船未接到箭"
				notice_left=rules.notice
		"open":
			g.lantern.stock=0
			foe=null
			_enter("idle",0.0,"")
			return true
	return false
