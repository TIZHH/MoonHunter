extends RefCounted

# Only visited roads leave an imprint. Alternatives share their chapter's slot.
const TINT={262144:Color("ff9266"),131072:Color("9bd2ff"),65536:Color("69ffdc"),32768:Color("ffdc82"),16384:Color("b7a6ff"),8192:Color("ffcc93"),4096:Color("70ffec"),2048:Color("ffb374"),1024:Color("c59aff"),512:Color("90edff"),256:Color("95baff"),128:Color("60f6cd"),64:Color("ff937c"),32:Color("7aeaff"),16:Color("ffcd77"),8:Color("ac9aff"),1:Color("51dcec"),4:Color("ffc962"),2:Color("ff7744")}
const ANGLES={262144:PI/2,131072:PI/12,65536:-PI/2,32768:PI/12,16384:PI*11/12,8192:PI/2,4096:PI*11/12,2048:PI/2,1024:PI/12,512:PI/2,256:PI/12,128:PI*11/12,64:PI/2,32:PI/12,16:PI/2,8:PI*11/12,1:PI*11/12,4:PI/2,2:PI/12}
const GLYPHS={
	262144:[
		".........w...","......odwo...",".....dd..o...",
		"...occddco...","..ccccccccc..","..ddddddddd..",
		"..codcowdoc..","..cocowwocc..","..codowoocc..",
		"..cocdddcoc..","..ddddddddd..","..ccccccccc..",
		"...odddcdo..."],
	131072:[
		".....www.....","...wcccd..w..","...cdddccwc..",
		".wccd...dcc..",".wcd..o..dc.w",".wcd.owo.dccw",
		"..cdow.wo.dcw","wccd.owo.dcw.","w.cd..o..dcw.",
		"..ccd...dccw.","..cwccdddcc..","..w..dcccw...",
		".....www....."
	],
	65536:[
		".c.........o.",".cc.......oo.",".cwc.....owo.",
		".ccccc.ooooo.","cccccc.oooooo","ccwwcc.ooowwo",
		".cdccw.wowoo.","..ccc...ooo..","...d..w..o...",
		"..cd.ccw.oo..",".ccc..w..ooo.","..d...w...o..",
		"......w......"
	],
	32768:[
		"......o......",".....owo.....","....occco....",
		"...owwccco...","...owcccco...",".c.owcdcco.c.",
		"c..occwcco..c","c.owwwwwcco.c","c.occdddcco.c",
		".owwwwwwwcco.",".ddddddddddd.","......w......",
		".....ooo....."
	],
	16384:[
		".......wwww..","......wccccw.","......dc..cw.",
		"...w......cw.",".c..wwwwwwwd.","..c.ddddddd..",
		"c.......wwww.","..wwwwwcccccw","..dddddd...cw",
		"....wwwww.ccd","...wcccccw.d.","...d....cw...",
		"......cccd..."
	],
	8192:[
		".............","ww..ww.....ww","cc..cc..w..cc",
		"cccccc.w.cccc","ddddddw.ddddd","ccc.cw..c.ccc",
		"ccc.w..wc.ccc","ddd..ww..dddd","cccc..w.ccccc",
		"cccccw..ccccc","ddd.w..dddddd","ccc...ccc.ccc",
		"ddd..dddd.ddd"
	],
	4096:[
		"......w......",".....owo.....","....oowoo....",
		"...ooooooo...","....owwwo....","....owwwo....",
		"c...ooooo...c","cc...ooo...cc",".ccwwwwwwwcc.",
		"..cdddddddc..","...ccccccc...","ww..ccccc..ww",
		"..cc.....cc.."
	],
	2048:[
		".....www.....",".w..wcccw..w.",".cwcccdcccwc.",
		"..ccddcddcc..",".wdccwwwccdw.","cdwwccdccwwdc",
		"cdd.wwdww.ddc","ccdd..c..ddcc",".cccdwcwdccc.",
		"..dcwcccwcd..","...dcdddcd...",
		"....ddcdd....","......d......"
	],
	1024:[
		"......w......","......w......","...d..w..dcc.",
		"..d..cwc..o.c",".d...cwc.o..c","....cwwwc..c.",
		"..cwwwwwwwc..",".c..cwwwc....","c..o.cwc...d.",
		"c.o..cwc..d..",".ccd..w..d...","......w......",
		"......c......"
	],
	512:[
		"....wwwoo....","...wccdddo...","..wccwwdddo..",
		"..wcwwddcdo..","..ocwdddcdo..","..odddccddo..",
		"...odddddo...","....oowoo....",".....owo.....",
		"......w......","......o......",".....owo.....",
		"......o......"
	],
	256:[
		".....wwwww...","....wwccwcd..","...wwccwcccd.",
		"..wwccwcccccd","..wccwccccccd","c.wccwwwwcccd",
		"..ccccccwccdd","..cccccwccddd","cc.dccwccddd.",
		"....dwccddd..","cc...ddddd...","...ccccccccc.",
		"............."
	],
	128:[
		"......w......","......www....",".....cw......",
		"....ccw.c....","...cwcw.cc...","..cwccw.ccw..",
		".cwcccw.cccw.",".dddddw.dddd.","......w......",
		"wwwwcccccccww",".dcccccccccd.","..ddddddddd..",
		".ccc..ccc..cc"
	],
	64:[
		"......w......",".....wcw.....","..w..wcw..w..",
		".wcw.wcw.wcw.",".wcw..c..wcw.","..c..dcd..c..",
		".dcd..c..dcd.","..c...c...c..","..c...c...c..",
		"..ccccccccc..","..d...c...d..","......c......",
		"......d......"
	],
	32:[
		"........w....",".......wc....","......wcc....",
		".....wccd....","....wccd.....","...wcccwwww..",
		"..wcccccccd..","..ddddcccd...",
		".....wccd....","....wccd.....","....wcd......",
		"...wcd.......","...w........."
	],
	16:[
		"......w......","......w......",".....wcw.....",
		"..w..wcw..w..","...wcccccw...","..wccwwwccw..",
		"wwcccwwwcccww","..wccwwwccw..","...dccdccd...",
		"..d..dcd..d..",".....dcd.....","......d......",
		"......d......"
	],
	8:[
		"......w......",".....wcw.....","....wcccw....",
		".c..wcccd..c.","c...wcccd...c","c...wcccd...c",
		"c...wcccd...c","c...wcccd...c",".c..wcccd..c.",
		"....wcccd....","...wcccccd...","..ddddddddd..",
		"............."
	],
	1:[
		".............","......wwww...",".....wccccw..",
		"....wcccddcw.","...wcccd..w..","...wcccd.....",
		"..wcccccd...w",".wcccwcccd.wc","wcccw.wccwwcc",
		"dccd...wccccd","..d.....dddd.","...www..wwww.",
		".wcccdwwcccd."
	],
	4:[
		"......w......",".....wcw.....","....wcwcw....",
		"...w..c..w...","..ccccccccc..",".cd...w...dc.",
		".c.w..w..w.c.","cd..w.w.w..dc",".....wcw.....",
		"......c......",".....ccc.....","....cdcdc....",
		"......d......"
	],
	2:[
		"......w......","......cw.....",".....dccw....",
		"...w.ccccw...",".w.cdccccd...",".cdccwcccd.w.",
		".dcccwwccdcc.","dcccwwwwcccd.","dccwwwwwwccd.",
		".ccwwwcwwcc..",".dccwwwwccd..","..ddccccdd...",
		"....dddd....."
	]
}
var glyphs={}

func _glyph(id):
	if not glyphs.has(id):
		var img=Image.create(13,13,false,Image.FORMAT_RGBA8)
		var colors={"w":Color("fff5d7"),"c":TINT[id],"d":TINT[id].darkened(0.42),"o":Color("ed9955")}
		for y in 13:
			var line=GLYPHS[id][y]
			for x in 13:
				if line[x]!=".": img.set_pixel(x,y,colors[line[x]])
		glyphs[id]=ImageTexture.create_from_image(img)
	return glyphs[id]

func mirror(g,at):
	g.sprite(_glyph(g.IMPRINT),at,2)

func _seal(g,p,id,lit,next_up):
	var color=TINT[id]
	var radius=26 if lit else 23
	var level=1.0 if lit else (0.64 if next_up else 0.34)
	g.draw_circle(p,radius+4,Color(g.INK,0.84))
	g.draw_arc(p,radius+3,0,TAU,8,Color(g.GOLD,level*0.68),2)
	g.draw_arc(p,radius-2,0,TAU,8,Color(color,level),2)
	for i in 4:
		var point=p+Vector2.from_angle(PI/2*i)*(radius+3)
		g.diamond(point,4,Color(g.GOLD,level))
	g.sprite(_glyph(id),p,2,Color(Color.WHITE,level))

func _dial(g):
	var center=g.CENTER
	var bronze=Color("d09b5b40")
	var steel=Color("b9a9ed36")
	# Nest the dial around the old rune carved into the forest.
	for i in 12:
		var a=i*PI/6
		var d=Vector2.from_angle(a)
		g.draw_arc(center,170,a+0.042,a+PI/6-0.042,9,bronze,3)
		g.draw_arc(center,182,a+0.065,a+PI/6-0.065,9,steel,2)
		g.draw_line(center+d*151,center+d*186,bronze,3)
		g.diamond(center+d*191,6,bronze)
		for j in range(1,5):
			var tick=d.rotated(j*PI/30)
			g.draw_line(center+tick*172,center+tick*177,steel,2)
	# Keep the same physical slot for each road, including short itineraries.
	# During the dock wave the seal at three o'clock looks like a third
	# target directly beside the far bell. Keep only the two live bells.
	if g.bell_kind in [g.DOCK,g.TOMB,g.SAW,g.POWDER]: return
	var queued=g.next_bell()
	for id in g.bell_roads:
		var angle=ANGLES[id]
		var p=center+Vector2.from_angle(angle)*179
		_seal(g,p,id,g.bell_kind==id,g.bell_kind==0 and queued==id)

func _chimes(g):
	# Bronze bells along the outer edge stay outside the playable rectangle.
	for side in [-1,1]:
		var x=640+side*607
		var y=128
		for i in 9:
			g.draw_rect(Rect2(x-2,67+i*7,5,9),Color("96645387"),i%2==1)
		var color=TINT[g.bell_kind] if g.bell_kind else Color("a38465")
		for i in 3:
			var p=Vector2(x+side*(i-1)*13,y+abs(i-1)*19)
			g.draw_line(Vector2(x,110),p,Color("c8945c91"),2)
			g.sprite(g.bell,p,2 if i==1 else 1,Color(Color.WHITE,0.9 if g.bell_kind else 0.52))
			g.diamond(p+Vector2.DOWN*(13 if i==1 else 8),3,color)

func floor_art(g):
	if g.bell_roads.is_empty(): return
	_dial(g)
	_chimes(g)
	if g.bell_kind in [g.SAIL,g.QUARRY,g.IMPRINT,g.WELL,g.ROLLER,g.RIVER,g.ALLEY,g.GALE,g.DOCK,g.TOMB,g.SAW,g.POWDER]: return
	var lanes=g.bell_lanes
	if lanes.id==0 or lanes.rects.is_empty(): return
	# Reuse the exact outlying road telegraphs, then mark the primary lane.
	g.route_art.draw_lanes(g,lanes)
	var strip=lanes.rects[0]
	if g.bell_forge.safe and strip==g.bell_forge.lane: return
	var clean=lanes.resonant and lanes.escaped
	var color=g.MINT if clean else g.GOLD
	var p=strip.get_center()
	var d=lanes.direction
	var end=(strip.size.x if lanes.id==1 else strip.size.y)*0.5
	for side in [-1,1]:
		var tip=p+d*side*(end-22)
		if tip.y<133 and absf(tip.x-640)<234:
			# Keep the upper furnace marker below the message and off the arrow.
			tip.y=153
			tip.x+=minf(strip.size.x*0.28,55)
		g.diamond(tip,21,g.INK)
		g.diamond(tip,19,color)
		g.diamond(tip,16,g.INK)
		g.sprite(g.bell,tip,2)

func warning(g):
	if g.boss==null or g.bell_kind==0: return
	var kind=g.bell_kind
	# The mirror landing and the hunter's imprint each have their own
	# bearing. The generic clock would cover the keeper's target brackets.
	if kind in [g.IMPRINT,g.WELL,g.ROLLER,g.RIVER,g.ALLEY,g.GALE,g.DOCK,g.TOMB,g.SAW,g.POWDER]: return
	if kind==g.QUARRY:
		# The rock has its own countdown and five rays. Place the quarry
		# glyph behind the boss during aim, clear of the stone and the hunter.
		var q=g.bell_quarry
		if q.phase not in ["track","lock"]: return
		for axis in [-q.dir,q.dir.orthogonal(),-q.dir.orthogonal()]:
			var pos=(q.source+axis*87).round()
			if not g.FIELD.grow(-16).has_point(pos) or pos.distance_to(g.hero)<56: continue
			if pos.y<138 and absf(pos.x-640)<256: continue
			g.draw_circle(pos,20,g.INK)
			g.draw_arc(pos,18,0,TAU,8,TINT[kind],2)
			g.sprite(_glyph(kind),pos,2)
			break
		return
	var charge=clampf(1-g.boss.windup/maxf(0.001,g.bell_windup),0,1)
	var lanes=g.bell_lanes
	var clean=kind in [1,2] and lanes.resonant and lanes.escaped
	var color=g.MINT if clean else TINT[kind]
	var center=g.boss.p-Vector2(0,15)
	# Sound builds at the sides of the hood. Leave the face and bell uncovered.
	for side in [-1,1]:
		var angle=0.0 if side==1 else PI
		for i in (1 if g.subtle else 3):
			var pulse=0.0 if g.subtle else fposmod(charge*2+i/3.0,1)
			var r=64+29*pulse
			var width=0.42+charge*0.23
			g.draw_arc(center,r,angle-width,angle+width,12,Color(color,1-pulse),3)
	# A twelve-notch countdown and the same rune as the ground dial.
	var sign_x=1 if g.hero.x<center.x else -1
	if center.x<143: sign_x=1
	elif center.x>1137: sign_x=-1
	var at=center+Vector2(sign_x*72,47 if center.y<172 else -48)
	if at.y>606: at.y=606
	g.draw_circle(at,24,g.INK)
	for i in 12:
		var a=i*TAU/12-PI/2
		var lit=i<charge*12
		g.draw_arc(at,21,a+0.05,a+0.45,4,color if lit else g.BLUE,4)
	g.sprite(_glyph(kind),at,2)
