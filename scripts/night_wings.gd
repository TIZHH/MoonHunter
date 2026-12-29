extends RefCounted

# A single staggered pair per night. Never bind a normal moth, even if
# it arrives just after the player killed one of the two shooters.
var first=null
var second=null
var expires=-INF
var clear_at=-INF
var returned=-INF

func reset():
	first=null
	second=null
	expires=-INF
	clear_at=-INF
	returned=-INF

func begin(g,left,right):
	reset()
	first=left
	second=right
	first.wing_order=1
	second.wing_order=2
	expires=g.elapsed+g.night.creatures.by_id.moth.window

func release(e):
	if is_same(first,e): first=null
	if is_same(second,e): second=null
	e.erase("wing_order")

func busy(g):
	if not g.night.active: return false
	if g.elapsed<clear_at: return true
	# Timing out can release a waiting moth, never an existing red lane.
	if first!=null and (g.elapsed<expires or first.windup>0): return true
	return second!=null and (g.elapsed<expires or second.windup>0)

func waiting(g,e):
	# If the hunter ran out of range, leave the survivor on its usual AI.
	if g.elapsed>=expires:
		release(e)
		return false
	return g.elapsed<clear_at or (is_same(second,e) and first!=null)

func aim(g,e,r):
	if e.wing_order!=2: return
	# One lane now passes straight through the locked point. Turn the gap
	# towards open floor so that a hunter near a wall can still sidestep.
	var across=e.dir.rotated(r.angle)
	var other=e.dir.rotated(-r.angle)
	e.dir=across if across.dot(g.CENTER-e.lock)>=other.dot(g.CENTER-e.lock) else other

func fired(g,e,r):
	# Wait for both actual pellets to pass the lock before suggesting a
	# sidestep. At long range the first pellet can still occupy the gap.
	var projection=cos(r.angle*(2 if e.wing_order==2 else 1))
	var flight=(e.launch.distance_to(e.lock)+r.clearance)/(r.shot_speed*projection)
	clear_at=g.elapsed+flight
	release(e)

func reflect(g,b,amount):
	var source=b.wing_source
	if source.hp<=0: return false
	var r=g.night.creatures.by_id.moth
	g.fx("rebound",b.p,g.GOLD,r.flash,0,source.p)
	returned=g.elapsed
	g.night.recap.record(g,"wing_return")
	g.damage(source,amount*r.reflect,false,g.FOX,b.p)
	return true
