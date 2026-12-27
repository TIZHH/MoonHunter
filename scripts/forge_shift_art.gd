extends RefCounted

# Unlike the valve wheel, this is a sliding bronze shutter with a pair of
# toothed guide rails. Aiming, locking and overheating keep the same outline.
const BRASS=[
	"....###.....",
	"...#ywa#####",
	"...#yaahyyyy",
	"..##yahwwyyy",
	".#gyhahaaabb",
	".#gohbbbbbbb",
	"##ab#d#####d",
	"#ygb#dxsssss",
	"#gab#dxbbbbb",
	"#gah#dxbbbbb",
	"##ab#dxbbbbb",
	".#yb#dxbbbbb",
	".#ab#dxbbbbb",
	"##ab#dxbbbbb",
	"#gah#dxbbbbb",
	"#gab#dxbbbbb",
	"#ygb#dxxxxxx",
	"##ab#d######",
	".#yahggyaggg",
	".#gahabboobb",
	"..#gggyyyyyy",
	"...#########"
]
const PAL={"#":"080f21","d":"14162d","b":"402539","x":"753843","s":"ab6744",
	"h":"743321","a":"ab562e","g":"e48637","o":"ffac42","y":"ffdb76","w":"fff4cc"}
const COOL={"h":"12364d","a":"176261","g":"249c91","y":"75ffdd","o":"3bdaae",
	"b":"13354b","x":"284c66","s":"52829a"}
const HOT={"h":"4e1936","a":"a9213d","g":"dd3140","y":"ff8462","o":"fb6323",
	"b":"681e34","x":"ab252e","s":"ef512b"}
const FIRE=["...y...",".o.oy..",".ryoy..","oroyyo.","orywyo.","oywwryo",".oyyyo.","..ooo.."]
var shutters={}

func _plate(state):
	if shutters.has(state): return shutters[state]
	var shift=COOL if state=="cold" else (HOT if state=="hot" else {})
	var half=BRASS[0].length()
	var w=2*half-1
	var img=Image.create(w,BRASS.size(),false,Image.FORMAT_RGBA8)
	for y in BRASS.size():
		for x in half:
			var key=BRASS[y][x]
			if key==".": continue
			var color=Color(shift.get(key,PAL[key]))
			img.set_pixel(x,y,color)
			img.set_pixel(w-x-1,y,color)
	if state=="hot":
		for y in FIRE.size():
			for x in FIRE[y].length():
				var k=FIRE[y][x]
				if k!=".": img.set_pixel(x+8,y+8,Color("f52c28" if k=="r" else PAL[k]))
	shutters[state]=ImageTexture.create_from_image(img)
	return shutters[state]

func gate(g,p,state):
	var at=p.round()
	g.sprite(_plate(state),at,3,Color(1,1,1,0.69) if p.distance_to(g.hero)<42 else Color.WHITE)
	if state=="hot": return
	if state=="cold":
		# Close the slats and stamp a check rather than a second reticle.
		for i in range(-1,2):
			g.draw_rect(Rect2(at.x-10,at.y+8*i-1,21,6),Color("296576"))
			g.draw_rect(Rect2(at.x-10,at.y+8*i-1,21,2),Color("56a6a6"))
		var corner=at+Vector2(-2,10)
		for tip in [at+Vector2(-9,3),at+Vector2(10,-5)]:
			g.draw_line(corner,tip,g.INK,8)
			g.draw_line(corner,tip,g.MINT,4)
		return
	var size=9 if g.subtle else roundf(9+sin(g.elapsed*9))
	g.diamond(at+Vector2.DOWN*3,size+3,g.INK)
	g.diamond(at+Vector2.DOWN*3,size,g.GOLD)
	g.diamond(at+Vector2.DOWN*3,4,g.WHITE)

func target(g,k,p,progress):
	var r=k.radius
	g.draw_circle(p,r,Color("1c172bdf"))
	gate(g,p,"open")
	g.draw_arc(p,r,0,TAU,40,g.INK,6)
	g.draw_arc(p,r,0,TAU,40,g.GOLD,2)
	var t=clampf(1.0-progress,0,1)
	if t>0:
		g.draw_arc(p,r+4,-PI/2,TAU*t-PI/2,40,g.WHITE if t>0.28 else g.RED,3)
	for i in 4:
		var at=p+Vector2.from_angle(i*PI/2+PI/4)*r
		g.diamond(at,6,g.INK)
		g.diamond(at,4,g.GOLD)

func lane(g,r,cold):
	# Keep the actual lane edges and countdown from RouteArt intact.
	var hue=g.MINT if cold else g.RED
	g.draw_rect(r,Color("11666e73") if cold else Color("c91b3119"))
	g.draw_rect(r.grow(-10),g.INK,false,5)
	g.draw_rect(r.grow(-10),hue,false,2)
	for side in [-1,1]:
		var x=r.get_center().x+side*(r.size.x*0.5-19)
		for j in 9:
			var at=Vector2(x,r.position.y+(j+0.5)*r.size.y/9)
			if cold:
				g.draw_rect(Rect2(at.x-2,at.y-8,4,16),Color(hue,0.62))
			else:
				for sy in [-1,1]:
					g.draw_line(at,at+Vector2(side*7,sy*9),hue,4)
	if not cold: return
	for side in [-1,1]:
		for j in 3:
			var joint=r.get_center()+Vector2(0,side*(74+j*62))
			for sx in [-1,1]:
				g.draw_line(joint,joint+Vector2(sx*16,-side*10),Color(hue,0.6),4)

func _send(g,k):
	var begin=k.lane.get_center()
	var end=k.hot.get_center()
	var dir=begin.direction_to(end)
	var first=begin+dir*35
	var last=end-dir*37
	var hue=g.HUES[k.partner]
	var ready=k.can_relay(g) and g.card_cd<=0
	# Keep the link below all actors. The power flows towards the red furnace,
	# while both lethal rails remain visible over the gap between lanes.
	g.draw_line(first,last,Color(g.INK,0.76),6)
	g.draw_dashed_line(first,last,Color(hue,0.95 if ready else 0.66),2,7)
	var count=maxi(2,floori(first.distance_to(last)/128))
	for i in count:
		var t=0.5 if g.subtle else fposmod(g.elapsed*(2.4 if ready else 1.3),1.0)
		var at=first.lerp(last,(i+t)/count)
		for side in [-1,1]:
			var back=at-dir.rotated(side*0.61)*12
			g.draw_line(at,back,g.INK,7)
			g.draw_line(at,back,g.WHITE if ready else hue,3)

func floor_art(g):
	var k=g.kiln
	if not k.active: return
	if k.safe:
		lane(g,k.lane,true)
		lane(g,k.hot,false)
		if not k.relayed: _send(g,k)
		gate(g,k.lane.get_center(),"cold")
		gate(g,k.hot.get_center(),"hot")
	elif g.stage.warning:
		for p in k.targets: target(g,k,p,g.stage.progress)

func sight(g,k,p):
	# This confirms the weapon's current aim, not a successful switch.
	# Mint is reserved for the actual safe strip.
	for i in 4:
		var dir=Vector2.from_angle(PI/2*i)
		var at=p+dir*(k.radius+5)
		if at.distance_to(g.hero)<35: continue
		for side in [-1,1]:
			var back=at+dir.rotated(0.65*side)*14
			g.draw_line(back,at,g.INK,8)
			g.draw_line(back,at,g.GOLD,5)
		g.diamond(at,4,g.WHITE)

func badge_position(g,p):
	var side=1 if g.hero.y<p.y else -1
	for offset in [72,-72,152,-152]:
		var at=(p+Vector2.DOWN*side*offset).round()
		if at.y<137 or at.y>582: continue
		var badge=Rect2(at-Vector2(44,15),Vector2(88,30))
		if badge.grow(35).has_point(g.hero): continue
		if g.manual and badge.grow(15).has_point(g.cursor): continue
		var clear=true
		for e in g.enemies:
			if e.hp>0 and badge.grow(e.r+12).has_point(e.p):
				clear=false
				break
		if clear: return at
	return null

func _relay_key(g,k):
	var at=badge_position(g,k.lane.get_center())
	if at==null: return
	var dir=signf(k.hot.get_center().x-k.lane.get_center().x)
	var badge=Rect2(at-Vector2(44,15),Vector2(88,30))
	g.draw_rect(badge,g.INK)
	g.draw_rect(badge,g.MINT,false,2)
	g.draw_rect(Rect2(at.x-38,at.y-10,20,21),g.MINT)
	g.mid("E",at.x-28,at.y+6,16,g.INK,true)
	g.mid(g.MASKS[k.partner],at.x+2,at.y+6,16,g.WHITE,true)
	var tip=at+Vector2(30+dir*4,0)
	for dy in [-1,1]:
		g.draw_line(tip,tip+Vector2(-dir*8,dy*6),g.HUES[k.partner],3)

func overlay(g):
	var k=g.kiln
	if not k.active: return
	if k.safe:
		if k.can_relay(g) and g.card_cd<=0: _relay_key(g,k)
	elif g.stage.warning and g.manual:
		var index=g.kiln_aim()
		if index>=0 and index<k.targets.size(): sight(g,k,k.targets[index])
