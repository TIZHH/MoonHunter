extends RefCounted

# Brass induction coils, blue ceramic caps and a hooked conductor's glove.
const PALETTE={
	"#":"080c20","d":"252040","b":"3e4479","v":"8068b7","o":"9c4d28",
	"y":"ffb545","w":"fff0bd","s":"4485bb","c":"65e4ef","h":"e5ffff"
}
const WIRER=[
	"...c...............","..chc.....y......c.","..#s#....#wy....chc",
	".#yoy#..#byv#...#s#","..#b#..#bvvvb#..#y#",".#yoy##byyyyyb#.#s#",
	"..#b##ysbbdddo##yoy",".#yoy#b##cccc#d##s#",".#dod#b#ww#ww#b#bbb",
	".#yoy#v#ddydd#v#yoy",".#bdb#ob##yy#bo##s#","..#d#bbyocccoybd#y#",
	"...#vbd#oyyyob#vvb#","..#bsy#dbocsod#ysy#","..#occ#bbhyhbb#cco#",
	"...###dbsyyybsb###.",".....#byobdbyoy#...","....#bvod#.#dovb#..",
	"....#bbb#...#bbb#..","....#yyo#...#oyy#..",".....###.....###..."
]
const TERMINAL=[
	".....c.....","....chc....","...#chc#...","...#sss#...",
	"..#ywwwy#..","...#bob#...","..#oyyyo#..","...#bob#...",
	"..#oyyyo#..",".#bbvvvbb#.","#yyobbboyy#","###########"
]
var textures={}
var deck

func _texture(id):
	if textures.has(id): return textures[id]
	var rows=WIRER if id=="wirer" else TERMINAL
	var width=rows[0].length()
	var img=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in width:
			var k=rows[y][x]
			if k!=".": img.set_pixel(x,y,Color(PALETTE[k]))
	textures[id]=ImageTexture.create_from_image(img)
	return textures[id]

func _rect(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _board(img,rng,x,y,w,h):
	var wood=["212038","222339","1b2039","232038"]
	_rect(img,x,y,w,h,"0b1023")
	_rect(img,x+1,y+1,w-2,h-2,wood[rng.randi_range(0,3)])
	_rect(img,x+1,y+1,1,h-2,"3b354d")
	_rect(img,x+1,y+1,w-2,1,"49415b")
	for i in 9:
		var yy=rng.randi_range(4,h-7)
		var xx=rng.randi_range(3,w-3)
		_rect(img,x+xx,y+yy,1,mini(h-yy-1,rng.randi_range(4,27)),"17172f" if i%2 else "2c2a43")
	for a in [x+3,x+w-5]:
		for b in [y+5,y+h-7]:
			_rect(img,a,b,2,2,"111125")
			_rect(img,a,b,1,1,"675367")

func _pylon(img,x,y):
	_rect(img,x-5,y-8,11,21,"081021")
	_rect(img,x-3,y-8,7,19,"30405b")
	_rect(img,x-2,y-6,2,17,"49718d")
	for dy in [-5,3,8]:
		_rect(img,x-5,y+dy,11,3,"774742")
		_rect(img,x-5,y+dy,11,1,"b48860")
	_rect(img,x-4,y-9,9,5,"105777")
	_rect(img,x-3,y-10,7,4,"47b6ce")
	_rect(img,x-1,y-11,3,3,"cffafa")

func _gorge():
	# The storm is visible through gaps between the hanging boards.
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=4808
	for x in 640:
		var band=sin(x*0.025)*0.5+0.5
		img.fill_rect(Rect2i(x,0,1,360),Color("092341").lerp(Color("126577"),band))
	for i in 1550:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(23,326)
		_rect(img,x,y,rng.randi_range(2,6),rng.randi_range(8,31),"103953" if i%4 else "175670")
	for side in [-1,1]:
		for i in 36:
			var x=rng.randi_range(0,35)
			var y=rng.randi_range(0,327)
			var h=rng.randi_range(11,74)
			if side==1: x=639-x
			_rect(img,x-5,y,10,h,"0d1c39")
			_rect(img,x-3,y,6,h,"162d48")
			_rect(img,x-6,y,13,3,"265775")
	# Three continuous rows of planks with irregular ends and visible lashings.
	for i in 33:
		var x=24+18*i
		var top=rng.randi_range(45,54)
		var bottom=rng.randi_range(298,309)
		var seam=124+rng.randi_range(-9,9)
		var joint=223+rng.randi_range(-9,9)
		_board(img,rng,x,top,18,seam-top)
		_board(img,rng,x,seam+1,18,joint-seam-1)
		_board(img,rng,x,joint+1,18,bottom-joint)
		for edge in [top+13,bottom-17]:
			for offset in [0,4]:
				_rect(img,x+2,edge+offset,14,2,"523844")
				_rect(img,x+2,edge+offset,13,1,"805a55")
	for edge in [49,301]:
		for segment in 11:
			var start=24+segment*54
			for j in 54:
				var y=edge+roundi(sin(PI*j/54.0)*6)
				_rect(img,start+j,y,1,4,"090e21")
				_rect(img,start+j,y,1,1,"58809b")
				_rect(img,start+j,y+1,1,1,"2b4662")
		for i in 12: _pylon(img,24+i*54,edge)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if deck==null: deck=_gorge()
	g.draw_texture_rect(deck,g.SCREEN,false)
	if g.subtle: return
	# Keep distant flashes in the ravine, never across the playable planks.
	for i in 4:
		var t=fposmod(g.elapsed*0.52+i*0.38,1.0)
		if t>0.28: continue
		var x=17 if i%2==0 else 1260
		var y=145+i*123
		var points=PackedVector2Array([Vector2(x-6,y-38),Vector2(x+7,y-9),Vector2(x-5,y-9),Vector2(x+9,y+23)])
		g.draw_polyline(points,Color("29c7db",0.38-t),10)
		g.draw_polyline(points,Color("9eefff",0.73-2*t),2)

func monster(g,e,p,tint):
	var w=g.wire
	if w.phase in ["warning","live"]:
		var hue=g.GOLD if w.phase=="warning" else (g.PALE if w.hit else g.RED)
		for i in 4:
			var a=i*PI/2
			g.draw_arc(p,35,a+0.22,a+1.35,9,g.INK,6)
			g.draw_arc(p,35,a+0.22,a+1.35,9,hue,3)
	g.sprite(_texture("wirer"),p,3,tint,e.dir.x<0)

func _color(g,w):
	if w.phase=="warning": return g.GOLD
	if w.phase=="return": return g.MINT
	return g.PALE if w.hit else g.RED

func ground(g):
	var w=g.wire
	if w.phase not in ["warning","live","return"] or w.a==w.b: return
	var color=_color(g,w)
	var dir=w.a.direction_to(w.b)
	var offset=dir.orthogonal()*w.width
	if w.phase!="return":
		# The rim describes the hunter's centre contact, not the metal core.
		var shade=Color(color,0.16 if w.phase=="live" and not w.hit else 0.07)
		g.draw_line(w.a,w.b,shade,w.width*2)
		for s in [-1,1]:
			var a=w.a+offset*s
			var b=w.b+offset*s
			if w.phase=="warning":
				g.draw_dashed_line(a,b,Color(color,0.82),2,9)
			else:
				g.draw_line(a,b,g.INK,4)
				g.draw_line(a,b,Color(color,0.92),2)
			var p=w.b if s>0 else w.a
			var start=dir.angle()-s*PI/2
			g.draw_arc(p,w.width,start,start+PI,18,color,2)
	g.draw_line(w.a,w.b,g.INK,w.rules.half_width*2)
	g.draw_line(w.a,w.b,Color("484568"),6)
	if w.phase=="warning":
		g.draw_dashed_line(w.a,w.b,color,3,12)
		# Current crawls down the wire during charging, then the whole line fires.
		g.draw_line(w.a,w.a.lerp(w.b,w.progress),color,4)
	else:
		g.draw_line(w.a,w.b,color,5)
	for p in [w.a,w.b]:
		if p==w.a and w.foe!=null: continue
		g.sprite(_texture("end"),p+Vector2.UP*10,3)
		g.diamond(p+Vector2.UP*23,7,g.INK)
		g.diamond(p+Vector2.UP*23,5,color)

func _electric(g,w,a,b):
	var dir=a.direction_to(b)
	var count=ceili(a.distance_to(b)/13.0)
	var step=0 if g.subtle else int(g.elapsed*13)
	var color=_color(g,w)
	var last=a
	for i in range(1,count+1):
		var at=a.lerp(b,float(i)/count)
		if i<count:
			var amount=sin(i*17+step*53)*w.rules.half_width
			at+=dir.orthogonal()*roundf(amount)
		if at.distance_squared_to(g.hero)>26*26:
			g.draw_line(last,at,color,6)
			g.draw_line(last,at,g.WHITE,2)
		last=at

func crossing(g,w):
	if g.dash_cd>0: return null
	var finish=g.dash_end(g.dash_heading())
	if finish.is_equal_approx(g.hero): return null
	# Match the finite crossing check. A dash starting inside the hot strip
	# or running out of time before it clears the far rim won't counter.
	var axis=w.a.direction_to(w.b)
	var before=axis.cross(g.hero-w.a)
	var after=axis.cross(finish-w.a)
	if absf(before)<w.width or after*signf(before)>-w.width: return null
	var exit_fraction=(absf(before)+w.width)/absf(before-after)
	if exit_fraction*g.hero.distance_to(finish)>g.hunter.dash_speed*w.left: return null
	var center=Geometry2D.segment_intersects_segment(g.hero,finish,w.a,w.b)
	if center==null: return null
	var offset=axis.dot(center-w.a)
	if offset<=0 or offset>=w.a.distance_to(w.b): return null
	return center

func _preview(g,w):
	var point_on_wire=crossing(g,w)
	if point_on_wire==null: return
	var dir=g.dash_heading()
	for distance in [14,26]:
		var point=point_on_wire+dir*distance
		if point.distance_to(g.hero)<34 or point.distance_to(w.a)<38 or point.distance_to(w.b)<24: continue
		if not g.FIELD.has_point(point): continue
		for s in [-1,1]:
			var tail=point-dir.rotated(0.75*s)*13
			g.draw_line(point,tail,g.INK,7)
			g.draw_line(point,tail,g.MINT,4)

func _relay(g,w):
	var post=g.wire_post(w.a,w.b)
	if post==null: return
	var foot=Geometry2D.get_closest_point_to_segment(post.p,w.a,w.b)
	var tint=g.HUES[g.STAG]
	if foot.distance_to(post.p)>25:
		g.draw_dashed_line(foot,post.p,Color(tint,0.9),2,5)
	for i in 4:
		var a=i*PI/2
		g.draw_arc(post.p,29,a+0.35,a+1.22,8,g.INK,5)
		g.draw_arc(post.p,29,a+0.35,a+1.22,8,tint,3)

func overlay(g):
	var w=g.wire
	if w.phase not in ["warning","live","return"] or w.a==w.b: return
	var dir=w.a.direction_to(w.b)
	var a=w.a+dir*36
	var b=w.b-dir*16
	if (b-a).dot(dir)<=0: return
	if w.phase!="return": _relay(g,w)
	if w.phase=="warning":
		var spark=a.lerp(b,w.progress)
		if spark.distance_to(g.hero)>28:
			g.diamond(spark,9,g.INK)
			g.diamond(spark,6,g.GOLD)
			g.diamond(spark,3,g.WHITE)
		return
	_electric(g,w,a,b)
	if w.phase=="live":
		_preview(g,w)
		return
	var current=b.lerp(a,w.progress)
	if current.distance_to(g.hero)>25:
		g.diamond(current,14,g.INK)
		g.diamond(current,11,g.MINT)
		g.diamond(current,6,g.WHITE)

func clock(g):
	var w=g.wire
	if w.phase not in ["warning","live","return"]: return
	var tag="电索蓄力"
	if w.phase=="live":
		tag="冲刺穿索" if g.dash_cd<=0 else "电索通电"
	elif w.phase=="return":
		tag="牵丝接地" if w.grounded else "电流反击"
	g.mid(tag,900,25,17,_color(g,w),true)
	g.mid("%.1f 秒"%(ceilf(maxf(w.left,0)*10)/10),900,48,16,g.WHITE,true)
