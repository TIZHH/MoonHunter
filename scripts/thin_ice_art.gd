extends RefCounted

const WATER=Color("85e7ff")
const ICE={
	"#":"060d25","n":"101d3b","b":"28386c","s":"40699a","c":"48bcd7",
	"i":"91e7ec","w":"fff8dc","g":"fba145","r":"ed4054","v":"71395a","d":"401830"
}
# A tusked lake beast pushes a crown of split ice through the surface.
const BEAST=[
	".....#....#.","....#i#..#i#","....#wc##wcc","...#cic#iwcs",
	".#.#iccwicsb",".#i#csicssbb",".#wcbbssbbbn","..#ibsbbn#gi",
	"..#bsnnn#ngg",".#bs#rrr#nbs",".#sn#gwg#bww","..#bn###bsii",
	".#isbbnbsnn#",".#wibnn#vrrr","#cwi#bw#dwvd","#swi#cw#nrrr",
	"#nci#iw#wwnw",".#nc#iw#nbbb","#scb#iw##nnb","#icbn#w#s###",
	".#si#n#sicss","..##.###sbin","........####"
]
var floor_map
var beast

func _body():
	var w=BEAST[0].length()
	var img=Image.create(w*2-1,BEAST.size(),false,Image.FORMAT_RGBA8)
	for y in BEAST.size():
		for x in w:
			var k=BEAST[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(ICE[k]))
			img.set_pixel(img.get_width()-1-x,y,Color(ICE[k]))
	return ImageTexture.create_from_image(img)

func _block(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _pine(img,x,y,size):
	_block(img,x-2,y-size+2,5,size,"0a1330")
	for tier in 3:
		var height=roundi(size*(0.31+tier*0.042))
		var top=y-size+roundi(tier*size*0.24)
		for j in height:
			var w=1+roundi(j*0.67)
			_block(img,x-w,top+j,w*2+1,1,"101a38")
			if j>height*0.72: continue
			_block(img,x-w,top+j,w,1,"5788b7")
			_block(img,x,top+j,w+1,1,"31547e")
			_block(img,x-w,top+j,2,1,"a8d5ed")
			if j%5==0: _block(img,x-w,top+j,w+1,1,"87c1dd")

func _floe(img,x,y,width):
	for i in range(-width,width+1):
		var top=roundi((width-absi(i))*0.25)+2
		var base=roundi((width-absi(i))*0.17)+1
		_block(img,x+i,y-top,1,top+base+5,"112448")
		_block(img,x+i,y-top,1,top+base+3,"30658c")
		_block(img,x+i,y-top,1,top+base,"679ac2")
		_block(img,x+i,y-top,1,1,"b1e4ef")
		if i%7==0: _block(img,x+i,y+base,1,3,"1a395e")

func _lake():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=8702
	# Cold blue strata streak beneath the ice. Broad, quiet bands leave the
	# actual spreading fractures as the only high-contrast lines in the arena.
	for y in 360:
		var depth=clampf(absf(y-172.0)/162,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("163650").lerp(Color("101a3b"),depth))
	for i in 950:
		var x=rng.randi_range(9,584)
		var y=rng.randi_range(33,300)
		var count=rng.randi_range(2,12)
		var col=["1a3e59","152c4f","112746","1b3558"][i%4]
		for j in count: _block(img,x+j*3,y+j,5,1,col)
	for i in 410:
		_block(img,rng.randi_range(9,609),rng.randi_range(54,301),rng.randi_range(3,24),1,"254364")
	for x in 640:
		var shore=45+roundi(sin(x*0.035)*5+sin(x*0.17)*2)
		_block(img,x,0,1,shore,"0b1230")
		_block(img,x,shore,1,9,"294b70")
		_block(img,x,shore,1,4,"799fc1")
		var bank=310+roundi(cos(x*0.029)*6)
		_block(img,x,bank,1,20,"2c5370")
		_block(img,x,bank+1,1,5,"81b1d1")
	for i in 23: _pine(img,15+i*27,49+rng.randi_range(-5,5),rng.randi_range(22,38))
	for side in [-1,1]:
		var edge=320+side*303
		for j in 12:
			_floe(img,edge,58+22*j,15)
			if j%3!=0: _pine(img,edge,64+22*j,rng.randi_range(27,43))
		for i in 5:
			var x=320+side*rng.randi_range(62,274)
			_floe(img,x,66+rng.randi_range(-6,8),rng.randi_range(9,24))
			_floe(img,x,293+rng.randi_range(-8,9),rng.randi_range(14,31))
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if floor_map==null: floor_map=_lake()
	if beast==null: beast=_body()
	g.draw_texture_rect(floor_map,g.SCREEN,false)
	if g.subtle: return
	for i in 34:
		var t=fposmod(g.elapsed*0.17+i*0.39,1)
		var x=roundf(35+(i*317)%1145+38*t)
		var y=roundf(77+t*544)
		g.draw_rect(Rect2(x,y,3,3),Color(g.WHITE,0.5*sin(PI*t)))

func enemy(g,e,p,tint):
	if beast==null: beast=_body()
	var f=g.lake
	var lift=0 if g.subtle else roundf(8*maxf(0,1-f.progress*10))
	var at=p+Vector2.DOWN*lift
	for side in [-1,1]:
		var fin=at+Vector2(31*side,11)
		g.diamond(fin,14,g.INK)
		g.diamond(fin,11,Color("4283bf")*tint)
		for i in 3:
			g.draw_rect(Rect2(fin.x-7+i*5,fin.y+1-abs(i-1)*2,3,10),Color("a7edf1")*tint)
	g.sprite(beast,at,3,tint)

func _shadow(g,f):
	var bob=0 if g.subtle else sin(g.elapsed*8)*5
	var at=f.p+Vector2(bob,0)
	g.draw_circle(at,43,Color("08133099"))
	for side in [-1,1]:
		g.diamond(at+Vector2(35*side,10),18,Color("09132fb0"))
		g.diamond(at+Vector2(14*side,-6),5,g.GOLD)
		for i in 3:
			var line=f.p+Vector2(side*(51+i*6),-12+i*12)
			g.draw_rect(Rect2(line.x-8,line.y,17,2),WATER)
	for i in (1 if g.subtle else 3):
		var t=fposmod(f.progress*2+i/3.0,1)
		g.draw_arc(f.p,42+t*57,0,TAU,40,Color(WATER,0.8*(1-t)),2)

func _cracks(g,f):
	var count=7 if g.subtle else 12
	for i in count:
		var grow=clampf(0.12+f.progress*1.55-i%3*0.18,0,1)
		var d=Vector2.from_angle(i*TAU/count+sin(i*4.3)*0.11)
		var prev=f.p+d*20
		for j in range(1,5):
			var dist=20+(f.radius-23)*grow*j/4
			var point=(f.p+d*dist+d.orthogonal()*sin(i+j*4)*12*grow).round()
			if prev.distance_squared_to(point)<2: continue
			g.draw_line(prev,point,g.INK,6)
			g.draw_line(prev,point,Color(WATER,0.82),2)
			if not g.subtle and j==3:
				var tip=prev+d.rotated(0.8)*32*grow
				g.draw_line(prev,tip,g.INK,4)
				g.draw_line(prev,tip,g.PALE,1)
			prev=point

func _break(g,f):
	var t=clampf(f.progress*2.2,0,1)
	g.draw_circle(f.p,f.radius,Color("06142e",0.78*(1-f.progress)))
	var count=8 if g.subtle else 19
	for i in count:
		var d=Vector2.from_angle(i*TAU/count)
		var distance=f.radius*(0.4+0.075*(i%7)+0.25*t)
		var point=f.p+d*distance+Vector2.UP*sin(PI*t)*(20+i%4*13)
		var r=(10+i%5)*(1-f.progress)
		if r<2: continue
		g.diamond(point.round(),r+2,g.INK)
		g.diamond(point.round(),r,Color("5286b9"))
		g.diamond(point.round()-Vector2(1,2),r*0.7,WATER)

func draw(g):
	var f=g.lake
	if f.phase=="idle": return
	if f.phase=="impact":
		_break(g,f)
		return
	var track=f.phase=="track"
	var hue=g.GOLD if track else g.RED
	g.draw_circle(f.p,f.radius,Color(hue,0.06 if track else 0.12))
	if track: _shadow(g,f)
	else: _cracks(g,f)
	g.draw_arc(f.p,f.radius,0,TAU,80,g.INK,7)
	if track:
		for i in 20:
			var a=i*PI/10
			g.draw_arc(f.p,f.radius,a,a+0.23,6,hue,3)
	else: g.draw_arc(f.p,f.radius,0,TAU,80,hue,3)
	var clock=WATER if f.extended else g.WHITE
	if f.progress<0.999:
		g.draw_arc(f.p,f.radius-7,-PI/2,-PI/2+TAU*(1-f.progress),72,clock,3)
	if track or f.outside(g.hero): return
	for i in 8:
		var d=Vector2.from_angle(i*PI/4)
		var tip=f.p+d*(f.radius+18)
		if not g.FIELD.has_point(tip) or tip.distance_to(g.hero)<35: continue
		for side in [-1,1]:
			var tail=tip-d.rotated(side*0.66)*15
			g.draw_line(tail,tip,g.INK,7)
			g.draw_line(tail,tip,g.MINT,3)

func _wall(g,f):
	if g.current()!=g.WOLF or g.card_cd>0: return false
	var card=g.next_card()
	var origin=g.hero
	if card==g.THROW:
		origin=g.aimed_point(card,null if g.manual else g.auto_target(g.hero,g.current()))
	var wall=g.fire_wall(origin,g.aim,card)
	return f.touches_wall(g,wall[0],wall[1])

func _aimed(g,f):
	if not g.manual: return false
	var w=g.next_weapon()
	var d=g.hero.distance_to(f.p)
	var r=f.foe.r
	if g.current()==g.FOX:
		var arc=g.blade_arc(w,g.combo)
		return d<w.reach+r and (arc==TAU or g.hero.direction_to(f.p).dot(g.aim)>cos(arc/2))
	if g.current()==g.STAG:
		var route=g.manual_arc(g.hero,g.aim,w.get("reach",g.ARC_REACH))
		return is_same(route[1],f.foe)
	var end=g.hero+g.aim*w.reach
	return f.p.distance_to(Geometry2D.get_closest_point_to_segment(f.p,g.hero,end))<=r+g.SHOT_RADIUS

func overlay(g):
	var f=g.lake
	if f.phase!="lock" or f.foe==null or f.pending or not f.outside(g.hero): return
	# Mint marks the hunter's safe side. The target brackets are a sight,
	# not a guaranteed hit: a closer enemy can still absorb an arrow.
	var axis=f.p.direction_to(g.hero)
	var center=f.p+axis*f.radius
	var wall=_wall(g,f)
	var color=g.GOLD if wall else (g.MINT if _aimed(g,f) else WATER)
	for signum in [-1,1]:
		var at=center+axis.orthogonal()*signum*28
		if at.distance_to(g.hero)>31: g.diamond(at,5,g.MINT)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2+PI/4)
		var tip=f.p+d*48
		for side in [-1,1]:
			var tail=tip-d.rotated(side*PI/4)*15
			g.draw_line(tip,tail,g.INK,6)
			g.draw_line(tip,tail,color,3)

func hud(g,show_clock=true):
	var f=g.lake
	if f.phase=="idle":
		if f.index==0: g.draw_encounter_label("薄冰将裂 · 先离开红圈，再手瞄破冰兽",g.GOLD)
		return
	var hue=g.GOLD
	var title="水下追踪" if not f.lured else "假身引兽"
	var msg=f.hint
	if f.phase=="impact":
		title="冰面碎裂"
		hue=g.PALE if f.reason=="timeout" else g.MINT
	elif f.phase=="lock":
		var safe=f.outside(g.hero)
		title="冻结延时" if f.extended else "薄冰开裂"
		hue=g.MINT if safe else g.RED
		if f.pending:
			msg="已击中破冰兽 · 冰面即将碎裂"
		elif not safe:
			msg="冻结延时 · 快离开红圈" if f.extended else "离开红圈 · 圈外手瞄可提前破冰"
		elif _wall(g,f):
			msg="按 E 让火墙触冰 · 提前引爆冰面"
			hue=g.GOLD
		elif g.current()==g.FOX and g.hero.distance_to(f.p)>=g.next_weapon().reach+f.rules.beast_radius:
			msg="靠近红圈外沿 · 按住左键瞄准破冰兽"
		else:
			msg="已离圈 · 按住左键瞄准破冰兽，命中即碎"
	if show_clock and f.phase!="impact":
		g.mid(title,896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty(): g.draw_encounter_label(msg,hue,f.p.y<174 and g.hero.y<531)
