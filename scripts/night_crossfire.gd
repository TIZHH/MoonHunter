extends RefCounted

# One ordinary archer reserves one arrow for the escort. The hammer can only
# break that arrow while it is being aimed, never a projectile already fired.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_crossfire.json"))
var archer=null
var last_return=-INF
var stopped_heal=false

func reset():
	archer=null
	last_return=-INF
	stopped_heal=false

func assign(g,e,guard):
	e.volley_guard=guard
	e.wait_until=g.elapsed+rules.wait

func release(e):
	if is_same(archer,e): archer=null
	e.erase("volley_guard")
	e.erase("wait_until")

func waiting(g,e):
	var guard=e.volley_guard
	if g.elapsed<e.wait_until and g.night.hammer.enabled(g,guard) and guard.windup<=0:
		return true
	release(e)
	return false

func aim(g,guard,target,lured):
	if not guard.get("volley_guard",false) or archer!=null: return false
	# Leave space for the full warning before the next scripted ambush.
	if g.night.director.next_panther-g.elapsed<rules.aim_time+g.night.director.rules.hammer.warning_gap: return false
	for e in g.enemies:
		if e.k!=2 or e.hp<=0 or not is_same(e.get("volley_guard"),guard): continue
		if e.windup>0 or e.get("bound_until",0)>g.elapsed or e.ice>0 or e.p.distance_to(target)>rules.line: break
		if not waiting(g,e): break
		archer=e
		g.start_warning(e,e.p.direction_to(target),lured,target)
		e.windup=rules.aim_time
		guard.cd=rules.lead
		g.play_fx("raise")
		return true
	return false

func endpoint(_g,e):
	return e.p+e.dir*rules.line

func _intercept(g,e,guard):
	var foot=Geometry2D.get_closest_point_to_segment(guard.slam,e.p,endpoint(g,e))
	if foot.distance_squared_to(guard.slam)<=g.SLAM_RADIUS**2: return foot
	return null

func crossing(g,e):
	if not is_same(e,archer) or e==null or e.hp<=0 or e.windup<=0: return null
	var guard=e.volley_guard
	if not g.night.hammer.enabled(g,guard) or guard.windup<=0 or guard.windup>=e.windup: return null
	return _intercept(g,e,guard)

func strike(g,guard):
	var e=archer
	if e==null or e.hp<=0 or e.windup<=0 or not is_same(e.volley_guard,guard): return
	var point=_intercept(g,e,guard)
	if point==null: return
	# Consume the arrow before damage. No new projectile, crit or support hit.
	g.interrupt_attack(e,g.GOLD)
	e.cd=rules.silence
	g.fx("rebound",point,g.GOLD,rules.life,0,e.p)
	last_return=g.elapsed
	stopped_heal=false
	for lamp in g.enemies:
		if lamp.hp<=0 or lamp.get("species","")!="lantern": continue
		if lamp.p.distance_squared_to(e.p)>rules.silence_radius**2: continue
		g.night.creatures.interrupt(g,lamp,g.GOLD)
		lamp.cd=maxf(lamp.cd,rules.silence)
		g.fx("sever",e.p,g.GOLD,rules.life,4,lamp.p)
		stopped_heal=true
		break
	g.damage(e,rules.damage*g.power,false,g.current(),point)
	g.play_fx("split")
