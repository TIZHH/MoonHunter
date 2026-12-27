extends RefCounted

const COAT={"#":"0b1026","n":"2c1e3e","v":"594061","b":"aa5840","o":"f39851",
	"y":"ffd76c","w":"fff8d2","d":"135254","g":"3ab582","l":"b7ef99"}
const TANUKI=[
	"....###.......###....",
	"...#obb#..#ll#bbo#...",
	"...#onbb#lggg#bno#...",
	"...#obbbdddddbbbo#...",
	"....#boyoooooobb#....",
	"...#boyyyooooyyob#...",
	"..#owwwyyoooyywwwo#..",
	"..#wnnnnnwwwnnnnnw#..",
	"..#nnwy#nnwnn#ywnn#..",
	"..#nn##ww###ww##nn#..",
	"...#wwwyywnwyywww#...",
	"..#bblggdgggdggglggd#",
	".#bv#nnwwwwwvn#nn###.",
	".#vbnnwyyyyywwnnbv#..",
	"..#bowyyywwyywwob#...",
	"...#boowwwwwwobb#....",
	"....#bbboooobbb#.....",
	"...#nnn#####nnnn#....",
	"...####.....####....."
]
var forest
var raccoon
var thickets={}

func _box(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _leaf(img,x,y,dx,dy,col):
	# Pointed leaves arch over a node, tapering back to a single pixel.
	var count=maxi(absi(dx),absi(dy))
	for i in count:
		var t=float(i)/count
		var rise=sin(PI*t)
		_box(img,x+roundi(dx*t),y+roundi(dy*t-rise*3),1+roundi(rise),1+roundi(rise*2),col)

func _culm(img,x,y,h,w,lean,palette,spacing):
	for i in h:
		var left=x+roundi(lean*i/float(h))
		var joint=i%spacing
		_box(img,left,y-i,w,1,palette[0])
		_box(img,left+1,y-i,w-2,1,palette[1])
		_box(img,left+1,y-i,1,1,palette[2])
		if joint==0: _box(img,left-1,y-i,w+2,1,palette[0])
		if joint==1: _box(img,left,y-i,w,1,palette[3])

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=90627
	for y in 360:
		var tone=Color("0e183d").lerp(Color("487ba3"),clampf((y-20)/65.0,0,1))
		if y>89: tone=Color("14324a").lerp(Color("111934"),clampf((y-89)/160.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),tone)
	for i in 90: _box(img,rng.randi_range(12,620),rng.randi_range(35,80),1,1,"86cee4")
	for j in range(-18,19):
		var r=roundi(sqrt(18*18-j*j))
		_box(img,458-r,60+j,r*2+1,1,"ceece1")
	for i in 24:
		_box(img,rng.randi_range(379,477),rng.randi_range(67,84),rng.randi_range(9,56),1,"80b5ca")
	for x in 640:
		var crest=79+roundi(6*cos(x*0.042)+4*sin(x*0.085)+2*cos(x*0.18))
		_box(img,x,crest,1,94-crest,"233c62")
	for i in 128:
		var x=rng.randi_range(0,639)
		if x>430 and x<485: continue
		_box(img,x,0,rng.randi_range(1,3),rng.randi_range(82,97),"193453")
	for i in 1700:
		var x=rng.randi_range(1,638)
		var y=rng.randi_range(90,332)
		_box(img,x,y,rng.randi_range(2,10),1,"174052" if y<129 else "172e45")
		if i%9==0: _leaf(img,x,y,7 if i%2 else -7,3,"20505a")
	var far=["0e213d","113c50","1c5462","287075"]
	var near=["09172e","103143","155264","26817c"]
	for i in 32:
		var x=i*21+rng.randi_range(0,12)
		if x>427 and x<485: continue
		var y=rng.randi_range(77,108)
		_culm(img,x,y,115,rng.randi_range(4,8),rng.randi_range(-18,18),far,23)
		for j in 6: _leaf(img,x,y-18,rng.randi_range(-24,24),rng.randi_range(-9,15),"102841")
	for x in 640:
		var hedge=94+roundi(5*sin(x*0.04)+4*cos(x*0.1))
		_box(img,x,hedge,1,5,"122b40")
	for side in [0,1]:
		for i in 12:
			var x=rng.randi_range(1,30)
			if side==1: x=632-x
			var y=111+i*19
			_culm(img,x,y,y+1,rng.randi_range(6,12),rng.randi_range(-34,34),near,37)
			for j in 10:
				_leaf(img,x,y-37,rng.randi_range(-34,34),rng.randi_range(-11,18),"126063" if j%3 else "308579")
	for i in 180:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(313,349)
		for j in 4:
			_leaf(img,x,y,rng.randi_range(-26,26),rng.randi_range(-19,8),"124155" if j%2 else "155065")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if forest==null: forest=_paint()
	g.draw_texture_rect(forest,g.SCREEN,false)
	if g.subtle: return
	for i in 14:
		var t=fposmod(g.elapsed*0.095+i*0.47,1)
		var p=Vector2(fposmod(17+i*173+t*182,1280),146+t*457+sin(t*11+i)*15).round()
		g.draw_line(p,p+Vector2(6,roundf(cos(t*13)*4)),Color("37757d"),2)

func _plant(gold:bool):
	if thickets.has(gold): return thickets[gold]
	var img=Image.create(51,49,false,Image.FORMAT_RGBA8)
	var colors=["102033","22615d","56b492","ccf5a4"]
	if gold: colors=["201f35","776031","dfa247","fff0a0"]
	for i in 5:
		var x=12+i*6
		var h=[22,31,37,26,19][i]
		var dx=(i-2)*3
		_culm(img,x,42,h,5,dx,colors,10)
		_box(img,x+dx,42-h,5,2,colors[3])
		_box(img,x+dx+1,42-h,3,1,colors[0])
		for side in [-1,1]:
			_leaf(img,x+dx+2,46-h,side*9,1+i,colors[2])
			_leaf(img,x+2,35,side*12,-4+i,colors[1])
	for i in 11: _leaf(img,24,43,4*i-20,-4-(i%3)*4,colors[2 if i%3==0 else 1])
	thickets[gold]=ImageTexture.create_from_image(img)
	return thickets[gold]

func _bush(g,f,source):
	var p=f.source if source else f.cover
	var color=g.GOLD if source else g.MINT
	g.draw_circle(p,f.radius,Color(color,0.11))
	g.draw_arc(p,f.radius,0,TAU,36,g.INK,6)
	g.draw_arc(p,f.radius,0,TAU,36,color,2)
	var sway=0
	if source and not g.subtle: sway=roundi(4*sin(g.elapsed*38))
	var tint=Color.WHITE
	if p.distance_to(g.hero)<57: tint.a=0.56
	g.sprite(_plant(source),p+Vector2(sway,-11),2,tint)
	if not source: return
	for side in [-1,1]:
		var at=p+Vector2(sway+side*7,-4)
		g.diamond(at,7,g.INK)
		g.diamond(at,4,g.GOLD)
		for i in 2:
			var x=p.x+side*(45+i*8)
			g.draw_line(Vector2(x,p.y-28+i*5),Vector2(x+side*5,p.y-13),g.GOLD,3)

func _shade(g,f):
	var first=f.axis.rotated(-f.half_angle)
	var last=f.axis.rotated(f.half_angle)
	# The sector starts on the two tangent points. The near semicircle
	# belongs to the shelter too, but the path leading up to it does not.
	var reach=f.source.distance_to(f.cover)*cos(f.half_angle)
	var a=f.source+first*reach
	var b=f.source+last*reach
	var c=f.source+last*1500
	var d=f.source+first*1500
	g.draw_colored_polygon(PackedVector2Array([a,b,c,d]),Color(g.MINT,0.19))
	g.draw_line(a,d,g.MINT,2)
	g.draw_line(b,c,g.MINT,2)
	for i in 4:
		var step=0 if g.subtle else fposmod(g.elapsed*24,76)
		var at=f.cover+f.axis*(75+i*76+step)
		for side in [-1,1]:
			g.draw_line(at,at-f.axis.rotated(side*0.74)*13,Color(g.MINT,0.78),3)

func _wave(g,f):
	var r=f.front
	if r<2: return
	var dist=f.source.distance_to(f.cover)
	var gap=0.0
	if r>=dist*cos(f.half_angle): gap=f.half_angle
	elif r>dist-f.radius:
		gap=acos(clampf((r*r+dist*dist-f.radius*f.radius)/(2*r*dist),-1,1))
	var start=f.axis.angle()+gap
	var end=f.axis.angle()+TAU-gap
	var count=clampi(ceili(r*0.4),48,320)
	if not f.reason.is_empty():
		g.draw_arc(f.source,r,start,end,count,Color("7896ba80"),2)
		return
	g.draw_arc(f.source,r,start,end,count,Color(g.RED,0.32),f.rules.width*2)
	g.draw_arc(f.source,r,start,end,count,g.INK,8)
	g.draw_arc(f.source,r,start,end,count,g.RED,5)
	if not g.subtle and r>28:
		g.draw_arc(f.source,r-14,start,end,count,Color("ff997cbb"),2)
	for i in 42:
		var at=f.source+Vector2.from_angle(lerpf(start,end,i/42.0))*r
		if g.FIELD.has_point(at): g.diamond(at,3,g.WHITE)

func draw(g):
	var f=g.bamboo
	if f.phase=="idle":
		if f.index==0:
			g.sprite(_plant(false),f.cover+Vector2.UP*11,2,Color("a8bfd0"))
			g.sprite(_plant(true),f.source+Vector2.UP*11,2,Color("bacde4"))
		return
	_shade(g,f)
	_bush(g,f,false)
	if f.phase=="rustle":
		_bush(g,f,true)
		var r=f.radius+8
		g.draw_arc(f.source,r,0,TAU,48,g.INK,6)
		if f.progress<1: g.draw_arc(f.source,r,-PI/2,TAU*(1-f.progress)-PI/2,48,g.GOLD,4)
	elif f.phase=="wave":
		# The whistler is still concealed. Keep its origin visible after
		# the warning ring disappears, without showing a target reticle.
		var at=f.source+Vector2.UP*31
		for side in [-1,1]:
			g.diamond(at+Vector2(11*side,-12),8,g.INK)
			g.diamond(at+Vector2(11*side,-12),5,Color("be7654"))
		g.draw_circle(at,16,Color("673c3e"))
		g.draw_rect(Rect2(at-Vector2(15,6),Vector2(30,10)),g.INK)
		for side in [-1,1]: g.diamond(at+Vector2(side*7,-1),3,g.GOLD)
		_bush(g,f,true)
		_wave(g,f)
	elif f.phase=="exposed" and f.foe!=null and f.foe.hp>0 and not f.echoed:
		if g.card_cd<=0 and f.safe(g.hero):
			g.draw_dashed_line(g.hero,f.foe.p,Color(g.MINT,0.74),2,8)
			g.draw_arc(f.foe.p,f.foe.r+9,0,TAU,24,g.MINT,2)

func overlay(g):
	var f=g.bamboo
	if f.phase!="rustle" or not g.manual: return
	var rank=g.bamboo_aim()
	if rank<=0: return
	for i in rank:
		var center=f.source if i==0 else f.cover
		var hue=g.MINT if rank==2 else g.GOLD
		for j in 4:
			var dir=Vector2.from_angle(j*PI/2)
			var at=center+dir*(f.radius+7)
			if g.hero.distance_to(at)<27: continue
			for side in [-1,1]:
				var tail=at+dir.rotated(side*0.68)*12
				g.draw_line(at,tail,g.INK,7)
				g.draw_line(at,tail,hue,4)

func enemy(g,e,p,tint):
	if raccoon==null:
		var img=Image.create(21,TANUKI.size(),false,Image.FORMAT_RGBA8)
		for y in TANUKI.size():
			for x in TANUKI[y].length():
				var key=TANUKI[y][x]
				if key!=".": img.set_pixel(x,y,Color(COAT[key]))
		raccoon=ImageTexture.create_from_image(img)
	var flip=p.x<g.hero.x
	var bob=0 if g.subtle else roundi(2*sin(g.elapsed*13))
	for i in 6:
		var at=p+Vector2((i*3+10)*(1 if flip else -1),11-i*i+roundi(bob*i*0.5))
		g.draw_circle(at,8,g.INK)
		g.draw_circle(at,6,Color("e49151") if i%2 else Color("523251"))
	g.sprite(raccoon,p+Vector2(0,bob),2,tint,not flip)

func hud(g,show_clock=true):
	var f=g.bamboo
	if f.phase=="idle":
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT)
		elif f.index==0: g.draw_encounter_label("金竹摇晃时按住左键攻击 · 青色竹影能避开音波",g.GOLD)
		return
	var hue=g.MINT
	var title="竹哨狸"
	var msg=f.notice
	if f.phase in ["rustle","wave"]:
		var safe=f.safe(g.hero)
		if f.phase=="rustle":
			title="竹声将至"
			hue=g.GOLD
			msg="按住左键打摇晃的金竹 · 穿过青竹可强化反击"
			var rank=g.bamboo_aim() if g.manual else 0
			if rank==2:
				hue=g.MINT
				msg="已瞄准双竹 · 保持射击，强化后备反击"
			elif rank==1: msg="已瞄准金竹 · 普攻命中逼出竹哨狸"
			elif safe: msg="青影内可避波 · 穿过青竹打金竹，强化反击"
			elif f.left<1: msg="快进青色竹影 · 或空格冲过音波"
		elif not f.reason.is_empty():
			title="音波已过"
			msg="进入青影，等竹哨狸现身"
		else:
			title="音波扩散"
			if safe: msg="留在青色竹影 · 后备将反击"
			else:
				msg="进入青影或按空格冲过红色音波"
				hue=g.RED
	elif f.foe!=null and f.foe.hp>0 and not f.echoed:
		if not f.safe(g.hero): msg="走进青影 · 按 E 在狸身上再放一招"
		elif g.card_cd<=0: msg="青影传招 · 按 E 在狸身上再放一招"
		elif g.mask_cd<=0 and g.other_card_cd<=0: msg="留在青影 · Q 换面再按 E 传招"
		elif g.card_cd<f.left: msg="留在青影 · %.1f 秒后按 E 传招"%g.card_cd
		elif msg.is_empty(): msg="竹哨狸现身 · 集火攻击"
		if f.notice_left>0 and f.owner>=0 and not f.notice.is_empty():
			var status=g.MASKS[f.owner]+("穿竹强击" if f.reason=="via" else "反击")
			if f.safe(g.hero) and g.card_cd<=0: msg=status+" · 按 E 在狸身上再放一招"
			elif not f.safe(g.hero): msg=status+" · 走进青影按 E 传招"
	if show_clock:
		g.mid(title,896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty(): g.draw_encounter_label(msg,hue)
