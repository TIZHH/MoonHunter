extends RefCounted

# Top-down tusked beast, snout up. Mirror the left half, then cache discrete
# bearings so the copper visor and the exposed rear crystal follow its facing.
const COLORS={
	"#":"080c20","d":"28203d","p":"4e3260","v":"885280",
	"b":"643350","r":"ac3945","o":"da652f","y":"ffb542",
	"w":"fff1bd","h":"d1c0f2","s":"7565af","l":"453984",
	"t":"138389","c":"51f7c3","i":"eefffa"
}
const ARMORED=[
	"....#......#", "...#w#....#y", "..#ww#..##yw", "..#wh###oyyy",
	".#whs#yyoorr", ".#hssywyb#dd", ".#ssywyb#i#b", "..#oyyrrb##o",
	".#wyooyyyooo", "#hyo#rorroyy", "#sybl###ooyw", "#l#sshlb##oy",
	".#dshslpbb##", ".#dlsslpvppd", "..#plllvvvpp", ".#d#ppp####t",
	".#p#dpp#tttc", ".#d##b#ttccc", "..##.##tcici", ".....#dtccic",
	"......##ttcc", "........##tt", "..........##"
]
const EXPOSED=[
	"............", "............", ".........###", "....#..##bbb",
	"...#h##ppddd", "...#sh#ddbbb", "...#lsdd#yy#", "....#dbb#ww#",
	"...#pdbbbrro", "..#vppprrboo", ".#pd#rvvrbrr", ".#d#dbprrbbb",
	"..##prbpdbrr", "....#vrrbboo", "...#pbvrrbrr", "..#dp#prvbbb",
	"..#pd#bpddpp", "..#d#.#bpvvv", "...#..#dpppv", ".......##ddb",
	".........###", "............", "............"
]
const FACINGS=16
var images={}

func _sprite(index,broken):
	var key=index+(FACINGS if broken else 0)
	if images.has(key): return images[key]
	var rows=EXPOSED if broken else ARMORED
	var img=Image.create(33,33,false,Image.FORMAT_RGBA8)
	var angle=-TAU*index/FACINGS
	for y in 33:
		for x in 33:
			var at=Vector2(x-16,y-16).rotated(angle).round()
			if absf(at.x)>11 or absf(at.y)>11: continue
			var k=rows[11+int(at.y)][11-absi(int(at.x))]
			if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
	images[key]=ImageTexture.create_from_image(img)
	return images[key]

func monster(g,e,p,tint):
	var b=g.brute
	var heading=posmod(roundi((e.dir.angle()+PI/2)*FACINGS/TAU),FACINGS)
	var stepping=not g.subtle and e.ice<=0 and b.phase in ["chase","rush"]
	var step=roundf(sin(g.elapsed*23)*3) if stepping else 0.0
	for side in [-1,1]:
		var foot=p+e.dir.orthogonal()*side*16-e.dir*(15+step*side)
		g.draw_rect(Rect2(foot.round()-Vector2(6,6),Vector2(12,12)),g.INK)
		g.draw_rect(Rect2(foot.round()-Vector2(3,3),Vector2(6,6)),Color("79507a")*tint)
	g.sprite(_sprite(heading,b.broken),p,3,tint)
	if b.phase=="stun":
		for i in 3:
			var a=TAU*i/3+(0 if g.subtle else g.elapsed*5.5)
			var star=p+Vector2(25*cos(a),-46+7*sin(a))
			g.diamond(star,7,g.INK)
			g.diamond(star,5,g.GOLD)
			g.diamond(star,2,g.WHITE)

func _weak_side(g,b,e):
	var rear=-e.dir
	var span=PI-acos(clampf(b.rules.front_dot,-1,1))
	var a=rear.angle()
	var rushing=b.phase in ["lock","rush"] and not b.hit
	var radius=e.r+(5 if rushing else 12)
	var exposed=(g.hero-e.p).normalized().dot(e.dir)<b.rules.front_dot
	var hue=g.MINT if exposed or b.phase=="rest" else Color("3cb59e")
	# Leave the centre of the weak side open for the bright target diamond.
	for signum in [-1,1]:
		var start=a+0.28*signum
		var end=a+span*signum
		g.draw_arc(e.p,radius,start,end,14,g.INK,5)
		g.draw_arc(e.p,radius,start,end,14,hue,2)
		var tip=e.p+Vector2.from_angle(end)*radius
		g.diamond(tip,4,hue)
	var point=e.p+rear*radius
	if not rushing and point.distance_to(g.hero)>25:
		g.diamond(point,10,g.INK)
		g.diamond(point,8,g.MINT)
		g.diamond(point,4,g.WHITE if exposed else g.INK)

func _pounce(g,b,e):
	var a=e.p
	var z=b.end
	var dir=e.dir
	var width=b.width
	var lock=b.phase=="lock"
	var shade=Color(g.RED,0.13 if lock else 0.21)
	var ink=g.RED if lock and b.progress<0.75 else Color("ff9475")
	# Swept circle from the current body to the landing site. The part behind
	# a charging beast is clear as soon as its hitbox has passed.
	if a.distance_to(z)>0.5: g.draw_line(a,z,shade,width*2)
	for side in [-1,1]:
		var shift=dir.orthogonal()*side*width
		if a.distance_to(z)>0.5:
			g.draw_line(a+shift,z+shift,g.INK,5)
			g.draw_line(a+shift,z+shift,ink,2)
		var center=z if side>0 else a
		var start=dir.angle()-side*PI/2
		var cap=PackedVector2Array([center])
		for i in 15: cap.append(center+Vector2.from_angle(start+i*PI/14)*width)
		g.draw_colored_polygon(cap,shade)
		g.draw_arc(center,width,start,start+PI,14,g.INK,5)
		g.draw_arc(center,width,start,start+PI,14,ink,2)
	if a.distance_to(z)<58: return
	var from=a+dir*40
	var hue=g.MINT if b.lured else g.GOLD
	g.draw_dashed_line(from,z,Color(ink,0.82),2,7)
	for i in 3:
		var t=(i+1)/3.0
		var tip=from.lerp(z,t)
		if tip.distance_to(g.hero)<23: continue
		for side in [-1,1]:
			g.draw_line(tip,tip-dir.rotated(side*0.65)*14,hue if lock and b.progress>=t else ink,4)

# Show one attainable aiming point during the tracking second only.
func _guide(g):
	var c=g.cave
	var axis=c.source.direction_to(c.pillar)
	var spot=c.pillar+axis*140
	var start=c.pillar+axis*(c.rules.pillar_radius+10)
	g.draw_dashed_line(start,spot,Color(g.MINT,0.65),2,6)
	for i in 4:
		var a=PI/2*i
		g.draw_arc(spot,27,a+0.2,a+1.37,8,g.INK,6)
		g.draw_arc(spot,27,a+0.2,a+1.37,8,g.MINT,3)
	if spot.distance_to(g.hero)>46:
		g.diamond(spot,8,g.INK)
		g.diamond(spot,5,g.MINT)

func overlay(g):
	var b=g.brute
	if not b.active or b.foe==null or b.foe.hp<=0: return
	var e=b.foe
	if b.phase=="guard" and g.cave.phase=="track" and not g.cave.lured and not g.cave.aligned: _guide(g)
	if b.phase in ["lock","rush"] and not b.hit:
		_pounce(g,b,e)
	if not b.broken: _weak_side(g,b,e)
