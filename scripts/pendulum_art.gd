extends RefCounted

# Brass cages share the same ribs and silk tassels in the galleries, on
# the caster's yoke and above the counterable wick.
const PALETTE={
	"#":"090d22","n":"222442","b":"354573","s":"6378a2","v":"9e73bd",
	"p":"703966","r":"b52e54","f":"fe6842","o":"aa592f","y":"ffbf49",
	"w":"fffae1","t":"459aaa","c":"80fff0"
}
const LANTERN=[
	"......y......",".....oyo.....","....oywyo....","..oyyyoyyyo..",
	".###########.",".#rfyfyfyfr#.","#ofyywywyyfo#","#ofyywwwyyfo#",
	"#ofyywwwyyfo#","#ofyywywyyfo#",".#rfyfyfyfr#.",".###########.",
	"...oyyyyyo...",".....oro.....","......y......",".....rrr.....",
	".....r.r....."
]
# Half of a hood, a porcelain mask and a split brocade coat.
const KEEPER=[
	".........y","........oy","..y....#yp","..oy..#pvr","...oy#vvyy",
	"...#byyyoy","..#ysbbbyw",".#oypppvyy","#yyyyyyyww","####nnnnno",
	"..#bp#fff#","..#vb#wyy#","...#pnwwwy","...#bby#ww","..#bpyry##",
	".#bvyprpyy","#bvyp#bo#r","#ppp#bboyy","#oyy#vbp#o","#on#bvpoy#",
	".##bpponyy","..#vppony#","..#yppon##",".#oyyyn#..",".####nn#.."
]
var textures={}
var hall

func _texture(id):
	if textures.has(id): return textures[id]
	var caster=id=="keeper"
	var rows=KEEPER if caster else LANTERN
	var width=rows[0].length()*2-1 if caster else rows[0].length()
	var image=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var row=rows[y]+rows[y].reverse().substr(1) if caster else rows[y]
		for x in width:
			var k=row[x]
			if k==".": continue
			if id=="return":
				if k in ["r","f","o"]: k="t"
				elif k=="y": k="c"
			image.set_pixel(x,y,Color(PALETTE[k]))
	textures[id]=ImageTexture.create_from_image(image)
	return textures[id]

func _rect(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _pillar(img,x,y,h):
	_rect(img,x-8,y,17,h,"090f25")
	_rect(img,x-6,y,13,h,"222948")
	_rect(img,x-5,y,3,h,"454365")
	_rect(img,x+3,y,3,h,"141b38")
	for offset in [0,h-10]:
		_rect(img,x-10,y+offset,21,10,"0c1429")
		_rect(img,x-9,y+offset+1,19,6,"394165")
		_rect(img,x-8,y+offset+2,17,1,"777093")
		_rect(img,x-9,y+offset+6,19,2,"65404a")
		_rect(img,x-2,y+offset+4,5,4,"aa6843")
		_rect(img,x-1,y+offset+4,3,2,"f3b96c")

func _floor():
	# Generate the stonework once. This seed never touches encounter RNG.
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=6007
	img.fill(Color("0c1126"))
	for y in 11:
		for x in 17:
			var px=x*40-20*(y%2)
			var py=68+y*22
			_rect(img,px,py,39,21,["19223c","19213a","161e37","19213c"][rng.randi_range(0,3)])
			_rect(img,px+1,py,37,1,"262f4d")
			_rect(img,px+1,py+1,1,18,"1e2a46")
			for j in 5:
				_rect(img,px+rng.randi_range(3,28),py+rng.randi_range(3,19),rng.randi_range(2,9),1,"222945" if j%2 else "131d35")
	# Inlaid brass border and a worn octagonal seal underfoot.
	for edge in [79,294]:
		_rect(img,0,edge-4,640,9,"121830")
		for i in [-4,4]: _rect(img,0,edge+i,640,1,"59404b")
		for i in 20:
			for j in range(-3,4):
				var w=4-absi(j)
				_rect(img,16+i*32-w,edge+j,w*2,1,"865340")
	for radius in [44,48,79,82]:
		for x in range(-radius,radius+1):
			var y=radius-maxi(0,absi(x)-roundi(radius*0.42))
			for side in [-1,1]:
				_rect(img,320+x,177+side*y,1,1,"3c3347")
				_rect(img,320+side*y,177+x,1,1,"3c3347")
	for i in 8:
		var d=Vector2.from_angle(i*TAU/8)
		var pt=Vector2(320,177)+d*(64 if i%2==0 else 63)
		for j in range(-8,9):
			var w=9-absi(j)
			_rect(img,pt.x-w,pt.y+j,w*2,1,"3f3143")
			if w>2: _rect(img,pt.x-w+2,pt.y+j,w*2-4,1,"191f39")
	# Arched windows on the moonlit upper gallery.
	for x in 640:
		var span=absf(x%80-40)
		var top=34+roundi(26*(1-sqrt(maxf(0,1-pow(span/40,2)))))
		_rect(img,x,top-2,1,2,"485678")
		_rect(img,x,top,1,69-top,"344b75")
		var ridge=55+roundi(5*sin(x*0.1)+3*cos(x*0.35))
		_rect(img,x,maxi(top,ridge),1,69-maxi(top,ridge),"172947")
	_rect(img,0,65,640,4,"121833")
	_rect(img,0,65,640,1,"575272")
	for i in 9: _pillar(img,i*80,29,43)
	for x in [11,629]:
		for y in [80,155,230]: _pillar(img,x,y,74)
	for i in 17:
		_pillar(img,i*40,304,23)
		_rect(img,i*40+5,310,31,4,"37304c")
		_rect(img,i*40+5,310,31,1,"816154")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if hall==null: hall=_floor()
	g.draw_texture_rect(hall,g.SCREEN,false)
	for i in 8:
		var swing=0 if g.subtle else roundi(3*sin(g.elapsed*1.8+i))
		var p=Vector2(80+i*160+swing,95+i%2*6)
		g.draw_line(Vector2(80+i*160,60),p,Color("b18e64"),2)
		g.draw_circle(p,24,Color("ff8f3214"))
		g.sprite(_texture("brass"),p,2,Color("cfac93"))
		if g.subtle: continue
		for j in 5:
			var t=fposmod(g.elapsed*0.4+j*0.34+i,1)
			var at=p+Vector2(roundf(13*sin(t*8+i+j)),20+t*34)
			g.draw_rect(Rect2(at,Vector2(2,3)),Color(g.GOLD,(1-t)*0.56))

func enemy(g,e,p,tint):
	var lit=g.pendulum.phase=="lock"
	var time=0.0 if g.subtle or e.ice>0 else g.elapsed
	var lift=4 if lit else 0
	var bar=p+Vector2.UP*(18+lift)
	g.draw_line(bar+Vector2(-40,0),bar+Vector2(40,0),g.INK,7)
	g.draw_line(bar+Vector2(-40,0),bar+Vector2(40,0),g.GOLD,3)
	for side in [-1,1]:
		var anchor=bar+Vector2(36*side,0)
		var lamp=anchor+Vector2(roundf(sin(time*4+side)*4),22+side*lift)
		g.draw_line(anchor,lamp,g.GOLD,2)
		g.diamond(anchor,5,g.RED if lit else g.GOLD)
		g.sprite(_texture("brass"),lamp,2,tint)
	g.sprite(_texture("keeper"),p+Vector2.UP*5,3,tint)

func _crosses(p,a,b,radius):
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
	return foot.distance_squared_to(p)<=radius*radius

func _dash_ready(g,s):
	if g.dash_cd>0 or g.dash>0: return false
	var dir=g.dash_heading()
	var end=g.dash_end(dir)
	var limit=g.hunter.dash_speed*s.left
	var clipped=g.bound(g.hero+dir*limit) if limit<g.hunter.dash_speed*g.hunter.dash_duration else end
	return _crosses(s.p,g.hero,clipped,s.rules.core+g.PLAYER_RADIUS)

func _counter_tip(g,s):
	var core=s.rules.core
	if g.blade.phase=="aim" and g.blade.left<s.left:
		var fraction=clampf((s.left-g.blade.left)/g.blade.rules.duration,0.0,1.0)
		var reachable=g.blade.p.lerp(g.blade.dest,fraction)
		if _crosses(s.p,g.blade.p,reachable,core+g.blade.rules.width):
			return "回刃已对准灯芯 · 保持路线"
	if g.next_card()==g.THROW and g.manual and g.card_cd<=0:
		var point=g.cast_point(g.current(),g.THROW,g.cursor)
		if point.distance_to(s.p)<=core: return "已瞄准灯芯 · 按 E 远投反击"
	if _dash_ready(g,s): return "现在按空格 · 穿过金芯反击"
	return ""

func _chevrons(g,s):
	var dir=g.dash_heading()
	for j in 2:
		var tip=g.hero+dir*(47+12*j)
		if not g.FIELD.has_point(tip) or tip.distance_to(s.p)<32: continue
		for side in [-1,1]:
			var tail=tip-dir.rotated(0.7*side)*14
			g.draw_line(tip,tail,g.INK,8)
			g.draw_line(tip,tail,g.MINT,4)

func _hanging(g,s,locked):
	# The shadow is the target. The high lantern descends along the chain,
	# leaving its golden wick visible on the floor until the final instant.
	var t=s.progress if locked else 0.0
	var height=minf(133,maxf(0,s.p.y-99))
	var reach=Vector2(0,-height)
	if height<78:
		reach.x=(1 if s.p.x<640 else -1)*(108-height)
	var at=(s.p+reach*(1-pow(t,3))).round()
	var alpha=0.46 if at.distance_to(g.hero)<42 else 1.0
	if at.distance_to(s.p)>39:
		var d=at.direction_to(s.p)
		g.draw_dashed_line(at+d*16,s.p-d*23,Color(g.GOLD,0.65),2,6)
	if at.y>98:
		g.draw_line(Vector2(at.x,65),at,g.INK,4)
		g.draw_dashed_line(Vector2(at.x,65),at,Color("ca975a"),2,7)
	g.sprite(_texture("brass"),at,3,Color(Color.WHITE,alpha))

func _zone(g,s):
	var locked=s.phase=="lock"
	var hue=g.RED if locked else g.GOLD
	var r=s.rules.radius
	var p=s.p
	var line=p.direction_to(s.source)
	if p.distance_to(s.source)>r+50:
		g.draw_dashed_line(p+line*(r+5),s.source-line*41,Color(g.GOLD,0.55),2,9)
	g.draw_circle(p,r,Color(hue,0.14 if locked else 0.065))
	g.draw_arc(p,r,0,TAU,60,g.INK,7)
	if locked:
		g.draw_arc(p,r,0,TAU,60,hue,4)
	else:
		for i in 16:
			var a=i*TAU/16
			g.draw_arc(p,r,a+0.03,a+0.33,6,hue,3)
	if s.progress<1:
		g.draw_arc(p,r-7,-PI/2,TAU*(1-s.progress)-PI/2,60,g.WHITE if locked else hue,2)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2)
		var tip=p+d*(r-15)
		for side in [-1,1]:
			g.draw_line(tip,tip+d.rotated(side*0.61)*13,hue,4)
	_hanging(g,s,locked)
	if not locked: return
	var core=s.rules.core
	g.draw_arc(p,core,0,TAU,28,g.INK,7)
	g.draw_arc(p,core,0,TAU,28,g.GOLD,4)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2)
		g.diamond(p+d*core,5,Color("fff8cb"))
	if p.distance_to(g.hero)>26:
		g.diamond(p,12,g.INK)
		g.diamond(p,9,g.GOLD)
		g.diamond(p,4,g.WHITE)
	if _dash_ready(g,s): _chevrons(g,s)

func _returning(g,s):
	var dir=s.from_point.direction_to(s.source)
	if s.ball.distance_to(s.source)>65:
		g.draw_dashed_line(s.ball+dir*24,s.source-dir*38,Color(g.MINT,0.7),3,7)
	var tail=minf(s.ball.distance_to(s.from_point),94)
	if tail>0:
		for i in [-1,0,1]:
			var pos=s.ball+dir.orthogonal()*i*12
			var color=g.HUES[s.owner] if i==0 else g.MINT
			g.draw_line(pos,pos-dir*tail*(1-absf(i)*0.31),Color(color,0.7),3)
	g.sprite(_texture("return"),s.ball,3,Color(Color.WHITE,0.55 if s.ball.distance_to(g.hero)<37 else 1))
	if g.subtle: return
	for i in 2:
		var a=s.progress*TAU+i*PI
		g.draw_arc(s.ball,27,a,a+1.86,9,g.MINT,3)

func _shatter(g,s):
	var t=s.progress
	var radius=s.rules.radius*(1-pow(1-t,3))
	if radius>1: g.draw_arc(s.p,radius,0,TAU,48,Color(g.RED,1-t),4)
	if g.subtle: return
	for i in 12:
		var d=Vector2.from_angle(TAU*i/12)
		var at=s.p+d*radius*(0.6+i%3*0.15)+Vector2.UP*32*sin(PI*t)
		if at.distance_to(g.hero)<28: continue
		g.draw_line(at,at-d*11,Color(g.FLAME,1-t),5)
		g.diamond(at,4,Color(g.GOLD,1-t))

func draw(g):
	var s=g.pendulum
	match s.phase:
		"track","lock": _zone(g,s)
		"return": _returning(g,s)
		"impact": _shatter(g,s)

func hud(g,show_clock=true):
	var s=g.pendulum
	var msg=""
	var color=g.GOLD
	var title=""
	match s.phase:
		"track":
			title="假身引灯" if s.lured else "悬灯追踪"
			msg="等红圈锁定 · 再冲刺穿过金色灯芯"
		"lock":
			title="悬灯锁定"
			msg=_counter_tip(g,s)
			if not msg.is_empty(): color=g.MINT
			elif s.p.distance_to(g.hero)<=s.rules.radius:
				msg="离开红圈 · 或冲刺穿过金芯" if g.dash_cd<s.left else "悬灯将落 · 快离开红圈"
				color=g.RED
			else:
				msg="远投命中金芯可反击" if g.next_card()==g.THROW and g.card_cd<=0 else "已在圈外 · 冲刺穿芯可反击"
		"return","idle":
			if s.notice_left>0:
				msg=s.notice
				color=g.MINT
			elif s.index==0: msg="悬灯使将至 · 离开红圈或冲刺穿芯"
	if show_clock and not title.is_empty():
		g.mid(title,896,25,17,g.RED if s.phase=="lock" else g.GOLD,true)
		g.mid("%.1f 秒"%(ceilf(s.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty():
		g.draw_encounter_label(msg,color,s.phase=="lock" and s.p.y<175 and g.hero.y<530)
