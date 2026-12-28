extends RefCounted

const PAL={"#":"080c23","b":"373465","m":"625788","s":"88aad1","w":"fdf6d8",
	"v":"441e41","r":"bd3252","o":"a55539","g":"ffc761","d":"201739"}
const CUTTER=[
	"........##.","......##or#",".....#ogrro","....#ogrgro",
	"...#obbbbbm","..#obmmmbbb",".#oomssmbbb",".#ogmmmbbbb",
	"##gggggoooo","#rgro######","##og#b#wggd",".#o#bd##ddd",
	".#b#bdrroog",".#smb#rrvvr","#sbmbborrrr","#mmbbbdovvv",
	"#bbgggobddo","#dogogogggg",".##bodbbdoo","..#mbbdbb##",
	"..#bbbd##..",".#ogbo#....",".######...."]
var water
var hood

func _cutter():
	var img=Image.create(21,CUTTER.size(),false,Image.FORMAT_RGBA8)
	for y in CUTTER.size():
		for x in 11:
			var key=CUTTER[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(PAL[key]))
			img.set_pixel(20-x,y,Color(PAL[key]))
	return ImageTexture.create_from_image(img)

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _rock(img,x,y,w,h):
	for j in range(-h,h+1):
		var cut=maxi(0,absi(j)-h+4)*2
		_box(img,x-w+cut,y+j+4,2*w-2*cut,1,"08182d")
		_box(img,x-w+cut,y+j+2,2*w-2*cut,1,"1a263d")
		_box(img,x-w+cut,y+j,2*w-2*cut,1,"4b6680" if j<-h+2 else "2d415a")
	_box(img,x-6,y-2,8,1,"40556f")
	_box(img,x+2,y-3,4,1,"40556f")
	_box(img,x-w+4,y+h+5,w+3,1,"387c8a")

func _river():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=123347
	img.fill(Color("102540"))
	for x in range(112,528):
		var shade=clampf(absf(x-320)/208.0,0,1)
		var col=Color("10395b").lerp(Color("0a203b"),shade)
		img.fill_rect(Rect2i(x,0,1,360),col)
	for i in 1640:
		var x=rng.randi_range(112,528)
		var y=rng.randi_range(20,327)
		_box(img,x,y,1,rng.randi_range(2,21),"103158" if i%2 else "154060")
		if i%6==0: _box(img,x-2,y,6,1,"27627d")
	for side in [-1,1]:
		for j in 20:
			var y=33+j*15
			var x=320+side*(200+roundi(6*sin(j*1.4)))
			_box(img,0 if side<0 else x,y,abs(640-x) if side>0 else x,15,"0e142b")
			for i in 5:
				_box(img,x+(27*i+13)*side-13,y+1,26,14,"1e2e47" if i%2 else "222e49")
			_rock(img,x,y+5,17,9)
			for k in 6:
				var h=rng.randi_range(3,10)
				_box(img,x+side*12+k*2,y-h,2,h,"244958" if k%2 else "34605b")
		for j in 13:
			var x=140+j*30
			var y=177+side*82+roundi(7*sin(j*0.8))
			_rock(img,x,y,14,11)
			_rock(img,x+5,y+side*20,12,8)
		for y in [75,279]:
			var x=320+side*240
			_box(img,x-3,y-6,7,31,"3b2837")
			_box(img,x-14,y-12,29,4,"79504a")
			for d in [-9,9]:
				_box(img,x+d-4,y-8,9,14,"76343f")
				_box(img,x+d-3,y-7,7,11,"e98245")
				_box(img,x+d-2,y-6,4,8,"ffdc86")
	return ImageTexture.create_from_image(img)

func _deck(g,f,i):
	var r=f.segment(i)
	var collapse=f.phase=="gap" and f.slot==i
	var t=clampf(f.progress*5,0,1) if collapse else 0.0
	if not collapse:
		g.draw_rect(r.grow(2),g.INK)
		g.draw_rect(Rect2(r.position+Vector2.DOWN*7,r.size),Color("090f2377"))
		for y in [r.position.y+16,r.end.y-16]:
			g.draw_line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("805344"),7)
	for j in 12:
		var drop=clampf(t*1.5-(j*7%6)*0.1,0,1)
		if drop>=1 or (collapse and g.subtle): continue
		var w=r.size.x/12
		var h=(r.size.y-8-3*(j%3))*(1-drop)
		var at=Vector2(r.position.x+j*w+1,r.get_center().y-h/2+drop*18)
		var c=Color("463344") if j%2 else Color("513d4b")
		g.draw_rect(Rect2(at,Vector2(w-2,h)),c)
		g.draw_rect(Rect2(at,Vector2(2,h)),Color("805858"))
		g.draw_rect(Rect2(at+Vector2(6,h*0.15),Vector2(2,h*0.46)),Color("35253d"))
		for row in [0.13,0.87]:
			g.draw_rect(Rect2(at+Vector2(8,h*row),Vector2(4,4)),Color("b28c65"))
	if collapse: return
	for y in [r.position.y+6,r.end.y-6]:
		var a=Vector2(r.position.x,y)
		var b=Vector2(r.end.x,y)
		g.draw_line(a,b,g.INK,8)
		g.draw_dashed_line(a,b,Color("ae8355"),4,8)
		for p in [a,b]:
			g.draw_rect(Rect2(p-Vector2(8,11),Vector2(16,22)),Color("241e34"))
			g.draw_circle(p,8,Color("b2946c"))
			g.draw_circle(p,5,Color("583f43"))

func floor_art(g):
	if water==null: water=_river()
	g.draw_texture_rect(water,g.SCREEN,false)
	if not g.subtle:
		for i in 42:
			var y=fposmod(g.elapsed*65+i*83,530)+86
			var p=Vector2(294+(i*73)%693,y)
			g.draw_rect(Rect2(p,Vector2(3,13)),Color("5eaece57"))
			g.draw_rect(Rect2(p-Vector2(4,0),Vector2(10,3)),Color("6ea3b957"))
	for i in 3: _deck(g,g.rope_span,i)

func enemy(g,e,p,tint):
	if hood==null: hood=_cutter()
	var f=g.rope_span
	var d=p.direction_to(f.knot)
	var side=d.orthogonal()
	var fist=p+d*14+side*16
	var blade=fist+d*10+side*12
	g.draw_line(fist-side*6,blade,g.INK,8)
	g.draw_line(fist-side*6,blade,Color("bb6040"),4)
	g.draw_arc(blade,12,d.angle()-1.6,d.angle()+1.2,15,g.INK,10)
	g.draw_arc(blade,12,d.angle()-1.6,d.angle()+1.2,15,g.WHITE,5)
	g.diamond(fist,6,g.GOLD)
	g.sprite(hood,p,2,tint)

func _exit(g,p,d):
	if p.distance_to(g.hero)<26: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.6)*14
		g.draw_line(q,p,g.INK,7)
		g.draw_line(q,p,g.MINT,3)

func splash(g,p,t,radius):
	var color=Color(g.MINT,1.0-t)
	var size=radius+32*t
	for side in [-1,1]:
		for row in 3:
			var a=p+Vector2(side*(size-5*row),row*4-4)
			g.draw_line(a,a+Vector2(-side*10,0),color,3)
	if g.subtle: return
	for i in 8:
		var speed=24+(i*13)%43
		var dx=(-1 if i%2 else 1)*(6+speed*t)
		var dy=sin(PI*t)*(-29-(i*21)%47)+t*21
		var at=(p+Vector2(dx,dy)).snapped(Vector2(2,2))
		g.draw_rect(Rect2(at,Vector2(5,9)),color)
		g.draw_rect(Rect2(at,Vector2(5,3)),Color(g.WHITE,1.0-t))

func world(g):
	var f=g.rope_span
	if f.phase=="idle": return
	var r=f.rect
	var center=r.get_center()
	var color=g.MINT if f.phase=="saved" else g.RED
	g.draw_rect(r,Color(color,0.19 if f.phase=="warn" else 0.09))
	g.draw_rect(r,g.INK,false,7)
	g.draw_rect(r,color,false,3)
	if f.phase=="saved": return
	for side in [-1,1]:
		for i in [-1,1]:
			var q=center+Vector2(r.size.x*0.3*i,side*(r.size.y*0.5+29))
			_exit(g,q,Vector2.DOWN*side)
	if f.phase=="gap":
		# Fill from both banks, leaving the center open until the bridge is safe.
		for side in [-1,1]:
			var a=center+Vector2(side*r.size.x/2,0)
			g.draw_line(a,center,g.INK,9)
			g.draw_line(a,a.lerp(center,f.progress),g.MINT,4)
		return
	var p=f.knot
	var d=f.start.direction_to(p)
	g.draw_line(f.start,p,g.INK,9)
	g.draw_line(f.start,p,Color("a66536"),5)
	g.draw_dashed_line(f.start,p,g.GOLD,3,6)
	g.diamond(f.start.lerp(p,f.progress),7,g.WHITE)
	g.draw_circle(p,21,g.INK)
	for i in 4:
		var axis=Vector2.from_angle(i*PI/2)
		g.draw_arc(p+axis*7,10,0,TAU,12,Color("af622b"),6)
		g.draw_arc(p+axis*7,10,0,TAU,12,g.GOLD,3)
	g.diamond(p,7,g.WHITE)
	for side in [-1,1]:
		var a=p+d.orthogonal()*side*26
		g.draw_line(a,a+d.orthogonal()*side*22,g.INK,7)
		g.draw_line(a,a+d.orthogonal()*side*22,g.GOLD,3)

func overlay(g):
	var f=g.rope_span
	if f.phase!="warn": return
	var aimed=g.rigging.preview(g)
	var c=g.MINT if aimed else g.GOLD
	var r=26 if aimed else 30
	for i in 4:
		var a=i*PI/2+PI/4
		if (f.knot+Vector2.from_angle(a)*r).distance_to(g.hero)<21: continue
		g.draw_arc(f.knot,r,a-0.42,a+0.42,8,g.INK,7)
		g.draw_arc(f.knot,r,a-0.42,a+0.42,8,c,3)
	var marked=0
	for e in g.enemies:
		if marked>=g.rigging.rules.limit: break
		if not g.rigging.eligible(g,e): continue
		marked+=1
		var p=e.p+Vector2.DOWN*(e.r+10)
		if p.distance_to(g.hero)<28 or p.distance_to(f.knot)<35: continue
		for side in [-1,1]:
			var q=p+Vector2(6*side,-6)
			g.draw_line(q,p,g.INK,6)
			g.draw_line(q,p,g.MINT,3)

func hud(g,top_free=true):
	var f=g.rope_span
	var k=g.rigging
	var msg=""
	var title=""
	var c=g.GOLD
	if f.phase=="warn":
		var risk=f.rect.has_point(g.hero)
		var count=k.count(g)
		title="将坠 %d 敌"%count if count>0 else "断桥在即"
		var cast=k.can_cast(g)
		if risk: c=g.RED
		if risk and f.left<0.85: msg="快离开红框 · 上下两边可走"
		elif k.preview(g):
			c=g.MINT
			msg="已对准金结 · 按住左键保桥"
			if g.current()==g.STAG: msg+="，沿索传电"
			if g.current()==g.WOLF: msg+="，烧索反击"
		elif cast and g.next_card()==g.THROW:
			msg="先出红框，再 E 砸桥" if risk else "E 远投砸桥，追兵落水"
			if k.wind_owner==g.pair[1-g.hand]: msg+=" · 换面断桥增伤"
			else: msg+=" / 左键打金结保桥"
		elif k.wind_owner>=0 and k.notice_left>0 and count>0:
			msg=k.notice if risk else "已撤离 · 等断桥，别打金结"
			if count>0 and not risk and g.free_build.mains[1-g.hand]==g.THROW and g.other_card_cd<=0 and g.mask_cd<=0:
				msg="Q 换面 · 瞄桥按 E 远投，断桥增伤"
		elif cast and g.next_card()==g.WIND:
			msg="E 聚风困敌后离开红框 / 左键打金结保桥"
		elif risk: msg="左键打金结保桥 · 或出红框让追兵落水"
		elif count>0: msg="留在红框外等追兵落水 · 左键打金结可保桥"
		else: msg="左键打金结保桥 · 或引追兵上桥"
	elif f.phase=="gap":
		title="桥面复原"
		c=g.RED
		msg="上下绕行 · 也可纵向冲刺穿过" if g.dash_cd<=0 else "绕过红框 · 上下踏石都能走"
		if k.fallen>0: msg=(k.notice if k.notice_left>0 else "落水 %d"%k.fallen)+" · "+msg
	elif f.phase=="saved":
		c=g.MINT
		title="桥面安全"
		msg=k.notice if k.notice_left>0 else f.hint
	elif k.notice_left>0:
		msg=k.notice
		c=g.MINT
	elif f.index==0: msg="左键打金结保桥 · 或离开红框让追兵落水"
	if top_free and not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty(): g.draw_encounter_label(msg,c,f.phase=="warn" and f.start.y<170 and g.hero.y<505)
