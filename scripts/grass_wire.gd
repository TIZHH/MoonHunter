extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/grass_wire.json"))
var active=false
var left=0.0
var rest=0.0
var source=-1
var form=-1
var a=Vector2.ZERO
var b=Vector2.ZERO
var hits=0
var counters=0
var charge_at=-INF
var charge_point=Vector2.ZERO
var _victims=[]

func begin(enabled:bool):
	active=enabled
	left=0.0
	rest=0.0
	source=-1
	form=-1
	a=Vector2.ZERO
	b=Vector2.ZERO
	hits=0
	counters=0
	charge_at=-INF
	charge_point=Vector2.ZERO
	_victims.clear()

func _locked(g) -> bool:
	return g.glade.wire_trip and g.glade.phase in ["lock","rush"]

func tick(g,dt):
	if not active: return
	rest=maxf(0.0,rest-dt)
	if left>0 and not _locked(g) and not g.night.snare.holds_wire(g):
		left=maxf(0.0,left-dt)
		if left<=0.000001: left=0.0
		elif form!=g.stag_links.form_for(g):
			# A newly drafted attack reshapes a live wire without adding time.
			_shape(g)
			g.fx("bolt",a,g.HUES[g.STAG],0.28,1,b)
			g.play_fx("zap")

func charge(g,i:int) -> bool:
	if not active or not g.glade.active or rest>0 or _locked(g): return false
	if i<0 or i>=g.glade.patches.size() or g.STAG not in g.pair: return false
	source=i
	var fresh=left<=0
	left=rules.duration
	if not fresh: return true
	_shape(g)
	var plant=g.glade.patches[i]
	g.fx("ring",plant,g.HUES[g.STAG],0.25,g.glade.rules.radius)
	g.fx("bolt",plant,g.HUES[g.STAG],0.24,1,g.glade.patches[1-i])
	g.play_fx("zap")
	return true

func _shape(g):
	# Only the discharge grows longer. The physical tripwire always
	# joins the same two plants, even after a shape change.
	form=g.stag_links.form_for(g)
	a=g.glade.patches[0]
	b=g.glade.patches[1]
	if form==g.growth.FOCUSED:
		var extra=a.direction_to(b)*rules.extension
		a=g.bound(a-extra)
		b=g.bound(b+extra)

# The ordinary grass circles are larger than both round ends of the wire.
# After the circles have missed, only the two straight sides can intercept.
func entry(g,origin,dir,reach,radius) -> float:
	if not active or left<=0: return -1.0
	var start=g.glade.patches[0]
	var finish=g.glade.patches[1]
	var axis=start.direction_to(finish)
	var side=(origin-start).cross(axis)
	var margin=rules.width+radius
	var distance=0.0
	if absf(side)>margin:
		var rate=dir.cross(axis)
		if absf(rate)<0.000001: return -1.0
		distance=(signf(side)*margin-side)/rate
		if distance<0 or distance>reach: return -1.0
	var along=(origin+dir*distance-start).dot(axis)
	return distance if along>=0 and along<=start.distance_to(finish) else -1.0

func ordinary_charger(g,e) -> bool:
	if e.k!=1 or e.hp<=0 or e.ice>0 or e.get("bound_until",0)>g.elapsed: return false
	if e.get("night_elite",false) or e.has("clash_pair") or e.has("species") or e.has("breed"): return false
	return e.charge>0 or (e.windup>0 and e.rays.is_empty())

func _available(g,e) -> bool:
	if not active or left<=0 or rest>0 or not g.night.active or not g.glade.active: return false
	return ordinary_charger(g,e) and not _locked(g) and not g.night.snare.holds_wire(g)

# Unlike a pounce, a charge does not trip on the plants themselves.
# Include the round ends but never the extended discharge of a focused wire.
func _crossing(g,e,finish:Vector2) -> float:
	var start=g.glade.patches[0]
	var end=g.glade.patches[1]
	return Contact.capsule(e.p,finish,(start+end)*0.5,(end-start)*0.5,rules.width+e.r)

func _hunter_first(g,e,finish:Vector2,at:float) -> bool:
	var hit=Contact.circle(e.p,finish,g.hero,e.r+g.PLAYER_RADIUS)
	return hit>=0 and (hit<=at or is_equal_approx(hit,at))

# Preview all imminent claims. During the actual enemy loop only later
# enemies still have their starting positions. Preserve spawn order on ties.
func _first(g,e,seconds:float,preview:bool) -> bool:
	var later=false
	for other in g.enemies:
		if is_same(other,e):
			later=true
			continue
		if not preview and (not later or other.charge<=0): continue
		if not ordinary_charger(g,other): continue
		var delay=maxf(0,other.windup)
		if delay>seconds: continue
		var travel=other.charge if other.charge>0 else g.charge_length(other.p,other.dir)
		var t=_crossing(g,other,other.p+other.dir*travel)
		if t<0: continue
		var arrival=delay+t*travel/g.CHARGE_SPEED
		# Comparing a full path with a short step can round the same
		# impact a fraction of a microsecond earlier.
		if is_equal_approx(arrival,seconds):
			if not later: return false
		elif arrival<seconds: return false
	return true

func charge_preview(g,e,check_hunter=true):
	if not _available(g,e): return null
	var travel=e.charge if e.charge>0 else g.charge_length(e.p,e.dir)
	if travel<=0: return null
	var finish=e.p+e.dir*travel
	var at=_crossing(g,e,finish)
	if at<0 or (check_hunter and _hunter_first(g,e,finish,at)): return null
	var seconds=maxf(0,e.windup)+at*travel/g.CHARGE_SPEED
	if seconds>=left or not _first(g,e,seconds,true): return null
	return e.p.lerp(finish,at)

func intercept(g,e,finish:Vector2) -> bool:
	if e.charge<=0 or not _available(g,e): return false
	var at=_crossing(g,e,finish)
	if at<0 or not _first(g,e,at*e.p.distance_to(finish)/g.CHARGE_SPEED,false): return false
	if g.elapsed>=e.get("contact_after",0) and _hunter_first(g,e,finish,at):
		g.hurt("冲锋",e.p-g.hero)
	charge_at=g.elapsed
	charge_point=e.p.lerp(finish,at)
	g.night.fire_charge.travel(g,e,charge_point,true)
	if e.has("fire_origin"): g.night.fire_charge.clear(e)
	e.p=charge_point
	e.charge=0.0
	e.windup=0.0
	e.push=Vector2.ZERO
	e.bound_until=g.elapsed+rules.charge_stun
	g.night.recap.record(g,"wire_charge")
	trip(g,e,rules.charge_stun)
	return true

func _collect(g,panther):
	_victims.clear()
	# Keep only four references. A branch can jump off the strand, but
	# enemies standing directly on the wire have first claim on its charge.
	var range_limit=rules.jump if form==g.growth.WIDE else rules.width
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or is_same(e,panther): continue
		if e.has("hare") or e.has("knot") or g.fixed_caster(e): continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		var distance=e.p.distance_squared_to(foot)
		if distance>(range_limit+e.r)**2: continue
		var slot=_victims.size()
		while slot>0:
			var point=_victims[slot-1].p
			var near=Geometry2D.get_closest_point_to_segment(point,a,b)
			if distance>=point.distance_squared_to(near): break
			slot-=1
		if slot>=rules.limit: continue
		if _victims.size()>=rules.limit: _victims.pop_back()
		_victims.insert(slot,e)

func trip(g,panther,stun=-1.0):
	if not active or left<=0: return
	left=0.0
	rest=rules.rest
	counters+=1
	hits=0
	var hue=g.HUES[g.STAG]
	var point=panther.p
	_collect(g,panther)
	g.fx("bolt",a,hue,0.32,1,b)
	g.fx("pulse",point,hue,0.26,48)
	g.burst(point,hue,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.05)
	# The panther's death may clear the glade during this call. The wire
	# has already been spent, and its discharge still reaches the bystanders.
	g.damage(panther,rules.damage,false,g.STAG)
	if panther.hp>0: panther.weak=maxf(panther.weak,stun if stun>=0 else g.glade.attack_rules.stun)
	for e in _victims:
		if e.hp<=0: continue
		hits+=1
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		if form==g.growth.WIDE and foot!=e.p: g.fx("bolt",foot,hue,0.22,1,e.p)
		g.burst(e.p,hue,4)
		g.damage(e,rules.shock,false,g.STAG)
	_victims.clear()
	var text="雷网截停" if hits==0 else "雷网截停 · 连击 %d 敌"%hits
	g.fx("note",point+Vector2.UP*36,hue,0.65,0,Vector2.ZERO,0,0,text)
