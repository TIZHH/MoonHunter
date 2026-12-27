extends RefCounted

const INK={
	"#":"080c21","d":"1f2345","p":"453561","v":"965790","s":"33567d",
	"t":"248089","c":"76d6cf","w":"fff6cf","o":"92512b","y":"f2ad48"
}
const HUNTER=[
	"...ww...........","...wyy..........","....yoo..##.....",
	".....yo##tc#....","......#ccttt#...","....##tttssst#..",
	"..##ttssyyyyyy#.",".#cyyyyyooooyy#.","..###d###y#####.",
	"...#vpdww#dw#...","..#vpppdd#dd#...","..#p#scccttt#...",
	"...##tssyyyyy##.","..#ccs#yyts#ccc#",".#ts#pdoyys#ss#.",
	".#ss#ppoyooy##..",".##.#ttssyys#...","...#csdd##ds#...",
	"...#oo##..#oo#..","...###....####.."
]
const STONE=[
	".....w.....","....wcw....","...ccwcc...","..#ttctt#..",
	".#yyywyyy#.","#oopdddpoo#",".#psstssp#.","..#dcccd#..",
	"..#psssp#..",".#vppdppv#.","#oooyyyooo#","###########"
]
const WATER=Color("6acffe")
var stamps={}
var landscape

func _stamp(id):
	if stamps.has(id): return stamps[id]
	var rows=HUNTER if id=="hunter" else STONE
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k!=".": img.set_pixel(x,y,Color(INK[k]))
	stamps[id]=ImageTexture.create_from_image(img)
	return stamps[id]

func _reed(img,x,y,rng):
	# Silver seed heads, their blades and short broken reflections.
	for i in 8:
		var stem=x+rng.randi_range(-9,9)
		var span=rng.randi_range(12,31)
		var bend=rng.randi_range(-14,7)
		var shade=Color(["194056","2e6670","174a60","366378"][i%4])
		for j in span:
			var px=stem+roundi(bend*pow(float(j)/span,1.6))
			img.fill_rect(Rect2i(px,y-j,1 if j>span-8 else 2,1),shade)
		if i%3==0:
			for j in 8:
				var px=stem+bend-roundi(j*0.5)
				img.fill_rect(Rect2i(px,y-span-j,2,2),Color("ad9cad"))
				img.fill_rect(Rect2i(px,y-span-j,1,1),Color("ebdab4"))
	for j in 4:
		img.fill_rect(Rect2i(x-11+j*2,y+j*2,23-4*j,1),Color("22536c" if j%2 else "0b1c38"))

func _shore():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=5419
	for y in 360:
		var fade=clampf(absf(y-154)/161,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("102a46").lerp(Color("10142f"),fade))
	# Two broad, diagonal pools of reflected light behind the mirror.
	for i in 2600:
		var y=rng.randi_range(29,325)
		var x=roundi(65+y*0.71)+rng.randi_range(-100,100)+rng.randi_range(-55,55)
		if i%3==0: x+=288
		img.fill_rect(Rect2i(x,y,rng.randi_range(4,26),1),Color("1b3855" if i%3 else "28274c"))
	# A crescent in the rippling shallows, framed by distant islets.
	for y in range(-39,40):
		var w=roundi(sqrt(1600-y*y))
		var cut=roundi(sqrt(maxf(0,1444-(y+9)*(y+9))))
		var x=153-w+rng.randi_range(-3,3)
		var width=mini(w*2,w+17-cut)
		if y%6!=0 and width>0:
			img.fill_rect(Rect2i(x,108+y,width,1),Color("34577b" if y%4 else "58758f"))
	for i in 1140:
		var x=rng.randi_range(0,637)
		var y=rng.randi_range(32,328)
		img.fill_rect(Rect2i(x,y,rng.randi_range(2,17),1),Color("1b3450" if i%4 else "091d38"))
	for side in [-1,1]:
		for j in 21:
			var x=rng.randi_range(2,29)
			_reed(img,x if side<0 else 640-x,59+j*13,rng)
		for j in 18:
			var x=13+j*13
			_reed(img,x if side<0 else 640-x,339-rng.randi_range(0,14),rng)
		for j in 9:
			var x=32+j*11
			_reed(img,x if side<0 else 640-x,49+rng.randi_range(-3,13),rng)
	return ImageTexture.create_from_image(img)

func _mirror(g,m):
	var a=m.a
	var b=m.b
	var dir=a.direction_to(b)
	var normal=dir.orthogonal()
	var owned=m.claimed and m.phase not in ["idle","rest"]
	var tone=g.MINT if owned else WATER
	g.draw_line(a,b,g.INK,24)
	g.draw_line(a,b,Color("164864"),20)
	g.draw_line(a,b,tone,3)
	for s in [-1,1]:
		g.draw_line(a+normal*9*s,b+normal*9*s,tone,2)
		for i in 8:
			var base=a.lerp(b,(i+0.5)/8)
			var size=0.5 if g.subtle else 0.5+0.35*sin(g.elapsed*3+i)
			g.draw_line(base+normal*s*7,base+dir*12*s,Color(tone,size),3)
	for p in [a,b]:
		for i in 3:
			var w=24-i*5
			g.draw_rect(Rect2(p.x-w,p.y+6+i*5,2*w,2),Color(tone,0.53-i*0.13))
		g.sprite(_stamp("stone"),p+Vector2.UP*11,3)
		g.diamond(p+Vector2.UP*20,6,tone)
		g.diamond(p+Vector2.UP*20,3,g.WHITE)

func ground(g):
	if landscape==null: landscape=_shore()
	g.draw_texture_rect(landscape,g.SCREEN,false)
	if not g.subtle:
		for i in 34:
			var t=fposmod(g.elapsed*0.45+i*0.75,1)
			var x=105+(i*613)%1050
			var y=96+(i*83)%500
			var w=roundf(t*13)
			g.draw_rect(Rect2(x-w,y,2*w+1,2),Color(WATER,0.19*sin(t*PI)))
	_mirror(g,g.reed)

func monster(g,e,p,tint):
	var m=g.reed
	g.sprite(_stamp("hunter"),p,3,tint,e.dir.x<0)
	var aiming=m.phase in ["track","lock"]
	var d=e.dir
	var edge=d.orthogonal()*25
	var center=p+d*25
	var pull=center-d*(23 if aiming else 4)
	var curve=PackedVector2Array([center-edge,center-edge*0.5+d*9,center+d*12,center+edge*0.5+d*9,center+edge])
	g.draw_polyline(curve,g.INK,8)
	g.draw_polyline(curve,g.GOLD,4)
	for s in [-1,1]:
		g.draw_line(center+edge*s,pull,Color("d8e4ed"),1)
		g.diamond(center+edge*s,4,g.WHITE)
	if aiming:
		g.draw_line(pull,center+d*18,g.GOLD,3)
		g.diamond(center+d*18,5,g.RED if m.phase=="lock" else g.WHITE)

func _path(g,m,a,b,ink,tracking,dangerous):
	var length=a.distance_to(b)
	if length<1: return
	var d=a.direction_to(b)
	if dangerous:
		var offset=d.orthogonal()*m.width
		g.draw_line(a,b,Color(ink,0.08 if tracking else 0.16),2*m.width)
		for s in [-1,1]:
			var left=a+offset*s
			var right=b+offset*s
			if tracking:
				g.draw_dashed_line(left,right,Color(ink,0.7),2,9)
			else:
				g.draw_line(left,right,g.INK,4)
				g.draw_line(left,right,ink,2)
	if length<43: return
	var from=a+d*minf(42 if a==m.source else 14,length*0.45)
	var to=b-d*11
	g.draw_dashed_line(from,to,Color(ink,0.86),2,9)
	var count=ceili(length/120)
	var t=0.35 if g.subtle else fposmod(g.elapsed*1.64,1)
	for i in count:
		var tip=from.lerp(to,(i+0.27+t*0.65)/count)
		if tip.distance_to(g.hero)<27 or tip.distance_to(m.source)<36: continue
		for s in [-1,1]:
			g.draw_line(tip,tip-d.rotated(0.61*s)*13,ink,3)

func _dash(g,m):
	if not m.claimable() or g.dash_cd>0: return
	if g.blade.can_claim(g): return
	# A solid mint double chevron shows the hunter's route. Thin gold/red
	# single chevrons belong exclusively to the incoming and reflected arrow.
	var crossing=m.can_cross(g)
	var near=m.guide
	if m.phase=="fly" and g.hero.distance_to(near)>m.left*g.hunter.dash_speed: return
	if crossing:
		var finish=g.dash_end(g.dash_heading())
		var hit=Geometry2D.segment_intersects_segment(g.hero,finish,m.a,m.b)
		if hit!=null: near=hit
	var d=g.hero.direction_to(near)
	if d==Vector2.ZERO: d=g.dash_heading()
	if d==Vector2.ZERO: return
	var distance=g.hero.distance_to(near)
	if distance>67:
		g.draw_dashed_line(g.hero+d*32,near-d*18,Color(g.MINT,0.85),3,6)
	for i in 2:
		var tip=near+d*(14+i*12) if crossing else g.hero+d*(46+i*12)
		if not g.FIELD.has_point(tip) or tip.distance_to(g.hero)<34: continue
		if tip.distance_to(m.source)<40: continue
		if m.phase=="fly" and tip.distance_to(m.p)<26: continue
		for side in [-1,1]:
			var tail=tip-d.rotated(side*0.74)*16
			g.draw_line(tip,tail,g.INK,9)
			g.draw_line(tip,tail,g.MINT,5)

func _arrow(g,m,ink):
	var d=m.dir
	var tip=m.p
	var tail=tip-d*31
	var r=m.rules.radius
	g.draw_line(tail,tip,g.INK,7)
	g.draw_line(tail,tip,ink,4)
	g.draw_line(tail+d*8,tip,g.WHITE,2)
	for s in [-1,1]:
		var barb=d.rotated(s*0.63)
		g.draw_line(tail+d*7,tail+d*7-barb*10,ink,4)
		g.draw_line(tip,tip-barb*14,ink,5)
	g.diamond(tip,r+2,g.INK)
	g.diamond(tip,r,ink)
	g.diamond(tip,r*0.56,g.WHITE)

func overlay(g):
	var m=g.reed
	if m.phase not in ["track","lock","fly","return"]: return
	var track=m.phase=="track"
	var flying=m.phase=="fly"
	var ink=g.MINT if m.claimed else (g.GOLD if track else g.RED)
	if m.phase=="return":
		_path(g,m,m.p,m.end,g.MINT,false,false)
		_arrow(g,m,g.MINT)
		return
	if m.reflected:
		_path(g,m,m.p,m.end,ink,false,not m.claimed)
	else:
		var start=m.p if flying else m.source
		_path(g,m,start,m.pivot,ink,track,not m.claimed)
		if not m.claimed:
			_path(g,m,m.pivot,m.end,ink,track,true)
		if m.pivot.distance_to(g.hero)>26:
			g.diamond(m.pivot,12,g.INK)
			g.diamond(m.pivot,9,g.MINT if m.claimed else ink)
			g.diamond(m.pivot,5,g.WHITE)
	_dash(g,m)
	if flying: _arrow(g,m,ink)

func hud(g,show_clock=true):
	var m=g.reed
	if m.phase=="idle": return
	var tag="追踪" if m.phase=="track" else "锁定"
	var color=g.GOLD if m.phase=="track" else g.RED
	var message=m.hint
	if m.phase=="fly": tag="反射" if m.reflected else "来箭"
	if m.claimed or m.phase=="return":
		tag="反击" if m.phase=="return" else "已夺镜"
		color=g.MINT
	if m.claimable() and m.phase=="fly" and (g.dash_cd>m.left or g.hero.distance_to(m.guide)>m.left*g.hunter.dash_speed):
		message="箭已靠近水镜 · 侧移避开折线"
	if m.can_cross(g) and not m.lured:
		message="现在按空格穿镜 · 沿原路反击"
		color=g.MINT
	if m.lured and m.claimable() and g.live_decoy()!=null:
		message="假身引箭 · 避开两段红线" if m.phase!="track" else "假身引箭 · 等锁定再侧移"
	if m.phase=="rest": color=g.MINT
	if g.reed_parry_ready:
		message="赤狐 · 现在按 E 弹回镜箭"
		color=g.GOLD
	if not m.claimed and m.phase in ["lock","fly"] and not m.lured:
		if g.wind_evo.kind==1:
			message="风盾护身 · 靠近箭路反击"
			color=g.MINT
		elif g.free_build.active and g.next_card()==g.WIND and g.free_build.wind[g.hand]==1 and g.card_cd<=0:
			message="按 E 展开风盾 · 让镜箭撞上风盾"
			color=g.GOLD
	if m.claimable() and not g.reed_parry_ready:
		if g.blade.phase!="idle" and g.blade.mirror_point!=null:
			if g.blade.can_claim(g):
				message="回刃穿镜可反击 · 留意来箭" if g.blade.phase=="return" else "保持虚线穿镜 · 回刃夺箭"
				color=g.MINT
			else:
				message="回刃赶不及 · 侧移或冲刺避箭"
				color=g.RED
		elif m.phase=="track" and g.free_build.blade_ready(g) and g.card_cd<=0:
			message="左键瞄准水镜另一侧 · 按 E 投出回刃"
			color=g.GOLD
	if show_clock and m.phase!="rest":
		g.mid(tag,896,25,17,color,true)
		g.mid("%.1f 秒"%(ceilf(maxf(m.left,0)*10)/10),896,48,16,g.WHITE,true)
	if (m.claimed or m.phase=="return") and not g.reed_parry_ready and g.glint.active and not g.glint.hint.is_empty():
		g.glint_art.hud(g)
		return
	if not message.is_empty(): g.draw_encounter_label(message,color)
