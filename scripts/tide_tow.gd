extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/tide_tow.json"))
var active=false
var targets=[]
var origin=Vector2.ZERO
var p=Vector2.ZERO
var partner=-1
var latched=false
var left=0.0
var caught=0
var goal=null
var _previous=Vector2.ZERO
var _until=0.0
var _limit=0

func clear():
	# The hook owns the original bind and the tide owns ice. Detaching
	# the rope must not undo either one or change a survivor's momentum.
	active=false
	targets.clear()
	origin=Vector2.ZERO
	p=Vector2.ZERO
	partner=-1
	latched=false
	left=0.0
	caught=0
	goal=null
	_previous=Vector2.ZERO
	_until=0.0
	_limit=0

func start(g,hook,others,point:Vector2,until:float,reserve:int):
	clear()
	if not g.reversal.active or g.stage.id!=g.stage.BRIDGE or until<=g.elapsed or hook==null: return
	active=true
	_limit=int(g.reversal.rules.limit)
	targets.append(hook)
	for e in others:
		if targets.size()>_limit: break
		targets.append(e)
	origin=point
	p=point
	partner=reserve
	_previous=g.bound(g.hero)
	_until=until
	left=until-g.elapsed
	_tide(g)

func valid_target(e) -> bool:
	if not active or e==null or e.hp<=0 or e.ice>0: return false
	return contains(e)

func contains(e) -> bool:
	for member in targets:
		if is_same(e,member): return true
	return false

func _tide(g):
	goal=null
	if g.stage.rects.is_empty(): latched=false
	if not latched and g.stage._inside(g,p):
		latched=true
		g.fx("ring",p,g.MINT,0.24,35)
		g.play_fx("ready")
	if latched: return
	var best=INF
	for r in g.stage.rects:
		var inset=minf(rules.inset,r.size.y*0.5)
		var y=clampf(p.y,r.position.y+inset,r.end.y-inset)
		if absf(y-p.y)<best:
			goal=Vector2(p.x,y)
			best=absf(y-p.y)

func _slot(g,i:int) -> Vector2:
	if i==0: return p
	var gap=g.reversal.rules.spacing
	var side=-1.0 if i==1 else 1.0
	# Close to a wall put the outer slot on the open side of the group.
	var at=p+Vector2.RIGHT*side*gap
	if at.x<g.FIELD.position.x or at.x>g.FIELD.end.x:
		at=p-Vector2.RIGHT*side*gap*2
	return at

func _move(g,delta:Vector2):
	if latched: delta.y=0.0
	var dest=g.bound(p+delta)
	# A large movement step must not leap across the entire water lane.
	if not latched and not g.stage._inside(g,dest) and delta.y!=0:
		for r in g.stage.rects:
			if p.y<r.position.y and dest.y>r.end.y: dest.y=r.position.y+rules.inset
			if p.y>r.end.y and dest.y<r.position.y: dest.y=r.end.y-rules.inset
	p=dest
	_tide(g)
	for i in targets.size():
		var e=targets[i]
		if valid_target(e):
			e.p=_slot(g,i)
			e.push=Vector2.ZERO

func steer(g,delta:Vector2) -> bool:
	if not active or latched or g.elapsed>=_until or delta==Vector2.ZERO: return false
	if not g.reversal.active or g.stage.id!=g.stage.BRIDGE: return false
	_tide(g)
	if latched: return false
	var old=p
	_move(g,delta)
	return p!=old

func _near(q:Vector2,a:Vector2,b:Vector2,r2:float) -> bool:
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(q,a,b)
	return q.distance_squared_to(foot)<=r2

func _swept(q:Vector2,a:Vector2,b:Vector2,c:Vector2,d:Vector2,r:float) -> bool:
	# A and B are the previous tether, D and C its current position.
	# Use both faces and the rounded boundary even when a frame is wide.
	if not is_zero_approx((b-a).cross(c-a)) and Geometry2D.point_is_inside_triangle(q,a,b,c): return true
	if not is_zero_approx((c-a).cross(d-a)) and Geometry2D.point_is_inside_triangle(q,a,c,d): return true
	var r2=r*r
	return _near(q,a,b,r2) or _near(q,b,c,r2) or _near(q,c,d,r2) or _near(q,d,a,r2)

func _scoop(g,old_hero,old_knot):
	if targets.size()>_limit: return
	for e in g.enemies:
		if e.hp<=0 or e.ice>0 or e.get("towed_until",0.0)>g.elapsed: continue
		if valid_target(e) or not g.reversal._ordinary(g,e) or g.fixed_caster(e): continue
		if not _swept(e.p,old_hero,old_knot,p,g.hero,rules.width+e.r): continue
		if e.charge>0 or e.windup>0:
			g.interrupt_attack(e,g.MINT)
			e.charge=0.0
			e.windup=0.0
		g.reversal._tow(g,e,_slot(g,targets.size()),_until)
		targets.append(e)
		caught+=1
		g.reversal.pulled=targets.size()-1
		g.play_fx("pluck")
		if targets.size()>_limit: break

func tick(g,dt):
	if not active: return
	left=maxf(0.0,_until-g.elapsed)
	if left<=0 or not g.reversal.active or g.stage.id!=g.stage.BRIDGE:
		clear()
		return
	# A fallen hook leaves a usable rope. Dead slots are never refilled.
	if targets.size()>_limit:
		var alive=false
		for e in targets:
			if valid_target(e):
				alive=true
				break
		if not alive:
			clear()
			return
	var old_hero=_previous
	_previous=g.hero
	_tide(g)
	if dt<=0 or old_hero==g.hero: return
	var old_knot=p
	var delta=g.hero-old_hero
	delta.y=0.0 if latched else delta.y*rules.vertical
	_move(g,delta.limit_length(rules.speed*dt))
	_scoop(g,old_hero,old_knot)
