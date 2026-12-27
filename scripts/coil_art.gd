extends RefCounted

# Brass capacitor banks on both shoulders surround the firing aperture.
# The allied version has unlatched fins and luminous mint armour.
const INK={
	"#":"080d22","d":"242344","p":"4e3d74","s":"706894","i":"b6bfdd",
	"r":"b32d46","o":"dc5a35","b":"904628","y":"ffae44","w":"fff0bd"
}
const ALLY={
	"d":"132c45","p":"15596e","s":"38969b","i":"b6f9f4","r":"27b896",
	"o":"31d0ab","b":"268776","y":"5bf6d4","w":"e8fff6"
}
const GUARD=[
	"....#.......","...#y#.....#","...#w#..###s","..#yoy##siis",
	"..#bdb#isspp",".#yyoy#s#ody","..#bdb#d#www",".#yyoy#b#rro",
	"..#bdb#yd###",".#yyoy#bysoo","#sibbbd#pyoy","#ispdyy#dp##",
	"#spppbby##ro","#dbb#dsb#row","#yyb#psb##ro","#odd#ppsyd##",
	"#dbb#dppobyb",".###.#bsppbb",".....#ppdd##","....#sspd#..",
	"....#bbbby#.","....#######."
]
var stamps={}

func _guard(friendly):
	if stamps.has(friendly): return stamps[friendly]
	var half=GUARD[0].length()
	var img=Image.create(half*2-1,GUARD.size(),false,Image.FORMAT_RGBA8)
	for y in GUARD.size():
		for x in half:
			var k=GUARD[y][x]
			if k==".": continue
			var color=Color(ALLY.get(k,INK[k]) if friendly else INK[k])
			img.set_pixel(x,y,color)
			img.set_pixel(half*2-2-x,y,color)
	stamps[friendly]=ImageTexture.create_from_image(img)
	return stamps[friendly]

func _body(g,c,p,tint):
	var ally=c.phase=="friendly"
	var tone=g.MINT if ally else (g.RED if c.phase=="aim" else g.GOLD)
	var armed=c.phase in ["charge","aim","friendly"]
	var charge=1.0-c.progress if ally else (c.progress if c.phase=="charge" else 1.0)
	if ally:
		for side in [-1,1]:
			for i in 3:
				var hinge=p+Vector2(24*side,i*7)
				var fin=p+Vector2((42-i*3)*side,i*10-15)
				g.draw_line(hinge,fin,g.INK,9)
				g.draw_line(hinge,fin,tone,5)
				g.diamond(fin,3,g.WHITE)
	g.sprite(_guard(ally),p,3,tint)
	if not armed: return
	for side in [-1,1]:
		var top=p+Vector2(21*side,-25)
		g.diamond(top,6,tone)
		g.diamond(top,3,g.WHITE)
		for i in 3:
			var at=top+Vector2.DOWN*(18-6*i)
			var color=tone if charge*3>i else Color("51304a")
			g.draw_rect(Rect2(at-Vector2(6,1),Vector2(12,3)),color)
	var eye=p+Vector2.DOWN*7
	g.diamond(eye,11,g.INK)
	g.diamond(eye,6+3*charge,tone)
	g.diamond(eye,3+2*charge,g.WHITE)

func monster(g,e,p,tint):
	var c=g.coil
	var step=0 if g.subtle or e.ice>0 else roundf(3*sin(g.elapsed*17))
	if c.phase in ["march","chase"]:
		for side in [-1,1]:
			var foot=p+Vector2(side*16,28+side*step)
			g.draw_rect(Rect2(foot-Vector2(10,4),Vector2(20,9)),g.INK)
			g.draw_rect(Rect2(foot-Vector2(8,3),Vector2(16,5)),Color("92614a")*tint)
	_body(g,c,p,tint)

func _charge(g,c):
	# Electricity passes on top of all monsters. Re-expose the stored charge
	# at either side of the cable without covering its live centre line.
	var axis=g.wire.a.direction_to(g.wire.b)
	var normal=axis.orthogonal()
	var hue=g.MINT if g.wire.hit else g.GOLD
	for side in [-1,1]:
		var dir=normal*side
		var at=c.p+dir*40
		if at.distance_squared_to(g.hero)<36*36: continue
		for i in 3:
			var base=at+axis*(i-1)*10
			g.diamond(base,6,g.INK)
			g.diamond(base,4,hue if c.progress*3>i else Color("8a6473"))
		if not g.subtle:
			var t=fposmod(g.elapsed*3,1)
			var tip=at+dir*(15-10*t)
			for s in [-1,1]: g.draw_line(tip,tip+dir.rotated(s*0.7)*8,Color(hue,1-t),3)

func _aim(g,c):
	var d=c.p.direction_to(c.end)
	var dist=c.p.distance_to(c.end)
	var color=g.MINT if c.lured else g.GOLD
	if dist>c.rules.burst.arm_distance:
		var start=c.p+d*c.rules.burst.arm_distance
		var edge=d.orthogonal()*g.SHOT_HIT_RADIUS
		g.draw_arc(start,g.SHOT_HIT_RADIUS,d.angle()+PI/2,d.angle()+PI*1.5,16,Color(g.RED,0.75),2)
		g.draw_line(start,c.end,Color(g.RED,0.12),2*g.SHOT_HIT_RADIUS)
		g.draw_dashed_line(start,c.end,g.RED,2,9)
		for side in [-1,1]:
			g.draw_line(start+edge*side,c.end+edge*side,Color(g.RED,0.75),2)
		var count=ceili(dist/138)
		for i in count:
			var step=(i+0.6)/count
			var at=start.lerp(c.end,step)
			if at.distance_squared_to(g.hero)<28*28: continue
			for signum in [-1,1]:
				g.draw_line(at,at-d.rotated(0.65*signum)*14,color if c.progress>=step else g.RED,3)
	var muzzle=c.p+d*34
	if muzzle.distance_squared_to(g.hero)>24*24:
		g.draw_circle(muzzle,12,g.INK)
		g.draw_circle(muzzle,6+4*c.progress,g.FLAME)
		g.diamond(muzzle,4+2*c.progress,g.WHITE)

func overlay(g):
	var c=g.coil
	if c.foe==null: return
	match c.phase:
		"charge": _charge(g,c)
		"aim": _aim(g,c)
		"friendly":
			# An overloaded guard is no longer in the hostile actor list.
			g.draw_circle(c.p+Vector2.DOWN*19,22,Color("040c21a3"))
			_body(g,c,c.p,Color.WHITE)
			var at=c.p+Vector2.UP*43
			if at.distance_squared_to(g.hero)<30*30: return
			g.diamond(at,9,g.INK)
			g.diamond(at,7,g.MINT)
			g.diamond(at,4,g.HUES[c.owner] if c.owner>=0 else g.WHITE)

func shot(g,b):
	# Only the bright nucleus has collision. Leave the fox parry ring clear.
	var dir=b.v.normalized()
	var armed=b.p.distance_to(b.coil_origin)>=g.coil.rules.burst.arm_distance
	var across=dir.orthogonal()
	var tip=b.p-dir*9
	var tail=b.p-dir*(28 if g.subtle else 44)
	g.draw_line(tail,tip,Color("bf2830"),6)
	g.draw_line(tail.lerp(tip,0.18),tip,g.FLAME,4)
	g.draw_line(tail.lerp(tip,0.45),tip,g.WHITE,2)
	if not g.subtle:
		for side in [-1,1]:
			var at=tail.lerp(tip,0.4)+across*side*6
			g.draw_line(at-dir*9,at+dir*6,Color("ff7039"),3)
			g.diamond(at,3,g.GOLD)
	g.draw_circle(b.p,11,g.INK)
	g.draw_circle(b.p,9,Color("ff353e") if armed else g.GOLD)
	g.draw_circle(b.p,7,g.FLAME)
	g.diamond(b.p,6,g.WHITE)
