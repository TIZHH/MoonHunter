extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")

func begin(g,e,r,index:int):
	e.mouse_goal=1-index
	e.launch=g.glade.patches[index]
	e.lock=g.glade.patches[e.mouse_goal]
	e.dir=e.launch.direction_to(e.lock)
	# The straight line between both patches runs through the starting point.
	e.mouse_turn=e.launch.lerp(e.lock,0.5)+e.dir.orthogonal()*r.bend
	e.mouse_turned=false
	e.mouse_state="approach"
	e.mouse_left=0.0
	e.mouse_blocked=false
	e.mouse_returned=false
	var interval=g.night.rules.interval
	e.mouse_deadline=(floori(g.elapsed/interval)+1)*interval-r.return_margin

func available(g,e):
	if e==null or e.hp<=0 or e.get("species","")!="mouse": return false
	if e.mouse_returned or e.mouse_state=="escaped" or g.elapsed>=e.mouse_deadline: return false
	var field=g.glade
	if not g.night.active or not field.active or field.patches[e.mouse_goal]!=e.lock: return false
	if field.phase in ["lock","rush"] and field.patch_index==e.mouse_goal: return false
	return not g.night.snare.holds_patch(g,e.mouse_goal)

func sealed(g,e):
	if not available(g,e): return false
	for z in g.zones:
		if z.k=="wall" and z.t>0 and z.get("mouse_wall",false) and g.grass.overlaps(g,e.lock,z.p,z.axis):
			return true
	return false

# A wall is checked at the actual grass edge, not the expanded frost rim.
# Recheck inside the hide animation so a last-moment wall can still work.
func _seal_entry(g,e,next:Vector2):
	if not e.mouse_turned or e.mouse_returned: return -1.0
	var t=Contact.circle(e.p,next,e.lock,g.glade.rules.radius)
	return t if t>=0 and sealed(g,e) else -1.0

func _return(e,next:Vector2,t:float):
	e.p=e.p.lerp(next,t)
	e.mouse_returned=true
	e.mouse_goal=1-e.mouse_goal
	e.mouse_turned=false
	var old=e.launch
	e.launch=e.lock
	e.lock=old
	e.dir=e.p.direction_to(e.mouse_turn)
	e.mouse_state="run"
	e.mouse_left=0.0

func _escape(e):
	e.mouse_state="escaped"
	e.hp=0

func _wait(e,state,seconds):
	e.mouse_state=state
	e.mouse_left=seconds
	e.push=Vector2.ZERO

func update(g,e,r,dt,speed):
	if e.hp<=0: return
	if e.mouse_returned and g.elapsed>=e.mouse_deadline:
		_escape(e)
		return
	match e.mouse_state:
		"pause","stumble":
			e.mouse_left=maxf(0,e.mouse_left-dt)
			if e.mouse_left<=0: e.mouse_state="run"
			return
		"hide":
			var step=e.p.move_toward(e.lock,speed*dt)
			var contact=_seal_entry(g,e,step)
			if contact>=0:
				_return(e,step,contact)
				return
			# A late shove can buy time without restarting the hide timer.
			if e.p.distance_squared_to(e.lock)>e.r*e.r:
				e.dir=e.p.direction_to(e.lock)
				e.p=step
				return
			e.mouse_left=maxf(0,e.mouse_left-dt)
			if e.mouse_left<=0: _escape(e)
			return
	var approach=e.mouse_state=="approach"
	var goal=e.launch if approach else (e.lock if e.mouse_turned else e.mouse_turn)
	if e.p!=goal: e.dir=e.p.direction_to(goal)
	var next=e.p.move_toward(goal,speed*dt)
	var wall=_seal_entry(g,e,next)
	# Check the full step so a fast mouse cannot skip a waiting hunter.
	# Running up from behind does not count as cutting off the route.
	if not approach and not e.mouse_blocked and (g.hero-e.p).dot(e.dir)>=0:
		var t=Contact.circle(e.p,next,g.hero,r.catch_radius)
		if t>=0 and (wall<0 or t<=wall):
			e.p=e.p.lerp(next,t)
			e.mouse_blocked=true
			_wait(e,"stumble",r.stumble)
			return
	if wall>=0:
		_return(e,next,wall)
		return
	e.p=next
	if e.p!=goal: return
	if approach:
		e.dir=e.p.direction_to(e.mouse_turn)
		_wait(e,"pause",r.pause)
	elif not e.mouse_turned:
		e.mouse_turned=true
		e.dir=e.p.direction_to(e.lock)
	else: _wait(e,"hide",r.hide)
