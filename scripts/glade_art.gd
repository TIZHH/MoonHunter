extends RefCounted

const INK={
	"#":"06091b","d":"1d1b3a","p":"393168","v":"6350a4","i":"9690e8",
	"b":"3e6294","c":"5cb9c8","w":"fff5cc","y":"ffb444","r":"ff5562",
	"h":"12415b","s":"167574","l":"40cb9e","g":"c1f98c",
	"a":"3678c7","f":"71d6ff","k":"e5feff","o":"fc813a",
	"m":"aa6ff1","n":"dfb4ff"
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
const ICE=Color("71d6ff")
const SHARDS=[
	"......k......",".....kfa.....","..k..kfak..k.",
	"..kf.kfak.kf.","k.kfakfakaf..","kf.kaffkafa.k",
	".kfakafkaa.kf",".afakakfakfa.","..aakfffafa..",
	"...baafaab...","....bbbbb...."
]
const PAW=[
	"...#..#....","..#y##y#...","..#w##w###.",
	"##yy##yy#y#","#w##oo###w#","#y#oyyo###.",
	".#oywwyo#..",".#ywwwwy#..",".#yy##yy#..","..##..##..."
]
const FOX_KEY=[
	"..###########..",".#wwwwwwwwwww#.","#wyyyyyyyyyyyw#",
	"#wy########yyw#","#wy########yyy#","#wy##yyyyyyyyy#",
	"#wy#######yyyy#","#wy#######yyyy#","#wy##yyyyyyyyy#",
	"#wy##yyyyyyyyy#","#wy########yyy#","#wy########yyy#",
	"#wyyyyyyyyyyyy#","#ooooooooooooo#",".#ooooooooooo#.",
	"..###########.."
]
const VOLT=Color("c991ff")
const BOLT=[
	".....####","....#nkn#","...#nkn#.","..#nkn#..",
	".#mkk###.","#mnkkknm#",".###kkn#.","..#nkn#..",
	".#nkn#...",".#mn#....",".###....."
]
const WIRE_SHIELD=[
	".....#####.....","..###nkkkn###..","#nnnmmvvvmmnnn#",
	"#kmvdddnkkkdvm#","#nvdppnkkkdpvn#","#mvdpnkkkdppvm#",
	"#mvpnkkknpppvm#","#mvnnkkkkknpvm#","#mvpppdkkndpvm#",
	".#mvpdkkndpvm#.",".#mvpnkndppvm#.","..#mvndpppvm#..",
	"...#nvvvvvn#...","....#nmmmn#....",".....#nkn#.....",
	"......###......"
]
var stamps={}
var grove
var has_lane_targets=false

func _tex(id):
	if stamps.has(id): return stamps[id]
	var rows=CAT if id=="cat" else GRASS
	if id=="ice": rows=SHARDS
	if id=="paw": rows=PAW
	if id=="fox_key": rows=FOX_KEY
	if id=="bolt": rows=BOLT
	if id=="wire_shield": rows=WIRE_SHIELD
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k==".": continue
			var color=INK[k]
			if id=="lit":
				color={"g":"fff2ac","l":"ffb036","s":"d35e28","c":"ffdd69","h":"723335"}[k]
			if id=="spark":
				color={"g":"fff3ff","l":"d8abff","s":"8e5eca","c":"cf95fa","h":"462e70"}[k]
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

func _frost(g,p,i,r):
	var left=g.grass.frost[i]
	var f=g.glade
	g.draw_circle(p,r,Color(ICE,0.13))
	g.draw_arc(p,r,0,TAU,56,g.INK,6)
	g.draw_arc(p,r,0,TAU,56,ICE,3)
	# After commitment the panther stops at the same edge even if the
	# grass thaws. Never shrink this outline to visualize time remaining.
	var locked=f.phase in ["lock","rush"] and f.patch_index==i
	if not locked and left>0:
		var fraction=clampf(left/g.grass.rules.frost_duration,0,1)
		g.draw_arc(p,r-5,-PI/2,TAU*fraction-PI/2,48,Color("e5feff"),2)
	for j in 6:
		var d=Vector2.from_angle((j+0.5)*TAU/6)
		var point=(p+d*r).round()
		g.diamond(point,6,g.INK)
		g.diamond(point,4,g.WHITE)
		if r>f.rules.radius:
			g.sprite(_tex("ice"),p+d*(r-19),2,Color.WHITE,j%2==1)
		if g.subtle: continue
		var u=fposmod(g.elapsed*0.64+j*0.37,1.0)
		var mote=p+d*(r-12-8*u)+Vector2.UP*(12*u)
		g.diamond(mote,3,Color(ICE,sin(u*PI)))

func _prime(g,p,r):
	# Only mark the normal grass hitbox. The wider frost rim intercepts
	# pounces, not arrows. These four corners are separate from the E guide.
	var mask=g.current()
	if mask==g.FOX: mask=g.pair[1-g.hand]
	var hue=ICE if mask==g.CROW else g.GOLD
	var offset=roundi(r*0.79)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner=p+Vector2(x,y)*offset
			for k in [7,3]:
				var col=g.INK if k==7 else hue
				g.draw_line(corner,corner-Vector2(x*11,0),col,k)
				g.draw_line(corner,corner-Vector2(0,y*11),col,k)

func _patch(g,p,i):
	var f=g.glade
	var base_radius=f.rules.radius
	var r=f.patch_radius(g,i)
	var burning=g.grass.left[i]>0
	var frozen=g.grass.frost[i]>0 or r>base_radius
	var live=g.grass_wire.active and g.grass_wire.left>0
	var hue=g.GOLD if burning else (ICE if frozen else g.MINT)
	var active=f.aligned and f.patch_index==i and f.phase in ["flank","track","lock","rush"]
	var time=0 if g.subtle else g.elapsed
	g.draw_circle(p,base_radius+10,Color(hue,0.06))
	g.draw_circle(p,base_radius,Color("562433" if burning else ("17395c" if frozen else "0d4142")))
	if frozen: _frost(g,p,i,r)
	if burning or not frozen:
		g.draw_arc(p,base_radius,0,TAU,40,g.INK,6)
		g.draw_arc(p,base_radius,0,TAU,40,hue,3 if active else 2)
	var leaves="lit" if burning else ("ice" if frozen else "grass")
	if live and not burning and not frozen: leaves="spark"
	for j in 6:
		var a=TAU*j/6
		var at=p+Vector2(cos(a)*24,sin(a)*22)
		g.sprite(_tex("ice" if frozen and j%2==1 else leaves),at,2,Color.WHITE,j%2==0)
	g.sprite(_tex(leaves),p+Vector2.DOWN*7,3)
	for j in 7:
		var t=fposmod(time*(0.88 if burning else 0.32)+j*0.37,1.0)
		var at=p+Vector2((j-3)*9+3*sin(t*TAU),12-49*t+6*sin(j*3))
		if burning:
			var base=p+Vector2((j-3)*9,17+5*cos(j*4))
			var height=roundi(14+7*sin(j*4+time*13))
			g.draw_rect(Rect2(base.x-4,base.y-height,8,height),g.FLAME)
			g.draw_rect(Rect2(base.x-2,base.y-height-5,4,height+3),g.GOLD)
		if not g.subtle: _glow(g,at,hue,2)
	if g.manual and g.grass.can_prime(g,i): _prime(g,p,base_radius)
	if active:
		for j in 4:
			var d=Vector2.from_angle(PI*j/2)
			g.diamond(p+d*(r+6),7,g.INK)
			g.diamond(p+d*(r+6),5,g.WHITE)
	if g.grass_wire.active: _node(g,p,i,base_radius,active)

func _node(g,p,i,r,grass_target):
	var wire=g.grass_wire
	var live=wire.left>0
	var aiming=g.manual and g.current()==g.STAG and g.grass_conduit(g.cursor)==i
	var hue=VOLT if wire.rest<=0 else Color("857b9f")
	if live:
		var fraction=clampf(wire.left/wire.rules.duration,0,1)
		g.draw_arc(p,r-6,-PI/2,TAU*fraction-PI/2,40,g.INK,6)
		g.draw_arc(p,r-6,-PI/2,TAU*fraction-PI/2,40,VOLT,3)
		for j in [-1,1]:
			g.sprite(_tex("spark"),p+Vector2(21*j,6),2,Color.WHITE,j==1)
	if aiming and wire.rest<=0:
		for j in 4:
			var a=PI*j/2+PI/4
			g.draw_arc(p,r+5,a-0.25,a+0.25,7,g.INK,8)
			g.draw_arc(p,r+5,a-0.25,a+0.25,7,VOLT,4)
	if grass_target or p.distance_to(g.hero)<27: return
	if not live and not aiming and g.current() not in [g.STAG,g.FOX]: return
	g.diamond(p,17,g.INK)
	g.diamond(p,15,hue)
	g.diamond(p,12,g.INK)
	g.sprite(_tex("bolt"),p,2,Color.WHITE if wire.rest<=0 else Color("9283a0"))

func _conductor(g,a,b,width,extension=false):
	var d=a.direction_to(b)
	if d==Vector2.ZERO: return
	var n=d.orthogonal()
	var hue=Color("a692ec") if extension else VOLT
	g.draw_line(a,b,Color(hue,0.10 if extension else 0.14),width*2)
	for side in [-1,1]:
		var offset=n*side*width
		g.draw_dashed_line(a+offset,b+offset,Color(hue,0.55),2,8)
	var path=PackedVector2Array([a])
	var steps=ceili(a.distance_to(b)/18)
	var t=0.0 if g.subtle else floorf(g.elapsed*8)
	for i in range(1,steps):
		var weight=0.4+sin(i*5+t)*0.15
		var at=a.lerp(b,float(i)/steps)+n*width*weight*(1 if i%2 else -1)
		path.append(at.round())
	path.append(b)
	g.draw_polyline(path,Color(g.INK,0.72),7)
	g.draw_polyline(path,hue,4)
	g.draw_polyline(path,Color("fff4ff"),1)
	if extension:
		for side in [-1,1]:
			var tip=b-d.rotated(side*0.62)*15
			g.draw_line(b,tip,g.INK,6)
			g.draw_line(b,tip,hue,3)
	elif not g.subtle:
		for j in 3:
			var pos=a.lerp(b,fposmod(g.elapsed*0.63+j/3.0,1.0))
			g.diamond(pos,5,g.WHITE)

func _wire(g):
	var wire=g.grass_wire
	var patches=g.glade.patches
	if not wire.active or wire.left<=0 or patches.size()<2: return
	var a=patches[0]
	var b=patches[1]
	var width=wire.rules.width
	_conductor(g,a,b,width)
	if wire.form==g.growth.FOCUSED:
		# Only the section between the grass patches stops a pounce.
		for endpoint in [wire.a,wire.b]:
			var near=a if endpoint.distance_squared_to(a)<endpoint.distance_squared_to(b) else b
			_conductor(g,near,endpoint,width,true)
	elif wire.form==g.growth.WIDE:
		var d=a.direction_to(b)
		for signum in [-1,1]:
			var n=d.orthogonal()*signum
			var base=a.lerp(b,0.5+signum*0.19)
			var tip=base+n*(width+19)
			var path=PackedVector2Array([base,base+n*16+d*6,tip-n*10-d*3,tip])
			g.draw_polyline(path,g.INK,6)
			g.draw_polyline(path,VOLT,3)
			g.diamond(tip,4,g.WHITE)

func floor_art(g):
	if grove==null: grove=_understory()
	g.draw_texture_rect(grove,g.SCREEN,false)
	if not g.subtle:
		for i in 54:
			var t=fposmod(g.elapsed*0.13+i*0.17,1.0)
			var x=640+sin(i*73)*602+11*cos(TAU*t)
			var y=108+(i*137)%510-22*t+8*sin(TAU*t)
			_glow(g,Vector2(x,y),Color("b1f2a4",0.65*sin(PI*t)),1)
	_wire(g)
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
		if f.frozen_trip:
			for side_sign in [-1,1]:
				var paw=body+Vector2(side_sign*18,15)
				g.sprite(_tex("ice"),paw,2,Color.WHITE,side_sign<0)
		for j in 3:
			var a=TAU*j/3+time*5
			var star=p+Vector2(23*cos(a),-42+5*sin(a))
			g.diamond(star,6,g.INK)
			g.diamond(star,4,VOLT if f.wire_trip else (ICE if f.frozen_trip else g.MINT))
			g.diamond(star,2,g.WHITE)

func _guide(g,f):
	if f.wire_trip or f.guide_index<0 or f.aligned or f.lured or f.fire_target>=0: return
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
	var radius=f.patch_radius(g,f.guide_index)
	if mark.distance_to(q)>radius+26:
		var toward=mark.direction_to(q)
		g.draw_dashed_line(mark+toward*(radius+5),q-toward*18,Color(g.MINT,0.55),2,7)

func _lure(g,f):
	# The paw marks the committed lure, while the lane can stop earlier
	# against a different ice patch. Never draw a second attack path.
	var patch=f.patches[f.fire_target]
	var pin=patch+Vector2.UP*38
	if pin.distance_to(g.hero)<43: pin=patch+Vector2.DOWN*38
	if pin.distance_to(g.hero)>28:
		g.draw_circle(pin,17,g.INK)
		g.draw_arc(pin,16,0,TAU,18,g.GOLD,2)
		g.sprite(_tex("paw"),pin,2)
	if f.phase not in ["flank","track"]: return
	for side in [-1,1]:
		var u=0.5 if g.subtle else fposmod(g.elapsed*1.6,1.0)
		var tip=patch+Vector2(side*(67-15*u),0)
		if tip.distance_to(g.hero)<36: continue
		for dy in [-1,1]:
			var wing=tip+Vector2(side*9,dy*9)
			g.draw_line(tip,wing,g.INK,7)
			g.draw_line(tip,wing,g.GOLD,4)

func _claws(g,p,col):
	if p.distance_to(g.hero)<32: return
	for i in 3:
		var at=p+Vector2(7*i-7,0)
		g.draw_line(at+Vector2(-5,10),at+Vector2(5,-10),g.INK,6)
		g.draw_line(at+Vector2(-5,10),at+Vector2(5,-10),col,3)

func _stop(g,f):
	# Mark the predicted centre of the stopped cat. Leave the red capsule
	# visible if the hunter is still in its path, even for a zero-length leap.
	var p=f.end
	var contact=Geometry2D.get_closest_point_to_segment(p,f.patches[0],f.patches[1])
	if p.distance_to(contact)>3:
		g.draw_line(contact,p,g.INK,6)
		g.draw_line(contact,p,VOLT,3)
	if p.distance_to(g.hero)>31 and p.distance_to(f.p)>27:
		g.diamond(p,18,g.INK)
		g.diamond(p,15,VOLT)
		g.diamond(p,12,g.INK)
		g.sprite(_tex("bolt"),p,2)
	else:
		for side in [-1,1]:
			var at=p+Vector2.RIGHT*26*side
			g.diamond(at,7,g.INK)
			g.diamond(at,5,VOLT)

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
	if f.wire_trip: return
	if f.aligned and f.patch_index>=0:
		var grass=f.patches[f.patch_index]
		var icy=f.patch_radius(g,f.patch_index)>f.rules.radius
		var color=g.GOLD if g.grass.left[f.patch_index]>0 else (ICE if icy else g.MINT)
		if icy:
			var normal=grass.direction_to(b)
			var foot=grass+normal*f.patch_radius(g,f.patch_index)
			if foot.distance_to(g.hero)>27:
				g.draw_arc(grass,f.rules.frost_radius,normal.angle()-0.24,normal.angle()+0.24,10,g.WHITE,4)
				g.sprite(_tex("ice"),foot,2)
		_claws(g,b,col)
		if grass.distance_to(g.hero)>30:
			g.diamond(grass,13,g.INK)
			g.diamond(grass,10,color)
			g.diamond(grass,5,g.WHITE)
	elif f.phase!="rush" and not f.fox_armed: _claws(g,b,col)

# Keep both arrowheads together on one side of the red boundary. The
# predicted direction can change as the hunter sidesteps or a wall nears.
func _lane_mark(g,f,e):
	var axis=f.lane.direction(g,f,e)
	if axis==Vector2.ZERO: return false
	var reach=e.r+36
	var normal=f.dir.orthogonal()
	if normal.dot(axis)<0: normal=-normal
	var across=normal.dot(axis)
	if across>0.6:
		var edge=(f.width-normal.dot(e.p-f.origin))/across
		reach=maxf(reach,edge+26)
	var pulse=0 if g.subtle else roundi(3*sin(g.elapsed*17))
	for offset in [0,22,-22]:
		var tip=(e.p+axis*(reach+pulse)+axis.orthogonal()*offset).round()
		if not g.FIELD.has_point(tip) or (tip-axis*9).distance_squared_to(g.hero)<40*40: continue
		if reach>e.r+42:
			var start=e.p+axis*(e.r+17)
			if Geometry2D.get_closest_point_to_segment(g.hero,start,tip).distance_squared_to(g.hero)>30*30:
				g.draw_dashed_line(start,tip-axis*22,g.GOLD,2,4)
		g.night.forms.chevron(g,(tip-axis*10).round(),axis,5,g.WHITE)
		g.night.forms.chevron(g,tip,axis,7,g.GOLD)
		return true
	return false

func _lane_trails(g,f):
	if g.elapsed-f.lane.last_at>=f.rules.lane.trail: return
	for e in g.enemies:
		if e.hp<=0 or e.get("lane_until",0)<=g.elapsed: continue
		var fade=clampf((e.lane_until-g.elapsed)/f.rules.lane.trail,0,1)
		var axis=e.lane_dir
		for side in [-1,1]:
			var front=(e.p-axis*(e.r+5)+axis.orthogonal()*side*7).round()
			var length=12 if g.subtle else 10+fade*(35 if side>0 else 21)
			var tail=(front-axis*length).round()
			if Geometry2D.get_closest_point_to_segment(g.hero,front,tail).distance_squared_to(g.hero)<30*30: continue
			g.draw_line(tail,front,Color(g.INK,fade),6)
			g.draw_line(tail,front,Color(g.GOLD,fade),3)
			if not g.subtle: g.diamond(front,4,Color(g.WHITE,fade))

# The red border must stay visible if another attack takes the wire first.
# Bracket the predicted stop and keep the shield outside the charge lane.
func wire_charge(g,e,point:Vector2):
	var normal=e.dir.orthogonal()
	if normal.y<0: normal=-normal
	var radius=e.r+g.PLAYER_RADIUS
	var placed=false
	for side in [1,-1]:
		var axis=normal*side
		var tip=(point+axis*(radius+6)).round()
		if tip.distance_squared_to(g.hero)<36*36: continue
		var back=tip+axis*10
		for signum in [-1,1]:
			var wing=(back+e.dir*signum*10).round()
			g.draw_line(wing,tip,g.INK,8)
			g.draw_line(wing,tip,VOLT,5)
			g.draw_line(wing,tip,g.WHITE,2)
		if placed: continue
		var shield=(back+axis*20).round()
		if not g.FIELD.grow(-18).has_point(shield) or shield.distance_squared_to(g.hero)<52*52: continue
		g.sprite(_tex("wire_shield"),shield,2)
		placed=true

func wire_burst(g):
	# Match the discharge pulse. Keep the staggered enemy and note legible.
	var t=(g.elapsed-g.grass_wire.charge_at)/g.grass_wire.rules.charge_flash
	if t<0 or t>=1: return
	var point=g.grass_wire.charge_point
	var patches=g.glade.patches
	var axis=patches[0].direction_to(patches[1])
	var alpha=1.0-t*t
	for signum in [-1,1]:
		var head=(point+axis*signum*(32+38*t)).round()
		if head.distance_squared_to(g.hero)<40*40: continue
		if not g.subtle:
			var tail=(head-axis*signum*16).round()
			g.draw_line(tail,head,Color(g.INK,alpha),7)
			g.draw_line(tail,head,Color(VOLT,alpha),4)
		g.sprite(_tex("bolt"),head,2,Color(Color.WHITE,alpha))

func _fox_key(g,f,axis):
	# Leave the reserve banner above the hunter unobscured. Anchor the
	# key below the red lane unless the field edge gets in the way.
	var side=axis.orthogonal()
	if side.y<0: side=-side
	var safe=g.FIELD.grow(-19)
	for signum in [1,-1]:
		var normal=side*signum
		var offset=maxf(0,(f.p-g.hero).dot(normal))
		for along in [60,20,-44]:
			var key=(g.hero+normal*(offset+f.width+28)+axis*along).round()
			if not safe.has_point(key): continue
			if g.hero.y>=162 and key.y<136 and absf(key.x-640)<200: continue
			g.sprite(_tex("fox_key"),key,2)
			return

func _fox_clash(g,f,axis,t):
	var fade=1.0-t*t
	var gold=Color(g.GOLD,fade)
	var white=Color(g.WHITE,fade)
	var ink=Color(g.INK,fade)
	# Burst out from the blade side of the impact, leaving the cat visible.
	var at=f.fox_point-axis*25
	for signum in [-1,1]:
		for i in (1 if g.subtle else 3):
			var ray=axis.rotated(signum*(1.23+i*0.57))
			var end=(at+ray*(37+28*t-i*6)).round()
			if end.distance_squared_to(g.hero)<36*36: continue
			var tail=(end-ray*(4+16*fade)).round()
			g.draw_line(tail,end,ink,7)
			g.draw_line(tail,end,gold,4)
			g.draw_rect(Rect2(end-Vector2(2,2),Vector2(4,4)),white)

func fox_counter(g):
	var f=g.glade
	if not g.night.active: return
	var axis=-f.dir
	var age=g.elapsed-f.fox_at
	if age>=0 and age<f.rules.fox.trail:
		_fox_clash(g,f,axis,age/f.rules.fox.trail)
		return
	if f.phase not in ["lock","rush"]: return
	var point=f.fox_point if f.fox_armed else f.fox_preview(g)
	if point==null: return
	if not f.fox_armed: _fox_key(g,f,axis)
	# Two short arcs leave the centre line and both edges visible. The
	# committed blade stays put if the player swaps or moves away.
	var center=point-axis*43
	for signum in [-1,1]:
		var a=axis.angle()+signum*0.14
		var b=axis.angle()+signum*0.69
		var tip=(center+Vector2.from_angle(b)*43).round()
		if tip.distance_squared_to(g.hero)<30*30: continue
		g.draw_arc(center,43,a,b,7,g.INK,9)
		g.draw_arc(center,43,a,b,7,g.GOLD,6)
		g.draw_arc(center,44,a,b,7,g.WHITE,3 if f.fox_armed else 1)
		if f.fox_armed:
			g.diamond(tip,6,g.INK)
			g.diamond(tip,4,g.WHITE)

func overlay(g):
	has_lane_targets=false
	var f=g.glade
	if f.foe==null: return
	if g.night.active and f.foe.get("panther",false):
		_lane_trails(g,f)
		if f.phase in ["lock","rush"]:
			for e in f.lane.preview(g,f):
				if _lane_mark(g,f,e): has_lane_targets=true
	if f.fire_target>=0: _lure(g,f)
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
					g.draw_line(at,tip,VOLT if f.wire_trip else g.MINT,3)
	if f.wire_trip and f.phase in ["flank","track","lock","rush"]:
		_stop(g,f)
