extends RefCounted

# Half-sprites mirrored about the centre seam. The bat's wing tips rise while
# its bell stays on the same pixel, keeping the origin of the shot legible.
const INK={
	"#":"080c21","b":"252342","d":"393060","p":"713b99","v":"aa64d0",
	"o":"a75533","r":"e45c56","y":"fcae40","w":"fff4bc","h":"afdeff",
	"c":"50b8f1","t":"2462a4","s":"394686","i":"8273cf"
}
const BAT=[
	"........#....","..##....#p...","..#v##..#v#..",".#vpvv###pv##",
	".#pddpv#bpvvv","#pdbddp#bdbpp","#pd#bp#bbb#db","#b#.#p#bbw#bb",
	"##..#d#dbbbww","#...#b##ppbbb","....##..#yroy","....#...#oyww",
	"........#oywy",".......#oyyyy",".......#ooooo","........###yy",
	"...........##"
]
const PILLAR=[
	"........#",".......#h","......#hc",".....#hcc","....#hccc",
	"...#httcc","...#cttcc","..#bsttcc","..#ihsscc","..#sicssh",
	"..#sstihh","..#bsthch","..#bsttch","..#dsthch","..#bssihh",
	"..#bisscc",".#bsisttc",".#disisdc","#bbdsisss","#bddddiii",
	"##bbbbbbb",".########"
]
var sprites={}
var ground

func _sprite(id):
	if not sprites.has(id):
		var rows=PILLAR if id=="pillar" else BAT
		var half=rows[0].length()
		var size=Vector2i(half*2-1,rows.size())
		var img=Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
		for y in size.y:
			for x in half:
				var key=rows[y][x]
				if key==".": continue
				var dy=mini(size.y-1,y+4) if id=="fold" and x<6 else y
				var color=Color(INK[key])
				img.set_pixel(x,dy,color)
				img.set_pixel(size.x-1-x,dy,color)
		sprites[id]=ImageTexture.create_from_image(img)
	return sprites[id]

# Hand-shaped crystal facets. Draw the far wall, the stalactites and then
# the near bank into one cached texture with its own independent seed.
func _shard(img,x,y,height,slant,side,colors):
	var width=ceili(height*0.18)
	for j in height:
		var t=float(j)/height
		var cx=x+roundi(t*slant)
		var w=maxi(1,roundi(width*minf(1,3.6*(1-t))))
		var py=y+side*j
		img.fill_rect(Rect2i(cx-w-1,py,2*w+3,1),Color("090c22"))
		img.fill_rect(Rect2i(cx-w,py,w*2+1,1),Color(colors[0]))
		img.fill_rect(Rect2i(cx-w,py,w+1,1),Color(colors[1]))
		img.fill_rect(Rect2i(cx-w,py,1,1),Color(colors[2]))
		if j>height*0.8:
			img.fill_rect(Rect2i(cx-w,py,w+1,1),Color(colors[2]))

func _cavern():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=4417
	var blue=["193b70","215b8e","4badd4"]
	var purple=["302469","593c95","8973ca"]
	var rock=["0d1228","171e3d","243050"]
	for y in 360:
		var fade=clampf(absf(y-177)/140,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("121f3c").lerp(Color("0b1027"),fade))
	for i in 530:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(38,316)
		var w=rng.randi_range(3,20)
		var h=rng.randi_range(2,6)
		var color=Color("0d1832") if i%2 else Color("172344")
		for j in h:
			img.fill_rect(Rect2i(x+j,y+j,w,1),color)
		if i%4==0: img.fill_rect(Rect2i(x,y,w,1),Color("1f3250"))
	for side in [-1,1]:
		var y=326 if side<0 else 25
		for x in range(0,641,5):
			var h=rng.randi_range(9,30)+maxi(0,70-mini(x,640-x))/3.0
			_shard(img,x,y,roundi(h),rng.randi_range(-6,6),side,rock)
		for i in 14:
			var x=rng.randi_range(5,28)
			if side>0: x=640-x
			var base=60+i*20
			_shard(img,x,base,rng.randi_range(18,38),-side*8,-1,rock)
		for i in 8:
			var x=i*86+16+rng.randi_range(-14,14)
			var palette=purple if i%2 else blue
			var height=rng.randi_range(20,34) if i>0 and i<7 else 52
			for dx in [-8,8,0]:
				_shard(img,x+dx,y,roundi(height*(1 if dx==0 else 0.58)),dx,side,palette)
		for i in 3:
			var x=14 if side<0 else 626
			var b=118+76*i
			var palette=purple if i%2 else blue
			_shard(img,x,b,34,-side*5,-1,palette)
			_shard(img,x-side*8,b,23,-side*12,-1,palette)
			for j in 6:
				img.fill_rect(Rect2i(x-10+j,b+1+j*2,21-2*j,1),Color(palette[0]))
	return ImageTexture.create_from_image(img)

func pillar(g,p:Vector2,aligned=false):
	var hue=g.MINT if aligned else Color("8faaff")
	var t=0.0 if g.subtle else g.elapsed
	var radius=g.cave.rules.pillar_radius
	g.draw_circle(p,radius+6,Color(hue,0.13))
	g.draw_arc(p,radius,0,TAU,36,g.INK,6)
	g.draw_arc(p,radius,0,TAU,36,hue,2)
	g.sprite(_sprite("pillar"),p+Vector2.UP*4,3,Color("95ffdf") if aligned else Color.WHITE)
	g.diamond(p,11,g.INK)
	g.diamond(p,8,hue)
	g.diamond(p,4,g.WHITE)
	for side in [-1,1]:
		var angle=PI if side<0 else 0.0
		for j in 2:
			var r=20+j*7+roundf(sin(t*6)*2)
			g.draw_arc(p,r,angle-0.49,angle+0.49,6,g.INK,5)
			g.draw_arc(p,r,angle-0.49,angle+0.49,6,hue,3)

func floor_art(g):
	if ground==null: ground=_cavern()
	g.draw_texture_rect(ground,g.SCREEN,false)
	if not g.subtle:
		for i in 34:
			var phase=fposmod(g.elapsed*0.25+i*0.39,1)
			var x=roundf(640+555*sin(i*43)+11*sin(phase*TAU))
			var y=roundf(144+(i*71)%462-phase*51)
			g.draw_rect(Rect2(x,y,3,3),Color("75d3ff",0.4*sin(phase*PI)))
	var c=g.cave
	pillar(g,c.pillar,c.aligned and c.phase in ["track","lock","fly","return"])

func monster(g,e,p,tint):
	var c=g.cave
	var stunned=c.phase=="stun" and is_same(e,c.foe)
	var fold=stunned or (not g.subtle and e.ice<=0 and int(g.elapsed*12)%2==0)
	g.sprite(_sprite("fold" if fold else "bat"),p,3,tint)
	if stunned:
		for i in 3:
			var a=TAU*i/3+(0.0 if g.subtle else g.elapsed*6)
			var star=p+Vector2(25*cos(a),-44+6*sin(a))
			g.diamond(star,7,g.INK)
			g.diamond(star,5,g.GOLD)
			g.diamond(star,2,g.WHITE)

func _road(g,c,col):
	var a=c.p
	var b=c.end
	var length=a.distance_to(b)
	if length<1: return
	var d=a.direction_to(b)
	var across=d.orthogonal()*c.width
	var tracking=c.phase=="track"
	if c.phase!="return":
		# Until impact even an aligned shot can hurt someone in front of the rock.
		g.draw_line(a,b,Color(col,0.09 if tracking else 0.15),c.width*2)
		for side in [-1,1]:
			var off=across*side
			if tracking:
				g.draw_dashed_line(a+off,b+off,col,2,9)
			else:
				g.draw_line(a+off,b+off,g.INK,5)
				g.draw_line(a+off,b+off,col,2)
	if length<55: return
	g.draw_dashed_line(a,b,Color(col,0.75),2,9)
	var count=ceili(length/128)
	var step=0.5 if g.subtle else fposmod(g.elapsed*1.8,1)
	for i in count:
		var tip=a.lerp(b,(0.35+i+0.55*step)/count)
		for side in [-1,1]:
			g.draw_line(tip,tip-d.rotated(side*0.62)*12,col,3)

func _wave(g,c,col):
	var a=c.dir.angle()
	for i in 3:
		var source=c.p-c.dir*(10+i*14)
		var r=c.radius+8+i*4
		var ink=Color(col,1-i*0.2)
		g.draw_arc(source,r,a-1.01,a+1.01,12,g.INK,9)
		g.draw_arc(source,r,a-1.01,a+1.01,12,ink,5)
		g.draw_arc(source,r,a-0.63,a+0.63,9,g.WHITE,2)
	g.diamond(c.p,11,g.INK)
	g.diamond(c.p,8,col)
	g.diamond(c.p,4,g.WHITE)
	if not g.subtle:
		for i in 6:
			var t=fposmod(g.elapsed*4+i/6.0,1)
			var at=c.p-c.dir*(22+40*t)+c.dir.orthogonal()*14*sin(5*i)
			g.diamond(at,3,Color(col,1-t))

func overlay(g):
	var c=g.cave
	if c.phase not in ["track","lock","fly","return"]: return
	var col=g.MINT if c.phase=="return" else (g.GOLD if c.phase=="track" else g.RED)
	_road(g,c,col)
	if c.phase in ["fly","return"]:
		_wave(g,c,col)
		return
	var at=c.target
	var sheltered=c.aligned and (at-c.end).dot(c.dir)>c.width
	if sheltered:
		# The dashed extension behind the crystal identifies the protected side.
		var back=c.end+c.dir*((c.pillar-c.end).dot(c.dir)+g.cave.rules.pillar_radius+10)
		if (at-back).dot(c.dir)>25:
			g.draw_dashed_line(back,at,g.MINT,2,6)
	var tone=g.MINT if sheltered else col
	for i in 4:
		var a=i*PI/2
		g.draw_arc(at,29,a+0.24,a+1.3,8,g.INK,6)
		g.draw_arc(at,29,a+0.24,a+1.3,8,tone,3)
	if c.foe!=null:
		var p=c.foe.p
		g.draw_arc(p,39,0,TAU,36,g.INK,5)
		if c.progress>0: g.draw_arc(p,39,-PI/2,-PI/2+TAU*clampf(c.progress,0,1),36,col,3)

func clock(g):
	var c=g.cave
	if c.phase in ["idle","rest"]: return
	var tag="假身诱声" if c.lured else "鸣钟蝠"
	var hue=g.GOLD
	match c.phase:
		"track":
			if c.aligned: tag="对准石柱"
		"lock","fly":
			tag="声波锁定" if c.phase=="lock" else "声波来袭"
			hue=g.RED
		"return":
			tag="回声反击"
			hue=g.MINT
		"stun":
			tag="蝠已眩晕"
			hue=g.MINT
	g.mid(tag,900,26,17,hue,true)
	g.mid("%.1f 秒"%(ceilf(maxf(c.left,0)*10)/10),900,49,16,g.WHITE,true)
