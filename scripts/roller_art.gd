extends RefCounted

const ROCK={"#":"090d22","n":"182040","v":"433457","b":"35446c","s":"697fa5",
	"l":"c1d3e1","y":"ffdf91","o":"ac5944","g":"eb9b59","w":"fff3d5"}
const BROW=[
	".##......","..#lo####","..#lsgggy","...#bssoy",
	".###nbbso","#lsslssbn","#ssbbyyls",".#bbnnn#b",
	".#so####s",".#sb###ns","..#bsnnnb","..#lyb#bb",
	"...#gn#gg","....##n##","......#ss",".......##"
]
var face
var landscape
var frames={}

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _basalt(img,x,y,w,h):
	_box(img,x-w,y,w*2+1,h,"0b1029")
	_box(img,x-w+1,y+1,w-1,h-3,"302c52")
	_box(img,x,y+1,w,h-3,"192044")
	_box(img,x-w+1,y+1,2,h-4,"485073")
	_box(img,x+3,y+4,2,h-7,"262a50")
	for j in range(-5,6):
		var r=w-floori(w*0.55*absf(j)/5)
		_box(img,x-r,y+j,2*r+1,1,"49577c" if j<1 else "384166")
		_box(img,x-r,y+j,1,1,"6983a4")

func _ravine():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("090f29"))
	var rng=RandomNumberGenerator.new()
	rng.seed=101819
	# Broken ledges framing a narrow strip of moonlit water.
	for y in range(32,330):
		var bank=23+roundi(9*cos(y*0.055)+3*sin(y*0.27))+rng.randi_range(-2,2)
		_box(img,bank,y,640-bank*2,1,"195076")
		_box(img,bank+9,y,622-bank*2,1,"2e3451")
		_box(img,bank+13,y,614-bank*2,1,"131d39")
		if y%5==0:
			for x in [bank,631-bank]: _box(img,x,y,5,1,"5196b0")
	for i in 200:
		var x=rng.randi_range(45,572)
		var y=rng.randi_range(47,304)
		var w=rng.randi_range(4,21)
		for j in rng.randi_range(2,7):
			_box(img,x-j,y+j,w,1,"1d2643" if j else "293251")
	for i in 47:
		var x=rng.randi_range(47,573)
		var y=rng.randi_range(51,310)
		for j in rng.randi_range(5,20):
			x+=rng.randi_range(-1,2)
			y+=1
			_box(img,x,y,2,1,"0c172f")
			if j%4==1: _box(img,x+1,y,2,1,"27556c")
	for side in [0,1]:
		for i in 12:
			var x=rng.randi_range(1,16)
			_basalt(img,x if side==0 else 640-x,38+i*24,11,29)
		for i in 27:
			_basalt(img,8+i*24,rng.randi_range(27,39) if side==0 else rng.randi_range(315,329),13,24)
	return ImageTexture.create_from_image(img)

func _posts(g,a,b):
	var intervals=ceili(a.distance_to(b)/69)
	for i in intervals:
		var p=a.lerp(b,float(i)/intervals).round()
		g.draw_rect(Rect2(p-Vector2(8,7),Vector2(16,16)),g.INK)
		g.draw_rect(Rect2(p-Vector2(6,5),Vector2(12,11)),Color("425578"))
		g.draw_rect(Rect2(p-Vector2(6,6),Vector2(12,3)),Color("8893ac"))
		g.diamond(p,4,Color("ce975c"))

func floor_art(g):
	if landscape==null: landscape=_ravine()
	g.draw_texture_rect(landscape,g.SCREEN,false)
	var arena=g.roller.arena(g)
	var wall=arena.grow(g.roller.rules.radius)
	var a=wall.position
	var b=wall.end
	_posts(g,a,Vector2(b.x,a.y))
	_posts(g,Vector2(b.x,a.y),b)
	_posts(g,b,Vector2(a.x,b.y))
	_posts(g,Vector2(a.x,b.y),a)

func _mask():
	if face!=null: return face
	var width=BROW[0].length()
	var img=Image.create(width*2-1,BROW.size(),false,Image.FORMAT_RGBA8)
	for y in BROW.size():
		for x in width:
			var c=BROW[y][x]
			if c==".": continue
			img.set_pixel(x,y,Color(ROCK[c]))
			img.set_pixel(2*width-2-x,y,Color(ROCK[c]))
	face=ImageTexture.create_from_image(img)
	return face

func _plates(angle):
	# One eighth-turn repeats. Cache the stepped facets in screen space.
	var index=posmod(roundi(angle*96/TAU),12)
	if frames.has(index): return frames[index]
	var img=Image.create(27,27,false,Image.FORMAT_RGBA8)
	for y in 27:
		for x in 27:
			var p=Vector2(x-13,y-13)
			var local=fposmod(p.angle()-index*TAU/96+PI/8,PI/4)-PI/8
			var r=p.length()*cos(local)
			if r>12.5: continue
			var c="n"
			if r>8.5:
				var light=x*0.5+y
				c="s" if light<13 else ("b" if light<25 else "v")
				if local<-0.21: c="l" if light<17 else "s"
				if absf(local)<0.11 and r>9.5: c="g" if light<18 else "o"
			if r>11.7 or (r>7 and absf(local)>0.34): c="#"
			img.set_pixel(x,y,Color(ROCK[c]))
	frames[index]=ImageTexture.create_from_image(img)
	return frames[index]

func _chevron(g,p,d,c):
	if p.distance_to(g.hero)<26: return
	for side in [-1,1]:
		var tail=p-d.rotated(side*0.57)*13
		g.draw_line(tail,p,g.INK,6)
		g.draw_line(tail,p,c,3)

func _danger(g,f,c):
	var a=f.p if f.phase=="charge" else f.origin
	var b=f.wall
	var length=a.distance_to(b)
	if length<2 or f.hits>0: return
	var d=(b-a)/length
	var r=f.rules.radius+g.PLAYER_RADIUS
	var track=f.phase=="track"
	var wash=Color(c,0.07 if track else 0.15)
	g.draw_line(a,b,wash,2*r)
	for side in [-1,1]:
		var edge=d.orthogonal()*side*r
		if track: g.draw_dashed_line(a+edge,b+edge,c,2,10)
		else:
			g.draw_line(a+edge,b+edge,g.INK,5)
			g.draw_line(a+edge,b+edge,c,3)
		var angle=d.angle()-PI/2*side
		var p=b if side==1 else a
		g.draw_arc(p,r,angle,angle+PI,20,c,3)
	var n=ceili(length/98)
	for i in n:
		_chevron(g,a.lerp(b,(i+0.7)/n),d,c)

func _brace(g,p,c):
	g.diamond(p,12,g.INK)
	g.diamond(p,9,c)
	g.diamond(p,5,g.INK)
	g.diamond(p,2,g.WHITE)

func _daze(g,f):
	if f.progress<0.21 and not g.subtle:
		var t=f.progress/0.21
		for j in 11:
			var d=Vector2.from_angle(j*TAU/11)
			var p=f.p+d*(34+t*(32+j%3*8))+Vector2.DOWN*28*t*t
			g.diamond(p,5-3*t,g.GOLD if j%3==0 else g.PALE)
	for i in 3:
		var a=i*TAU/3+(0.4 if g.subtle else g.elapsed*4)
		var p=f.p+Vector2(31*cos(a),-48+9*sin(a))
		if p.distance_to(g.hero)<24: continue
		g.diamond(p,8,g.INK)
		g.diamond(p,6,g.GOLD)
		g.draw_line(p-Vector2(0,8),p+Vector2(0,8),g.WHITE,2)

func _banks(g,f):
	var path=g.bank.preview(g)
	var width=g.bank.width(g)
	var aiming=f.phase=="stun"
	var c=g.MINT
	if aiming and g.bell_kind==g.ROLLER and not g.bell_roller.preview(g): c=g.PALE
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var length=a.distance_to(b)
		if length<2: continue
		var d=(b-a)/length
		g.draw_line(a,b,Color(c,0.095),width*2)
		if aiming:
			g.draw_dashed_line(a,b,c,2,9)
			if not g.subtle:
				var n=d.orthogonal()*width
				g.draw_line(a+n,b+n,Color(c,0.38),1)
				g.draw_line(a-n,b-n,Color(c,0.38),1)
		else: g.draw_line(a,b,Color(c,0.68),3)
		var steps=ceili(length/128)
		var t=0.6 if g.subtle else 0.15+fmod(g.elapsed*1.3,1.0)*0.7
		if length>28:
			for j in steps: _chevron(g,a.lerp(b,(j+t)/steps),d,c)
		if b.distance_to(g.hero)>=25: _brace(g,b,g.GOLD if i<path.size()-1 else c)
	if aiming:
		var near=g.bank.near(g)
		var arc=f.p.direction_to(g.hero).angle()
		var color=g.MINT if near else g.GOLD
		if not near:
			g.draw_arc(f.p,g.bank.rules.reach,arc-0.28,arc+0.28,24,color,2)
			_chevron(g,f.p+Vector2.from_angle(arc)*(g.bank.rules.reach-12),-Vector2.from_angle(arc),color)
		g.draw_arc(f.p,43,0,TAU,36,g.INK,5)
		if f.progress<0.997: g.draw_arc(f.p,43,-PI/2,TAU*(1-f.progress)-PI/2,36,color,3)

func world(g):
	var f=g.roller
	if f.phase=="idle": return
	var rolling=f.phase in ["charge","return"]
	var c=g.GOLD if f.phase=="track" else g.RED
	if f.phase in ["stun","return"]:
		c=g.MINT
		_banks(g,f)
	elif f.hits>0: c=g.PALE
	else: _danger(g,f,c)
	var angle=0.0
	if rolling:
		angle=g.elapsed*18
		if not g.subtle:
			for side in [-1,1]:
				var q=f.p+side*f.dir.orthogonal()*22
				g.draw_line(q-f.dir*20,q-f.dir*71,Color(c,0.55),4)
	var lean=f.dir*4 if rolling else Vector2.ZERO
	g.draw_circle(f.p,37,Color(g.INK,0.9))
	g.sprite(_plates(angle),f.p,3,g.WHITE)
	g.sprite(_mask(),f.p+lean,3,g.WHITE)
	for side in [-1,1]:
		var eye=f.p+lean+Vector2(8*side,2)
		g.draw_line(eye+Vector2(4*side,-2),eye-Vector2(2*side,0),c,4)
		g.draw_rect(Rect2(eye-Vector2(1,1),Vector2(3,3)),g.WHITE)
	if f.phase=="stun": _daze(g,f)

func overlay(g):
	var path=g.bank.preview(g)
	var width=g.bank.width(g)
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(g.hero)<e.r+23: continue
		for i in range(1,path.size()):
			if not g.sling.crosses(e.p,e.r,path[i-1],path[i],width): continue
			for side in [-1,1]:
				var mark=e.p+Vector2(side*(e.r+8),0)
				_chevron(g,mark,Vector2(-side,0),g.MINT)
			break

func hud(g,show_hint=true):
	var f=g.roller
	var k=g.bank
	if f.phase=="idle":
		if not show_hint: return
		if k.notice_left>0: g.draw_encounter_label(k.notice,g.MINT)
		elif f.index==0: g.draw_encounter_label("石桩可穿行 · 滚石兽撞墙后能反滚",g.GOLD)
		return
	var title="滚石追踪"
	var msg=f.hint
	var c=g.GOLD
	if f.phase in ["lock","charge"]:
		title="红道锁定" if f.phase=="lock" else "直冲"
		c=g.RED
		msg="侧移出红道 · 等它撞墙"
		if f.hits>0:
			c=g.PALE
			msg="已受击 · 准备撞墙反击"
	elif f.phase=="stun":
		title="撞墙眩晕"
		c=g.MINT
		var sub=g.pair[1-g.hand]
		var skill=g.MASKS[sub]+k.rules.verbs[sub]
		var shape="宽幅" if k.width(g)>f.rules.radius else ("双弹" if g.growth.FOCUSED in g.growth.owned[g.current()] else "单弹")
		msg=shape+" · "+("指向敌人按住左键" if k.near(g) else "靠近后按住左键")
		if g.card_cd<=0: msg+=" / E 反滚"
		elif g.mask_cd<=0 and g.other_card_cd<=0: msg+=" / Q 换面再 E"
		msg+=" · "+skill
	elif f.phase=="return":
		title="碾中 %d 名"%k.count
		c=g.MINT
		msg="弹墙 %d 次 · "%k.bounces+g.MASKS[k.partner]+k.rules.verbs[k.partner]
		if k.notice_left>0: msg=k.notice
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint: g.draw_encounter_label(msg,c,f.p.y<170 and g.hero.y<515)
