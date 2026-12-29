extends RefCounted

# Shared stamps and a small pixel font, independent of the player's system fonts.
const DIGITS=[
	[14,27,27,27,27,27,14], [4,12,28,12,12,12,30],
	[30, 3, 3,14,24,24,31], [30, 3, 3,14, 3, 3,30],
	[ 6,14,22,22,31, 6, 6], [31,24,24,30, 3, 3,30],
	[14,24,24,30,27,27,14], [31, 3, 6, 6,12,12,12],
	[14,27,27,14,27,27,14], [14,27,27,15, 3, 3,14],
	[ 0,17,10, 4,10,17, 0] # multiplication sign
]
const STAR=[
	".......a.......",
	".......a.....y.",
	"..y....w....y..",
	"...y..awa..y...",
	"....y.awawy....",
	".....wwwww.....",
	"...ywwwwwwwy...",
	"yaawwwwwwwwwaay",
	"...ywwwwwwwy...",
	".....wwwww.....",
	"....ywawaya....",
	"...y..awa..y...",
	"..y....w....y..",
	".y.....a.......",
	".......a......."
]
const FIRE=[
	"......a....",
	".....aa....",
	".....ay....",
	"..r.aayr...",
	"..a.ayyarr.",
	".raayyya.a.",
	".aayywyyaa.",
	".ayywwwyya.",
	".raywwwyaar",
	"..rayyyyar.",
	"...raaar..."
]
const FLASH=[
	".....aa..",
	"....awa..",
	"...awwa..",
	"..awwa...",
	".awwwaaa.",
	"aawwwwwa.",
	"...awwa..",
	"..awwa...",
	".awa.....",
	".aa......"
]
const GOLD=Color("ffe960")
const AMBER=Color("ff8e2c")
const ORANGE=Color("ff5e23")
const VOLT=Color("bd8cff")
var _labels={}
var _star:Texture2D
var _fire:Texture2D
var _bolt:Texture2D

func _label(mult:int):
	if _labels.has(mult): return _labels[mult]
	var digits=str(mult)
	var img=Image.create(6*(1+digits.length())+3,10,false,Image.FORMAT_RGBA8)
	# One dark pixel around the silhouette, a warm lower bevel, and a white cap.
	for layer in 3:
		for n in digits.length()+1:
			var glyph=DIGITS[10 if n==0 else int(digits[n-1])]
			for y in 7:
				for x in 5:
					if not (glyph[y] & (16>>x)): continue
					var col=1+n*6+x+int(y<3)
					if layer==0:
						img.fill_rect(Rect2i(col-1,y,3,4),Color("250f29"))
					elif layer==1:
						img.set_pixel(col,y+2,Color("b43e21"))
					else:
						img.set_pixel(col,y+1,Color.WHITE if y<3 else GOLD)
	_labels[mult]=ImageTexture.create_from_image(img)
	return _labels[mult]

func draw(g,f):
	var t=clampf(1.0-f.t/f.life,0.0,1.0)
	var p:Vector2=f.p.round()
	var alpha=clampf((1.0-t)*3.5,0.0,1.0)
	if _star==null:
		_star=g.Pixels.texture(STAR,GOLD)
		_fire=g.Pixels.texture(FIRE,ORANGE)
		_bolt=g.Pixels.texture(FLASH,VOLT)
	match f.k:
		"critical": _critical(g,p,t,alpha,int(f.r))
		"carry_fire": _carry(g,f.to,p,t,alpha)
		"arc_fire": _arc(g,f.to,p,t,alpha)
		"flare": _flare(g,p,t,alpha)
		"chain_label":
			if g.subtle: return
			var x=clampf(p.x,62,1218)
			var y=clampf(p.y+45-9*t,120,610)
			g.draw_rect(Rect2(x-46,y-18,92,26),Color(g.INK,alpha*0.87))
			g.draw_rect(Rect2(x-46,y-13,3,16),Color(f.c,alpha))
			g.mid(f.text,x+2,y+1,17,Color(f.c,alpha),true)

func draw_arrow(g,f,t):
	if t<0: return
	var p=f.p.round()
	match f.k:
		"arrow_hit": _arrow_hit(g,f,p,t,minf(1,(1-t)*3.5))
		"arrow_bend": _bend(g,f,p,t)
		"arrow_turn": _turn(g,f,p,t)

func _arrow_hit(g,f,p,t,alpha):
	var axis=Vector2.from_angle(f.a)
	var side=axis.orthogonal()
	var hue=Color(f.c,alpha)
	var white=Color(g.WHITE,alpha)
	if f.r==g.growth.WIDE:
		# Keep a glancing hit's afterimage on the actual lane.
		var length=maxf(0,(p-f.to).dot(axis))
		g.night.forms.fan_trail(g,f.to+axis*length,axis,length,f.c,1-t)
	elif f.r==g.growth.FOCUSED:
		# A long exit streak and two shorter ice splinters point downstream.
		var reach=g.night.forms.art.pierce.spark
		var exit=p+axis*reach*(0.42+0.58*t)
		g.draw_line(p-axis*8,exit,hue,3)
		g.draw_line(p,exit,white,1)
		if not g.subtle:
			for i in 2:
				var dir=axis+side*(0.53 if i==0 else -0.53)
				var tip=p+dir*reach*(0.29+0.65*t)
				g.draw_line(tip-dir*(11-8*t),tip,hue,3)
	var ray=side*(1-t)*(7 if g.subtle else 13)
	g.draw_line(p-ray,p+ray,hue,3)
	g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color(g.INK,alpha))
	g.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),hue)
	g.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),white)

func _bend(g,f,p,t):
	var axis=Vector2.from_angle(f.a)
	var length=minf(p.distance_to(f.to),g.night.forms.art.wind.trail)
	var start=p+p.direction_to(f.to)*length
	var end=p+axis*f.r
	var hue=Color(f.c,1-t)
	g.draw_line(start,p,hue,3)
	g.draw_line(p,end,hue,3)
	g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color(g.WHITE,1-t))
	if not g.subtle: g.night.forms.chevron(g,end,axis,5,hue)

func _turn(g,f,p,t):
	var axis=Vector2.from_angle(f.a)
	var side=axis.orthogonal()*11
	var tip=p+axis*(12+17*t)
	var hue=Color(f.c,1-t)
	g.draw_line(p-side,p+side,Color(g.HUES[g.CROW],1-t),3)
	g.night.forms.chevron(g,tip,axis,7,hue)
	if not g.subtle: g.night.forms.chevron(g,tip+axis*10,axis,7,hue)

func _critical(g,p,t,alpha,mult):
	var pop=minf(1.0,t*2.3)
	if pop<1.0:
		var size=1 if g.subtle else (4 if pop<0.48 else 3)
		g.sprite(_star,p,size,Color(Color.WHITE,1-pop*pop))
		if not g.subtle:
			for i in 6:
				var dir=Vector2.from_angle(-0.64+i*TAU/6)
				var at=p+dir*(12+pop*23)
				g.draw_line(at,at+dir*(13-pop*9),Color(GOLD,1-pop),3)
	# Jump away from contact. Near the top edge, drop under the target instead.
	var rise=0.0 if g.subtle else 14*pop*(2-pop)+6*sin(PI*pop)
	var tag=Vector2(clampf(p.x+10,41,1239),p.y+(-1 if p.y>136 else 1)*(29+rise))
	g.sprite(_label(mult),tag,2 if g.subtle else (4 if t<0.18 else 3),Color(Color.WHITE,alpha))

func _carry(g,source,p,t,alpha):
	# A skipping ember traces the source without obscuring the receiving enemy.
	var u=minf(t*2.0,1.0)
	if not g.subtle and t<0.77 and source!=Vector2.ZERO and source!=p:
		var height=minf(31.0,p.distance_to(source)*0.27)
		for i in 6:
			var phase=maxf(0.0,u-0.065*i)
			var ember=source.lerp(p,phase)-Vector2(0,sin(PI*phase)*height)
			var color=GOLD if i<2 else ORANGE
			g.diamond(ember.round(),5-i*0.55,Color(color,(1-i*0.13)*minf(1.0,(0.77-t)*4)))
	g.sprite(_fire,p-Vector2(0,7+18*t),2,Color(Color.WHITE,alpha),t>0.58)

func _arc(g,source,p,t,alpha):
	if not g.subtle and t<0.66 and source!=Vector2.ZERO and source!=p:
		var side=source.direction_to(p).orthogonal()
		var a:Vector2=source
		for i in range(1,7):
			var b=source.lerp(p,i/6.0)
			if i<6: b+=side*(6 if (i+int(t*9))%2==0 else -5)
			g.draw_line(a,b,Color(VOLT,1.0-t),5)
			g.draw_line(a,b,Color(Color.WHITE,1.0-t),2)
			a=b
	g.sprite(_fire,p+Vector2(0,5-11*t),2,Color(Color.WHITE,alpha))
	g.sprite(_bolt,p+Vector2(2,-16+t*6),2,Color(Color.WHITE,alpha))

func _flare(g,p,t,alpha):
	# The gold crit star owns the center. Send twin tongues of fire outwards.
	var spread=1.0-(1.0-t)*(1.0-t)
	for sign_x in [-1,1]:
		var at=p+Vector2(sign_x*(11+23*spread),8-23*t)
		g.sprite(_fire,at,1 if g.subtle else 2,Color(Color.WHITE,alpha),sign_x<0)
		if g.subtle: continue
		for i in 3:
			var dir=Vector2(sign_x*0.54,0.84).rotated(-sign_x*i*0.46)
			var spark=p+dir*(12+spread*28)
			g.draw_line(spark-dir*12,spark,Color(ORANGE,alpha),4)
			g.diamond(spark,3,Color(AMBER,alpha))
