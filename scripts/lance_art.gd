extends RefCounted

const COLORS={
	"#":"080c21","d":"1c223d","b":"393963","p":"755998","m":"a882cc",
	"s":"577196","h":"a4c7e1","w":"fff5d4","y":"ffb64c","o":"975030",
	"v":"6a253e","r":"cd354c","f":"ff6d52","t":"56e0e7"
}
# A caparisoned horse with a silver nose guard. The harness and the rider's
# helmet share the commander's gold trim only on the leading mount.
const MOUNT=[
	"...............#..#..","..............#b##h#.",
	".............#ppsshh#","............#ppbh#yhb",
	"..........##mpdbbshhs","....#####oyypdbdoydhs",
	"..##ssbhhyboyoyybd###",".#pbhhssssboosshb#...",
	"#pdbyoyyyosbhhhbs#...","b#bboyvoybboyoyb#....",
	"#.#dbovobddboybd#....","..#ddbybd##dbbd#.....",
	"...###o##..####......"
]
const RIDER=[
	".....###....","...##shhs#..","..#sshhwyh#.",".#sbbsyyyys#",
	".#b##b#ww#..",".#bsh#oyyo#.","..#sbbssyo#.","..#phhbyyo#.",
	".#pbbshyyy##","#pp#ssbb#hhh","#b#byyooy###","...#bbdd#..."
]
var cache={}
var landscape

func _stamp(mount,lead):
	var key=int(mount)*2+int(lead)
	if cache.has(key): return cache[key]
	var rows=MOUNT if mount else RIDER
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k==".": continue
			if not lead:
				if k=="y": k="h"
				elif k=="o": k="s"
				elif k=="w": k="t"
			elif not mount and k=="p": k="r"
			img.set_pixel(x,y,Color(COLORS[k]))
	cache[key]=ImageTexture.create_from_image(img)
	return cache[key]

func _block(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _flag(img,x,y,side):
	_block(img,x-1,y-32,3,40,"090e24")
	_block(img,x,y-33,1,39,"a37959")
	for j in range(-3,4):
		var w=4-absi(j)
		_block(img,x-w,y-34+j,w*2,1,"bc8f58")
	for j in 25:
		var top=y-28+roundi(sin(j*0.24)*2)
		var h=17-maxi(0,j-15)*(1 if j%4 else 0)
		var xx=x+side*(1+j)
		_block(img,xx,top,1,h,"6f243e" if j<15 else "481c36")
		_block(img,xx,top,1,1,"c95a53")
		if j>=4 and j<=15:
			_block(img,xx,top+3+absi(j-10),1,2,"df9257")

func _pass():
	var rng=RandomNumberGenerator.new()
	rng.seed=6403
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	for y in 360:
		var t=clampf((y-26)/52.0,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("152244").lerp(Color("6373a2"),t))
	var moon=Vector2i(482,58)
	for j in range(-21,22):
		var r=roundi(sqrt(484-j*j))
		_block(img,moon.x-r,moon.y+j,r*2,1,"e1ddcb")
	for j in 68:
		_block(img,rng.randi_range(0,639),rng.randi_range(33,67),rng.randi_range(5,43),1,"747caf")
	for layer in 3:
		for x in 640:
			var peak=sin(x*0.029+layer*1.6)+0.6*sin(x*0.061+layer*2.3)
			var ridge=52+layer*10+roundi(peak*7+sin(x*0.37)*2)
			_block(img,x,ridge,1,110-ridge,["38456e","253457","121c36"][layer])
	# Flat chipped slate in the middle leaves the horizontal lane unobstructed.
	for y in range(79,360):
		var mid=clampf(absf(181-y)/115,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("182440").lerp(Color("10152e"),mid))
	for i in 1670:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(82,305)
		var w=rng.randi_range(2,22)
		_block(img,x,y,w,1,"1d2d4a" if i%3 else "0f192e")
		if i%9==0:
			_block(img,x+3,y+1,w,2,"0d162d")
			_block(img,x+2,y,w,1,"2a3852")
	for edge in [79,315]:
		# A broken palisade with gaps between the sharpened stakes.
		for x in range(0,640,9):
			var h=rng.randi_range(7,18)
			var lean=rng.randi_range(-5,5)
			for j in h:
				var xx=x+roundi(float(j)*lean/h)
				var w=mini(4,h-j)
				_block(img,xx-w,edge-j,w*2,1,"0c1229")
				_block(img,xx-w,edge-j,2,1,"39405c")
		_block(img,0,edge-3,640,5,"0b1228")
		_block(img,0,edge-3,640,1,"544156")
		for x in [39,164,380,592]: _flag(img,x,edge-1,1 if x<320 else -1)
	for side in [-1,1]:
		for i in 14:
			var y=79+i*18
			var x=7 if side<0 else 632
			for j in 21:
				var w=22-absi(j-10)+int(i%3)*3
				_block(img,x-w,y+j,w*2,1,"0b1329")
				_block(img,x-side*w,y+j,3,1,"364366" if j<11 else "242d4f")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if landscape==null: landscape=_pass()
	g.draw_texture_rect(landscape,g.SCREEN,false)
	if g.subtle: return
	for i in 32:
		var t=fposmod(g.elapsed*0.18+i*0.427,1)
		var at=Vector2(roundf(1280*t),roundf(158+i*217%455+17*sin(t*9+i)))
		g.draw_rect(Rect2(at,Vector2(5,2)),Color("b87a70",0.56*sin(t*PI)))

func _legs(g,p,side,step,near,tint):
	var hue=Color("8395bf" if near else "373558")*tint
	for leg in [-1,1]:
		var stride=step*(1 if near else -1)*leg
		var hip=p+Vector2(side*leg*13,6)
		var knee=(hip+Vector2(side*(leg*3+stride*6),9)).round()
		var hoof=(hip+Vector2(side*(stride*12-leg*3),18-maxf(0,stride)*6)).round()
		var points=PackedVector2Array([hip,knee,hoof,hoof+Vector2(side*5,0)])
		g.draw_polyline(points,g.INK,7)
		g.draw_polyline(points,hue,3)

func _lance(g,p,d,charging,tint):
	var start=p-d*12
	var tip=p+d*(71 if charging else 64)+Vector2.UP*(2 if charging else 20)
	var axis=start.direction_to(tip)
	var base=tip-axis*20
	g.draw_line(start,tip,g.INK,7)
	g.draw_line(start,base,Color("d88d48")*tint,3)
	for side in [-1,1]:
		var corner=base+axis.orthogonal()*side*6
		g.draw_line(corner,tip,g.INK,6)
		g.draw_line(corner,tip,g.GOLD*tint,3)
	g.draw_line(base,tip,g.WHITE*tint,3)
	g.diamond(p+d*7,5,g.GOLD*tint)

func _mark(g,e,marked):
	var pos=e.p+Vector2(0,-57 if e.p.y>140 else 55)
	if pos.distance_to(g.hero)<37 and e.p.y>140 and e.p.y<568: pos=e.p-(pos-e.p)
	if marked:
		g.draw_circle(pos,13,g.INK)
		g.draw_arc(pos,12,0,TAU,20,g.MINT,2)
		g.draw_line(pos+Vector2(-7,0),pos+Vector2(-2,5),g.MINT,4)
		g.draw_line(pos+Vector2(-2,5),pos+Vector2(7,-5),g.MINT,4)
	else:
		g.diamond(pos,17,g.INK)
		g.diamond(pos,14,g.GOLD)
		g.diamond(pos,10,g.INK)
		g.diamond(pos,5,g.WHITE)

func enemy(g,e,p,tint):
	var l=g.lance
	var lead=e.lancer==0
	var rushing=l.phase=="rush"
	var d=l.dir
	var side=d.x
	var frozen=e.ice>0
	var frame=0.0 if g.subtle or frozen else g.elapsed*(22 if rushing else 7)+e.lancer
	var gait=sin(frame)*(1.0 if rushing else 0.36)
	var saddle=p+Vector2(0,3-roundf(absf(gait)*4))
	var rider=saddle+Vector2(side*(1 if rushing else -4),-15)
	var flip=side<0
	var silk=Color("ed4854" if lead else "9863cb")*tint
	# A short articulated tail and a high pennant retain their silhouette
	# above the two sets of hooves even at a 960 px wide viewport.
	for j in 6:
		var at=saddle+Vector2(-side*(22+2*j),roundf(7+sin(frame*0.6+j)*3+j))
		g.draw_rect(Rect2(at-Vector2(3,4),Vector2(6,8)),Color("534681")*tint)
		if lead:
			var plume=rider+Vector2(-side*(3+j*4),-18+roundf(3*sin(frame*0.6+j*0.77)))
			g.draw_rect(Rect2(plume-Vector2(3,4),Vector2(6,8)),silk)
	_legs(g,saddle,side,gait,false,tint)
	g.sprite(_stamp(true,lead),saddle,3,tint,flip)
	_legs(g,saddle,side,gait,true,tint)
	for j in 5:
		var cape=rider+Vector2(-side*(11+4*j),6+roundf(2*sin(frame+j*0.5)))
		g.draw_rect(Rect2(cape-Vector2(3,6),Vector2(6,12-j)),silk)
	g.sprite(_stamp(false,lead),rider,3,tint,flip)
	if lead: _lance(g,rider+Vector2.DOWN*12,d,l.phase!="track",tint)
	if not rushing:
		_mark(g,e,l.marked[e.lancer])
	elif frozen:
		for x in [-12,0,12]: g.diamond(p+Vector2(x,12),7,g.HUES[g.CROW])
	elif not g.subtle:
		for j in 3:
			var at=saddle-d*(24+j*5)+Vector2.DOWN*(11+5*j)
			g.draw_line(at,at-d*(8+j*4),Color(g.GOLD,0.78-0.2*j),3)

func footman(g,e,p,tint):
	var stunned=e.bound_until>g.elapsed
	var flip=e.p.x>g.hero.x
	var side=-1 if flip else 1
	var step=0 if stunned or g.subtle or e.ice>0 else roundi(3*sin(g.elapsed*13+e.phase))
	for leg in [-1,1]:
		var sole=p+Vector2(leg*7,16+leg*step)
		g.draw_rect(Rect2(sole-Vector2(5,8),Vector2(10,12)),g.INK)
		g.draw_rect(Rect2(sole-Vector2(4,8),Vector2(8,7)),Color("8779ac")*tint)
	g.sprite(_stamp(false,e.dismounted==0),p+Vector2.UP*4,3,tint,flip)
	var hand=p+Vector2(side*13,4)
	var tip=hand+Vector2(side*18,10 if stunned else -14)
	g.draw_line(hand,tip,g.INK,7)
	g.draw_line(hand,tip,g.GOLD,3)
	g.diamond(tip,5,g.WHITE)
	if stunned:
		var t=0.0 if g.subtle else g.elapsed*6
		for j in 3:
			var axis=Vector2.from_angle(t+j*TAU/3)
			g.diamond(p+Vector2(16*axis.x,4*axis.y-44),4,g.GOLD)

func _angle(g,tip,dir,color):
	for side in [-1,1]:
		var tail=tip-dir.rotated(side*0.7)*13
		g.draw_line(tip,tail,g.INK,6)
		g.draw_line(tip,tail,color,3)

func _escape(g,y,r):
	for signum in [-1,1]:
		var target=y+signum*(r+21)
		if target<g.FIELD.position.y or target>g.FIELD.end.y: continue
		var direction=Vector2.DOWN*signum
		var tip=Vector2(g.hero.x,target)
		if tip.distance_to(g.hero)<36: tip+=direction*17
		_angle(g,tip,direction,g.MINT)

func draw(g):
	var l=g.lance
	if l.phase=="idle" or l.members.is_empty(): return
	var tail=null
	var lead=null
	var tracking=l.phase=="track"
	var rushing=l.phase=="rush"
	for e in l.members:
		if e.hp<=0 or (rushing and e.ice>0): continue
		if lead==null: lead=e
		tail=e
	if tail==null: return
	var d=l.dir
	var y=tail.p.y
	var edge=g.FIELD.position.x if d.x<0 else g.FIELD.end.x
	var x=clampf(tail.p.x-d.x*tail.r,g.FIELD.position.x,g.FIELD.end.x)
	var length=(edge-x)*d.x
	if length<1: return
	var a=Vector2(x,y)
	var b=Vector2(edge,y)
	var r=l.rules.width
	var hue=g.GOLD if tracking else g.RED
	if rushing and l.hit: hue=g.PALE
	g.draw_rect(Rect2(minf(edge,x),y-r,length,r*2),Color(hue,0.08 if tracking else 0.14))
	for signum in [-1,1]:
		var offset=Vector2.DOWN*r*signum
		g.draw_line(a+offset,b+offset,g.INK,6)
		if tracking: g.draw_dashed_line(a+offset,b+offset,hue,2,11)
		else: g.draw_line(a+offset,b+offset,hue,3)
	var gap=(edge-lead.p.x)*d.x
	if gap>100:
		var start=lead.p+d*81
		var count=ceili((gap-80)/110)
		g.draw_dashed_line(start,b,Color(hue,0.63),2,8)
		for j in count:
			var tip=start.lerp(b,(j+0.54)/count)
			if tip.distance_to(g.hero)>34: _angle(g,tip,d,hue)
	if not rushing:
		g.draw_line(lead.p,tail.p,g.INK,6)
		g.draw_line(lead.p,tail.p,g.GOLD,2)
		for i in range(1,l.members.size()):
			var mid=l.members[i-1].p.lerp(l.members[i].p,0.5)
			g.diamond(mid,6,g.INK)
			g.diamond(mid,4,g.MINT if l.marked[i] and l.marked[i-1] else g.GOLD)
	if not tracking and not (rushing and l.hit) and absf(g.hero.y-y)<=r and (g.hero.x-x)*d.x>=0:
		_escape(g,y,r)

func clock(g):
	var l=g.lance
	var tracking=l.phase=="track"
	var title="假身引骑" if l.lured else ("铁骑回响" if l.echo else "铁骑列阵")
	if l.phase=="lock": title="冲锋锁定"
	elif l.phase=="rush": title="铁骑冲锋"
	elif not tracking: return
	g.mid(title,896,25,17,g.GOLD if tracking else g.RED,true)
	g.mid("%.1f 秒"%(ceilf(maxf(0,l.left)*10)/10),896,48,16,g.WHITE,true)

func hud(g):
	var l=g.lance
	var msg=""
	var color=g.GOLD
	var low=false
	if l.phase=="idle":
		if l.notice_left>0:
			msg=l.notice
			if g.bond.enabled and g.bond.ready: msg+=" · 空格追击 "+g.bond.combo(g).name
			color=g.MINT
		elif l.index==0 and not l.echo: msg="铁骑将至 · 普攻分别打中三骑可破阵"
	elif l.phase=="track" or l.phase=="lock":
		var marked=l.marked.count(true)
		var tracking=l.phase=="track"
		if not l.echo: clock(g)
		var y=l.members[0].p.y
		low=y<188 and g.hero.y<531
		msg="普攻命中 %d / 3 骑    ·    "%marked
		if not tracking and absf(g.hero.y-y)<=l.rules.width and (g.hero.x-l.members.back().p.x)*l.dir.x>=-l.members.back().r:
			msg+="上下移出红道"
			color=g.RED
		elif g.next_card()==g.WIND and g.card_cd<=0 and g.hero.distance_to(l.members[0].p)<g.WIND_REACH:
			msg+="按 E 聚风打散阵形"
		elif g.current()!=g.FOX and g.weapon(g.current()).get("focused",false):
			msg+="按住左键沿纵队贯穿"
		elif l.echo: msg+="打齐金标，破阵反伤守钟者"
		else: msg+="打中金标骑兵，集齐三勾破阵"
	elif l.phase=="rush" and not l.hit:
		for e in l.members:
			if e.hp>0 and e.ice<=0 and (g.hero.x-e.p.x)*l.dir.x>=-e.r:
				low=e.p.y<169 and g.hero.y<531
				msg="铁骑冲锋 · 上下移出红道" if absf(g.hero.y-e.p.y)<=l.rules.width else "已在红道外 · 等铁骑通过"
				color=g.RED if absf(g.hero.y-e.p.y)<=l.rules.width else g.MINT
				break
	if not msg.is_empty(): g.draw_encounter_label(msg,color,low)
