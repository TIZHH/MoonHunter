extends RefCounted

# A hammer is spent by the normal windup / pattern progression in combat.gd.
# Only the result of the latest strike is needed by the HUD and practice room.
var landed=-INF
var scattered=false
var caught=false

func reset():
	landed=-INF
	scattered=false
	caught=false

func enabled(g,guard):
	return (g.night.active or guard.get("practice_hammer",false)) and guard.k==3 and guard.get("night_elite",false) and guard.pattern==0 and guard.hp>0

func can_raise(g):
	if not g.night.active: return true
	if g.night.creatures.reaver.dangerous(): return false
	if g.night.king.hold_warnings() or g.night.director.king_lead(g): return false
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	for e in g.enemies:
		if e.hp>0 and e.has("species") and e.species!="lantern" and (e.windup>0 or e.charge>0): return false
	# Leave the panther on its absolute clock. Only delay a hammer that has
	# not locked on yet, never interrupt an existing countdown.
	return g.night.director.next_panther-g.elapsed>g.SLAM_WINDUP+g.night.director.rules.hammer.warning_gap

func ordinary_runner(e):
	if e.k!=0 or e.has("species") or e.hp<=0 or e.windup>0 or e.charge>0: return false
	return not (e.get("night_elite",false) or e.has("panther") or e.has("retired_panther"))

func in_blast(g,point,e):
	return ordinary_runner(e) and e.p.distance_squared_to(point)<=g.SLAM_RADIUS*g.SLAM_RADIUS

# Lock only the ground. A shield can leave the circle or crack from a
# different counter between the preview and the first hammer landing.
func can_break(g,guard,e) -> bool:
	if not g.night.active or not g.night.creatures._armored(g,e): return false
	if not guard.has("slam") or not enabled(g,guard) or guard.get("practice_hammer",false): return false
	return e.p.distance_squared_to(guard.slam)<=g.SLAM_RADIUS*g.SLAM_RADIUS

# Prefer a radial push. At a wall or when the hunter just dodged into the
# path of the push, fan out to the nearest clear side instead.
const ANGLES=[0.0,PI/4,-PI/4,PI/2,-PI/2]
func direction(g,guard,e):
	var radial=guard.slam.direction_to(e.p)
	if radial==Vector2.ZERO: radial=guard.dir if guard.dir!=Vector2.ZERO else Vector2.RIGHT
	var r=g.night.director.rules.hammer
	var length=r.push
	var clearance=e.r+g.PLAYER_RADIUS+r.clearance
	var result=radial
	var best=-INF
	for angle in ANGLES:
		var axis=radial.rotated(angle)
		var end=g.bound(e.p+axis*length)
		if end.is_equal_approx(e.p): continue
		var score=end.distance_squared_to(e.p)
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,e.p,end)
		if foot.distance_squared_to(g.hero)<clearance**2 and (end-e.p).dot(g.hero-e.p)>0:
			score-=length*length
		if score>best:
			best=score
			result=axis
		if best>=length*length-0.1: break
	return result

func strike(g,guard):
	var r=g.night.director.rules.hammer
	g.night.crossfire.strike(g,guard)
	landed=g.elapsed
	caught=g.in_slam(guard.slam) and g.invul<=0
	scattered=false
	for e in g.enemies:
		if in_blast(g,guard.slam,e):
			e.push=direction(g,guard,e)*r.push
			scattered=true
		elif can_break(g,guard,e):
			g.night.creatures._break_shell(g,e,"hammer_shell")
	if not scattered: return
	g.fx("hammer_wave",guard.slam,g.GOLD,r.life,g.SLAM_RADIUS,Vector2.ZERO,guard.dir.angle())
	# A simultaneous shell break already played this sound.
	if g.night.creatures.shell_at!=g.elapsed: g.play_fx("crack")
	if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
