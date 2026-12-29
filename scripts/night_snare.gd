extends RefCounted

# Only one jumping attacker can warn at a time. The landing is independent
# of the glade's charge controller and never takes ownership of its foe.
const MISS=-1
const WIRE=-2
var spider=null
var owner=-1
var caught_at=-INF

func reset():
	spider=null
	owner=-1
	caught_at=-INF

func begin(g,e):
	if not g.uses_night_web() or not g.glade.active: return
	spider=e
	var lure=g.live_decoy() if e.lured else null
	owner=lure.get("mask",g.current()) if lure!=null else g.current()

func cancel(e):
	if is_same(spider,e):
		spider=null
		owner=-1

func _site(g,include_reserved=false):
	if spider==null or spider.hp<=0 or not g.uses_night_web() or not g.glade.active: return MISS
	var field=g.glade
	var reserved=not include_reserved and field.phase in ["lock","rush"]
	# Only the centre of the landing counts. The warning radius describes
	# damage to the hunter, not a sweep through every plant on the way.
	for i in field.patches.size():
		var radius=field.rules.frost_radius if g.grass.frost[i]>0 else field.rules.radius
		if spider.lock.distance_squared_to(field.patches[i])>radius*radius: continue
		return MISS if reserved and field.patch_index==i else i
	var wire=g.grass_wire
	if not wire.active or wire.left<=0 or (reserved and field.wire_trip): return MISS
	var foot=Geometry2D.get_closest_point_to_segment(spider.lock,field.patches[0],field.patches[1])
	return WIRE if spider.lock.distance_squared_to(foot)<=wire.rules.width**2 else MISS

func holds_patch(g,i):
	return spider!=null and _site(g)==i

func holds_wire(g):
	return spider!=null and _site(g)==WIRE

func kind(g,e):
	if e==null or not is_same(e,spider): return ""
	var site=_site(g)
	if site==MISS: return ""
	if site==WIRE: return "wire"
	if g.grass.frost[site]>0: return "both" if g.grass.left[site]>0 else "ice"
	return "fire" if g.grass.left[site]>0 else "grass"

func land(g,e,r):
	if not is_same(e,spider): return false
	var site=_site(g)
	var credit=owner
	# A reserved plant or wire still occupies the ground, even though
	# the spider cannot consume it. Only a clean miss leaves silk.
	if site==MISS and g.hero.distance_squared_to(e.lock)>r.radius*r.radius and _site(g,true)==MISS:
		g.night.web.spin(g,e.lock)
	cancel(e)
	if site==MISS: return false
	# Release before applying a potentially lethal trap or its area effects.
	# Nothing below can change a pounce marker or start a second landing.
	caught_at=g.elapsed
	e.snared_until=g.elapsed+r.stun
	e.bound_until=maxf(e.get("bound_until",0),e.snared_until)
	e.push=Vector2.ZERO
	g.night.recap.record(g,"spider")
	g.fx("web_catch",e.lock,g.HUES[g.STAG] if site==WIRE else g.MINT,0.42,r.radius)
	if site==WIRE:
		g.grass_wire.trip(g,e,r.stun)
	else:
		g.play_fx("crack")
		if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
		g.damage(e,r.trip_damage,false,credit)
		g.trip_glade(e,site)
		if e.hp>0: e.weak=maxf(e.weak,r.stun)
	return true

func defer_choices(g):
	return spider!=null or g.elapsed-caught_at<g.night.creatures.by_id.spider.breath
