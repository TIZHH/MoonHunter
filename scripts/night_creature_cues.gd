extends RefCounted

const SIDES=[-1,1]
const WINGS=[Color("ffbc65"),Color("ff92dc")]

func warning(g,e,r):
	match e.species:
		"spider":
			var remaining=e.windup+(e.charge if e.charge>0 else r.duration)
			_jump(g,e.launch,e.lock)
			_zone(g,e.lock,r.radius,0,clampf(remaining/(r.windup+r.duration),0,1))
		"lantern":
			_heal(g,e,clampf(e.windup/r.windup,0,1))
		"moth":
			_wings(g,e,r,clampf(e.windup/r.windup,0,1))
		"bomb":
			_zone(g,e.p,r.radius,0,clampf(e.windup/r.windup,0,1),e.r)
		"mantis":
			_slice(g,e,r,clampf(e.windup/r.windup,0,1))
		"oracle":
			_zone(g,e.lock,r.radius,r.inner,clampf(e.windup/r.windup,0,1))

func _arc(g,p,radius,color,start=0.0,end=TAU):
	g.draw_arc(p,radius,start,end,48,g.INK,6)
	g.draw_arc(p,radius,start,end,48,color,3)

func _zone(g,p,radius,inner,left,bomb_radius=0.0):
	var wash=Color(g.RED,0.19 if left<0.25 else 0.11)
	if inner>0:
		# Keep the safe center clear even when other warnings overlap it.
		g.draw_arc(p,(radius+inner)*0.5,0,TAU,64,wash,radius-inner)
		_arc(g,p,inner,g.RED)
	else:
		g.draw_circle(p,radius,wash)
	_arc(g,p,radius,g.RED)
	var light=g.WHITE if left<0.25 else g.GOLD
	var countdown=lerpf(maxf(inner,bomb_radius)+5.0,radius-5.0,left)
	_arc(g,p,countdown,light)
	var count=8 if bomb_radius>0 else 4
	for i in count:
		var dir=Vector2.from_angle(TAU*i/count)
		var tip=p+dir*(radius-7)
		g.draw_line(tip,tip+dir*12,g.RED,4)
		if bomb_radius>0:
			for side in SIDES:
				g.draw_line(tip,tip+dir.rotated(side*0.72)*9,light,3)

func _jump(g,start,landing):
	var lift=clampf(start.distance_to(landing)*0.25,24,64)
	for i in 10:
		var t=i*0.1
		var u=t+0.06
		var a=start.lerp(landing,t)+Vector2.UP*(4*lift*t*(1-t))
		var b=start.lerp(landing,u)+Vector2.UP*(4*lift*u*(1-u))
		g.draw_line(a,b,g.INK,5)
		g.draw_line(a,b,g.GOLD,2)

func _heal(g,e,left):
	g.draw_line(e.p,e.lock,g.INK,5)
	g.draw_line(e.p,e.lock,g.MINT,2)
	var pulse=e.lock.lerp(e.p,left)
	g.draw_rect(Rect2(pulse-Vector2(3,3),Vector2(6,6)),g.MINT)
	var p=e.lock.round()
	g.draw_line(p-Vector2(9,0),p+Vector2(9,0),g.INK,8)
	g.draw_line(p-Vector2(0,9),p+Vector2(0,9),g.INK,8)
	g.draw_line(p-Vector2(8,0),p+Vector2(8,0),g.MINT,4)
	g.draw_line(p-Vector2(0,8),p+Vector2(0,8),g.MINT,4)

func _wings(g,e,r,left):
	for i in 2:
		var dir=e.dir.rotated(SIDES[i]*r.angle)
		var start=e.p+dir*e.r
		var end=e.p+dir*r.preview
		g.draw_dashed_line(start,end,g.INK,7,10)
		g.draw_dashed_line(start,end,g.RED,4,10)
		g.draw_dashed_line(start,end,WINGS[i],2,10)
		var tip=(start+dir*10).lerp(end,left)
		for side in SIDES:
			g.draw_line(tip,tip-dir.rotated(side*0.6)*10,g.WHITE,3)
	var gap=e.p+e.dir*(r.preview*0.5)
	for side in SIDES:
		g.draw_line(gap,gap-e.dir.rotated(side*0.65)*12,g.MINT,3)

func _slice(g,e,r,left):
	var start=e.dir.angle()-r.angle
	var end=e.dir.angle()+r.angle
	var wash=Color(g.RED,0.19 if left<0.25 else 0.11)
	g.draw_arc(e.p,(r.reach+e.r)*0.5,start,end,32,wash,r.reach-e.r)
	for side in SIDES:
		var dir=e.dir.rotated(side*r.angle)
		var a=e.p+dir*e.r
		var b=e.p+dir*r.reach
		g.draw_line(a,b,g.INK,6)
		g.draw_line(a,b,g.RED,3)
	_arc(g,e.p,r.reach,g.RED,start,end)
	_arc(g,e.p,lerpf(e.r+3,r.reach-5,left),g.WHITE if left<0.25 else g.GOLD,start,end)
