extends RefCounted

const SEA=Color("348fcb")
const FOAM=Color("5cf7d8")
const GLINT=Color("e4fff8")
const CREST=[
	"..y.......y......",
	"...yy....yy......",
	"...bwy..by..bb...",
	"cc..bcwwccbbc....",
	".bccbcccccccb....",
	"bbcccwwccwwccb...",
	"..bbccc#y#cccccbb",
	"cccbccbb##ccwwwcb",
	".bbbcwwcccccccb#b",
	"...bwwccbbwwwcbb.",
	".ccwccbb..w..w...",
	"..cbb...cccccc...",
	".......bbbbbb...."
]
var crest:ImageTexture

func draw(g):
	var w=g.wind_evo
	if w.kind==w.SHIELD: _shield(g,w)
	elif w.kind==w.DRAGON: _dragon(g,w)

func _shield(g,w):
	# A bright plate per charge. The faint perimeter remains at the actual
	# interception range even after some of the plates have been spent.
	var n=int(w.rules.shield.limit)
	var turn=w.progress*TAU*(0.35 if g.subtle else 1.2)
	var alpha=clampf(w.left*5.0,0.45,1.0)
	for i in n:
		var angle=turn+i*TAU/n
		g.draw_arc(w.p,w.radius,angle-0.71,angle+0.71,12,Color(FOAM,0.32*alpha),2)
		if i>=w.remaining: continue
		var count=6 if g.subtle else 11
		for j in range(-count,count+1):
			var u=float(j)/count
			var axis=Vector2.from_angle(angle+u*0.32)
			var size=4+roundi((1.0-absf(u))*3)*2
			var p=((w.p+axis*(w.radius-size*0.5))/2).round()*2
			var extent=Vector2.ONE*size
			g.draw_rect(Rect2(p-extent*0.5,extent),Color(SEA,0.72*alpha))
			g.draw_rect(Rect2((p+axis*3).round()-Vector2(3,3),Vector2(6,6)),Color(FOAM,alpha))
		var peak=(w.p+Vector2.from_angle(angle)*(w.radius-4)).round()
		g.diamond(peak,9,g.INK)
		g.diamond(peak,7,Color(FOAM,alpha))
		g.diamond(peak,4,GLINT)
		if not g.subtle:
			g.draw_arc(w.p,w.radius-10,angle-0.68,angle-0.18,8,Color(FOAM,0.55*alpha),2)

func _face(g,w,at):
	if crest==null:
		var palette={"#":g.INK,"w":GLINT,"c":FOAM,"b":SEA,"y":g.GOLD}
		var pixels=Image.create(CREST[0].length(),CREST.size(),false,Image.FORMAT_RGBA8)
		for y in CREST.size():
			for x in CREST[y].length():
				var key=CREST[y][x]
				if key!=".": pixels.set_pixel(x,y,palette[key])
		crest=ImageTexture.create_from_image(pixels)
	var size=2 if g.subtle else 3
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		g.sprite(crest,at+offset*2,size,g.INK,w.dir.x<0)
	g.sprite(crest,at,size,Color.WHITE,w.dir.x<0)

func _dragon(g,w):
	var axis=w.dir
	var t=w.progress
	var length_px=minf(113,w.p.distance_to(w.start))
	# Taper the wake to the travelled segment, including truncated edge casts.
	if length_px>3:
		var count=ceili(length_px/5)
		for i in count:
			var u=float(i)/count
			var side=axis.orthogonal()*(11*sin(8*u-16*t)+6)
			var p=w.p-axis*(length_px*u)
			var s=8-roundi(u*3)*2
			g.draw_rect(Rect2((p+side).round()-Vector2.ONE*(s*0.5),Vector2.ONE*s),Color(FOAM,0.85-u*0.6))
			if not g.subtle:
				g.draw_rect(Rect2((p-side).round(),Vector2(4,4)),Color(g.HUES[w.owner],0.76-u*0.6))
	# Short broken sweeps suggest the pull radius without a filled area.
	for i in 3:
		var a=i*TAU/3+5*t
		g.draw_arc(w.p,w.radius,a,a+0.56,8,Color(FOAM,0.5),2)
	var layers=3 if g.subtle else 5
	for i in layers:
		var h=float(i)/(layers-1)
		var center=w.p+Vector2(0,12-40*h)-axis*(14*h)
		var r=10+26*h
		for j in 18:
			var angle=j*TAU/18+t*14-3*h
			var depth=sin(angle)
			if depth<0 and (g.subtle or j%2==0): continue
			var pos=center+Vector2(cos(angle)*r,depth*r*0.31-j*0.34)
			var light=GLINT if j%9<2 else FOAM
			var size=Vector2(6+roundi(h*3)*2,4)
			g.draw_rect(Rect2((pos/2).round()*2-size*0.5,size),Color(SEA,0.49) if depth<0 else Color(light,0.84))

func head(g):
	var w=g.wind_evo
	var center=w.p+w.dir*41+Vector2.UP*23
	_face(g,w,g.bound(center))
