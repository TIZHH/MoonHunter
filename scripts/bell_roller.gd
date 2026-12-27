extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_roller.json"))
var armed=false
var broken=false
var core=Vector2.ZERO
var guide=Vector2.ZERO
var owner=-1
var notice=""
var notice_left=0.0
var _keeper=null

func clear():
	armed=false
	broken=false
	core=Vector2.ZERO
	guide=Vector2.ZERO
	owner=-1
	notice=""
	notice_left=0.0
	_keeper=null

func fade(dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""

func _bank_point(g,room:Rect2) -> Vector2:
	var f=g.roller
	var best=-INF
	var point=Vector2.ZERO
	# Reflect the core across each wall. A straight shot to its image
	# meets that wall at the exact angle required to cross the real core.
	for axis in 2:
		var across=1-axis
		for edge in [room.position[axis],room.end[axis]]:
			var mirrored=core
			mirrored[axis]=2.0*edge-core[axis]
			var t=(edge-f.p[axis])/(mirrored[axis]-f.p[axis])
			if t<=0.0 or t>=1.0: continue
			var at=f.p.lerp(mirrored,t)
			at[axis]=edge
			# Reject glancing launches that rock_bank folds back inward.
			if f.p.direction_to(at).dot(f.dir)>-0.05: continue
			var margin=minf(at[across]-room.position[across],room.end[across]-at[across])
			if margin<=0.1: continue
			# Prefer a visibly separate return leg over a shot straight
			# through the core and back. Keep the pointer clear of corners.
			var gap=core.distance_to(Geometry2D.get_closest_point_to_segment(core,f.p,at))
			var score=minf(gap,rules.separation)+minf(margin,rules.inset)
			if score>best:
				best=score
				point=at
	return point

func arm(g):
	clear()
	if g.boss==null or g.boss.hp<=0: return
	_keeper=g.boss
	var f=g.roller
	var room=f.arena(g)
	var inside=room.grow(-rules.inset)
	core=_keeper.p.clamp(inside.position,inside.end)
	if core.distance_to(f.p)<rules.separation:
		# Move only along the impact normal, retaining the keeper's
		# transverse coordinate and the full clearance from the launch.
		var axis=1 if f.dir.y!=0 else 0
		core[axis]=f.p[axis]-f.dir[axis]*rules.separation
		core=core.clamp(inside.position,inside.end)
	guide=_bank_point(g,room)
	armed=true
	g.fx("ring",core,g.GOLD,0.27,rules.radius+13)
	g.play_fx("ready")

func _ready_for_hit(g) -> bool:
	return armed and not broken and _keeper!=null and is_same(g.boss,_keeper) and _keeper.hp>0

func _touch(a:Vector2,b:Vector2,radius:float) -> bool:
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(core,a,b)
	return foot.distance_squared_to(core)<=(rules.radius+radius)**2

func preview(g) -> bool:
	return breaking_bounce(g)>0

func breaking_bounce(g) -> int:
	if not _ready_for_hit(g): return 0
	var path=g.bank.preview(g)
	var width=g.bank.width(g)
	# The in-flight path starts at the moving rock. Its first remaining
	# leg already counts when the preceding bounce is behind the player.
	var first=1 if g.roller.phase=="return" and g.bank.bounces>0 else 2
	for i in range(first,path.size()):
		if _touch(path[i-1],path[i],width): return i-1+g.bank.bounces
	return 0

func sweep(g,a:Vector2,b:Vector2,bounces:int,mask:int,power:float,radius:float) -> bool:
	if bounces<=0 or not _ready_for_hit(g) or not _touch(a,b,radius): return false
	if mask<0 or mask>=g.MASKS.size() or power<=0: return false
	# Commit before damage: a lethal return can close the encounter, and
	# a focused weapon may cross the same core again on a third leg.
	armed=false
	broken=true
	owner=mask
	var boss=_keeper
	_keeper=null
	var before=boss.hp
	g.damage(boss,rules.damage*power,false,mask)
	if boss.hp>0: boss.weak=maxf(boss.weak,rules.weak)
	var amount=roundi(before-maxf(0.0,boss.hp))
	notice=g.MASKS[mask]+"破岩 −%d · "%amount+("守钟者易伤" if boss.hp>0 else "击倒守钟者")
	notice_left=rules.notice
	g.fx("bolt",core,g.HUES[mask],0.25,1,boss.p)
	g.fx("ring",core,g.GOLD,0.3,rules.radius*2)
	g.burst(core,g.GOLD,11)
	g.impact_time=maxf(g.impact_time,0.05)
	g.play_fx("crack")
	return true
