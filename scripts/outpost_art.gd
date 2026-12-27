extends RefCounted

# Fixed pixel art, cached per game view. Scenery never consumes the hunt RNG.
const INKS={
	"#":"080e22", "b":"213156", "s":"52628a", "c":"91abc9", "w":"fff5d7",
	"v":"49396b", "p":"755a97", "r":"dc3c57", "h":"79324c", "y":"f9c663",
	"a":"9e6941", "d":"483043", "t":"ae8761", "f":"3ca7d4", "i":"82eff9"
}
const ART={
	"warden":[
		".......rrr.......","......ryhhr......",".....#h#..h......",
		"....#ccs#........","...#csysbs#......","..#csbybbss#.....",
		"..#bbbbbbbb#...c.",".#sy######ys#.cw.",".#byrwr#rwyb#.cs.",
		".#bbyssysyb#..cy.","..##cyyyc##...a..",".#csbrrrhsc##.a..",
		"#sbbysssybbsc#a..","#bybbyyybbbyb#a..",".###bbbbb##by#a..",
		"..#sbrhrbs###.a..","..#sbb#bbs#...a..",".#cbs#.#sbc#..a..",
		".#####.#####....."
	],
	"shield":[
		".....y.....","..yyywyyy..","#ysscycssy#","#ysbbybbsy#",
		"#ybvvyvvby#","#yvvyyyvvy#","#yvywywyvy#","#yvvywyvvy#",
		"#yvvvyvvvy#",".ybvvyvvby.",".#ysbybsy#.","..#ysysy#..",
		"...#aya#...",".....#....."
	],
	"pennant":[
		"yyyyyyyyyyy","addddddddda","ahrhrrrhrha","ahrhrrrhrha",
		"ahrrryrrrha","ahrryrrrrha","ahryrrryrha","ahryrrrrrha",
		"ahrryryrrha","ahrrryrrrha","ahrhrrrhrha","ahhhrhrhhha",
		"ahhhdhdhhha","ahhd...dhha","ahd.....dha","ad.......da"
	],
	"bolts":[
		"...c..c..c...",".c.swsc..wc..",".wc.cscccs.c.",".csa.ssa.scs.",
		"..as.a.a.sas.","..as.a.a.aa..",".###########.","#ttttttttttt#",
		"#abdddadddba#","#sataaaataas#","#abdtdddtdba#","#abddtttddba#",
		"#abdtdadtdba#","#sataaaataas#","#taaaaaaaaat#",".###########."
	],
	"sconce":[
		".....i...","..f..if..","..f.ifff.",".ffiiffi.",".fiiiiif.",
		".fiiwwif.",".ffwwwif.","..fiwif..",".aaaaaaa.",".#sb#bs#.",
		"..#aya#..","...#b#...","...#s#...","...###..."
	]
}
var stamps={}
var ground
var watch_side=1
var rack_side=1

func _stamp(key):
	if not stamps.has(key):
		var rows=ART[key]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var k=rows[y][x]
				if k!=".": img.set_pixel(x,y,Color(INKS[k]))
		stamps[key]=ImageTexture.create_from_image(img)
	return stamps[key]

func _block(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _tower(img,x,y,w):
	_block(img,x,y,w,11,"080e20")
	_block(img,x+1,y,w-2,9,"1d2946")
	_block(img,x+1,y,w-2,5,"33405e")
	_block(img,x+1,y,w-2,1,"596683")
	_block(img,x+2,y+6,2,3,"465273")
	_block(img,x+w-4,y+6,2,3,"121d35")

func _masonry():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=36015
	img.fill(Color("091124"))
	# Split courses, bevels, chipped stone and fine cracks.
	for row in 15:
		var y=41+row*18
		var x=21
		while x<619:
			var w=mini(619-x,rng.randi_range(24,53))
			if 619-x-w<16: w=619-x
			var color=["131e37","121d35","101b32","142039"][rng.randi_range(0,3)]
			_block(img,x+1,y+1,w-1,17,color)
			_block(img,x+2,y+1,w-4,1,"23304b")
			_block(img,x+1,y+2,1,14,"1a2845")
			_block(img,x+w-2,y+2,1,15,"0d172f")
			_block(img,x+2,y+16,w-4,1,"0e1930")
			for i in 11:
				_block(img,x+rng.randi_range(3,w-6),y+rng.randi_range(3,15),rng.randi_range(1,3),1,"192640" if i%2 else "0f1932")
			if rng.randf()<0.24:
				var cut=x+rng.randi_range(5,w-10)
				for j in 5: _block(img,cut+j,y+1+j*2,2,2,"0b1429")
				_block(img,cut+2,y+5,6,1,"0b1429")
			x+=w
	for y in [34,309]:
		_block(img,17,y,606,10,"26314e")
		_block(img,17,y+7,606,2,"10152b")
		for x in range(20,612,24):
			_tower(img,x,y,15)
	for x in [11,609]:
		for y in range(40,307,12): _tower(img,x,y,20)
		for y in range(44,303,44): _tower(img,x-4,y,28)
		for y in [36,306]: _tower(img,x-7,y,34)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if ground==null: ground=_masonry()
	g.draw_texture_rect(ground,g.SCREEN,false)
	# A faded lunar crest, with a flight of three arrows aimed down the walk.
	var c=Color("7283ad38")
	var p=g.CENTER
	g.draw_arc(p,105,0,TAU,32,c,4)
	g.draw_arc(p,98,0,TAU,32,c,2)
	g.draw_arc(p+Vector2(0,-20),58,0.1,PI-0.1,24,c,8)
	for i in [-1,0,1]:
		var tip=p+Vector2(i*24,-69+abs(i)*20)
		g.draw_line(tip,tip+Vector2.DOWN*142,c,4)
		for side in [-1,1]:
			g.draw_line(tip,tip+Vector2(side*10,14),c,5)
			g.draw_line(tip+Vector2(0,124),tip+Vector2(side*8,138),c,5)
	for side in [-1,1]:
		var x=640+side*601
		for y in [169,354,535]:
			var at=Vector2(x,y)
			g.draw_circle(at,41,Color("39a8ed16"))
			g.draw_circle(at,27,Color("69dfff1e"))
			g.sprite(_stamp("sconce"),at,3)
			if not g.subtle:
				for i in 3:
					var t=fposmod(g.elapsed*1.1+i/3.0,1)
					g.draw_rect(Rect2(x+roundf(8*sin(i*6+t*8)),y-14-roundf(t*19),3,4),Color(g.MINT,1-t))
		for y in [92,605]: g.sprite(_stamp("bolts"),Vector2(x+side*3,y),3)
		for j in [248,490]: g.sprite(_stamp("pennant"),Vector2(640+side*j,94),3,Color("c3b8d3"))
		for y in [86,615]:
			for i in 4: g.diamond(Vector2(640+side*(33+i*24),y),4,Color("8e744f"))

func _chevron(g,tip,d,length,color,width):
	for s in [-1,1]:
		g.draw_line(tip,tip-d.rotated(s*0.7)*length,color,width)

func _bow(g,p,d,color):
	# Brass pivot, curved wooden limbs, taut bowstring and a steel quarrel.
	var normal=d.orthogonal()
	g.draw_circle(p+Vector2(0,5),32,Color("060b19cf"))
	g.draw_circle(p,29,g.INK)
	g.draw_arc(p,25,0,TAU,8,Color("66536b"),6)
	g.draw_arc(p,23,0,TAU,8,color,2)
	for side in [-1,1]:
		var tip=p+normal*side*39-d*8
		var shoulder=p+normal*side*24+d*11
		var limb=PackedVector2Array([tip,shoulder,p+d*16])
		g.draw_line(tip,p-d*23,g.INK,4)
		g.draw_line(tip,p-d*23,Color("efdcbd"),1)
		g.draw_polyline(limb,g.INK,12)
		g.draw_polyline(limb,Color("995431"),8)
		g.draw_polyline(limb,Color("db9f55"),4)
		g.diamond(tip,5,color)
	g.draw_line(p-d*27,p+d*26,g.INK,16)
	g.draw_line(p-d*26,p+d*24,Color("a66e4a"),12)
	g.draw_line(p-d*23,p+d*39,g.INK,7)
	g.draw_line(p-d*23,p+d*38,g.WHITE,3)
	_chevron(g,p+d*40,d,16,g.INK,9)
	_chevron(g,p+d*40,d,15,color,5)
	g.diamond(p,10,g.INK)
	g.diamond(p,7,color)
	g.diamond(p,3,g.WHITE)

func _salvo(g,o):
	var t=clampf(1-o.left/o.warning,0,1)
	var hot=g.RED if t<0.75 else Color("ff967b")
	for d in o.dirs:
		var length=1490.0
		for axis in 2:
			if absf(d[axis])<0.0001: continue
			var edge=g.FIELD.end[axis] if d[axis]>0 else g.FIELD.position[axis]
			length=minf(length,(edge-o.p[axis])/d[axis])
		var start=o.p+d*40
		var end=o.p+d*length
		g.draw_line(start,end,Color(g.RED,0.13),13)
		g.draw_dashed_line(start,end,g.INK,5,9)
		g.draw_dashed_line(start,end,hot,2,9)
		_chevron(g,start.lerp(end,t),d,13,hot,4)

func _occupied(g,p,span):
	if absf(p.x-g.hero.x)<span and absf(p.y-g.hero.y)<44: return true
	for z in g.zones:
		if z.k=="shade" and z.t>0 and absf(p.x-z.p.x)<span and absf(p.y-z.p.y)<42: return true
	return false

func _watch(g,o):
	# A small lookout fixed to the parapet, distinct from the full-sized
	# attacking shade at its cast position. Change sides only if obscured.
	var at=o.p+Vector2(watch_side*59,-5)
	var opposite=o.p+Vector2(-watch_side*59,-5)
	if _occupied(g,at,43) and not _occupied(g,opposite,43):
		watch_side=-watch_side
		at=opposite
	var hue=g.HUES[o.sentry]
	g.draw_circle(at+Vector2.DOWN*11,19,g.INK)
	g.draw_arc(at+Vector2.DOWN*11,16,0,TAU,8,hue,3)
	var flutter=0 if g.subtle else roundf(sin(g.elapsed*9)*2)
	var pole=at+Vector2(watch_side*14,0)
	g.draw_rect(Rect2(pole.x-2,pole.y-30,4,43),g.INK)
	g.draw_rect(Rect2(pole.x-1,pole.y-30,2,43),g.GOLD)
	for i in 5:
		g.draw_rect(Rect2(pole.x+watch_side*(i*3+2)-2,pole.y-27+roundf(flutter*i/4),4,11-i),hue)
	g.diamond(pole+Vector2.UP*30,4,g.WHITE)
	g.sprite(g.players[o.sentry],at,2,Color("e8faff"),watch_side>0)
	# A gold-edged guard clasp remains visible even after the thief's notice.
	var clasp=at+Vector2(0,16)
	g.diamond(clasp,10,g.INK)
	g.diamond(clasp,8,hue)
	g.diamond(clasp,5,g.INK)
	var blocked=g.thief.guarded and o.phase=="held" and o.captured==1
	g.diamond(clasp,3,g.MINT if blocked else g.WHITE)
	if blocked and g.thief.notice_left>0:
		g.sprite(_stamp("shield"),clasp,2)

func _rack(g,o,ammo):
	# The shot order is frozen at the tower. Never derive it from the current
	# hand: charging the tower, changing masks and firing may all be separate.
	var center=o.p+Vector2(0,rack_side*58)
	var opposite=o.p+Vector2(0,-rack_side*58)
	if _occupied(g,center,67) and not _occupied(g,opposite,67):
		rack_side=-rack_side
		center=opposite
	var width=ammo*20+6
	g.draw_rect(Rect2(center.x-width*0.5,center.y-13,width,26),g.INK)
	for i in ammo:
		var id=o.shooter(i+1)
		if id<0: continue
		var ready=i==o.fired
		var at=center+Vector2((i-(ammo-1)*0.5)*20,0)
		# A late station cannot change an arrow that has already left the bow.
		if i<o.fired:
			g.diamond(at,5,g.BLUE)
			g.diamond(at,3,g.INK)
			continue
		var col=g.HUES[id]
		if ready:
			g.draw_rect(Rect2(at.x-10,at.y-13,20,26),g.GOLD,false,2)
		g.draw_texture_rect_region(g.players[id],Rect2(at-Vector2(8,9),Vector2(16,10)),
			Rect2(0,0,16,10))
		var tip=at+Vector2(6,6)
		g.draw_line(at+Vector2(-6,6),tip,col,3)
		_chevron(g,tip,Vector2.RIGHT,6,col,3)

func machine(g,machine_state=null):
	var o=g.outpost if machine_state==null else machine_state
	if not o.active or o.phase=="idle": return
	# The Keeper's echo has no companion slots.
	var staffed=machine_state==null and o.sentry>=0 and o.phase in ["open","held"]
	var color=g.GOLD
	var radius=o.radius
	if o.phase=="open":
		g.draw_circle(o.p,radius,Color(color,0.10))
		g.draw_arc(o.p,radius,0,TAU,48,g.INK,8)
		g.draw_arc(o.p,radius,0,TAU,48,color,3)
		for i in 4:
			var dir=Vector2.from_angle(i*PI/2)
			var offset=0 if g.subtle else 3*sin(g.elapsed*6)
			_chevron(g,o.p+dir*(radius-13+offset),-dir,11,color,3)
		if o.progress>0:
			var finish=clampf(o.progress,0,1)*TAU-PI/2
			g.draw_arc(o.p,radius-6,-PI/2,finish,48,g.MINT,6)
			g.diamond(o.p+Vector2.from_angle(finish)*(radius-6),6,g.WHITE)
	elif o.phase=="held":
		color=g.HUES[o.owner]
		var ammo=int(o.rules.shots)
		if staffed:
			color=g.HUES[o.shooter(clampi(o.fired,1,ammo))]
		else:
			if machine_state==null and g.free_build.active and g.SHADE in g.free_build.links and o.fired<ammo:
				for i in 12:
					var a=i*PI/6
					g.draw_arc(o.p,radius,a+0.06,a+0.45,6,Color(g.GOLD,0.82),3)
			for i in ammo:
				var at=o.p+Vector2(14*(i-(ammo-1)*0.5),48)
				g.diamond(at,7,g.INK)
				g.diamond(at,5,color if i<ammo-o.fired else g.BLUE)
	elif o.phase=="hostile":
		color=g.RED
		_salvo(g,o)
		g.draw_arc(o.p,50,-PI/2,-PI/2+o.left/o.warning*TAU,40,g.RED,4)
	_bow(g,o.p,o.aim,color)
	if staffed:
		_watch(g,o)
		_rack(g,o,int(o.rules.shots))

func monster(g,e):
	var stunned=e.breath>0 and e.ice<=0
	var at=e.p+Vector2.DOWN*(5 if stunned else roundf(2*sin(g.elapsed*7+e.phase)))
	var flip=e.dir.x<0
	var tint=Color(1.3,1.8,2.8) if e.ice>0 else Color.WHITE
	if e.hurt>0: tint=Color(5,5,5)
	g.sprite(_stamp("warden"),at,3,tint,flip)
	var shield=at+Vector2(-13 if flip else 13,8)
	if stunned:
		shield.y+=9
		tint=Color(tint,0.48)
	elif e.windup>0 or e.charge>0:
		shield=at+e.dir*19+Vector2(0,5)
		if e.windup>0 and not g.subtle: tint=Color(1.4,1.15,1.1)
	g.sprite(_stamp("shield"),shield,2,tint)

func warning(g,e):
	if e.windup<=0 and (e.charge<=0 or e.shield_hit): return
	var rule=g.foes.rules.warden
	var start=e.launch if e.windup>0 else e.p
	var r=rule.radius
	var accent=g.MINT if e.lured else g.GOLD
	var color=g.RED if e.windup>0.22 else Color("ff896a")
	var wash=Color(g.RED,0.16 if e.windup>0.22 else 0.24)
	var angle=e.dir.angle()
	g.draw_line(start,e.lock,wash,r*2)
	for side in [-1,1]:
		var delta=e.dir.orthogonal()*side*r
		var center=e.lock if side==1 else start
		var arc=angle-PI/2*side
		g.draw_line(start+delta,e.lock+delta,g.INK,6)
		g.draw_line(start+delta,e.lock+delta,color,3)
		g.draw_arc(center,r,arc,arc+PI,16,g.INK,6)
		g.draw_arc(center,r,arc,arc+PI,16,color,3)
		var cap=PackedVector2Array([center])
		for j in 17: cap.append(center+Vector2.from_angle(arc+PI*j/16)*r)
		g.draw_colored_polygon(cap,wash)
	var t=clampf(1-e.windup/rule.windup,0,1)
	for i in 3:
		var p=start.lerp(e.lock,(i+0.75)/3)
		_chevron(g,p,e.dir,16,accent if t*3>=i+0.75 else color,4)
	monster(g,e)
	if e.windup>0:
		var tag=e.p-Vector2(0,70 if e.mark>0 else 49)
		if tag.y<124: tag=e.p+Vector2(0,53)
		if tag.distance_to(g.hero)>66:
			g.draw_rect(Rect2(tag-Vector2(35,12),Vector2(70,24)),Color("070e20ed"))
			g.mid(rule.name,tag.x,tag.y+6,16,accent,true)
