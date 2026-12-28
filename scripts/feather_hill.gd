extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/feather_hill.json"))
var active=false
var index=0
var phase="idle"
var duration=0.0
var left=0.0
var progress=0.0
var foe=null
var start=Vector2.ZERO
var goal=Vector2.ZERO
var p=Vector2.ZERO
var dir=Vector2.LEFT
var spots:Array[Vector2]=[]
var heads:Array[Vector2]=[]
var spent:Array[bool]=[]
var taken:Array[bool]=[]
var launched:Array[bool]=[]
var hits=0
var hit=false
var _next=0
var _previous=Vector2.ZERO
var _triggering=false

func _enter(state):
	phase=state
	duration=0.0 if state=="idle" else rules[state]
	left=duration
	progress=0.0

func _retire():
	if foe!=null:
		foe.erase("plume_hawk")
		if foe.hp>0: foe.hp=0
		foe=null
	spots.clear()
	heads.clear()
	spent.clear()
	taken.clear()
	launched.clear()
	_next=0
	_enter("idle")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	start=Vector2.ZERO
	goal=Vector2.ZERO
	p=Vector2.ZERO
	dir=Vector2.LEFT
	_previous=Vector2.ZERO
	hits=0
	hit=false

func _warn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var down=index%2==1
	dir=Vector2.LEFT if g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and down) else Vector2.RIGHT
	var axis=Vector2.DOWN if down else Vector2.UP
	var half=rules.spacing+rules.lead
	var room=g.FIELD.grow(-rules.foe_radius)
	var middle=g.hero-dir*rules.offset
	middle.y=clampf(middle.y,room.position.y+half,room.end.y-half)
	start=middle-axis*half
	goal=middle+axis*half
	p=start
	for i in 3:
		spots.append(middle+axis*(i-1)*rules.spacing)
		heads.append(spots[i])
		taken.append(false)
		launched.append(false)
		spent.append(false)
	hits=0
	hit=false
	var state=g.encounter_rng.state
	foe=g.spawn(3,start)
	g.encounter_rng.state=state
	foe.plume_hawk=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.foe_radius)
	foe.dir=axis
	_enter("warn")
	g.fx("ring",p,g.GOLD,0.3,foe.r+15)
	g.play_fx("warning")
	g.pluck.begin(g)

func claim(i:int) -> bool:
	if phase!="warn" or foe==null or foe.hp<=0: return false
	if i<0 or i>=taken.size() or taken[i]: return false
	taken[i]=true
	return true

func endpoint(g,i:int) -> Vector2:
	return g.bound(spots[i]+dir*rules.reach)

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	# The counter may still need the feather's coordinates for its impact FX.
	if not _triggering: _retire()

func _launch(g):
	var i=_next
	_next+=1
	launched[i]=true
	p=spots[i]
	foe.p=p
	if taken[i]:
		spent[i]=true
		_triggering=true
		g.pluck.trigger(g,i)
		_triggering=false
		if foe!=null and foe.hp<=0: _retire()
	else:
		g.fx("ring",p,g.RED,0.16,rules.radius+6)
		g.play_fx("arrow")

func _flight(g,dt,at:Vector2):
	for i in _next:
		if spent[i]: continue
		var old=heads[i]
		var end=endpoint(g,i)
		heads[i]=old.move_toward(end,rules.speed*dt)
		# Only test the fraction of this frame during which the feather flies.
		var t=minf(1.0,old.distance_to(end)/(rules.speed*dt))
		var a=_previous-old
		var b=_previous.lerp(at,t)-heads[i]
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if foot.length_squared()<=(rules.radius+g.PLAYER_RADIUS)**2:
			spent[i]=true
			if not hit and g.dash<=0 and g.invul<=0:
				hit=true
				hits=1
				g.hurt(rules.source,-foot)
		elif heads[i]==end: spent[i]=true

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _retire()
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		_previous=g.hero
		return
	foe.push=Vector2.ZERO
	foe.p=p
	# Split at the exact sweep crossings. A newly launched feather cannot
	# travel during time that preceded pickup, even in a long frame.
	while dt>0.000001 and phase!="idle":
		var span=minf(dt,left)
		var pickup=false
		if phase=="sweep" and _next<spots.size():
			var due=duration*(rules.lead+_next*rules.spacing)/start.distance_to(goal)
			var wait=maxf(0.0,due-(duration-left))
			if wait<=span+0.000001:
				span=minf(span,wait)
				pickup=true
		var at=_previous.lerp(g.hero,span/dt)
		left-=span
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		if span>0 and _next>0: _flight(g,span,at)
		if phase=="sweep":
			p=goal if left<=0 else start.lerp(goal,progress)
			foe.p=p
			if pickup: _launch(g)
		_previous=at
		dt-=span
		if left>0: continue
		match phase:
			"warn": _enter("sweep")
			"sweep": _enter("rest")
			"rest": _retire()
