extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")

func begin(g,e,r,index:int):
	e.launch=g.glade.patches[index]
	e.lock=g.glade.patches[1-index]
	e.dir=e.launch.direction_to(e.lock)
	# The straight line between both patches runs through the starting point.
	e.mouse_turn=e.launch.lerp(e.lock,0.5)+e.dir.orthogonal()*r.bend
	e.mouse_turned=false
	e.mouse_state="approach"
	e.mouse_left=0.0
	e.mouse_blocked=false

func _wait(e,state,seconds):
	e.mouse_state=state
	e.mouse_left=seconds
	e.push=Vector2.ZERO

func update(g,e,r,dt,speed):
	if e.hp<=0: return
	match e.mouse_state:
		"pause","stumble":
			e.mouse_left=maxf(0,e.mouse_left-dt)
			if e.mouse_left<=0: e.mouse_state="run"
			return
		"hide":
			# A late shove can buy time without restarting the hide timer.
			if e.p.distance_squared_to(e.lock)>e.r*e.r:
				e.dir=e.p.direction_to(e.lock)
				e.p=e.p.move_toward(e.lock,speed*dt)
				return
			e.mouse_left=maxf(0,e.mouse_left-dt)
			if e.mouse_left<=0:
				e.mouse_state="escaped"
				e.hp=0
			return
	var approach=e.mouse_state=="approach"
	var goal=e.launch if approach else (e.lock if e.mouse_turned else e.mouse_turn)
	if e.p!=goal: e.dir=e.p.direction_to(goal)
	var next=e.p.move_toward(goal,speed*dt)
	# Check the full step so a fast mouse cannot skip a waiting hunter.
	# Running up from behind does not count as cutting off the route.
	if not approach and not e.mouse_blocked and (g.hero-e.p).dot(e.dir)>=0:
		var t=Contact.circle(e.p,next,g.hero,r.catch_radius)
		if t>=0:
			e.p=e.p.lerp(next,t)
			e.mouse_blocked=true
			_wait(e,"stumble",r.stumble)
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
