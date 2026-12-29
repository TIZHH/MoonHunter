extends RefCounted

var caster=null
var answered_at=-INF
var relayed=false

func reset():
	caster=null
	answered_at=-INF
	relayed=false

func cancel(e):
	if is_same(caster,e): caster=null
	e.erase("chime_charge")

func defer_choices(g):
	return caster!=null or g.elapsed-answered_at<g.night.creatures.by_id.oracle.breath

func progress(e):
	return e.get("chime_charge",0.0)

# Only an active night tower can keep watch while the hunter leaves.
# Look it up at the point of use so expiring or replacing a tower is safe.
func tower(g,e):
	var inner=g.night.creatures.by_id.oracle.inner
	for z in g.zones:
		if z.k=="post" and z.get("night_tower",false) and z.t>0 and z.p.distance_squared_to(e.lock)<inner*inner:
			return z
	return null

func watch(g,e,r,dt):
	# Charge belongs to the ground. A handoff is valid with no empty frame.
	if g.hero.distance_squared_to(e.lock)>=r.inner*r.inner and tower(g,e)==null:
		e.erase("chime_charge")
		return
	var next=progress(e)+dt/r.guard_time
	e.chime_charge=1.0 if next>=1.0-0.000001 else next

func strike(g,e,r):
	var ready=progress(e)>=1.0
	cancel(e)
	if not ready or e.hp<=0: return
	var post=tower(g,e)
	var owner=g.STAG if post!=null else g.current()
	var origin=post.p if post!=null else e.lock
	answered_at=g.elapsed
	relayed=post!=null
	e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+r.stagger)
	g.night.recap.record(g,"chime")
	g.fx("chime_return",origin,g.MINT if post!=null else g.GOLD,r.trail,r.inner,e.p)
	g.play_fx("bell")
	if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
	# Indirect damage on the original caster. Do not fire a new tower shot.
	g.damage(e,r.return_damage*g.power,false,owner)
