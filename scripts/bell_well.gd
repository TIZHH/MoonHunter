extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_well.json"))
var active=false
var phase="idle"
var index=0
var p=Vector2.ZERO
var source=Vector2.ZERO
var dir=Vector2.DOWN
var rays:Array[Vector2]=[]
var foe=null
var progress=0.0
var duration=0.0
var left=0.0
var lured=false
var hits=0
var stored=0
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

func _report(message):
	notice=message
	notice_left=rules.notice

func fade(dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""

func _own(b) -> bool:
	return index>0 and b.mask==-1 and b.get("well_event",-1)==index

func _clean(g):
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if _own(b):
			b.t=0
			g.shots.remove_at(i)

func clear(g):
	_clean(g)
	_enter("idle",0.0,"")
	foe=null
	p=Vector2.ZERO
	source=Vector2.ZERO
	dir=Vector2.DOWN
	rays.clear()
	lured=false
	hits=0
	stored=0
	captured=0
	notice=""
	notice_left=0.0

func _focus(g) -> Vector2:
	var distance=foe.p.distance_to(p)
	if distance>=rules.min_range and distance<=rules.max_range: return foe.p
	# A nearby keeper projects a focus outside the well. Rotate the source
	# at the wall instead of shortening the flight into an instant catch.
	var axis=p.direction_to(foe.p) if distance>0 else Vector2.UP
	for i in 24:
		var angle=ceili(i*0.5)*(1 if i%2 else -1)*PI/12.0
		var at=p+axis.rotated(angle)*rules.focus_distance
		if g.FIELD.has_point(at): return at
	return g.CENTER

func _aim(g,target):
	var bait=g.live_decoy()
	lured=bait!=null
	p=g.bound(bait.p if lured else target)
	source=_focus(g)
	dir=source.direction_to(p)
	rays.clear()
	# Lateral offsets at the plane through the well keep the middle three
	# rays inside the capture disk independent of boss distance.
	for offset in rules.offsets:
		var facing=source.direction_to(p+dir.orthogonal()*offset)
		rays.append(source+facing*rules.speed*rules.rain)

func begin(g,target:Vector2) -> float:
	clear(g)
	if g.boss==null or g.boss.hp<=0: return 0.0
	index+=1
	foe=g.boss
	_enter("track",rules.track,"井心正在追踪 · 锁定后走到井后")
	_aim(g,target)
	g.play_fx("raise")
	return rules.track+rules.lock+rules.rain+rules.open

func _rain(g):
	_enter("rain",rules.rain,"井心收弹 · 避开两侧飞星")
	if g.hero.distance_squared_to(p)<=rules.core*rules.core and g.dash<=0 and g.invul<=0:
		hits=1
		g.hurt(rules.source,-dir)
	for tip in rays:
		g.projectile(source,source.direction_to(tip)*rules.speed)
		g.shots.back().well_event=index
		var nearest=Geometry2D.get_closest_point_to_segment(p,source,tip)
		g.shots.back().well_flank=nearest.distance_to(p)>rules.radius
	g.fx("ring",p,g.RED,0.19,rules.core)
	g.fx("ring",source,g.GOLD,0.24,36)
	g.play_fx("arrow")

func _live(b) -> bool:
	return phase=="rain" and captured<rules.capacity and b.t>0 and _own(b)

func _store(g,b,contact):
	b.t=0
	captured+=1
	stored+=1
	g.fx("ember",contact,g.MINT,0.19,0,p)
	g.fx("ring",contact,g.MINT,0.15,18)

func block(g,b,old:Vector2) -> bool:
	if not _live(b): return false
	var at=old if old==b.p else Geometry2D.get_closest_point_to_segment(p,old,b.p)
	if at.distance_squared_to(p)>rules.radius*rules.radius: return false
	_store(g,b,at)
	g.play_fx("pluck")
	return true

func _near(g) -> bool:
	return phase=="rain" and g.hero.distance_squared_to(p)<=rules.reach*rules.reach

func can_gather(g) -> bool:
	if not _near(g): return false
	for b in g.shots:
		if _live(b) and b.get("well_flank",false) and b.p.distance_squared_to(p)<=rules.gather*rules.gather: return true
	return false

func gather(g) -> int:
	if not _near(g): return 0
	var before=captured
	# Unlike a block during update_shots, a gather happens before the
	# projectile loop. Remove spent rounds now so they cannot linger in view.
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if _live(b) and b.p.distance_squared_to(p)<=rules.gather*rules.gather:
			_store(g,b,b.p)
			g.shots.remove_at(i)
	var count=captured-before
	if count>0:
		_report("聚风收星 × %d"%count)
		g.fx("pull",p,g.MINT,0.28,rules.gather,p)
		g.play_fx("parry")
	return count

func _finish(g) -> bool:
	stored=0
	if not g.return_stars.flights.is_empty():
		if phase!="resolve": _enter("resolve",0.0,"回星反击")
		return false
	foe=null
	_enter("idle",0.0,"")
	return true

func tick(g,dt) -> bool:
	if not active: return true
	if foe==null or foe.hp<=0 or not is_same(foe,g.boss):
		clear(g)
		return true
	fade(dt)
	if phase=="resolve" or (phase=="open" and stored<=0): return _finish(g)
	if phase=="track": _aim(g,g.hero)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return false
	match phase:
		"track":
			_enter("lock",rules.lock,"离开红心 · 躲在井后收弹")
			g.play_fx("warning")
		"lock": _rain(g)
		"rain":
			_clean(g)
			if stored<=0:
				_report("井中无星")
				return _finish(g)
			_enter("open",rules.open,"手瞄井心 · 反投飞星")
			g.fx("ring",p,g.MINT,0.23,rules.radius)
			g.play_fx("ready")
		"open": return _finish(g)
	return false
