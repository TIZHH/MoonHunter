extends RefCounted

const STEEL=Color("afa4ff")
const EDGE=Color("f1ecff")
const EMBER=Color("ff974d")

func draw(g):
	var b=g.blade
	if b.phase=="idle": return
	var aiming=b.phase=="aim"
	var tone=EMBER if b.heated else (g.MINT if b.claimed else STEEL)
	var axis=b.origin.direction_to(b.dest)
	_path(g,b,axis,tone,aiming)
	if b.fire_point!=null and not b.heated:
		_mark(g,b,b.fire_point,axis,true)
	if b.can_claim(g):
		_mark(g,b,b.mirror_point,axis,false)
	_spin(g,b,tone,aiming)

func _path(g,b,axis,tone,aiming):
	var distance=b.p.distance_to(b.dest)
	var stop=27 if b.dest.distance_to(g.hero)<27 else 5
	if distance>stop+27:
		var a=b.p+axis*25
		var z=b.dest-axis*stop
		if aiming:
			g.draw_dashed_line(a,z,g.INK,5,9)
			g.draw_dashed_line(a,z,tone,2,9)
		else:
			g.draw_line(a,z,g.INK,5)
			g.draw_line(a,z,tone,3)
		if distance>96:
			var tip=a.lerp(z,0.5 if g.subtle else 0.3+0.48*b.progress)
			for side in [-1,1]:
				var barb=tip-axis.rotated(side*0.6)*12
				g.draw_line(barb,tip,g.INK,6)
				g.draw_line(barb,tip,EDGE,3)
	if not aiming and stop==5:
		g.diamond(b.dest,7,g.INK)
		g.diamond(b.dest,5,tone)
	if not aiming and not g.subtle:
		var wake=minf(70,b.p.distance_to(b.origin))
		if wake>1:
			for i in [-1,0,1]:
				var start=b.p+axis.orthogonal()*i*9
				g.draw_line(start,start-axis*wake*(1-absf(i)*0.36),Color(tone,0.57),3)

func _mark(g,b,point,axis,fire):
	# Opposite sides of the path keep the two symbols legible at one crossing.
	var normal=axis.orthogonal() if not axis.is_zero_approx() else Vector2.UP
	if normal.y>0: normal=-normal
	if not fire: normal=-normal
	var tone=EMBER if fire else g.MINT
	var at=(point+normal*23).round()
	if at.distance_to(g.hero)<29 or at.distance_to(b.p)<25:
		at=(point+normal*40).round()
	at=at.clamp(g.FIELD.position+Vector2(10,10),g.FIELD.end-Vector2(10,10))
	g.draw_line(point,at,Color(g.INK,0.8),4)
	g.draw_line(point,at,tone,2)
	g.diamond(point,4,tone)
	g.diamond(at,13,g.INK)
	if fire:
		g.draw_rect(Rect2(at+Vector2(-5,-2),Vector2(10,7)),EMBER)
		g.draw_rect(Rect2(at+Vector2(-2,-8),Vector2(4,7)),EMBER)
		g.draw_rect(Rect2(at+Vector2(-2,0),Vector2(4,6)),g.GOLD)
	else:
		g.diamond(at,9,tone)
		g.diamond(at,6,g.INK)
		g.draw_line(at+Vector2(-2,-3),at+Vector2(2,3),EDGE,3)

func _spin(g,b,tone,aiming):
	# Two hooked blades on a shared pin. Quantize the rotation and edge pixels.
	var clock=b.progress if aiming else 1.0+b.progress
	var steps=8 if g.subtle else 24
	var angle=floorf(clock*steps)*TAU/steps
	var p=b.p.round()
	if aiming and b.progress<1:
		var end_angle=-PI/2+TAU*(1-b.progress)
		g.draw_arc(p,29,-PI/2,end_angle,28,g.INK,5)
		g.draw_arc(p,29,-PI/2,end_angle,28,tone,3)
	for side in [-1,1]:
		for j in 10:
			var u=j/9.0
			var dir=Vector2.from_angle(angle-u*u*1.18)
			var center=((p+dir*side*(4+18*u))/2).round()*2
			var size=8 if j<6 else (6 if j<8 else 4)
			var blade=Rect2(center-Vector2.ONE*(size*0.5),Vector2.ONE*size)
			g.draw_rect(blade.grow(1),g.INK)
			g.draw_rect(blade,tone)
			var edge=center+dir.orthogonal()*side*(size*0.5-1)
			g.draw_rect(Rect2(edge.round()-Vector2.ONE,Vector2(3,3)),EDGE)
	g.diamond(p,9,g.INK)
	g.diamond(p,6,g.HUES[b.owner])
	g.diamond(p,3,EDGE)
