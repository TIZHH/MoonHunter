extends RefCounted

# Copper plates and ivory spades. The eyes on the moving mound match those
# under the face plate, so the creature is recognisable before it surfaces.
const COLORS={
	"#":"080c20","d":"27203e","p":"523257","v":"926491",
	"r":"a94238","o":"df743e","a":"edaa64","w":"fff0c6",
	"s":"735065","b":"44314a","h":"c8907d","m":"fc64c7"
}
const BODY=[
	".......##",".#....#aa",".#a###oor",".#ooaarrp",
	".#prrooaa","..#poaaro",".#poorrpp","#ardd##rr",
	"#od#mm###","#pd#wwm#o",".#pd###oo",".#br#wa##",
	"..#p#whdd","..#dp#doa","..#bbproo",".#s#dpprr",
	".#pp#ddpp",".#dsd####","..###...."
]
const CLAW=[
	"....##..","..##oa#.",".#ooora#","#aorprr#",
	"#op#pp#.","#w#wh##.","#h#wh#w#","#.#h.#h#",
	"...#.#.."
]
const MOUND=[
	".......#....","....###h#...","...#ahsbb##.",
	"..#hsbbbbsh#",".#ss#mm##bb#","#hbbd##dssbb",
	"#ssbbbdpbbbs","..##ddbb##.."
]
const WARNING=Color("ff65cf")
var textures={}

func _stamp(id):
	if textures.has(id): return textures[id]
	var rows=BODY if id=="body" else (CLAW if id=="claw" else MOUND)
	var width=rows[0].length()*2-1 if id=="body" else rows[0].length()
	var img=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var row=rows[y]+rows[y].reverse().substr(1) if id=="body" else rows[y]
		for x in width:
			var k=row[x]
			if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
	textures[id]=ImageTexture.create_from_image(img)
	return textures[id]

func _ridge(g,b):
	var t=0.0 if g.subtle else fposmod(g.elapsed*4,1)
	var side=b.dir.orthogonal()
	for i in range(4,-1,-1):
		var f=(i+t)*0.2
		var at=b.p-b.dir*(12+f*83)
		var size=2 if i<3 else 1
		g.sprite(_stamp("mound"),at,size,Color("a0858c",1-f),i%2==0)
		for s in [-1,1]:
			var piece=at+side*s*(11+f*22)-Vector2.UP*4*sin(i*4+t)
			g.draw_rect(Rect2(piece.round(),Vector2(7,4)),Color("cb8f73",1-f))
	# Two chevrons on the ground point to the current pursuit direction.
	var color=g.MINT if b.aligned else WARNING
	for i in 2:
		var tip=b.p+b.dir*(25+i*10)
		for s in [-1,1]:
			var end=tip-b.dir.rotated(s*0.89)*16
			g.draw_line(tip,end,g.INK,6)
			g.draw_line(tip,end,color,3)

func _mound(g,b):
	var tilt=0.0 if g.subtle else roundf(sin(g.elapsed*31)*2)
	for s in [-1,1]:
		var at=b.p+Vector2(s*9,-3+tilt*s)
		g.sprite(_stamp("mound"),at,3,Color.WHITE,s<0)
	if b.aligned:
		for s in [-1,1]:
			var at=b.p+Vector2(s*32,0)
			g.diamond(at,7,g.INK)
			g.diamond(at,5,g.MINT)

func _cracks(g,b):
	# The magenta teeth stop at the damage radius. The separate red meteor
	# ring may overlap it and has its own, earlier, impact time.
	if b.aligned or b.sealed:
		# A guaranteed interruption removes the damaging area. Keep the
		# red meteor outline and a small marker on the buried target.
		var color=g.MINT if b.aligned else g.HUES[g.CROW]
		for i in 8:
			var d=Vector2.from_angle(i*PI/4)
			g.draw_line(b.p+d*18,b.p+d*32,color,3)
			g.diamond(b.p+d*35,5,color)
		return
	var r=b.radius
	var progress=clampf(b.progress,0,1)
	g.draw_circle(b.p,r,Color(WARNING,0.09))
	g.draw_arc(b.p,r,0,TAU,48,g.INK,5)
	for i in 12:
		var angle=i*TAU/12
		var d=Vector2.from_angle(angle)
		var point=b.p+d*r
		var tone=Color("ffcced") if (i+1)/12.0<=progress else WARNING
		g.draw_arc(b.p,r,angle-0.22,angle+0.22,5,tone,3)
		for side in [-1,1]:
			g.draw_line(point,point-d.rotated(side*0.38)*10,tone,3)
		if i%2==0: continue
		var length=(r-19)*(0.68+0.3*progress)
		var joint=b.p+d*length*0.64
		var turn=joint+d.rotated(1.35)*9
		var vein=PackedVector2Array([b.p+d*11,joint,turn,b.p+d*length])
		g.draw_polyline(vein,g.INK,6)
		g.draw_polyline(vein,WARNING,2)

func ground(g):
	var b=g.burrow
	match b.phase:
		"track":
			_ridge(g,b)
			_mound(g,b)
		"lock":
			_cracks(g,b)
			_mound(g,b)
		"rest","stun":
			for i in range(-5,6):
				var half=roundf(sqrt(36-i*i)*5)
				g.draw_rect(Rect2(b.p.x-half,b.p.y+i*3+12,2*half,3),Color("080a1f"))

func _rise(b):
	if b.phase not in ["rest","stun"]: return 1.0
	return clampf(b.progress*b.duration/0.38,0,1)

func monster(g,e,p,tint):
	var b=g.burrow
	var rise=_rise(b)
	var lift=0 if g.subtle else roundf(12*(1-rise)-sin(rise*PI)*(15 if b.forced else 10))
	var body=p+Vector2.DOWN*lift
	var stride=0 if g.subtle or e.ice>0 or b.phase!="chase" else roundf(4*sin(g.elapsed*17))
	g.sprite(_stamp("body"),body,3,tint)
	for s in [-1,1]:
		var claw=body+Vector2(s*(22+5*(1-rise)),stride*s+11-18*(1-rise))
		g.sprite(_stamp("claw"),claw,3,tint,s==1)
	if b.phase=="stun":
		var chest=body+Vector2(0,13)
		g.diamond(chest,10,g.INK)
		g.diamond(chest,8,g.MINT)
		g.diamond(chest,4,g.WHITE)

func overlay(g):
	var b=g.burrow
	if b.phase=="track" and b.p.distance_to(g.hero)>43:
		# Above the warning strips of charging enemies.
		var color=g.MINT if b.aligned else WARNING
		for side in [-1,1]:
			var a=side*PI/2
			g.draw_arc(b.p,32,a+0.57,a+PI-0.57,18,g.INK,7)
			g.draw_arc(b.p,32,a+0.57,a+PI-0.57,18,color,3)
		var tip=b.p+Vector2.UP*27
		g.diamond(tip,10,g.INK)
		g.diamond(tip,7,color)
		g.diamond(tip,3,g.WHITE)
	if b.phase=="lock" and g.card_cd<=0 and g.next_card()==g.WIND and g.can_drag_burrow():
		var dir=b.p.direction_to(g.star.p)
		var start=b.p+dir*34
		var end=g.star.p-dir*20
		g.draw_dashed_line(start,end,Color(g.MINT,0.8),2,8)
		for i in 2:
			var tip=start.lerp(end,0.4+i*0.5)
			if tip.distance_squared_to(g.hero)<25*25: continue
			for s in [-1,1]:
				g.draw_line(tip,tip-dir.rotated(s*0.65)*12,g.MINT,3)
	if b.phase not in ["rest","stun"] or b.foe==null: return
	var rise=_rise(b)
	if b.phase=="stun":
		var center=b.foe.p
		for s in [-1,1]:
			var at=center+Vector2(s*40,7)
			if at.distance_squared_to(g.hero)<24*24: continue
			for dy in [-1,1]:
				g.draw_line(at,at+Vector2(s*8,dy*9),g.INK,7)
				g.draw_line(at,at+Vector2(s*8,dy*9),g.MINT,3)
	if g.subtle or rise>=1: return
	for i in 14:
		var dir=Vector2.from_angle(TAU*i/14)
		var at=b.p+dir*(26+rise*(31+i%4*7))
		at.y-=sin(PI*rise)*(14+i%3*9)
		if at.distance_squared_to(g.hero)<26*26 or at.distance_squared_to(b.foe.p)<31*31: continue
		var color=g.MINT if b.forced and i%3==0 else Color("d89a72")
		var size=Vector2(6+i%5,4+i%3)
		g.draw_rect(Rect2(at.round(),size),Color("573951",1-rise))
		g.draw_rect(Rect2(at.round(),Vector2(size.x,2)),Color(color,1-rise))
