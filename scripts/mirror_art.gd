extends RefCounted

# Mirror the embroidery about the centre stitch. Each stamp is rasterised once.
const PALETTE={
	"#":"080e23", "b":"172443", "s":"304876", "t":"2a7c99", "c":"55dfeb",
	"w":"fff6dc", "i":"b8ffff", "y":"ffc364", "o":"9a5a39", "r":"e84b65",
	"v":"513864", "h":"cf83b5"
}
const HALVES={
	"archer":[
		"............y","...........yw","..........#yy",".........#csy",
		"........#icbt",".......#icbsy",".....##ccsbsy","...##ccstbbsy",
		".#yyssssbbsty","ywwyyyyyyyyww","##ooooo####yy",".c##bbs####ic",
		".c..#st#ywry#",".y..#ii#b##bb",".c..#iccc#s#y",".c.#icsrrr#wy",
		".y.#csbywwrrr","..#ibytsbyywi","..#csbccsbbyt","..#cbt#bybs#y",
		"..#stb#sctyww",".#i#sbysssycc",".#c##ytbsbytt",".#s.#csysbyrr",
		"#i#.#tbsyt#bb","#c#.#bstby#cs","##.#cbtsc#yss","...#ssttyb#sb",
		"..#tsccybs#bs","..#ctyytb#.#b",".#icy#bs#..#s",".#yy##yy#..#y",
		".##..###...##"
	],
	"pillar":[
		"........w",".......yy","......#yi",".....#yic","....#yict",
		"...#yitss","..#yiiccs",".#oyiccct",".#yciccts",".#yscccts",
		".#yscctsb",".#occtssb",".#octssbb",".#otssbbs","..#yssbss",
		"..#bybsss","...#bybst","...#yyytt","..#sooyyy","..#csbsbs",
		"..#tsbsbs",".#yyttsss",".#ooyyyyy","#sbsbsbsb","#bbbbbbbb"
	],
	"guard":[
		"...y","..yi",".yic","yict","otss","ycct",".yic","..yc","...y"
	]
}
var textures={}
var floor_tex

func _texture(id,rage=false):
	var key=id+("!" if rage else "")
	if not textures.has(key):
		var rows=HALVES[id]
		var width=rows[0].length()*2-1
		var img=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			var row=rows[y]+rows[y].reverse().substr(1)
			for x in width:
				var k=row[x]
				if k==".": continue
				if rage: k={"t":"v","c":"r","i":"h"}.get(k,k)
				img.set_pixel(x,y,Color(PALETTE[k]))
		textures[key]=ImageTexture.create_from_image(img)
	return textures[key]

func _stone(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _lake():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=39104
	img.fill(Color("071b31"))
	# Rhombic slate tiles, cut edges and short streaks of reflected moonlight.
	for row in range(1,20):
		for col in range(-1,10):
			var x=col*72+36*(row%2)
			var y=row*18
			var color=["0e2037","10223c","10223a","10243c","0d1f36"][rng.randi_range(0,4)]
			for dy in range(-17,18):
				var half=35-abs(dy)*2
				_stone(img,x-half,y+dy,half*2,1,color)
				_stone(img,x-half,y+dy,2,1,"203952" if dy<0 else "0a152b")
				_stone(img,x+half-2,y+dy,2,1,"172e47" if dy<0 else "0b192d")
			for i in 7:
				_stone(img,x+rng.randi_range(-12,10),y+rng.randi_range(-8,8),rng.randi_range(1,5),1,"162a41" if i%2 else "0c1b31")
			if rng.randi_range(0,4)==0:
				for j in 4: _stone(img,x-20+4*j,y+7-j*2,5,1,"294058")
	for x in [0,618]:
		_stone(img,x,31,22,293,"081729")
		for i in 110:
			_stone(img,x+rng.randi_range(0,13),rng.randi_range(32,320),rng.randi_range(2,9),1,"173c56" if i%3 else "285774")
	for y in [37,313]:
		_stone(img,18,y,604,4,"080e21")
		_stone(img,19,y+1,602,1,"55454a")
		for x in range(23,617,32):
			_stone(img,x,y,11,4,"2c455e")
			_stone(img,x+4,y,3,3,"ad8152")
	for x in [19,614]:
		_stone(img,x,36,7,281,"080f22")
		_stone(img,x+3,36,1,281,"725448")
		for y in range(39,318,15):
			_stone(img,x+1,y,5,6,"27445f")
			_stone(img,x+2,y+1,3,2,"5c8190")
	return ImageTexture.create_from_image(img)

func _pillar(g,p,lit,cooling):
	var tint=g.MINT if lit else Color("6bceec")
	if cooling: tint=Color("59667e")
	var r=g.mirror.radius
	var faceted=p-Vector2(0,4)
	g.draw_circle(p,r+5,Color("081526b0"))
	g.draw_arc(p,r,0,TAU,8,Color(tint,0.9 if lit else 0.38),3)
	var stone=Color.WHITE if lit else Color("cde4ff")
	g.sprite(_texture("pillar"),faceted+Vector2(0,10),3,Color("546078") if cooling else stone)
	if cooling:
		for side in [-1,1]:
			var slash=Vector2(10,side*10)
			g.draw_line(faceted-slash,faceted+slash,g.INK,7)
			g.draw_line(faceted-slash,faceted+slash,g.PALE,3)
		return
	g.diamond(faceted,11,g.INK)
	g.diamond(faceted,8,tint)
	g.diamond(faceted,4,g.WHITE)
	if lit:
		for i in 4:
			var d=Vector2.from_angle(PI*i/2)
			var tip=p+d*(r+4)
			for s in [-1,1]: g.draw_line(tip,tip+d.rotated(s*0.65)*11,tint,3)
	elif not g.subtle:
		var q=fposmod(g.elapsed*0.74+p.x*0.01,1.0)
		if q<0.28:
			var at=faceted+Vector2(q*86-12,14-q*99)
			g.draw_line(at+Vector2(-5,6),at+Vector2(6,-6),Color(g.WHITE,0.7),3)

func ground(g):
	if floor_tex==null: floor_tex=_lake()
	g.draw_texture_rect(floor_tex,g.SCREEN,false)
	var m=g.mirror
	var p=g.CENTER
	for side in [-1,1]:
		for y in [137,354,571]:
			var at=Vector2(640+side*596,y)
			g.draw_circle(at,30,Color("70ccea14"))
			g.sprite(_texture("guard"),at,3,Color("acc7ef"))
	for i in m.pillars.size():
		var pillar=m.pillars[i]
		var d=p.direction_to(pillar)
		g.draw_dashed_line(p+d*132,pillar-d*40,Color("81c2dd44"),2,6)
		var lit=i==m.aligned and m.phase in ["track","lock","return"]
		_pillar(g,pillar,lit,i==m.cooling and not lit)
	g.draw_circle(p,121,Color("0a172bee"))
	for i in 8:
		var a=i*TAU/8
		var n=Vector2.from_angle(a)
		g.draw_arc(p,124,a+0.05,a+PI/4-0.05,6,Color("a67e5370"),3)
		g.draw_arc(p,111,a+0.09,a+PI/4-0.09,5,Color("69b8d45a"),2)
		g.diamond(p+n*123,7,Color("bd976754"))
		g.draw_line(p+n*95,p+n*114,Color("8ccde65d"),3)
		g.draw_line(p+n*106,p+n.rotated(3*PI/4)*106,Color("598bb43d"),2)
	if not g.subtle:
		for i in 38:
			var point=Vector2(fposmod(73+i*237,1240)+20,fposmod(i*103-g.elapsed*9,548)+77)
			g.draw_rect(Rect2(point.round(),Vector2(3,3)),Color("86d6ee55"))

func _bow(g,p,d,s,draw_amount,color,loaded):
	p+=Vector2.DOWN*roundf(s*1.35)
	var n=d.orthogonal()
	var rest=p+d*(s*12)
	var nock=p+d*((7-8*draw_amount) if loaded else 5)*s
	for side in [-1,1]:
		var v=n*side*s
		var tip=p+v*16+d*(5-4*draw_amount)*s
		var limb=PackedVector2Array([rest,rest+v*4+d*2*s,rest+v*8,tip-v*3-d*2*s,tip])
		g.draw_line(tip,nock,g.INK,3)
		g.draw_line(tip,nock,g.WHITE,1)
		g.draw_polyline(limb,g.INK,4*s)
		g.draw_polyline(limb,Color("b07641"),2.8*s)
		g.draw_polyline(limb,g.GOLD,1.4*s)
		g.diamond(tip,2*s,g.INK)
		g.diamond(tip,1.3*s,color)
	if loaded:
		var head=p+d*(18-2*draw_amount)*s
		g.draw_line(nock,head,g.INK,2.7*s)
		g.draw_line(nock,head,color,1.35*s)
		for side in [-1,1]:
			g.draw_line(head,head-d.rotated(0.58*side)*s*3.4,g.WHITE,1.2*s)
	g.diamond(rest,2*s,g.INK)
	g.diamond(rest,1.4*s,color)

func _figure(g,p,s,d,tint,phase,t,rage):
	var color=Color("ff6386") if rage else Color("74f8ff")
	var opened=phase=="open"
	var loaded=phase not in ["return","rest"]
	var pull=t if phase=="track" else (1.0 if phase in ["lock","volley"] else 0.0)
	var time=0.0 if g.subtle else g.clock_time
	if d.y< -0.42 and not opened: _bow(g,p,d,s,pull,color,loaded)
	for side in [-1,1]:
		var strand=p+Vector2(side*6,0)*s
		for j in 10:
			var flow=Vector2(side*(1.1+0.6*sin(time*4+j*0.55)),0.9+0.7*cos(time*3-j*0.6))
			strand+=flow*s
			g.draw_rect(Rect2(strand.round(),Vector2(2*s,2*s)),Color("9b274d") if rage else Color("1b6787"))
			g.draw_rect(Rect2(strand.round(),Vector2(s,s)),color)
	var body=p+Vector2.DOWN*(s if opened else 0)
	g.sprite(_texture("archer",rage),body,s,tint)
	for side in [-1,1]:
		var split=sin(minf(1,t*3)*PI/2) if opened else 0.0
		var offset=Vector2(side*(8+split*10),4+split*6)*s
		g.sprite(_texture("guard",rage),body+offset,s,Color(tint,1-split*0.8))
	if opened:
		var mark=body+Vector2.DOWN*s*3
		g.diamond(mark,4*s,g.INK)
		g.diamond(mark,3*s,g.RED)
		g.diamond(mark,1.8*s,g.WHITE)
		if t<0.32 and not g.subtle:
			for i in 12:
				var v=Vector2.from_angle(i*PI/6)
				g.diamond(body+v*(14+36*t)*s,5,Color(color,1-t/0.32))
	elif d.y>= -0.42:
		_bow(g,p,d,s,pull,color,loaded)

func portrait(g,p):
	_figure(g,p,5,Vector2(0.43,0.9).normalized(),Color.WHITE,"track",0.8,false)

func archer(g,e,p,tint):
	var m=g.mirror
	var d=m.dir.normalized() if m.dir!=Vector2.ZERO else Vector2.DOWN
	if e.hurt>0: tint=Color(1.85,1.65,1.65)
	_figure(g,p.round(),3,d,tint,m.phase,m.progress,g.boss_enraged)

func _chevron(g,p,d,color):
	for side in [-1,1]: g.draw_line(p,p-d.rotated(side*0.7)*12,color,3)

func _sight(g,m,origin):
	var safe=m.aligned>=0
	var locked=m.phase=="lock"
	var color=g.MINT if safe else (g.RED if locked else g.GOLD)
	var start=origin+m.dir*53
	var end=m.end
	if not safe:
		var normal=m.dir.orthogonal()*m.width
		var danger=Color(g.RED,0.22 if locked else 0.08)
		g.draw_line(origin,end,danger,2*m.width)
		var angle=m.dir.angle()
		for side in [-1,1]:
			var center=end if side>0 else origin
			var cap=PackedVector2Array([center])
			var a=angle-side*PI/2
			for j in 13: cap.append(center+Vector2.from_angle(a+PI*j/12)*m.width)
			g.draw_colored_polygon(cap,danger)
			if locked: g.draw_arc(center,m.width,a,a+PI,12,color,2)
		for side in [-1,1]:
			var a=start+normal*side
			var b=end+normal*side
			if locked:
				g.draw_line(a,b,g.INK,6)
				g.draw_line(a,b,color,3)
			else: g.draw_dashed_line(a,b,Color(color,0.85),2,8)
	else:
		g.draw_line(start,end,Color(color,0.16),12)
	g.draw_line(start,end,g.INK,5)
	g.draw_dashed_line(start,end,color,3,10)
	var move=0.0 if g.subtle else fposmod(g.elapsed*2,1)
	for i in 3:
		_chevron(g,start.lerp(end,(i+0.45+move*0.5)/3),m.dir,color)
	if not locked:
		for i in 4:
			var angle=PI/2*i
			g.draw_arc(m.target,26,angle+0.23,angle+1.34,8,color,3)

func overlay(g):
	var m=g.mirror
	if g.boss==null or g.boss.hp<=0: return
	var p=g.boss.p
	match m.phase:
		"track","lock":
			_sight(g,m,p)
		"return":
			var at=m.end.lerp(p,m.progress)
			g.draw_line(m.end,p,Color(g.MINT,0.31),7)
			g.draw_line(at,at+m.dir*36,g.MINT,6)
			g.draw_line(at,at+m.dir*24,g.WHITE,3)
			_chevron(g,at,-m.dir,g.WHITE)
			if not g.subtle:
				for i in 8:
					var v=Vector2.from_angle(i*PI/4)
					g.diamond(m.end+v*m.progress*57,5,Color(g.MINT,1-m.progress))
		"volley":
			for ray in m.rays:
				var d=ray.normalized()
				var start=p+d*57
				var end=p+ray
				g.draw_dashed_line(start,end,g.INK,4,8)
				g.draw_dashed_line(start,end,g.RED,2,8)
				_chevron(g,start.lerp(end,m.progress),d,g.RED)
		"open":
			var left=1-m.progress
			g.draw_arc(p,60,-PI/2,TAU*left-PI/2,48,g.GOLD,3)
			for side in [-1,1]: _chevron(g,p+Vector2(side*53,0),Vector2(-side,0),g.GOLD)

func hud(g):
	var m=g.mirror
	var color=g.GOLD
	var state="镜甲"
	match m.phase:
		"track","lock":
			if m.aligned>=0:
				color=g.MINT
				state="已锁镜柱" if m.phase=="lock" else "已对准"
			elif m.phase=="lock":
				color=g.RED
				state="锁线"
			else: state="诱导"
		"return":
			color=g.MINT
			state="反射"
		"open": state="破甲"
		"volley":
			color=g.RED
			state="散射"
	g.mid(state,896,25,17,color,true)
	g.mid("%.1f 秒"%(ceilf(m.left*10)/10),896,49,16,g.WHITE,true)
	g.draw_rect(Rect2(851,55,90*clampf(1-m.progress,0,1),3),color)
	if g.announcement>0 or m.hint.is_empty(): return
	var y=594 if g.hero.y<165 else 106
	var width=g.heavy.get_string_size(m.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
	g.draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
	g.mid(m.hint,640,y,18,color,true)
