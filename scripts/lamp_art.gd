extends RefCounted

# Copper-framed eye spots echo the gold lantern. The torn inner wings stay
# visible after the outer plates are shed.
const INK={
	"#":"080d21","d":"28223e","b":"4b3260","p":"81539a","v":"c387ca",
	"r":"962f41","f":"ee5441","o":"c26327","y":"ffb52b","w":"fff3b6",
	"c":"54e1d2","s":"4a8ea8"
}
const WING=[
	".###.........","#wyy##.......","#ywwyy##.....",
	"#oywyoyy##...","#roybooyyy##.","#oyb###boyyo#",
	".#yo#ww#byyo#",".#oy#fo#byo#.",".#oyb##byyo#.",
	"..#oyyyyoob#.","...#ooooob#..","..#rryooob#..",
	"..#yyobboy#..",".#yyo#byyo#..",".#wo#royyo#..",
	".#y#.#roy#...","..#..#yo#....","....#yo#.....",
	"....#w#......",".....#......."
]
const TORN=[
	".............",".............",".............",
	"....##.......","....#v##.....","....#ppb#..#.",
	".....#pvb##b#",".....#bppbbd#","......#dpbd#.",
	".....#sbbbd#.","......#dbbd#.","......#pbdd#.",
	".....#vbbd#..","......#bd#...",".....#pd#....",
	"......##.....",".............",".............",
	".............","............."
]
const BODY=[
	"w.......w",".o.....o.",".#o###o#.","..#pvp#..",".#bbpbb#.",
	".#w#b#w#.",".#yy#yy#.","..#rrr#..",".#boyob#.",
	".#pwywp#.",".#borob#.","..#pvp#..",
	"..#bob#..","...#y#...","...#p#...","....#...."
]
var stamps={}

func _tex(id):
	if stamps.has(id): return stamps[id]
	var rows=BODY if id=="body" else (TORN if id=="torn" else WING)
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k!=".": img.set_pixel(x,y,Color(INK[k]))
	stamps[id]=ImageTexture.create_from_image(img)
	return stamps[id]

func monster(g,e,p,tint):
	var m=g.lamp
	var aiming=m.phase=="aim"
	var time=0 if g.subtle or e.ice>0 else g.elapsed
	var pulse=sin(time*18)
	var spread=1.0 if aiming or m.phase=="guard" else 0.58+0.28*pulse
	if m.broken: spread=0.87
	var wing=_tex("torn" if m.broken else "wing")
	for side in [-1,1]:
		var width=roundf(wing.get_width()*(2.0+spread))
		var size=Vector2(width,wing.get_height()*3)
		var top=(p+Vector2(side*(width/2+3),roundf(3*pulse))-size/2).round()
		g.draw_texture_rect(wing,Rect2(top,Vector2(-side*width,size.y)),false,tint)
		if aiming:
			var spot=p+Vector2(side*(width*0.61+3),-10+roundf(3*pulse))
			g.diamond(spot,6+4*m.progress,g.RED)
			g.diamond(spot,3+3*m.progress,g.WHITE)
	g.sprite(_tex("body"),p,3,tint)
	if m.broken:
		g.diamond(p+Vector2.DOWN*5,7,g.INK)
		g.diamond(p+Vector2.DOWN*5,5,g.MINT)
		if m.phase=="stun":
			for i in 3:
				var a=TAU*i/3+time*5
				var spot=p+Vector2(19*cos(a),-38+6*sin(a))
				g.diamond(spot,5,g.INK)
				g.diamond(spot,3,g.GOLD)

func _footprints(g,at):
	var p=at.round()
	g.draw_circle(p,17,Color("071527ef"))
	g.draw_arc(p,17,0,TAU,18,g.MINT,2)
	for side in [-1,1]:
		var sole=p+Vector2(side*5,side*3)
		g.draw_rect(Rect2(sole-Vector2(3,7),Vector2(6,8)),g.MINT)
		g.draw_rect(Rect2(sole-Vector2(2,-3),Vector2(4,4)),g.MINT)
		g.draw_rect(Rect2(sole-Vector2(2,8),Vector2(4,2)),g.WHITE)

func _lead(g,m):
	var f=g.ferry
	if f.phase not in ["track","lock","fly"]: return
	# Mark the perch while the moth is still flying to it. Do not invite a
	# player to move the aim once the path is locked or a decoy is in control.
	var radius=m.foe.r+f.radius
	var color=g.MINT if m.aligned else g.GOLD
	if m.point.distance_to(f.p)>radius+15:
		for i in 4:
			var angle=i*PI/2
			g.draw_arc(m.point,radius,angle+0.36,angle+1.21,8,g.INK,6)
			g.draw_arc(m.point,radius,angle+0.36,angle+1.21,8,color,3)
		if m.phase=="approach" and m.point.distance_to(m.p)>42:
			g.diamond(m.point,8,g.INK)
			g.diamond(m.point,5,color)
	if f.phase!="track" or f.lured or m.aligned: return
	var distance=g.hero.distance_to(m.guide)
	var d=g.hero.direction_to(m.guide)
	if distance>63:
		g.draw_dashed_line(g.hero+d*32,m.guide-d*19,g.MINT,2,6)
	if distance>32: _footprints(g,m.guide)
	if distance>1:
		var tip=g.hero+d*(minf(53,distance-21) if distance>55 else 32)
		for s in [-1,1]:
			var tail=tip-d.rotated(s*0.74)*10
			g.draw_line(tail,tip,g.INK,6)
			g.draw_line(tail,tip,g.MINT,3)

func _reach(g,p,d,limit):
	for axis in 2:
		if absf(d[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if d[axis]>0 else g.FIELD.position[axis]
		limit=minf(limit,(edge-p[axis])/d[axis])
	return limit

func _fan(g,m):
	var r=m.rules
	var gap=PI
	for angle in r.angles:
		gap=minf(gap,absf(angle))
		var d=m.dir.rotated(angle)
		var distance=_reach(g,m.p,d,r.spark_speed*r.spark_life)
		if distance<=r.arm_distance: continue
		var a=m.p+d*r.arm_distance
		var z=m.p+d*distance
		g.draw_line(a,z,Color(g.RED,0.11),g.SHOT_HIT_RADIUS*2)
		g.draw_dashed_line(a,z,Color(g.RED,0.85),2,8)
		var dot=a.lerp(z,m.progress)
		if dot.distance_to(g.hero)>24:
			g.diamond(dot,7,g.INK)
			g.diamond(dot,5,g.RED)
			g.diamond(dot,3,g.WHITE)
	# The central gap widens with distance. Keep the mint guides outside
	# the contact radius of both inner shots, especially at close range.
	var outer=_reach(g,m.p,m.dir,minf(310,r.spark_speed*r.spark_life))
	var inner=maxf(r.arm_distance,(g.SHOT_HIT_RADIUS+13)/maxf(0.001,sin(gap)))
	if outer<=inner: return
	var a=m.p+m.dir*inner
	var z=m.p+m.dir*outer
	g.draw_dashed_line(a,z,Color(g.MINT,0.7),2,7)
	for i in 2:
		var at=a.lerp(z,0.21+i*0.55)
		if at.distance_to(g.hero)<29: continue
		for signum in [-1,1]:
			var point=at+m.dir.orthogonal()*signum*8
			for side in [-1,1]:
				var tail=point+m.dir.orthogonal()*signum*8+m.dir*side*7
				g.draw_line(point,tail,g.INK,6)
				g.draw_line(point,tail,g.MINT,3)

func overlay(g):
	var m=g.lamp
	if m.foe==null: return
	if m.phase=="aim": _fan(g,m)
	elif m.phase in ["approach","guard"]: _lead(g,m)

func spark(g,b):
	var d=b.v.normalized()
	var color=g.RED if b.p.distance_to(b.lamp_origin)>=g.lamp.rules.arm_distance else g.GOLD
	var tip=b.p-d*9
	var tail=b.p-d*(22 if g.subtle else 33)
	g.draw_line(tail,tip,Color("ec6352"),5)
	g.draw_line(tail.lerp(tip,0.35),tip,g.GOLD,2)
	g.draw_circle(b.p,11,g.INK)
	g.draw_circle(b.p,9,color)
	g.diamond(b.p,8,g.GOLD)
	g.diamond(b.p,5,g.WHITE)
