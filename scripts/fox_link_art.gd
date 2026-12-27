extends RefCounted

const KNIFE=[
	"....###....",
	"....#w#....",
	"....#c#....",
	"....#w#....",
	".#########.",
	".#yywwwyy#.",
	".###wsc###.",
	"..#wsc#....",
	"..#wsc#....",
	"..#wsc#....",
	"..#wsc#....",
	"..#wsc#....",
	"..#wsc#....",
	"..#wsc#....",
	"...#wc#....",
	"...#wc#....",
	"....#w#....",
	".....#....."
]
var knives=[null,null,null,null]

func _knife(g,sub):
	if knives[sub]==null:
		var colors={"#":g.INK,"c":g.HUES[sub],"s":g.HUES[sub].darkened(0.4),"y":g.GOLD,"w":g.WHITE}
		var img=Image.create(11,KNIFE.size(),false,Image.FORMAT_RGBA8)
		for y in KNIFE.size():
			for x in 11:
				var id=KNIFE[y][x]
				if id!=".": img.set_pixel(x,y,colors[id])
		knives[sub]=ImageTexture.create_from_image(img)
	return knives[sub]

# Anchors stay in world space. The other end follows walking and dashing.
func path(g):
	var link=g.fox_links
	var hue=g.HUES[link.sub]
	for p in link.points:
		var distance=p.distance_to(g.hero)
		if distance<30: continue
		var dir=p.direction_to(g.hero)
		var end=g.hero-dir*20
		g.draw_line(p,end,Color(hue,0.12),link.rules.width*2)
		g.draw_line(p,end,Color(g.INK,0.92),5)
		g.draw_dashed_line(p,end,hue,2,7)
		if distance<74: continue
		var phase=0.5 if g.subtle else fposmod(g.elapsed*2.8,1.0)
		var tip=p.lerp(end,0.36+phase*0.53)
		for signum in [-1,1]:
			var tail=tip-dir.rotated(signum*0.65)*11
			g.draw_line(tip,tail,g.INK,6)
			g.draw_line(tip,tail,hue,3)

func marks(g):
	var link=g.fox_links
	var hue=g.HUES[link.sub]
	var start=-PI/2
	var end=start+TAU*clampf(link.left/link.rules.duration,0,1)
	for p in link.points:
		var at=p.round()
		var fade=0.56 if p.distance_to(g.hero)<35 else 1.0
		g.draw_arc(at,14,start,start+TAU,12,Color(g.INK,fade),5)
		g.draw_arc(at,14,start,end,12,Color(hue,fade),3)
		g.diamond(at,6,Color(g.INK,fade))
		g.diamond(at,4,Color(g.WHITE,fade))
		var signum=-1 if at.y>152 else 1
		var bob=0 if g.subtle else roundf(2*sin(g.elapsed*14))
		var center=at+Vector2.DOWN*(37+bob)*signum
		var rect=Rect2(center-Vector2(11,18),Vector2(22,-36*signum))
		g.draw_texture_rect(_knife(g,link.sub),rect,false,Color(g.WHITE,fade))

func sight(g,w):
	var link=g.fox_links
	var form=link.form_for(g)
	if form<0: return
	var hue=g.HUES[g.pair[1-g.hand]]
	var angle=g.aim.angle()
	if form==g.growth.FOCUSED:
		var half=w.arc*0.5
		var edge=w.reach*g.BLADE_EDGE
		for radius in [edge,w.reach]:
			g.draw_arc(g.hero,radius,angle-half,angle+half,16,Color(hue,0.8),2)
		for side in [-1,1]:
			var dir=g.aim.rotated(side*half)
			g.draw_line(g.hero+dir*edge,g.hero+dir*w.reach,Color(hue,0.85),4)
	else:
		var half=acos(clampf(link.rules.projection/w.reach,0,1))
		for side in [0.0,PI]:
			var a=angle+side
			g.draw_arc(g.hero,w.reach,a-half,a+half,28,Color(hue,0.64),2)
			g.diamond(g.hero+Vector2.from_angle(a)*w.reach,5,hue)
