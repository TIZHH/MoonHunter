extends RefCounted

const COLORS={
	"#":"080f24","n":"1b2241","b":"3d4669","s":"8699bb","l":"c1d3f4",
	"m":"6c3445","r":"c53149","f":"fb6036","o":"b96135","y":"ffc358","w":"fff5cf"
}
const PIXELS={
	"driver":[
		".....#....#....","....#y#..#y#...","...#oy#nn#yo#..",
		"..#oyysbbsyyo#.",".#osbnnssbnys#.",".#ybbnnoooyyyo#",
		"..#so##yy##bo#.","..#sb#wfywf#o#.",".#nnb######no#.",
		"#bbbs#oyyyyo#..","#obnoy#####bs#.","#onrmrroyysbbo#",
		".#rrmr#bsb###o#","..####nyyn#..#."
	],
	"wagon":[
		"###.....###....###....###..","#so#####oyo####oyo####os#..",
		"#oyyyoyyyoyyyyyyoyyyoyyy#..","#obbb#rr#bsb#rr#bsb#rr#oy#.",
		"#onnb#yo#nnn#yy#nnn#oy#nb#.","#oyyoyyyyoyyyyyyoyyyyoyyy#.",
		".#mmonbnnoommrrmonbnonmo#..","..###os###oyyyo###so####...",
		"....###...#####...##......."
	],
	"beacon":[
		"..##...........##..","..#y###########y#..","..#ooyoyoyoyoyoo#..",
		"...#nb#nb#nb#nb#...","...#yooyoyoyoyy#...","....###########....",
		"...##sbbssbbbs##...","...#nnbbbbnnbbn#...","...#bnnbbbbnnbb#...",
		"..##s#########ss#..","..#bn#rrryrrr#bb#..","..#sn#rryyyrr#nb#..",
		"..#bb#ryryryr#bs#..","..#nb#rrryrrr#nb#..","..#bs#rryryrr#sb#..",
		".##ss#rmrmrmr#ss##.",".#nnb#########bnn#.","#bbbbbnnbbbnnbbbbb#",
		"#ssssbbbbssssbbbbs#","###################"
	]
}
var textures={}
var scenery

func _stamp(key):
	if not textures.has(key):
		var rows=PIXELS[key]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var k=rows[y][x]
				if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
		textures[key]=ImageTexture.create_from_image(img)
	return textures[key]

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _tower(img,x,y):
	_block(img,x-13,y-16,27,32,"131a33")
	_block(img,x-10,y-16,21,24,"31304d")
	for j in [-1,0,1]:
		_block(img,x+j*6-2,y-13,4,6,"b75741")
		_block(img,x+j*6-1,y-13,2,4,"ffd485")
	for i in 9:
		var w=6+i*2
		_block(img,x-w,y-25+i,w*2+1,1,"111832")
		_block(img,x-w,y-25+i,3,1,"586080")
	for side in [-1,1]:
		_block(img,x+19*side,y-20,2,5,"10162b")
		_block(img,x+17*side,y-9,5,2,"cf7149")
	_block(img,x-16,y-5,33,4,"11162c")
	_block(img,x-16,y-5,33,1,"876457")

func _track(img,y):
	_block(img,30,y-11,580,23,"161d36")
	for x in range(32,605,13):
		_block(img,x,y-11,5,23,"30283f")
		_block(img,x,y-11,1,23,"483348")
	for side in [-1,1]:
		var k=y+side*7
		_block(img,30,k-2,580,5,"0b132a")
		_block(img,30,k-1,580,2,"394059")
		_block(img,30,k-1,580,1,"54617d")
		for x in range(34,606,13): _block(img,x,k,2,2,"231c30")

func _station(g):
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=75031
	img.fill(Color("10152c"))
	for x in 640:
		var slope=40+roundi(5*sin(x*0.054)+4*cos(x*0.12))
		_block(img,x,26,1,slope-26,"6d5a7d")
		_block(img,x,slope,1,65-slope,"3f3e66")
		_block(img,x,12+roundi(slope*0.85),1,22,"212945")
	for y in [55,314]:
		_block(img,0,y,640,19,"11172e")
		for j in 65:
			_block(img,j*10,y-4,7,9,"121a36")
			_block(img,j*10,y-4,7,1,"535672")
		for x in [32,173,320,467,608]: _tower(img,x,y+3)
	for row in 15:
		for col in 23:
			var x=col*30-(row%2)*15
			var y=row*16+62
			_block(img,x,y,29,15,["1e2540","18223b","19223d"][rng.randi_range(0,2)])
			_block(img,x+1,y,27,1,"262c49")
			for i in 4:
				_block(img,x+rng.randi_range(1,19),y+rng.randi_range(2,13),rng.randi_range(3,8),1,"252b44")
	for x in [8,606]:
		for i in 13:
			var y=63+i*19
			_block(img,x,y,26,18,"101733")
			_block(img,x+2,y,22,16,"272742")
			_block(img,x+2,y,22,2,"59435b")
			if i%2==0:
				_block(img,x+7,y+4,11,10,"100f2a")
				_block(img,x+9,y+4,7,6,"a85039")
				_block(img,x+11,y+4,3,4,"ffad58")
	for offset in g.cart.rules.lanes: _track(img,roundi((g.CENTER.y+offset)*0.5))
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if scenery==null: scenery=_station(g)
	g.draw_texture_rect(scenery,g.SCREEN,false)
	if g.subtle: return
	for i in 25:
		var t=fposmod(g.elapsed*0.67+i*0.387,1)
		var x=41 if i%2 else 1239
		var p=Vector2(x+roundi(10*sin(i+t*7)),137+(i%7)*76-roundi(30*t))
		g.draw_rect(Rect2(p,Vector2(3,5)),Color(g.GOLD,0.7*sin(t*PI)))

func _fire(g,p,color):
	for j in range(-2,3):
		var h=21-4*abs(j)
		if not g.subtle: h+=roundi(4*sin(g.elapsed*15+j*5))
		g.draw_rect(Rect2(p.x+j*4-2,p.y-h,5,h),color)
		g.draw_rect(Rect2(p.x+j*4-1,p.y-h*0.54,3,h*0.54),g.WHITE)

func _cart(g,p,tint,ally):
	var s=g.cart
	var d=s.dir
	var hue=g.HUES[s.owner] if ally else g.FLAME
	var at=p.round()
	var turn=0.0 if g.subtle else s.progress*TAU*(17 if not ally else 10)
	var rider=at+d*9+Vector2.UP*13
	var brazier=at-d*20+Vector2.UP*6
	g.draw_circle(at+Vector2.DOWN*15,23,Color("080b1b80"))
	_fire(g,brazier,hue)
	g.draw_rect(Rect2(brazier-Vector2(12,1),Vector2(24,13)),g.INK)
	g.draw_rect(Rect2(brazier-Vector2(10,0),Vector2(20,4)),g.GOLD)
	if ally: g.sprite(g.players[s.owner],rider,3,tint,d.x<0)
	else: g.sprite(_stamp("driver"),rider,3,tint,d.x<0)
	g.sprite(_stamp("wagon"),at+Vector2.DOWN*7,3,tint,d.x<0)
	for signum in [-1,1]:
		var wheel=at+d*21*signum+Vector2.DOWN*19
		g.draw_circle(wheel,12,g.INK)
		g.draw_arc(wheel,9,0,TAU,8,Color("c77845")*tint,3)
		for j in 4:
			var axis=Vector2.from_angle(turn*d.x+j*PI/2)
			g.draw_line(wheel,wheel+axis*8,g.PALE,2)
		g.diamond(wheel,5,hue)
	g.diamond(at+Vector2.DOWN*9,7,g.INK)
	g.diamond(at+Vector2.DOWN*9,5,hue)

func enemy(g,e,p,tint):
	if e.hp>0: _cart(g,p,tint,false)

func _beacon(g,at,lit):
	var p=at+Vector2.UP*9
	g.sprite(_stamp("beacon"),p,3,Color.WHITE if lit else Color("a5aecb"))
	if lit: _fire(g,p+Vector2.UP*26,g.FLAME)
	else: g.diamond(p+Vector2.UP*23,5,g.GOLD)

func _arrows(g,a,b,hue):
	if absf(a.x-b.x)<55: return
	var count=ceili(absf(b.x-a.x)/118)
	var d=a.direction_to(b)
	for i in count:
		var at=a.lerp(b,(i+0.5)/count)
		if at.distance_to(g.hero)<32: continue
		for side in [-1,1]:
			var tail=at-d.rotated(side*0.7)*13
			g.draw_line(tail,at,g.INK,6)
			g.draw_line(tail,at,hue,3)

func _zone(g,s):
	var nose=s.p.x+s.dir.x*s.rules.front
	var rect=Rect2(minf(s.p.x,nose),s.p.y-s.rules.side,s.rules.front,s.rules.side*2)
	var color=g.MINT if s.blocking(g.hero) else g.GOLD
	g.draw_rect(rect,Color(color,0.13))
	g.draw_rect(rect,g.INK,false,6)
	g.draw_rect(rect,color,false,2)
	for side in [-1,1]:
		var corner=Vector2(nose,s.p.y+side*s.rules.side)
		g.draw_line(corner,corner-s.dir*15,color,5)
		g.draw_line(corner,corner-Vector2.DOWN*side*15,color,5)
	# The shield is on the floor, under the hunter. Hide it once occupied.
	var center=s.p+s.dir*s.rules.front*0.68
	if center.distance_to(g.hero)>31:
		g.diamond(center,16,g.INK)
		g.diamond(center,13,color)
		for dx in [-3,3]:
			g.draw_rect(Rect2(center.x+dx-1,center.y-6,3,12),g.INK)

# Keep the leading edge of the actual sweep visible even at low effects.
func _prow(g,s,hue,radius):
	var tip=s.p+s.dir*43
	var edge=Vector2.DOWN*radius
	match s.owner:
		g.FOX:
			var arc=PackedVector2Array([s.p-edge,tip-edge*0.5,tip+s.dir*10,tip+edge*0.5,s.p+edge])
			g.draw_polyline(arc,g.INK,8)
			g.draw_polyline(arc,hue,5)
			g.draw_polyline(arc,g.WHITE,2)
		g.CROW:
			for i in range(-1,2):
				var spike=tip+edge*i*0.77-s.dir*(abs(i)*9)
				g.diamond(spike,11,g.INK)
				g.diamond(spike,9,hue)
				g.diamond(spike+s.dir*3,4,g.WHITE)
		g.WOLF:
			for side in [-1,1]:
				_fire(g,tip+edge*side*0.6+Vector2.DOWN*10,hue)
		g.STAG:
			var axis=PackedVector2Array([tip-edge,tip-s.dir*10-edge*0.17,tip+s.dir*7-edge*0.17,tip+edge])
			g.draw_polyline(axis,g.INK,8)
			g.draw_polyline(axis,hue,5)
			g.draw_polyline(axis,g.WHITE,2)

func draw(g):
	var s=g.cart
	if s.phase=="idle":
		if s.notice_left>0 and s.owner<0: _beacon(g,s.end,true)
		elif s.index<s.rules.events.size() and s.rules.events[s.index]-g.elapsed<=1.0:
			var y=g.CENTER.y+s.rules.lanes[s.index]
			var a=Vector2(g.FIELD.position.x+s.rules.inset,y)
			var b=Vector2(g.FIELD.end.x-s.rules.inset,y)
			var right=s.index%2==0
			_beacon(g,b if right else a,false)
			_arrows(g,a if right else b,b if right else a,g.GOLD)
		return
	if s.phase=="delivery":
		var left=s.p.distance_to(s.end)
		_beacon(g,s.end,left<200)
		if left>s.rules.front+90:
			var a=s.p+s.dir*(s.rules.front+8)
			var b=s.end-s.dir*39
			_arrows(g,a,b,g.GOLD)
		_zone(g,s)
	elif s.phase=="return":
		var radius=s.width()
		var hue=g.HUES[s.owner]
		var lane=Rect2(minf(s.start.x,s.p.x),s.p.y-radius,absf(s.start.x-s.p.x),radius*2)
		if lane.size.x>1 and s.hits<s.rules.limit:
			g.draw_rect(lane,Color(hue,0.11))
			for side in [-1,1]:
				var offset=Vector2.DOWN*radius*side
				g.draw_dashed_line(s.p+offset,s.start+offset,Color(g.MINT,0.85),3,10)
			_arrows(g,s.p,s.start,g.MINT)
		if s.turning>0:
			g.draw_arc(s.p,39+18*s.turning/s.rules.turn,0,TAU,16,hue,3)
		elif not g.subtle:
			for i in 5:
				var trail=s.p-s.dir*(32+i%3*8)+Vector2.DOWN*(i-2)*11
				g.draw_line(trail,trail-s.dir*(27+i*6),Color(hue,0.63),4)
		_cart(g,s.p,Color.WHITE,true)
		if s.hits<s.rules.limit: _prow(g,s,hue,radius)

func overlay(g):
	var s=g.cart
	if s.phase!="delivery": return
	# Count hits above the axle, clear of the stock health bar and driver.
	var p=s.p+Vector2.UP*56
	if p.distance_to(g.hero)<56 or p.y<85: p=s.p+Vector2.DOWN*51
	if p.distance_to(g.hero)>39:
		var count=int(s.rules.marks)
		for i in count:
			var at=p+Vector2.RIGHT*(i-(count-1)*0.5)*19
			g.diamond(at,9,g.INK)
			g.diamond(at,7,g.MINT if i<s.marks else g.GOLD)
			g.diamond(at,4,g.WHITE if i<s.marks else g.INK)
	if s.hold>0:
		var at=s.p+s.dir*s.rules.front*0.5+Vector2.DOWN*(s.rules.side+6)
		if at.distance_to(g.hero)<43: at.y=s.p.y-s.rules.side-9
		g.draw_rect(Rect2(at.x-42,at.y-4,84,9),g.INK)
		g.draw_rect(Rect2(at.x-40,at.y-2,80*minf(1,s.hold/s.rules.hold),5),g.MINT)

func hud(g,show_clock=true):
	var s=g.cart
	if s.phase=="idle":
		if s.notice_left>0: g.draw_encounter_label(s.notice,g.MINT if s.owner>=0 else g.RED)
		elif s.index==0: g.draw_encounter_label("拦下火种车 · 站进车前金框，或普攻命中 %d 次"%int(s.rules.marks),g.GOLD)
		return
	var color=g.GOLD
	var msg=""
	var title="烽台在即" if s.left<=1.25 else "运火傀儡"
	var progress="%.1f 秒"%(ceilf(s.left*10)/10)
	if s.phase=="return":
		title="夺车反击"
		progress="命中 %d 敌"%s.hits
		msg=(s.notice if s.notice_left>0 else g.MASKS[s.owner]+"接管")+" · "+s.rules.masks[s.owner].tip
		color=g.MINT
	elif s.blocking(g.hero):
		title="拦车中"
		progress="%d%%"%floori(100*s.hold/s.rules.hold)
		msg="留在框内 · 再站 %.1f 秒让%s接管"%[ceilf(maxf(0,s.rules.hold-s.hold)*10)/10,g.MASKS[g.pair[1-g.hand]]]
		color=g.MINT
	else:
		msg="普攻 %d / %d  ·  "%[s.marks,int(s.rules.marks)]
		if s.foe!=null and (s.foe.ice>0 or s.foe.get("bound_until",0.0)>g.elapsed):
			title="暂时停驶"
		if g.card_cd<=0 and g.next_card()==g.WIND and g.hero.distance_to(s.p)<g.WIND_REACH:
			msg+="按 E 聚风夺车，或站进金框"
		elif s.left<=1.25:
			msg+="快拦车，送达烽台会招来追兵"
			color=g.RED
		else:
			msg+="站进金框 %.1f 秒或击倒傀儡，让%s接管"%[s.rules.hold,g.MASKS[g.pair[1-g.hand]]]
	if show_clock:
		g.mid(title,896,25,17,color,true)
		g.mid(progress,896,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,color)
