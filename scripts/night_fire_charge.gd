extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_fire_charge.json"))
var hits=0
var fired_at=-INF
var _targets=[]
var _times=[]

func reset():
	hits=0
	fired_at=-INF
	_targets.clear()
	_times.clear()

func clear(e):
	e.erase("fire_origin")
	e.erase("fire_hits")
	e.erase("fire_overlap")

# Only steer the unmodified wall towards a line reaching the hunter's lane.
# Auto fire, manual aim and the direction of a dodge remain independent.
func incoming(g):
	if not g.glade.active: return null
	var best=null
	var soonest=INF
	for e in g.enemies:
		if not g.grass_wire.ordinary_charger(g,e) or e.has("fire_origin"): continue
		if (g.hero-e.p).dot(e.dir)<=0: continue
		var span=e.charge if e.charge>0 else g.charge_length(e.p,e.dir)
		var at=Contact.circle(e.p,e.p+e.dir*span,g.hero,e.r+g.PLAYER_RADIUS+rules.margin)
		if at<0: continue
		var eta=maxf(0,e.windup)+at*span/g.CHARGE_SPEED
		if eta<soonest:
			best=e
			soonest=eta
	return best

# In the opening minute no moth or mouse has claim to the basic wall.
func prompt(g) -> bool:
	if hits>0 or g.elapsed>=g.night.director.rules.minute or g.manual: return false
	if g.current()!=g.WOLF or g.card_cd>0 or g.next_card()>=0: return false
	var e=incoming(g)
	return e!=null and e.windup>0

func _light(g,e,finish:Vector2) -> bool:
	var first=INF
	for z in g.zones:
		if z.t<=0 or not z.get("charge_wall",false): continue
		var at=Contact.capsule(e.p,finish,z.p,z.axis,e.r+g.crossing.wall_half_width)
		if at>=0: first=minf(first,at)
	if first==INF: return false
	e.fire_origin=e.p.lerp(finish,first)
	e.fire_hits=[]
	g.ignite(e,0,g.WOLF,false)
	return true

func _contains(group,foe) -> bool:
	for other in group:
		if is_same(other,foe): return true
	return false

# The wire may stop the rush on a later frame. Do not let the contact
# radius reach around that stop, even if the hunter gets hit first.
func _end(g,e,finish,stopped):
	if stopped: return finish
	if g.grass_wire.left>0:
		var point=g.grass_wire.charge_preview(g,e,false)
		if point!=null: return point
	return e.p+e.dir*e.charge

func travel(g,e,finish:Vector2,stopped=false):
	if not g.night.active or not g.glade.active or e.charge<=0 or e.p==finish: return
	if not g.grass_wire.ordinary_charger(g,e): return
	var fresh=not e.has("fire_origin")
	if fresh and not _light(g,e,finish): return
	var left=int(rules.limit)-e.fire_hits.size()
	if left<=0: return
	var start=e.fire_origin if fresh else e.p
	var end=_end(g,e,finish,stopped)
	for target in g.enemies:
		if not g.night.hammer.ordinary_runner(target): continue
		if target.has("wisp") or target.has("breed") or target.has("hare") or target.has("knot") or g.fixed_caster(target): continue
		var radius=e.r+target.r+rules.margin
		# A runner already touching the charger at ignition must not get
		# credit for a later step of that same contact.
		if fresh and target.p.distance_squared_to(start)<=radius*radius:
			if not e.has("fire_overlap"): e.fire_overlap=[]
			e.fire_overlap.append(target)
			continue
		if target.burn>0 or _contains(e.fire_hits,target): continue
		if e.has("fire_overlap") and _contains(e.fire_overlap,target): continue
		if (target.p-start).dot(e.dir)<0 or (target.p-end).dot(e.dir)>0: continue
		var at=Contact.circle(start,finish,target.p,radius)
		if at<0: continue
		# Keep at most the remaining hit budget, in stable contact order.
		var i=_times.size()
		while i>0 and _times[i-1]>at: i-=1
		if i>=left: continue
		if _times.size()>=left:
			_times.pop_back()
			_targets.pop_back()
		_times.insert(i,at)
		_targets.insert(i,target)
	for target in _targets:
		if e.fire_hits.is_empty():
			g.night.recap.record(g,"fire_charge")
			g.play_fx("ember")
		e.fire_hits.append(target)
		fired_at=g.elapsed
		hits+=1
		g.ignite(target,0,g.WOLF,false)
		g.fx("charge_ember",target.p,g.FLAME,0.38,target.r,e.p,e.dir.angle())
	_targets.clear()
	_times.clear()
