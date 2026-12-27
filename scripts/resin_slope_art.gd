extends RefCounted

const INK={"#":"080c20","d":"341f36","v":"59264a","o":"a64b2a","r":"f8563f",
	"y":"f39232","g":"ffcf55","w":"fff1b6","t":"93fff2","b":"2c3459","s":"748cb4"}
# Half of a wing case, mirrored around the ridged golden seam.
const SHELL=[
	"......#...","......#g.#",".....##wgy","....#wwgy#",
		"...#y##ogw","...#o#d#og","..#y##tt##","..##ogygoo",
		".##gwggoo#",".#gwgo#d#y","#gwg#dgwwg","#gg#ogwggd",
		"#yo#yggog#","#oo#yggyo#",".#d#oyyoo#",".##d#oyoo#",
		"..##gy#og#","...#oyggoy","....#ooyyo",".....##odo",
		".......###"
]
const HONEY=Color("ffc05a")
const FROST=Color("9cefff")
const EDGE=Color("ff98b5")
const FLAME=Color("ff8240")
const VOLT=Color("c5a1ff")
var carapace={}
var forest

func _beetle(d):
	var index=posmod(roundi((d.angle()+PI/2)*32/TAU),32)
	if carapace.has(index): return carapace[index]
	var half=SHELL[0].length()
	var img=Image.create(29,29,false,Image.FORMAT_RGBA8)
	for y in 29:
		for x in 29:
			var local=Vector2(x-14,y-14).rotated(-index*TAU/32).round()
			var row=int(local.y)+10
			var col=half-1-absi(int(local.x))
			if col<0 or row<0 or row>=SHELL.size(): continue
			var key=SHELL[row][col]
			if key==".": continue
			img.set_pixel(x,y,Color(INK[key]))
	carapace[index]=ImageTexture.create_from_image(img)
	return carapace[index]

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _pine(img,x,y,h,front):
	var trunk=5 if front else 2
	_box(img,x-trunk,y-h,2*trunk+1,h,"171831")
	if front:
		_box(img,x-3,y-h,3,h,"594049")
		_box(img,x+3,y-19,2,11,"97543c")
		_box(img,x+2,y-12,4,5,"ce7942")
		_box(img,x+3,y-10,2,2,"ffe69b")
	for row in 4:
		var rise=floori(h*(0.32+row*0.16))
		var depth=floori(h*(0.37-row*0.035))
		for j in depth:
			var r=1+floori(j*0.6+sin(1.4*j))
			var hue="10293d" if front else "243554"
			if j>depth*0.65: hue="0c172c" if front else "1d2748"
			_box(img,x-r,y-rise-depth+j,2*r+1,1,hue)
			if front: _box(img,x-r,y-rise-depth+j,2,1,"2f5666")

func _slope():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=109171
	img.fill(Color("101b36"))
	for y in range(32,105):
		var col=Color("242952").lerp(Color("846179"),(y-32)/73.0)
		img.fill_rect(Rect2i(0,y,640,1),col)
	for j in range(-18,19):
		var r=roundi(sqrt(361-j*j))
		_box(img,157-r,58+j,2*r,1,"e0c59b")
	for i in 65:
		var x=i*10+rng.randi_range(-4,4)
		var h=rng.randi_range(27,67)
		if absi(x-157)<27: h=28
		_pine(img,x,98,h,false)
	for x in 640:
		var top=roundi(85+8*sin(x*0.031)+6*sin(x*0.057))+rng.randi_range(-2,2)
		_box(img,x,top,1,326-top,"122036")
		_box(img,x,top,1,5,"19324a")
	for i in 855:
		var x=rng.randi_range(0,620)
		var y=rng.randi_range(85,325)
		var col=["17334a","1c3044","151e38","263044"][i%4]
		for j in rng.randi_range(1,5):
			_box(img,x+j*3,y-j,5,1,col)
	for i in 18:
		for side in [0,1]:
			var x=rng.randi_range(2,37)
			_pine(img,640-x if side else x,86+i*15,rng.randi_range(42,79),true)
	for i in 27:
		_pine(img,i*25,345,rng.randi_range(25,54),true)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if forest==null: forest=_slope()
	g.draw_texture_rect(forest,g.SCREEN,false)
	if g.subtle: return
	for i in 22:
		var t=fmod(i*0.73+g.elapsed*0.16,1)
		var p=Vector2(i*51+89*t,150+(i*167)%451-47*t)
		g.draw_rect(Rect2(p,Vector2(4,2)),Color(HONEY,0.5*sin(PI*t)))

func _body(g,f):
	var p=f.p
	var d=f.dir
	var n=d.orthogonal()
	var moving=f.phase=="pour"
	var frame=0 if g.subtle or not moving else int(g.elapsed*15)%2
	g.draw_circle(p,28,Color("07132ad0"))
	for side in [-1,1]:
		for i in range(-1,2):
			var bend=3 if (i+frame)%2==0 else -3
			var foot=p+n*side*26+d*(16*i+bend)
			var elbow=p+n*side*20+d*(19*i-bend)
			g.draw_line(p,elbow,g.INK,7)
			g.draw_line(elbow,foot,g.INK,6)
			g.draw_line(p,elbow,Color("c26a38"),3)
			g.draw_line(elbow,foot,HONEY,2)
		var antler=p+d*30+n*side*14
		g.draw_line(p+d*13,antler,g.INK,5)
		g.draw_line(p+d*13,antler,HONEY,2)
		g.diamond(antler,4,g.GOLD)
	# Keep the orientation legible without resetting the view's shake transform.
	g.sprite(_beetle(d),p,2)
	g.diamond(p+d*21,6,g.INK)
	g.diamond(p+d*21,4,g.RED if moving and f.hits==0 else g.GOLD)

func _band(g,a,b,r,c,alpha,dashed=false):
	var fill=Color(c,alpha)
	if a.distance_to(b)<1:
		g.draw_circle(a,r,fill)
		g.draw_arc(a,r,0,TAU,28,c,2)
		return
	var d=a.direction_to(b)
	g.draw_line(a,b,fill,2*r)
	for side in [-1,1]:
		var edge=d.orthogonal()*side*r
		if dashed: g.draw_dashed_line(a+edge,b+edge,c,2,9)
		else: g.draw_line(a+edge,b+edge,c,2)
		var angle=d.angle()-side*PI/2
		g.draw_arc(b if side==1 else a,r,angle,angle+PI,16,c,2)

func _amber(g,f):
	var a=f.a
	var b=f.p
	var length=a.distance_to(b)
	_band(g,a,b,f.rules.width,HONEY,0.29)
	var n=f.dir.orthogonal()
	var t=0 if g.subtle else g.elapsed*3
	for i in ceili(length/18):
		var at=a+f.dir*(i*18)+n*sin(i*3.94)*(f.rules.width-10)
		var r=5+2*sin(i*1.2+t)
		g.diamond(at,r+2,Color("8b3f2d"))
		g.diamond(at,r,HONEY)
		g.draw_rect(Rect2(at-Vector2(2,3),Vector2(3,3)),g.WHITE)

func _ice(g,p,d,n,k):
	# Alternating ridges and a split crystal face.
	for i in [-1,0,1]:
		var q=p+d*8*i
		var tip=q+n*(19 if i==0 else 10)*k
		g.draw_line(q-n*8*k,tip,Color("33648d"),9)
		g.draw_line(q-n*8*k,tip,FROST,6)
		g.draw_line(q-n*5*k,tip,g.WHITE,2)
		g.diamond(tip,4,g.WHITE)

func _cut(g,p,d,n,k):
	var a=p-d*16-n*17*k
	var b=p+d*18+n*13*k
	var mid=p+d*6-n*5*k
	g.draw_line(a,mid,EDGE,5)
	g.draw_line(mid,b,EDGE,3)
	g.draw_line(mid-n*k*4,b,g.WHITE,2)
	g.draw_line(a-d*7,b-d*13,Color("fe697f"),2)

func _fire(g,p,i):
	for j in [-1,0,1]:
		var h=16-6*absi(j)
		if not g.subtle: h+=roundi(4*sin(i+j+g.elapsed*13))
		var q=p+Vector2(j*7,5)
		g.draw_rect(Rect2(q-Vector2(5,h),Vector2(10,h+4)),Color("c93539"))
		g.draw_rect(Rect2(q-Vector2(3,h-3),Vector2(6,h)),FLAME)
		g.diamond(q,5,g.GOLD)
		g.diamond(q+Vector2(1,-h-3),3,FLAME)

func _arc(g,a,b,width):
	var n=a.direction_to(b).orthogonal()
	var count=ceili(a.distance_to(b)/18)
	var q=a
	var frame=0 if g.subtle else floori(g.elapsed*11.0)
	for i in range(1,count+1):
		var p=a.lerp(b,float(i)/count)
		if i<count: p+=n*roundf(sin(i*5+frame*7)*width*0.56)
		g.draw_line(q,p,Color("9359d9"),8)
		g.draw_line(q,p,g.WHITE,2)
		if i%3==1:
			g.diamond(p,7,VOLT)
			g.diamond(p,4,g.WHITE)
		q=p

func _turned(g):
	var s=g.sap
	if s.partner<0: return
	var hue=[FROST,EDGE,FLAME,VOLT][s.partner]
	_band(g,s.a,s.b,s.width,hue,0.24)
	# Mint brackets identify both ends of friendly ground, even on a fire road.
	var axis=s.a.direction_to(s.b)
	for side in [-1,1]:
		var tip=(s.b if side==1 else s.a)+axis*side*(s.width-3)
		if tip.distance_to(g.hero)<22: continue
		for sign_y in [-1,1]:
			var tail=tip-axis.rotated(sign_y*0.68)*side*13
			g.draw_line(tail,tip,g.INK,7)
			g.draw_line(tail,tip,g.MINT,3)
	if s.partner==g.STAG:
		_arc(g,s.a,s.b,s.width)
		return
	var d=s.a.direction_to(s.b)
	var n=d.orthogonal()
	var count=ceili(s.a.distance_to(s.b)/47.0)
	var t=0.5 if g.subtle or s.partner!=g.FOX else fmod(g.elapsed*3,1)
	for i in count:
		var k=1 if i%2 else -1
		var p=s.a.lerp(s.b,(i+t)/count)
		p+=n*k*maxf(0,s.width-27)*0.67
		if s.partner==g.CROW: _ice(g,p,d,n,k)
		elif s.partner==g.FOX: _cut(g,p,d,n,k)
		else: _fire(g,p,i)

func _warning(g,f):
	if f.hits>0: return
	var c=g.RED if f.phase=="pour" else g.GOLD
	_band(g,f.p,f.b,f.rules.radius+g.PLAYER_RADIUS,c,0.085,true)
	var length=f.p.distance_to(f.b)
	var total=ceili(length/94.0)
	for i in total:
		var p=f.p.lerp(f.b,(i+0.72)/total)
		if p.distance_to(g.hero)<22 or p.distance_to(f.p)<36: continue
		for side in [-1,1]:
			var q=p-f.dir.rotated(side*0.58)*13
			g.draw_line(p,q,g.INK,6)
			g.draw_line(p,q,c,3)

func world(g):
	var f=g.resin
	if f.phase=="idle": return
	if f.phase=="turned":
		_turned(g)
		return
	if f.phase!="warn": _amber(g,f)
	if f.phase!="settle": _warning(g,f)
	_body(g,f)

func _inside(g,a,b,r):
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(g.hero,a,b)
	return foot.distance_to(g.hero)<=r

func overlay(g):
	var f=g.resin
	if f.phase not in ["pour","settle"]: return
	var aimed=g.sap.preview(g)
	var c=g.MINT if aimed else HONEY
	var p=f.p
	var r=f.rules.radius+5
	for i in 4:
		var a=i*PI/2+PI/4
		var q=p+Vector2.from_angle(a)*r
		if q.distance_to(g.hero)<20: continue
		g.draw_arc(p,r,a-0.35,a+0.35,8,g.INK,5)
		g.draw_arc(p,r,a-0.35,a+0.35,8,c,2)
		if aimed: g.diamond(q,4,g.WHITE)
	if aimed and f.p.distance_to(f.a)>4:
		var off=f.dir.orthogonal()*f.rules.width
		for side in [-1,1]:
			g.draw_dashed_line(f.a+off*side,f.p+off*side,Color(g.MINT,0.87),2,8)

func hud(g,show_hint=true):
	var f=g.resin
	var s=g.sap
	var c=HONEY
	var title="金甲冲锋"
	var msg=""
	if f.phase=="idle":
		if s.notice_left>0: msg=s.notice
		elif f.index==0: msg="避开冲锋 · 按住左键打甲虫或松脂，触发后备效果"
	elif f.phase=="turned":
		c=g.MINT
		title="命中 %d"%s.hits
		var shape="加宽" if s.form==g.growth.WIDE else ("延长" if s.form==g.growth.FOCUSED else "转化")
		if s.partner>=0: msg=shape+" · "+g.MASKS[s.partner]+s.rules.verbs[s.partner]+"，引追兵上路"
		if s.notice_left>0: msg=s.notice
		elif s.partner==g.WOLF and g.current()==g.CROW: msg="用冰箭穿过火路 · 命中后分裂叠霜"
		elif s.partner==g.FOX: msg="引敌过刀风 · 还能挡 %d 枚敌弹"%maxi(0,int(s.rules.blade.parries)-s.parries)
		elif s.partner==g.STAG and s.arcs>0: msg="引雷传导 %d 次 · 把追兵引到雷路上"%s.arcs
	else:
		var sub=g.pair[1-g.hand]
		var effect=g.MASKS[sub]+s.rules.verbs[sub]
		if f.phase=="warn":
			title="冲锋预警"
			msg="侧移避开黄线 · 铺路后手瞄打断，让"+effect
		elif f.phase=="pour" and f.hits==0 and _inside(g,f.p,f.b,f.rules.radius+g.PLAYER_RADIUS):
			c=g.RED
			msg="快侧移避开冲撞 · "+("按 E 触发" if s.can_cast(g) else "左键打甲虫触发")+effect
		else:
			title="松脂凝固" if f.phase=="settle" else "松脂铺路"
			var action="左键瞄甲虫或松脂" if not s.preview(g) else "已瞄准 · 按住左键"
			if s.can_cast(g): action+=" / E"
			msg=action+" · "+effect
			if f.slow(g)<1.0: msg="松脂减速 · "+msg
	if f.phase!="idle":
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty(): g.draw_encounter_label(msg,c,f.p.y<170 and g.hero.y<514)
