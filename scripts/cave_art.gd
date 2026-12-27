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
const ANCHORS=[Vector2(0,-72),Vector2(0,72),Vector2(-77,-60),Vector2(77,60)]
var badge_slot=0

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

func _reach(g,c):
	# The walk-in boundary stays at cast_range. Reserve colors are accents
	# only, so a fox in reserve never produces a red danger circle.
	var radius=c.rules.cast_range
	var inside=c.in_range(g)
	var hue=g.MINT if inside else Color("94d6ff")
	var mask=g.pair[1-g.hand]
	var accent=g.HUES[mask]
	g.draw_arc(c.pillar,radius,0,TAU,96,Color(g.INK,0.74),4)
	if inside: g.draw_arc(c.pillar,radius,0,TAU,96,Color(hue,0.53),2)
	for i in 12:
		var a=i*TAU/12
		var axis=Vector2.from_angle(a)
		if not inside:
			g.draw_arc(c.pillar,radius,a+0.04,a+0.48,8,Color(hue,0.72),2)
		if i%3==0:
			var at=(c.pillar+axis*radius).round()
			g.diamond(at,7,g.INK)
			g.diamond(at,5,hue)
			g.diamond(at,3,accent)
	if not inside:
		var d=g.hero.direction_to(c.pillar)
		var edge=c.pillar-d*radius
		var shift=0 if g.subtle else roundf(3*sin(g.elapsed*6))
		for step in [13,25]:
			var tip=edge+d*(step+shift)
			for side in [-1,1]:
				var tail=tip-d.rotated(side*0.70)*12
				g.draw_line(tail,tip,g.INK,7)
				g.draw_line(tail,tip,hue,4)
	elif not g.subtle:
		for i in 6:
			var t=fposmod(g.elapsed*0.76+i/6.0,1.0)
			var mote=c.pillar+Vector2.from_angle(i*TAU/6+g.elapsed)*(69-25*t)
			g.diamond(mote,3,Color(accent,sin(PI*t)))

func _free_slot(g,c,at):
	if absf(at.x-g.hero.x)<85 and absf(at.y-g.hero.y)<56: return false
	if c.phase in ["track","lock","fly","return"]:
		var foot=c.p if c.p==c.end else Geometry2D.get_closest_point_to_segment(at,c.p,c.end)
		if foot.distance_to(at)<c.width+50: return false
	for e in g.enemies:
		if e.hp>0 and absf(at.x-e.p.x)<54+e.r and absf(at.y-e.p.y)<27+e.r: return false
	return true

func _face(g,mask,at,opacity):
	# Only the mask, cut from the original 16 px portrait. No red scarf or
	# body here: the crystal is a second cast origin, not another hunter.
	g.draw_texture_rect_region(g.players[mask],Rect2(at.round()-Vector2(16,10),Vector2(32,20)),Rect2(0,0,16,10),Color(Color.WHITE,opacity))

func _badge(g,c):
	# Stay put until threatened. Draw under all actors and warnings even if
	# a crowded room leaves no free spot.
	for j in ANCHORS.size():
		var slot=(badge_slot+j)%ANCHORS.size()
		if _free_slot(g,c,c.pillar+ANCHORS[slot]):
			badge_slot=slot
			break
	var pos=c.pillar+ANCHORS[badge_slot]
	var axis=c.pillar.direction_to(pos)
	var mask=g.pair[1-g.hand]
	var hue=g.HUES[mask]
	var fraction=clampf(c.charge_left/c.rules.charge_duration,0,1)
	var ready=c.in_range(g) and g.card_cd<=0
	var edge=g.MINT if ready else g.BLUE
	g.draw_line(c.pillar+axis*30,pos,Color(hue,0.74),3)
	g.diamond(c.pillar+axis*41,6,g.INK)
	g.diamond(c.pillar+axis*41,4,hue)
	g.box(Rect2(pos-Vector2(49,21),Vector2(98,42)),g.PANEL,edge)
	_face(g,mask,pos+Vector2(-26,-2),1.0)
	g.mid("%.1f 秒"%(ceilf(c.charge_left*10)/10),pos.x+16,pos.y+4,15,g.WHITE if ready else g.PALE,true)
	g.draw_rect(Rect2(pos.x-40,pos.y+10,80,4),g.BLUE)
	g.draw_rect(Rect2(pos.x-40,pos.y+10,maxf(1,80*fraction),4),hue)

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
	if c.charge_left>0: _reach(g,c)
	else: badge_slot=0
	pillar(g,c.pillar,c.aligned and c.phase in ["track","lock","fly","return"])
	if c.charge_left>0: _badge(g,c)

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

func _discharge(g,c):
	# This mask belongs to the completed cast even after another Q swap.
	var t=clampf(1-c.notice_left/c.rules.notice_duration,0,1)
	var hue=g.HUES[c.last_mask]
	var alpha=1-t*t
	for side in [-1,1]:
		var angle=PI if side<0 else 0.0
		var radius=39+45*t
		for i in (1 if g.subtle else 2):
			var r=radius+i*9
			var tip=c.pillar+Vector2.RIGHT*r*side
			if tip.distance_squared_to(g.hero)<36*36: continue
			g.draw_arc(c.pillar,r,angle-0.52,angle+0.52,10,Color(hue,alpha*0.8),3)
			g.diamond(tip,5,Color(g.WHITE,alpha))
	var at=c.pillar+Vector2.UP*(15+22*t)
	if at.distance_squared_to(g.hero)>46*46:
		g.diamond(at,22,Color(g.INK,0.9*alpha))
		_face(g,c.last_mask,at,alpha)

func overlay(g):
	var c=g.cave
	if c.notice_left>0 and c.last_mask>=0 and c.charge_left<=0: _discharge(g,c)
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
