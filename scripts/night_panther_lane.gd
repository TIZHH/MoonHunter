extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
const ANGLES=[0.0,PI,PI/4,-PI/4,3*PI/4,-3*PI/4,PI/2,-PI/2]

var count=0
var last_at=-INF
var _struck=[]
var _targets=[]
var _times=[]

func reset():
	count=0
	last_at=-INF
	_struck.clear()
	_targets.clear()
	_times.clear()

func _already_hit(e):
	for other in _struck:
		if is_same(e,other): return true
	return false

# The full warning and the current movement step share one bounded list.
# Reject centres beyond the locked stop, even within a paw's reach of grass.
func _trace(g,f,old,next):
	_targets.clear()
	_times.clear()
	if not g.night.active or f.foe==null or f.foe.hp<=0 or not f.foe.get("panther",false) or f.foe.has("king"): return
	var left=int(f.rules.lane.targets)-count
	if left<=0 or old==next or f.origin==f.end: return
	var axis=f.end-f.origin
	for e in g.enemies:
		if not g.night.hammer.ordinary_runner(e) or _already_hit(e): continue
		if (e.p-old).dot(axis)<0 or (e.p-f.end).dot(axis)>0: continue
		var at=Contact.circle(old,next,e.p,f.foe.r+e.r)
		if at<0: continue
		var i=_times.size()
		while i>0 and _times[i-1]>at: i-=1
		if i>=left: continue
		if _times.size()>=left:
			_times.pop_back()
			_targets.pop_back()
		_times.insert(i,at)
		_targets.insert(i,e)

func preview(g,f):
	if f.phase in ["lock","rush"]:
		_trace(g,f,f.origin if f.phase=="lock" else f.p,f.end)
	else:
		_targets.clear()
	return _targets

# Fan the two runners to opposite sides. If a wall or the hunter blocks a
# push, try the other side, then diagonals and finally the wall tangent.
func _shift(g,f,e,previous):
	var r=f.rules.lane
	var side=f.origin.direction_to(f.end).orthogonal()
	if previous!=Vector2.ZERO:
		if previous.dot(side)>0: side=-side
	elif (e.p-f.origin).dot(side)<0: side=-side
	var clearance=e.r+g.PLAYER_RADIUS+r.clearance
	var best=-INF
	var result=Vector2.ZERO
	for angle in ANGLES:
		var axis=side.rotated(angle)
		var end=g.bound(e.p+axis*r.push)
		var shift=end-e.p
		if shift.is_zero_approx(): continue
		var score=absf(shift.dot(side))
		if shift.dot(g.hero-e.p)>0:
			var foot=Geometry2D.get_closest_point_to_segment(g.hero,e.p,end)
			if foot.distance_squared_to(g.hero)<clearance*clearance:
				score-=r.push+clearance-foot.distance_to(g.hero)
		if score>best:
			best=score
			result=shift
		if best>=r.push-0.1: break
	return result

func _push(g,f,e):
	var previous=Vector2.ZERO
	if not _struck.is_empty():
		previous=_struck.back().lane_dir
	elif not _targets.is_empty() and not is_same(e,_targets.front()):
		previous=_shift(g,f,_targets.front(),Vector2.ZERO)
	return _shift(g,f,e,previous)

func direction(g,f,e):
	return _push(g,f,e).normalized()

func cross(g,f,old:Vector2,next:Vector2):
	_trace(g,f,old,next)
	if _targets.is_empty(): return 0
	var r=f.rules.lane
	var first=count==0
	for e in _targets:
		e.push=_push(g,f,e)
		e.lane_dir=e.push.normalized()
		e.lane_until=g.elapsed+r.trail
		# The existing push decays over several steps. Suspend pursuit and
		# contact during that slide without clearing burn or frost.
		e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+r.stagger)
		_struck.append(e)
		count+=1
	last_at=g.elapsed
	if first:
		g.play_fx("crack")
		if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
	return _targets.size()
