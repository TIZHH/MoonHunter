extends RefCounted

const PAL={"#":"070921","d":"191938","v":"352956","b":"56477c","s":"8f79ae",
	"w":"fff8d8","i":"b3cceb","r":"a9264c","g":"ffca63","o":"b85b38"}
const HOUND=[
	".......#.....#................","......#s#...#s#...............",
	"......#sb#.#sb#...............","......#bvb#svb#...............",
	".....#ssbvvbbv##..............","....#sibvbbbvvsb##............",
	"...#iiwwwwiiiissbv######......","...#wwwwiiwwwwrbsbsssssb##....",
	"..#ibbvvvddvrrgvvbbbbbbbbs#...","###ssbbbddd#ggrbbbvvbbbbvvb#..",
	"#dviiisvvv#orgvvvvvvvvvvvvb#..",".#swwww##vv#rvvvvddddddvvvb#..",
	"..##w#wwddv#gwbbvdd##ddvvvv#..","....###ddv#o#vbbvv#..#ddvv#...",
	".......##sg#dvbbv#....#ddv#...","........##.##dvvd#.....###....",
	".............####............."]
var beast
var hall

func _beast():
	if beast!=null: return beast
	var image=Image.create(30,HOUND.size(),false,Image.FORMAT_RGBA8)
	for y in HOUND.size():
		for x in HOUND[y].length():
			var c=HOUND[y][x]
			if c!=".": image.set_pixel(x,y,Color(PAL[c]))
	beast=ImageTexture.create_from_image(image)
	return beast

func _rect(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=121621
	img.fill(Color("090e27"))
	# A row of narrow, moonlit lancet windows above a long woven runner.
	for i in 13:
		var x=32+48*i
		for y in 41:
			var w=mini(13,1+floori(y*0.77))
			_rect(img,x-w-4,35+y,2*w+9,1,"38406b")
			_rect(img,x-w-2,35+y,2*w+5,1,"0e132c")
			img.fill_rect(Rect2i(x-w,35+y,w*2+1,1),Color("172250").lerp(Color("6e8dbe"),y/41.0))
		for j in [-1,1]:
			_rect(img,x+j*6,43,2,33,"242847")
			_rect(img,x+j*19,36,4,49,"262b4c")
		for y in [55,69]: _rect(img,x-14,y,29,2,"242847")
		_rect(img,x-20,76,41,3,"485075")
		_rect(img,x-22,79,45,5,"252945")
	for y in range(84,325,15):
		for i in 21:
			var x=6+30*i
			_rect(img,x,y,29,14,["152444","192643","192848"][rng.randi_range(0,2)])
			_rect(img,x+1,y,28,1,"243357")
			_rect(img,x+rng.randi_range(2,17),y+9,10,1,"141e39")
	for y in range(84,132):
		for i in 13:
			var x=20+48*i-floori((y-84)*0.64)
			for j in range(0,24,9):
				_rect(img,x+j,y,7,1,"26395f" if y<110 else "1e3051")
	_rect(img,12,135,616,84,"15122f")
	_rect(img,12,138,616,78,"2d1e40")
	for y in [141,212]:
		_rect(img,12,y,616,2,"60405a")
		for x in range(32,621,12): _rect(img,x,y-1,4,4,"845764")
	for x in range(45,621,55):
		for i in range(-25,26):
			var h=25-absi(i)
			for side in [-1,1]:
				_rect(img,x+i,177+h*side,1,2,"443053")
				_rect(img,x+i,177+floori(h*0.75)*side,1,1,"39284e")
	for x in [14,626]:
		for y in range(65,340,52):
			_rect(img,x-13,y-23,27,51,"131733")
			_rect(img,x-10,y-23,21,51,"323251")
			_rect(img,x-6,y-23,12,51,"242240")
			_rect(img,x-12,y-3,25,10,"896252")
			_rect(img,x-8,y-2,17,8,"442a3e")
			_rect(img,x-3,y-2,7,6,"e6ae69")
	for i in range(28,616,28):
		_rect(img,i,314,26,12,"353254")
		_rect(img,i,314,26,2,"645773")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if hall==null: hall=_paint()
	g.draw_texture_rect(hall,g.SCREEN,false)

func enemy(g,e,p,tint):
	var f=g.silent
	var leap=f.phase=="pounce"
	var dazed=f.phase=="stun"
	var side=1 if f.dir.x>=0 else -1
	var at=p+Vector2(0,5 if dazed else -4)
	var flick=0 if g.subtle else roundi(3*sin(g.elapsed*9))
	var tail=at-Vector2(23*side,0)
	var tip=tail+Vector2(-14*side,-10+flick)
	g.draw_line(tail,tip,g.INK,12)
	g.draw_line(tail,tip,Color("76629c"),7)
	for i in 4:
		var fore=i<2
		var root=at+Vector2((3*i if fore else -23+3*i)*side,7)
		var spread=12 if leap else 4
		var paw=root+Vector2((1 if fore else -1)*side*(spread+4*(i%2)),6 if dazed or leap else 14)
		g.draw_line(root,paw,g.INK,10)
		g.draw_line(root,paw,Color("64578b") if i%2 else Color("352956"),6)
		g.draw_rect(Rect2(paw.x-4,paw.y-1,8,4),Color("c7d8ee"))
	g.sprite(_beast(),at,2,tint,side>0)
	if dazed:
		for i in 3:
			var a=TAU*i/3+(0 if g.subtle else g.elapsed*4)
			g.diamond(p+Vector2(22*cos(a),-22+5*sin(a)),5,g.GOLD)
	elif f.phase=="listen":
		for i in 2:
			g.draw_arc(at+Vector2(12*side,-12),10+i*7,-PI*0.8,-PI*0.2,10,g.GOLD,2)

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<25: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.6)*12
		g.draw_line(q,p,g.INK,6)
		g.draw_line(q,p,c,3)

func _wall(g,p,d):
	var r=g.FIELD.grow(-g.silent.rules.radius)
	var edge=Vector2.ZERO
	if absf(p.x-r.position.x)<0.01: edge=Vector2.LEFT
	elif absf(p.x-r.end.x)<0.01: edge=Vector2.RIGHT
	elif absf(p.y-r.position.y)<0.01: edge=Vector2.UP
	elif absf(p.y-r.end.y)<0.01: edge=Vector2.DOWN
	if edge==Vector2.ZERO: return
	var side=edge.orthogonal()
	var at=p+edge*g.silent.rules.radius
	g.draw_line(at-side*28,at+side*28,g.INK,10)
	g.draw_line(at-side*28,at+side*28,g.MINT,5)
	_arrow(g,p+d*6,d,g.MINT)

func _lane(g,f):
	var warn=f.phase=="listen"
	var active=f.phase!="pounce" or not f.hit
	var col=g.GOLD if warn else (g.RED if active else g.PALE)
	var a=f.p
	var b=g.howl.endpoint(g)
	var d=a.direction_to(b)
	var r=f.rules.radius+g.PLAYER_RADIUS
	if a.distance_to(b)<1: return
	g.draw_line(a,b,Color(col,0.08 if warn or not active else 0.19),2*r)
	for side in [-1,1]:
		var shift=d.orthogonal()*side*r
		if warn: g.draw_dashed_line(a+shift,b+shift,Color(col,0.76),2,9)
		else:
			g.draw_line(a+shift,b+shift,g.INK,5)
			g.draw_line(a+shift,b+shift,col,2)
	g.draw_arc(b,r,d.angle()-PI/2,d.angle()+PI/2,24,col,2)
	for i in range(60,int(a.distance_to(b)),94):
		_arrow(g,a+d*i,d,col)
	if b!=f.goal:
		g.draw_arc(b,r,0,TAU,28,g.MINT,3)
		g.diamond(b,7,g.MINT)
	elif f.wall: _wall(g,b,d)

func world(g):
	var f=g.silent
	if f.phase not in ["listen","lock","pounce"]: return
	_lane(g,f)
	if f.phase=="pounce": return
	var point=f.noise
	var color=g.GOLD if f.phase=="listen" else g.RED
	g.draw_arc(point,19,0,TAU,28,g.INK,6)
	g.draw_arc(point,19,0,TAU,28,color,3)
	g.diamond(point,7,color)
	if not g.subtle:
		var t=fposmod(g.elapsed*1.7,1)
		g.draw_arc(point,21+13*t,0,TAU,28,Color(color,1-t),3)
	if f.phase!="listen": return
	var next=g.howl.preview(g)
	if next==null or next.distance_to(point)<20: return
	var end=f.project(g,next)
	if end.distance_to(f.p)>5:
		g.draw_dashed_line(f.p,end,Color(g.MINT,0.76),2,7)
		_wall(g,end,f.p.direction_to(end))
	if next.distance_to(g.hero)>24:
		g.draw_circle(next,12,g.INK)
		g.draw_arc(next,12,0,TAU,20,g.MINT,2)
		g.mid("E",next.x,next.y+5,15,g.MINT,true)

func overlay(g):
	var f=g.silent
	if f.phase not in ["listen","lock"]: return
	var listen=f.phase=="listen"
	var c=g.GOLD if listen else g.RED
	var a=Vector2(f.p.x,f.p.y+(35 if f.p.y<151 else -44))
	if a.distance_to(g.hero)>42:
		g.draw_rect(Rect2(a.x-26,a.y-3,52,7),g.INK)
		g.draw_rect(Rect2(a.x-24,a.y-1,48*(1-f.progress),3),c)
	if not listen:
		var end=g.howl.endpoint(g)
		# Highlight the wider sweep on enemies without changing the red player lane.
		for e in g.enemies:
			if e.hp<=0 or e.has("blind_hound") or e.p.distance_to(g.hero)<40: continue
			if g.sling.crosses(e.p,e.r,f.p,end,g.howl.width):
				var at=e.p+Vector2(0,e.r+9)
				g.diamond(at,6,g.INK)
				g.diamond(at,4,g.GOLD)
	if not listen or f.skill: return
	# The short bar fills once per stride. Movement after a cast is silent.
	var q=(g.hero+Vector2(0,34 if g.hero.y<592 else -36)).round()
	g.draw_rect(Rect2(q.x-23,q.y-4,46,8),g.INK)
	g.draw_rect(Rect2(q.x-21,q.y-2,42*f.steps/f.rules.stride,4),g.GOLD)
	for i in 2:
		var sole=q+Vector2(-30+5*i,2-4*i)
		g.draw_rect(Rect2(sole.x-2,sole.y-3,4,5),g.GOLD)
		g.draw_rect(Rect2(sole.x-2,sole.y+3,3,2),g.GOLD)

func _danger(g,f):
	if f.hit: return false
	var stop=g.howl.endpoint(g)
	var foot=f.p if f.p==stop else Geometry2D.get_closest_point_to_segment(g.hero,f.p,stop)
	return g.hero.distance_to(foot)<=f.rules.radius+g.PLAYER_RADIUS

func hud(g,top_free=true):
	var f=g.silent
	var h=g.howl
	var title=""
	var msg=""
	var c=g.GOLD
	match f.phase:
		"listen":
			title="听声"
			if f.skill:
				msg=f.method+"盖过脚步 · 可以走开"
				if f.method==g.CARDS[g.BAIT] and h.endpoint(g)!=f.goal: msg="假身引犬 · 走开，先别冲刺引爆假身"
				elif f.wall: msg+="，等它撞墙"
			elif f.wall: msg="脚步已能诱犬撞墙 · 等锁定再侧移"
			else:
				msg="脚步条满会留下声音 · 红线锁定后侧移"
				if h.preview(g)!=null:
					match g.next_card():
						g.THROW: msg="脚步条满更新声源 · E 远投到墙边诱撞"
						g.WIND: msg="脚步条满更新声源 · E 聚风引犬撞追兵"
						g.BAIT: msg="脚步条满更新声源 · E 留假身撞晕猎犬"
						g.FUSE: msg="脚步条满更新声源 · E 引犬扑向引信目标"
						_: msg="脚步条满更新声源 · E 在脚下发声后走开"
		"lock","pounce":
			title="已锁定" if f.phase=="lock" else "飞扑"
			if _danger(g,f):
				c=g.RED
				msg="声源已锁定 · 立刻侧移离开红线"
			else:
				c=g.MINT
				if h.endpoint(g)!=f.goal: msg="假身截扑 · 先别冲刺引爆假身"
				else: msg="已避开 · 等猎犬撞墙" if f.wall else "留在红线外 · 猎犬会撞伤沿途敌人"
		"stun":
			title="晕眩"
			c=g.MINT
			msg="假身截停 · 趁机追击" if f.trapped else "撞墙晕眩 · 趁机追击"
		"idle":
			if f.index==0: msg="猎犬追逐金色声源 · E 盖过脚步，诱它撞墙"
	if h.notice_left>0 and f.phase in ["idle","rest","stun"]:
		msg=h.notice
		c=g.MINT
	if top_free and not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if msg.is_empty(): return
	# Keep the dog, sound marker and wall target visible at both edges.
	var focus=h.preview(g)
	if focus==null: focus=f.goal
	var y=593 if g.hero.y<162 else 105
	var x=640
	var w=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+40
	for at in [f.p,f.noise,f.goal,focus]:
		if absf(at.y-y)<69 and absf(at.x-x)<w/2+70:
			x=315 if at.x>=640 else 965
	if g.hit_left>0 and y==105 and x-w/2<222: y=152
	g.draw_rect(Rect2(x-w/2,y-25,w,37),Color("080e20ef"))
	g.mid(msg,x,y,18,c,true)
