extends RefCounted

const INK={
	"#":"06091b","d":"1d1b3a","p":"393168","v":"6350a4","i":"9690e8",
	"b":"3e6294","c":"5cb9c8","w":"fff5cc","y":"ffb444","r":"ff5562",
	"h":"12415b","s":"167574","l":"40cb9e","g":"c1f98c"
}
const CAT=[
	"..............i.....i...",
	"..............iv...iv...",
	"..............ivviivv#..",
	"....iiiii...iivppvppp#..",
	"..iivvvpvivvvppddpddd##.",
	".ivpppvdppppdddpd##yww#.",
	"#vpdppdppvddpddpd##yy#..",
	"#ppdddpddpdpppddpppbbw##",
	"#ddpddpdddddppdddpvccwb#",
	".#ddpddddddddddpppd#ww#.",
	".#ddpppd###ddddppd#..w..",
	"..#pppd#...##ddpd#......",
	"...###.......####......."
]
const GRASS=[
	".....g...g.....","..l..l...l..c..","..cl.sc.glscl..",
	"c..lllcslllc..g","hl.slclllcss.ls",".lslslslsslsls.",
	".hslsssslssslh.","..hsshssshssh..","....hhsshhh...."
]
var stamps={}
var grove

func _tex(id):
	if stamps.has(id): return stamps[id]
	var rows=CAT if id=="cat" else GRASS
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k==".": continue
			var color=INK[k]
			if id=="lit":
				color={"g":"fff2ac","l":"ffb036","s":"d35e28","c":"ffdd69","h":"723335"}[k]
			img.set_pixel(x,y,Color(color))
	stamps[id]=ImageTexture.create_from_image(img)
	return stamps[id]

func _bush(img,x,y,rng):
	# Overlapping fern fans with pale tips. These stay dimmer than trap grass.
	for i in 18:
		var length=rng.randi_range(6,15)
		var reach=rng.randi_range(-20,20)
		var col=["123950","14525a","122743","193550"][i%4]
		for j in length:
			var f=float(j)/length
			var at=x+roundi(reach*f)
			var h=roundi(j+4*sin(PI*f))
			var w=1 if j>length-4 else 3
			img.fill_rect(Rect2i(at,y-h,w,2),Color(col))
			if j==length-1 and i%3==0:
				img.fill_rect(Rect2i(at,y-h-1,2,2),Color("35827a"))

func _understory():
	# Painted over the forest. Isolated seed keeps gameplay RNG untouched.
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=5208
	img.fill(Color("0f394633"))
	for i in 620:
		var x=rng.randi_range(3,634)
		var y=rng.randi_range(36,326)
		var col=Color("1c4e5b65" if i%3 else "20666844")
		for j in 3:
			img.fill_rect(Rect2i(x+j,y-j,2,1),col)
		img.fill_rect(Rect2i(x-1,y-2,1,2),col)
	for s in [-1,1]:
		for j in 25:
			var x=rng.randi_range(1,32)
			var y=50+j*11
			_bush(img,x if s<0 else 640-x,y,rng)
		for i in 12:
			var x=i*21+rng.randi_range(-3,3)
			if s>0: x=640-x
			_bush(img,x,rng.randi_range(308,333),rng)
			var length=rng.randi_range(9,49)
			for j in length:
				var at=x+roundi(3*sin(j*0.16+i))
				img.fill_rect(Rect2i(at,28+j,2,2),Color("0a253d"))
				if j%6==0:
					var side=1 if j%12 else -1
					for k in 5:
						img.fill_rect(Rect2i(at+side*k,29+j+k,2,2),Color("205363" if k<3 else "173d56"))
			img.fill_rect(Rect2i(x+roundi(3*sin((length-1)*0.16+i)),28+length,2,3),Color("5cae99"))
	return ImageTexture.create_from_image(img)

func _glow(g,p,color,scale):
	g.draw_circle(p,7*scale,Color(color,0.09))
	g.draw_circle(p,4*scale,Color(color,0.19))
	g.draw_rect(Rect2(p.round()-Vector2.ONE*scale,Vector2.ONE*scale*2),color)

func _patch(g,p,i):
	var f=g.glade
	var r=f.rules.radius
	var burning=g.grass_fire[i]>0
	var hue=g.GOLD if burning else g.MINT
	var active=f.aligned and f.patch_index==i and f.phase in ["flank","track","lock","rush"]
	var time=0 if g.subtle else g.elapsed
	g.draw_circle(p,r+10,Color(hue,0.06))
	g.draw_circle(p,r,Color("562433" if burning else "0d4142"))
	g.draw_arc(p,r,0,TAU,40,g.INK,6)
	g.draw_arc(p,r,0,TAU,40,hue,3 if active else 2)
	for j in 6:
		var a=TAU*j/6
		var at=p+Vector2(cos(a)*24,sin(a)*22)
		g.sprite(_tex("lit" if burning else "grass"),at,2,Color.WHITE,j%2==0)
	g.sprite(_tex("lit" if burning else "grass"),p+Vector2.DOWN*7,3)
	for j in 7:
		var t=fposmod(time*(0.88 if burning else 0.32)+j*0.37,1.0)
		var at=p+Vector2((j-3)*9+3*sin(t*TAU),12-49*t+6*sin(j*3))
		if burning:
			var base=p+Vector2((j-3)*9,17+5*cos(j*4))
			var height=roundi(14+7*sin(j*4+time*13))
			g.draw_rect(Rect2(base.x-4,base.y-height,8,height),g.FLAME)
			g.draw_rect(Rect2(base.x-2,base.y-height-5,4,height+3),g.GOLD)
		_glow(g,at,hue,2)
	if active:
		for j in 4:
			var d=Vector2.from_angle(PI*j/2)
			g.diamond(p+d*(r+6),7,g.INK)
			g.diamond(p+d*(r+6),5,g.WHITE)

func floor_art(g):
	if grove==null: grove=_understory()
	g.draw_texture_rect(grove,g.SCREEN,false)
	if not g.subtle:
		for i in 54:
			var t=fposmod(g.elapsed*0.13+i*0.17,1.0)
			var x=640+sin(i*73)*602+11*cos(TAU*t)
			var y=108+(i*137)%510-22*t+8*sin(TAU*t)
			_glow(g,Vector2(x,y),Color("b1f2a4",0.65*sin(PI*t)),1)
	for i in g.glade.patches.size():
		_patch(g,g.glade.patches[i],i)

func _limb(g,hip,knee,paw,side,col):
	var points=PackedVector2Array([hip.round(),knee.round(),paw.round(),(paw+Vector2(side*5,0)).round()])
	g.draw_polyline(points,g.INK,9)
	g.draw_polyline(points,col,5)
	g.draw_rect(Rect2(paw.round()+Vector2(side*5,-1),Vector2(3,3)),Color("a9acd4"))

func monster(g,e,p,tint):
	var f=g.glade
	var side=-1 if e.dir.x<0 else 1
	var running=f.phase in ["flank","chase"]
	var prone=f.phase in ["lock","stun","rest"]
	var leap=f.phase=="rush"
	var time=0.0 if g.subtle or e.ice>0 else g.elapsed
	var stride=sin(time*18) if running else 0
	var lift=10*sin(PI*f.progress) if leap and not g.subtle else 0
	var body=p+Vector2(0,(5 if prone else -3)-lift-3*absf(stride))
	if f.phase=="stun": tint*=Color(1.3,2.1,1.55)
	# The tail follows the hindquarters into the leap. The far legs plant
	# half a stride ahead of the near pair, then tuck for the landing.
	var root=body+Vector2(-25*side,-1)
	for j in 13:
		var t=float(j)/12
		var y=-13*t+8*sin(t*PI*1.6+time*5)*t
		var at=(root+Vector2(-side*(27*t+5*sin(t*PI)),y)).round()
		g.draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),g.INK)
		g.draw_rect(Rect2(at-Vector2(2,2),Vector2(5,5)),Color("8b70ca" if j>=10 else "44316e")*tint)
	for layer in [-1,1]:
		for leg in [-1,1]:
			var hip=body+Vector2((leg*16-4)*side,7)
			var reach=layer*7+leg*stride*9
			if leap: reach+=leg*14
			var height=9 if prone or leap else 16+minf(0,layer*leg*stride*7)
			var knee=hip+Vector2(side*(reach*0.45-leg*6),height*0.57)
			var paw=hip+Vector2(reach*side,height)
			_limb(g,hip,knee,paw,side,Color("413570" if layer>0 else "251f48")*tint)
		if layer<0:
			g.sprite(_tex("cat"),body,3,tint,side<0)
	if f.phase=="stun":
		for j in 3:
			var a=TAU*j/3+time*5
			var star=p+Vector2(23*cos(a),-42+5*sin(a))
			g.diamond(star,6,g.INK)
			g.diamond(star,4,g.MINT)
			g.diamond(star,2,g.WHITE)

func _guide(g,f):
	if f.guide_index<0 or f.aligned or f.lured: return
	var q=f.guide
	var dist=g.hero.distance_to(q)
	if dist<=30: return
	var dir=g.hero.direction_to(q)
	if dist>54: g.draw_dashed_line(g.hero+dir*30,q-dir*19,g.MINT,2,6)
	g.draw_circle(q,17,g.INK)
	g.draw_arc(q,17,0,TAU,20,g.MINT,2)
	for side in [-1,1]:
		var sole=q+Vector2(side*5,side*3)
		g.draw_rect(Rect2(sole-Vector2(3,7),Vector2(6,8)),g.MINT)
		g.draw_rect(Rect2(sole-Vector2(2,-3),Vector2(4,4)),g.MINT)
	var mark=f.patches[f.guide_index]
	if mark.distance_to(q)>70:
		var toward=mark.direction_to(q)
		g.draw_dashed_line(mark+toward*(f.rules.radius+5),q-toward*18,Color(g.MINT,0.55),2,7)

func _claws(g,p,col):
	if p.distance_to(g.hero)<32: return
	for i in 3:
		var at=p+Vector2(7*i-7,0)
		g.draw_line(at+Vector2(-5,10),at+Vector2(5,-10),g.INK,6)
		g.draw_line(at+Vector2(-5,10),at+Vector2(5,-10),col,3)

func _lane(g,f):
	var tracking=f.phase=="track"
	var col=g.GOLD if tracking else g.RED
	var a=f.p
	var b=f.end
	var length=a.distance_to(b)
	if length<1: return
	var dir=a.direction_to(b)
	var offset=dir.orthogonal()*f.width
	g.draw_line(a,b,Color(col,0.07 if tracking else 0.15),f.width*2)
	for side in [-1,1]:
		var start=a+offset*side
		var end=b+offset*side
		if tracking:
			g.draw_dashed_line(start,end,col,2,8)
		else:
			g.draw_line(start,end,g.INK,6)
			g.draw_line(start,end,col,3)
		var center=b if side>0 else a
		var angle=dir.angle()-side*PI/2
		g.draw_arc(center,f.width,angle,angle+PI,16,col,2)
	if length>54:
		var from=a+dir*38
		g.draw_dashed_line(from,b,Color(col,0.72),2,7)
		var count=ceili(length/125)
		for i in count:
			var tip=from.lerp(b,(i+0.63)/count)
			if tip.distance_to(g.hero)<27: continue
			for side in [-1,1]:
				g.draw_line(tip,tip-dir.rotated(side*0.62)*12,col,3)
	if f.aligned and f.patch_index>=0:
		var grass=f.patches[f.patch_index]
		var color=g.GOLD if g.grass_fire[f.patch_index]>0 else g.MINT
		_claws(g,b,col)
		if grass.distance_to(g.hero)>30:
			g.diamond(grass,13,g.INK)
			g.diamond(grass,10,color)
			g.diamond(grass,5,g.WHITE)
	elif f.phase!="rush": _claws(g,b,col)

func overlay(g):
	var f=g.glade
	if f.foe==null: return
	match f.phase:
		"flank":
			if f.origin.distance_to(f.p)>49: _claws(g,f.origin,g.GOLD)
			_guide(g,f)
		"track":
			_lane(g,f)
			_guide(g,f)
		"lock","rush":
			if not f.hit: _lane(g,f)
		"stun":
			for side in [-1,1]:
				var at=f.p+Vector2(side*42,2)
				if at.distance_to(g.hero)<28: continue
				for dy in [-1,1]:
					var tip=at+Vector2(side*8,dy*8)
					g.draw_line(at,tip,g.INK,6)
					g.draw_line(at,tip,g.MINT,3)
