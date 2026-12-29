extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_web.json"))

# One ground patch, reused across leaps. No enemy retains a web debuff.
var p=Vector2.ZERO
var born_at=-INF
var until=-INF
var caught_at=-INF
var count=0
var burn_at=-INF
var burn_p=Vector2.ZERO
var contact=Vector2.ZERO
var embers:Array[Vector2]=[]
var _targets=[]

func reset():
	p=Vector2.ZERO
	born_at=-INF
	until=-INF
	caught_at=-INF
	count=0
	burn_at=-INF
	burn_p=Vector2.ZERO
	contact=Vector2.ZERO
	embers.clear()
	_targets.clear()

func active(g) -> bool:
	return g.elapsed<until and g.elapsed>=born_at and g.night.active and g.glade.active

func contains(point:Vector2) -> bool:
	return point.distance_squared_to(p)<=rules.radius*rules.radius

func spin(g,point:Vector2):
	if not g.night.active or not g.glade.active or g.elapsed<rules.start: return
	reset()
	p=point
	born_at=g.elapsed
	until=born_at+rules.duration
	# An existing wall can light new silk even after a mask change.
	for z in g.zones:
		if burn(g,z): break

# Share the same finite segment and rounded tips with the aiming cue.
func touch(g,center:Vector2,axis:Vector2):
	if not active(g): return null
	var foot=center if axis==Vector2.ZERO else Geometry2D.get_closest_point_to_segment(p,center-axis,center+axis)
	var reach=rules.radius+g.crossing.wall_half_width
	if p.distance_squared_to(foot)>reach*reach: return null
	return p+(foot-p).limit_length(rules.radius)

func _fuel(g,e) -> bool:
	if not catches(g,e) or e.burn>0: return false
	return not (e.has("breed") or e.has("hare") or e.has("knot") or g.fixed_caster(e))

func has_fuel(g) -> bool:
	if not active(g): return false
	for e in g.enemies:
		if _fuel(g,e): return true
	return false

func burn(g,z) -> bool:
	if z.k!="wall" or z.t<=0 or not z.get("charge_wall",false): return false
	var point=touch(g,z.p,z.axis)
	if point==null: return false
	# Consume once, before any effects. Keep only positions for drawing.
	until=-INF
	count=0
	burn_at=g.elapsed
	burn_p=p
	contact=point
	for e in g.enemies:
		if not _fuel(g,e): continue
		# Closest to the spark first, preserving spawn order for ties.
		var d=e.p.distance_squared_to(contact)
		var slot=_targets.size()
		while slot>0 and _targets[slot-1].p.distance_squared_to(contact)>d: slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)
	for e in _targets:
		embers.append(e.p)
		g.ignite(e,0,g.WOLF,false)
	_targets.clear()
	if not embers.is_empty(): g.night.recap.record(g,"web_burn")
	g.play_fx("ember")
	return true

func begin_step(g):
	count=0
	if until!=-INF and g.elapsed>=until: reset()

func catches(g,e) -> bool:
	return contains(e.p) and g.night.hammer.ordinary_runner(e)

# Apply the strongest slow to this step only. The original frost timer
# keeps running, so a runner leaving the patch can still be chilled.
func slow(g,e,speed):
	if not active(g) or not catches(g,e): return speed
	count+=1
	if caught_at==-INF:
		caught_at=g.elapsed
		g.night.recap.record(g,"web")
		g.play_fx("crack")
		g.fx("ring",e.p,g.MINT,0.22,e.r+8)
	return minf(speed,e.speed*rules.runner)

func defer_choices(g):
	if g.elapsed-burn_at<rules.flash: return true
	return active(g) and g.elapsed-maxf(born_at,caught_at)<rules.grace
