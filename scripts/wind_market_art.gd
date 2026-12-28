extends RefCounted

const INK={"#":"080a20","n":"211432","v":"58324c","o":"ac4e38","y":"ffb95a",
	"w":"fff3d1","r":"a41f45","d":"272244","b":"636686","s":"a0acd0"}
const TANUKI=[
	"..###......",".#yoy#.....","#ywyo######","#yooovoyyww",
	"#ovvoowywww","#vvvooyyyyo",".#vooywwyww",".#oyyv###yy",
	"#oyv###nn#y","#oyn##ww#nn","#ywn##yy#nn","#ywwn####ww",
	".#ywwwyw#nn","..#ooyywwww","..#rrrvvrrr",".#yoovrrrvv",
	"#yn#ooowyrr","#nn#vvoyywy",".###vvvoooo","..#nvnn####",
	".#nnnn#....",".#####....."]
const SHADE=[
	"........###",".......#bbs","......#sbbb",".....#bbddd","....#bbdnnb",
	"...#bdnnnnd","..#dbbdddnn",".#dnn#####n",".####ooo###","#b#nn#yyroo",
	"#sb#nn####r",".#sbdnnnnnr","..#bddvrrrv","..#bnnvvrvv",".#dbndnbnnr",
	"#bnn#ddbbdn","####.##ddd#","....#dbnn#.","...#bbb##..","...####...."]
var market
var raccoon
var shade

func _stamp(rows):
	var img=Image.create(21,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 11:
			var k=rows[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(INK[k]))
			img.set_pixel(20-x,y,Color(INK[k]))
	return ImageTexture.create_from_image(img)

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _stall(img,x,y,i):
	var dye=["80314f","33616e","693557"][i%3]
	_box(img,x-21,y-7,42,29,"3d2538")
	_box(img,x-18,y-4,36,23,"1a1128")
	for dx in range(-16,19,8):
		_box(img,x+dx,y+9,4,6,"ac6d46")
		_box(img,x+dx,y+8,4,2,"f9d188")
	_box(img,x-22,y+14,44,3,"754356")
	for j in 15:
		var w=15+floori(j*0.63)
		_box(img,x-w,y-19+j,w*2,1,"433450" if j%3==1 else "282545")
	for j in 6:
		var at=x-24+j*8
		_box(img,at,y-6,7,9,dye)
		_box(img,at,y+2,7,1,"c3815c")
	for dx in [-20,15]:
		_box(img,x+dx,y-4,6,12,"b43f46")
		_box(img,x+dx+1,y-3,4,8,"ff9962")
		_box(img,x+dx+2,y+8,2,3,"ae4c42")

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("0d1129"))
	var rng=RandomNumberGenerator.new()
	rng.seed=125388
	for j in range(26,340,13):
		for i in range(12,625,24):
			var x=i-(j%2)*12
			_box(img,x,j,23,12,["1a2947","1b2645","182340"][rng.randi_range(0,2)])
			_box(img,x+1,j,21,1,"233558")
			_box(img,x+2,j+1,2,9,"213052")
			_box(img,x+6,j+5,rng.randi_range(2,10),1,"142037")
	# Fragments of lantern light in the wet cobbles.
	for i in 920:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(60,313)
		var col="303353" if i%2 else "242747"
		if abs(x%53-20)<9 and (y<94 or y>287): col="58344e" if i%3 else "754858"
		_box(img,x,y,rng.randi_range(2,11),1,col)
	for i in 12:
		_stall(img,27+i*53,39,i)
		_stall(img,27+i*53,327,11-i)
	for x in [5,634]:
		for i in 6: _stall(img,x,83+i*42,i)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if market==null: market=_paint()
	g.draw_texture_rect(market,g.SCREEN,false)

func _lantern(g,p,c,scale):
	var d=Vector2.ONE*scale
	g.draw_rect(Rect2(p-Vector2(9,11)*scale,d*Vector2(18,22)),g.INK)
	g.draw_rect(Rect2(p-Vector2(11,8)*scale,d*Vector2(22,16)),g.INK)
	g.draw_rect(Rect2(p-Vector2(9,7)*scale,d*Vector2(18,14)),c.darkened(0.3))
	g.draw_rect(Rect2(p-Vector2(6,9)*scale,d*Vector2(12,18)),c)
	g.draw_rect(Rect2(p-Vector2(2,7)*scale,d*Vector2(4,14)),g.WHITE)
	g.draw_rect(Rect2(p+Vector2(-2,11)*scale,d*Vector2(4,6)),c)

func enemy(g,e,p,tint):
	var f=g.market
	if raccoon==null: raccoon=_stamp(TANUKI)
	var d=-signf(e.dir.x)
	var bob=0 if g.subtle else roundi(3*sin(g.elapsed*15))
	for j in 6:
		var at=p+Vector2((16+j*3)*d,10-j*j+bob)
		g.draw_circle(at,10,g.INK)
		g.draw_circle(at,8,Color("804036") if j%3 else Color("f59c55"))
	g.sprite(raccoon,p+Vector2(0,bob),2,tint)
	if f.phase=="run":
		_lantern(g,p+Vector2(-d*21,13+bob),g.GOLD,1)

func _post(g,p,on,marked):
	var c=g.GOLD if on else Color("575378")
	g.draw_rect(Rect2(p-Vector2(17,5),Vector2(34,12)),g.INK)
	g.draw_rect(Rect2(p-Vector2(13,6),Vector2(26,6)),Color("7e6260"))
	g.draw_rect(Rect2(p-Vector2(4,50),Vector2(8,45)),Color("573646"))
	g.draw_rect(Rect2(p-Vector2(21,53),Vector2(42,8)),g.INK)
	g.draw_rect(Rect2(p-Vector2(18,51),Vector2(36,3)),c)
	if on:
		g.draw_circle(p+Vector2.UP*29,24,Color(g.GOLD,0.16))
		_lantern(g,p+Vector2.UP*29,c,1.4)
	else:
		g.draw_rect(Rect2(p-Vector2(9,39),Vector2(18,23)),c,false,3)
	if marked: g.draw_arc(p+Vector2.UP*29,28,0,TAU,24,g.RED,3)

func _road(g,f):
	if f.path.size()!=3: return
	for i in 2:
		var a=f.path[i]
		var b=f.path[i+1]
		var d=a.direction_to(b)
		var cur=a
		if f.phase=="run":
			if i<f.leg: cur=b
			elif i==f.leg and f.foe!=null: cur=f.foe.p
		for j in range(33,int(a.distance_to(cur))-12,39):
			var at=a+d*j+d.orthogonal()*sin(j*0.55)*7
			g.draw_circle(at,4,g.GOLD)
			for k in [-1,0,1]: g.draw_circle(at+d.rotated(k*0.65)*7,2,g.GOLD)
		if cur.distance_to(b)<3: continue
		g.draw_dashed_line(cur,b,g.INK,6,9)
		g.draw_dashed_line(cur,b,g.GOLD,2,9)
		for j in range(63,int(cur.distance_to(b)),104):
			var at=cur+d*j
			for side in [-1,1]: g.draw_line(at,at-d.rotated(side*0.62)*12,g.GOLD,3)

func _strike(g,f,s):
	var a=s.p
	var b=s.goal
	if a.distance_to(b)<1: return
	var c=g.RED if s.phase!="eyes" else Color("ff946d")
	if f.hits or s.hit: c=g.PALE
	var w=f.rules.width
	var shift=s.dir.orthogonal()*w
	g.draw_line(a,b,Color(c,0.17),2*w)
	for side in [-1,1]:
		var q=shift*side
		if s.phase=="eyes": g.draw_dashed_line(a+q,b+q,c,2,9)
		else: g.draw_line(a+q,b+q,c,3)
	if s.phase=="eyes":
		g.draw_circle(a,15,g.INK)
		for side in [-1,1]: g.draw_line(a+Vector2(3*side,1),a+Vector2(10*side,-3),g.RED,4)
	else:
		if shade==null: shade=_stamp(SHADE)
		if s.phase=="pounce": g.draw_line(a-s.dir*42,a,Color(c,0.63),17)
		g.sprite(shade,a,2)

func world(g):
	var f=g.market
	for i in f.lamps.size():
		var p=f.lamps[i]
		var on=(f.phase!="run" and not g.lamplight.flying) or i!=f.slot
		if on:
			var r=f.rules.radius
			var inside=p.distance_to(g.hero)<=r
			g.draw_circle(p,r,Color(g.GOLD,0.13))
			g.draw_arc(p,r,0,TAU,70,g.INK,6)
			g.draw_arc(p,r,0,TAU,70,g.MINT if inside else g.GOLD,3)
		_post(g,p,on,f.phase=="warn" and i==f.slot)
	if f.phase in ["warn","run"]: _road(g,f)
	if f.phase=="run":
		for s in f.shadows:
			if s.phase in ["eyes","lock","pounce"]: _strike(g,f,s)
	var k=g.lamplight
	if k.flying and k.partner>=0 and k.start.distance_to(k.goal)>1:
		g.draw_line(k.start,k.goal,Color(g.HUES[k.partner],0.18),k.width*2)
		if k.start.distance_to(k.p)>1: g.draw_line(k.start,k.p,g.MINT,4)
		if k.p.distance_to(k.goal)>1: g.draw_dashed_line(k.p,k.goal,g.HUES[k.partner],2,9)

func _mark(g,p,d,hue):
	if p.distance_to(g.hero)<25: return
	for side in [-1,1]:
		var tip=p-d.rotated(side*0.59)*12
		g.draw_line(tip,p,g.INK,6)
		g.draw_line(tip,p,hue,3)

func overlay(g):
	var f=g.market
	var k=g.lamplight
	if k.flying and f.slot>=0:
		var dest=f.lamps[1-f.slot]
		var c=g.MINT if dest.distance_to(g.hero)<=f.rules.radius else g.GOLD
		if k.progress<0.999:
			g.draw_arc(dest,f.rules.radius-8,-PI/2,TAU*(1-k.progress)-PI/2,64,c,4)
		for i in 4:
			var d=Vector2.from_angle(i*PI/2+PI/4)
			_mark(g,dest+d*52,-d,c)
		var hue=g.HUES[k.partner] if k.partner>=0 else g.GOLD
		g.draw_arc(k.p,24,0,TAU,26,hue,3)
		if k.p.distance_to(g.hero)>28: _lantern(g,k.p,g.GOLD,1.45)
		return
	if f.phase!="run": return
	var aimed=k.preview(g)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2+PI/4)
		_mark(g,f.p+d*(28 if aimed else 37),-d,g.MINT if aimed else g.GOLD)
	if f.lit(g.hero):
		var p=g.hero+Vector2.DOWN*25
		g.diamond(p,8,g.INK)
		g.diamond(p,5,g.MINT)

func _danger(g,f):
	if f.hits>0 or f.lit(g.hero): return false
	for s in f.shadows:
		if s.phase not in ["lock","pounce"] or s.hit: continue
		var q=s.p if s.p==s.goal else Geometry2D.get_closest_point_to_segment(g.hero,s.p,s.goal)
		if q.distance_to(g.hero)<=f.rules.width: return true
	return false

func hud(g,top_free=true):
	var f=g.market
	var k=g.lamplight
	var msg=""
	var title=""
	var c=g.GOLD
	var left=f.left
	if k.flying and f.slot>=0:
		title=g.MASKS[k.partner]+k.rules.tips[k.partner] if k.partner>=0 else "返灯"
		left=(1-k.progress)*k.rules.duration
		if g.hero.distance_to(f.lamps[1-f.slot])<=f.rules.radius:
			c=g.MINT
			msg="留在亮灯圈 · 返灯落地时双灯连线"
		else: msg="站入另一盏灯 · 双灯连线"
	elif f.phase=="warn":
		title="即将偷灯"
		msg="狸起跑后左键打它夺灯 · 另一盏灯能挡暗影"
		if g.next_card()==g.BAIT and g.card_cd<=0:
			msg="就在这里按 E · 蝉蜕拦狸" if k.can_cast(g) else "提前在金线上放蝉蜕 · 拦狸夺灯"
	elif f.phase=="run":
		title="夺灯"
		if _danger(g,f):
			c=g.RED
			msg="侧移躲开红线 · 或进亮灯圈避扑"
		else:
			var safe=f.lit(g.hero)
			if safe: c=g.MINT
			msg="亮灯护身 · " if safe else "金线追狸 · "
			if k.preview(g): msg+="已对准，按住左键夺灯"
			elif k.can_cast(g):
				match g.next_card():
					g.WIND: msg+="按 E 聚风夺灯"
					g.THROW: msg+="按 E 远投夺灯"
					_: msg+="按 E 放假身拦狸"
			else: msg+="左键瞄狸夺灯" if safe else "左键打狸或进亮灯圈"
	elif k.notice_left>0:
		msg=k.notice
		c=g.MINT
	elif f.index==0: msg="偷灯后左键瞄狸 · 不追也能站进亮灯圈避扑"
	if top_free and not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(left*10)/10),896,48,16,g.WHITE,true)
	if msg.is_empty(): return
	var y=105 if g.hero.y>=164 else 593
	var x=640
	if f.phase=="run" and absf(f.p.y-y)<85:
		x=340 if f.p.x>=640 else 940
	var width=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	g.draw_rect(Rect2(x-width/2,y-25,width,37),Color("080e20ed"))
	g.mid(msg,x,y,18,c,true)
