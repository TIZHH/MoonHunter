extends RefCounted

# The boss locks a straight lane. Side-stepping avoids it, while reaching the
# marked spot behind the pillar also reflects the strike back at the keeper.
var origin=Vector2.ZERO
var pillar=Vector2.ZERO
var shelter=Vector2.ZERO
var dir=Vector2.RIGHT
var left=0.0
var rules

func clear():
	left=0.0

func _room(field):
	var reach=INF
	for i in 2:
		if absf(dir[i])<0.0001: continue
		var edge=field.end[i] if dir[i]>0 else field.position[i]
		reach=minf(reach,(edge-origin[i])/dir[i])
	return reach

func begin(g,target):
	rules=g.bell_lanes.rules.echo
	origin=g.boss.p
	dir=origin.direction_to(target)
	var field=g.FIELD.grow(-rules.shelter)
	# At a corner the outward ray cannot fit the pillar and catch zone.
	# Aim back across the arena instead, keeping the full warning.
	if dir==Vector2.ZERO or _room(field)<rules.minimum:
		dir=origin.direction_to(g.CENTER)
		if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var distance=clampf(origin.distance_to(target)+rules.beyond,rules.minimum,_room(field))
	shelter=origin+dir*distance
	pillar=shelter-dir*rules.gap
	left=g.bell_lanes.rules.windup
	g.play_fx("warning")

func ready(g):
	return g.hero.distance_to(shelter)<=rules.shelter

func tick(g,dt):
	left-=dt
	if left>0.00001: return false
	g.fx("beam",origin,g.RED,0.28,rules.width,pillar)
	g.play_fx("bell")
	if ready(g):
		g.fx("bolt",pillar,g.MINT,0.28,1,origin)
		g.fx("note",origin,g.MINT,0.75,0,Vector2.ZERO,0,0,"石柱反击")
		g.play_fx("parry")
		g.damage(g.boss,g.bell_lanes.rules.backlash,false,g.current())
		g.boss.weak=maxf(g.boss.weak,g.bell_lanes.rules.weak_seconds)
		g.impact_time=maxf(g.impact_time,0.05)
	else:
		var offset=g.hero-origin
		if offset.dot(dir)>=0 and offset.dot(dir)<=origin.distance_to(pillar) and absf(offset.cross(dir))<=rules.width:
			if g.invul<=0 and g.dash<=0: g.hurt("石窟回响",-dir)
	return true

func draw(g):
	var side=dir.orthogonal()*rules.width
	g.draw_colored_polygon(PackedVector2Array([origin+side,pillar+side,pillar-side,origin-side]),Color(g.RED,0.24))
	for signum in [-1,1]:
		g.draw_line(origin+signum*side,pillar+signum*side,g.RED,3)
	g.draw_dashed_line(origin,pillar,g.GOLD,2,9)
	var color=g.WHITE if ready(g) else g.MINT
	g.draw_circle(shelter,rules.shelter,Color(g.MINT,0.24))
	g.draw_arc(shelter,rules.shelter,0,TAU,36,color,3)
	g.draw_line(pillar,shelter,color,3)
	g.cave_art.pillar(g,pillar,true)
	if not ready(g): g.mid("反击",shelter.x,shelter.y+6,17,g.WHITE,true)
