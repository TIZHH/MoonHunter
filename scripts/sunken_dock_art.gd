extends RefCounted

const COLORS={"#":"070e24","d":"232238","b":"2b4271","s":"598eb7","c":"62defa",
	"w":"fff7da","a":"834332","o":"ca7939","g":"ffcc61","r":"c43145","v":"5a385b"}
const PATINA={"a":"215b65","o":"2f9e99","g":"66ffd9"}
const STRIKER=[
	"..........##",".........#gg","........#go#",".....####ogg",
	"....#socgogg","...#sbcogbbc","..#sbbogowcg",".#ssbdadoocg",
	".#bgowgwgggo","#gogaoaaaadd","#aad###ww###",".#bd#.#cc#..",
	".#sbg####ddg",".#bgoogaoggc","#obbooagwrgr","#gbbo#dorrvg",
	"#ocbo#sbbvgg","#gggo#csgogo","#aao##doggbb",".###v##boocb",
	"...#r##dbbgg","...#bgggbbog","..#bboobbbo#","..#bag####b#",
	"..#obbd#..##",".#######...."
]
const BRONZE=[
		"........##",".......#go",".......#o#","......#ggg",
		".....#wgog","....#wggoa","...#wgoaag","...#go#c#o",
		"...#ogoaag","...#aggggo","..#wgoogoa","..#goagago",
		".#wgoagogo","#ggggggggg","#aooaaaaaa",".#########",
		"........#g","........#o",".........#"
]
var scene
var sprites={}

# Quantize the brass body to 32 bearings. Its strike lane always keeps the
# exact simulation direction. Cache the nearest-neighbour pixels once.
func _icon(rows,angle=-1,turned=false):
	var key=angle+(32 if turned else 0)
	if sprites.has(key): return sprites[key]
	var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var a=0.0 if angle<0 else PI/2-angle*TAU/32
	for y in 32:
		for x in 32:
			var uv=Vector2(x-16,y-16).rotated(a).round()
			var j=int(uv.y)+int(rows.size()/2)
			var i=rows[0].length()-1-absi(int(uv.x))
			if j<0 or j>=rows.size() or i<0: continue
			var pixel=rows[j][i]
			if pixel==".": continue
			img.set_pixel(x,y,Color(PATINA[pixel] if turned and PATINA.has(pixel) else COLORS[pixel]))
	sprites[key]=ImageTexture.create_from_image(img)
	return sprites[key]

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _pier(img,rng,x,y,w,h):
	_box(img,x-2,y-3,w+5,h+9,"09162d")
	for j in range(y,y+h,10):
		_box(img,x,j,w,9,"212841" if rng.randi()%2 else "252e4b")
		_box(img,x,j,w,1,"354362")
		for i in 3:
			_box(img,x+rng.randi_range(0,w-23),j+2+i*2,rng.randi_range(6,23),1,"18253c")
		for dx in [3,w-5]: _box(img,x+dx,j+3,2,2,"56637c")
	for dx in [0,w-3]:
		for dy in [1,h-8]:
			_box(img,x+dx-4,y+dy-5,10,14,"0e162c")
			_box(img,x+dx-3,y+dy-4,8,6,"62474c")
			_box(img,x+dx-3,y+dy-4,8,2,"b57558")

func _port():
	var rng=RandomNumberGenerator.new()
	rng.seed=112007
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	for y in 360:
		var c=Color("0b1933").lerp(Color("214b64"),clampf(1.0-absf(y-64)/73.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),c)
	for i in 1700:
		var x=rng.randi_range(0,625)
		var y=rng.randi_range(40,317)
		_box(img,x,y,rng.randi_range(3,19),1,"16405a" if i%4==0 else "122d47")
	# Roofed bell towers, hanging ropes and broken light on the water.
	for x in range(20,640,85):
		for dy in 17:
			var h=8+dy+maxi(0,dy-10)
			_box(img,x-h,36+dy,2*h,1,"101c35" if dy<15 else "395474")
		for side in [-1,1]:
			_box(img,x+side*17-2,52,5,22,"141934")
			_box(img,x+side*17,53,2,21,"594151")
		_box(img,x-1,52,3,10,"935546")
		for j in 9:
			_box(img,x-3-int(j/3),58+j,7+2*int(j/3),1,"bb7548" if j%5 else "ffcf79")
		_box(img,x-7,67,15,2,"f4af5d")
		for j in 8:
			_box(img,x+rng.randi_range(-8,2),74+j*3,rng.randi_range(2,11),1,"755350" if j<4 else "3d4458")
	for x in [8,536]: _pier(img,rng,x,94,96,180)
	_pier(img,rng,115,154,410,50)
	for y in [95,207]: _pier(img,rng,292,y,56,60)
	for y in [83,311]:
		for x in range(0,640,40):
			for j in 40:
				_box(img,x+j,y+roundi(6*sin(j*PI/40)),1,2,"685154")
			_box(img,x-3,y-7,7,17,"342c42")
			_box(img,x-3,y-8,7,3,"ab755c")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if scene==null: scene=_port()
	g.draw_texture_rect(scene,g.SCREEN,false)
	if g.subtle: return
	for i in 24:
		var t=fmod(g.elapsed*0.43+i*0.39,1.0)
		var p=Vector2(227+i*34,202+(i*53)%87+roundf(12*t)+226*(i%2))
		g.draw_line(p,p+Vector2(16,0),Color("82bdd0",0.37*sin(t*PI)),2)

func enemy(g,e,p,tint):
	var f=g.dock
	var d=1 if p.x<g.CENTER.x else -1
	var lift=f.progress if f.phase=="warn" else 0.0
	var axis=Vector2(d,0).rotated(d*(-0.18-lift*1.8))
	var arm=p+Vector2(d*17,4)
	var head=arm+axis*28
	var offset=axis.orthogonal()*10
	g.sprite(_icon(STRIKER),p,2,tint)
	g.draw_line(arm-axis*6,head,g.INK,8)
	g.draw_line(arm-axis*6,head,Color("cb8048"),4)
	g.draw_line(head-offset,head+offset,g.INK,16)
	g.draw_line(head-offset,head+offset,Color("954238"),11)
	for side in [-1,1]:
		var q=head+offset*side
		g.draw_line(q-axis*6,q+axis*6,g.GOLD,4)
	g.diamond(head,4,g.WHITE)
	var at=p+Vector2(-32,40)
	var health=clampf(float(e.hp)/e.maxhp,0,1)
	g.draw_rect(Rect2(at-Vector2(2,2),Vector2(68,9)),g.INK)
	g.draw_rect(Rect2(at,Vector2(64*health,5)),g.MINT if e.weak>0 else g.RED)

func _active(f,k):
	return f.phase in ["warn","ring"] and not k.spent

func _visible(f,k,i):
	return (_active(f,k) and not k.fired[i]) or k.flashes[i]>0

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<23: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.7)*12
		g.draw_line(q,p,g.INK,7)
		g.draw_line(q,p,c,3)

func _lane(g,f,k,i):
	var start=f.bells[i]
	var finish=k.end_point(g,i)
	var d=k.dir[i]
	var length=start.distance_to(finish)
	if length<2: return
	var ally=k.owner[i]>=0
	var pending=g.bell_kind==g.DOCK and i==1 and not k.fired[0] and not ally
	var c=g.MINT if ally else (g.GOLD if f.phase=="warn" or pending else g.RED)
	if pending:
		# This lane retargets after bell one. Only locked lanes get a solid fill.
		g.draw_dashed_line(start,start+d*minf(length,112),Color(c,0.70),2,7)
		_arrow(g,start+d*90,d,c)
		return
	var r=k.width(i)
	var flash=k.flashes[i]>0
	g.draw_line(start,finish,Color(c,0.23 if flash else 0.11),2*r)
	for side in [-1,1]:
		var delta=d.orthogonal()*r*side
		if flash or f.phase=="ring":
			g.draw_line(start+delta,finish+delta,Color(c,0.8),3 if flash else 2)
		else: g.draw_dashed_line(start+delta,finish+delta,Color(c,0.72),2,9)
	if flash:
		var t=clampf(1-k.flashes[i]/k.rules.flash,0,1)
		g.draw_line(start,finish,Color(g.WHITE,1-t*0.76),5)
		var mask=k.owner[i] if k.encore and i==0 else k.partner[i]
		var hue=g.HUES[mask] if ally and mask>=0 else c
		for j in (1 if g.subtle else 5):
			var p=start.lerp(finish,fposmod(t+j*0.2,1))
			for side in [-1,1]:
				g.draw_line(p,p-d*9+d.orthogonal()*r*side,hue,4)
	else:
		var n=maxi(1,floori(length/96))
		for j in n:
			var t=0.58 if g.subtle else 0.25+0.65*fposmod(g.elapsed*1.7,1.0)
			_arrow(g,start.lerp(finish,(j+t)/n),d,c)

func _bell(g,f,k,i):
	var p=f.bells[i]
	var live=_visible(f,k,i)
	var d=k.dir[i] if live else Vector2.DOWN
	if d==Vector2.ZERO: d=Vector2.DOWN
	var ally=live and k.owner[i]>=0
	var facing=posmod(roundi(d.angle()*32/TAU),32)
	var pending=g.bell_kind==g.DOCK and i==1 and not k.fired[0]
	var color=g.MINT if ally else (g.RED if f.phase=="ring" and not pending else g.GOLD)
	var tint=g.WHITE if live else Color("8d9fb7")
	if g.hero.distance_to(p)<34: tint.a=0.66
	g.draw_circle(p,26,Color("090e25dc"))
	g.sprite(_icon(BRONZE,facing,ally),p,2,tint)
	if not live: return
	_arrow(g,p+d*37,d,color)
	var mask=k.owner[i] if k.encore and i==0 else k.partner[i]
	if ally and mask>=0:
		var at=p-d*23
		g.diamond(at,9,g.INK)
		g.diamond(at,6,g.HUES[mask])
		g.diamond(at,3,g.WHITE)
	if f.phase!="ring" or k.fired[i]: return
	var fraction=clampf(f.radius/p.distance_to(f.p),0,1)
	if fraction>0.001:
		g.draw_arc(p,26,-PI/2,TAU*fraction-PI/2,38,color,3)

func _ring(g,f):
	var r=f.radius
	if r<2: return
	var count=clampi(ceili(r*0.42),48,300)
	if f.hit:
		g.draw_arc(f.p,r,0,TAU,count,Color("9e8fb6b0"),3)
		return
	g.draw_arc(f.p,r,0,TAU,count,Color(g.RED,0.33),2*f.rules.width)
	g.draw_arc(f.p,r,0,TAU,count,g.INK,8)
	g.draw_arc(f.p,r,0,TAU,count,g.RED,5)
	if r<44: return
	if not g.subtle: g.draw_arc(f.p,r-f.rules.width,0,TAU,count,Color("ffb38ec8"),2)
	var n=maxi(8,roundi(r*TAU/96))
	for j in n:
		var d=Vector2.from_angle(j*TAU/n)
		var p=f.p+d*(r+7)
		if g.FIELD.has_point(p): _arrow(g,p,d,g.WHITE)

func world(g,warning_radius=44):
	var f=g.dock
	var k=g.chimes
	for i in f.bells.size():
		if _visible(f,k,i): _lane(g,f,k,i)
	for i in f.bells.size(): _bell(g,f,k,i)
	if f.phase=="ring": _ring(g,f)
	elif f.phase=="warn":
		g.draw_arc(f.p,warning_radius,0,TAU,36,g.INK,6)
		if f.progress<1: g.draw_arc(f.p,warning_radius,-PI/2,TAU*(1-f.progress)-PI/2,36,g.GOLD,4)
		for i in 8:
			var d=Vector2.from_angle(i*PI/4)
			_arrow(g,f.p+d*(warning_radius+13),d,g.GOLD)

func overlay(g):
	var f=g.dock
	var k=g.chimes
	if not _active(f,k): return
	var cast=k.skill_target(g)
	for i in f.bells.size():
		if not k.available(g,i): continue
		var aimed=k.preview(g,i)
		var p=f.bells[i]
		var c=g.MINT if aimed else g.GOLD
		for j in 4:
			var angle=PI/4+j*PI/2
			var at=p+Vector2.from_angle(angle)*32
			if g.hero.distance_to(at)<27: continue
			g.draw_arc(p,32,angle-0.25,angle+0.25,6,g.INK,6)
			g.draw_arc(p,32,angle-0.25,angle+0.25,6,c,3)
		if i==cast:
			var at=p+Vector2.UP*41
			if at.distance_to(g.hero)<32: at=p+Vector2.DOWN*41
			if at.distance_to(g.hero)<24: continue
			g.draw_circle(at,12,g.INK)
			g.mid("E",at.x,at.y+6,16,g.GOLD,true)

func _hint(g,f,k,turned):
	if f.phase=="ring" and not f.hit:
		var distance=g.hero.distance_to(f.p)-f.radius
		var last=f.p.distance_to(f.bells[0]) if turned==2 else f.rules.radius
		if distance>=0 and distance<=118 and g.hero.distance_to(f.p)<=last+g.PLAYER_RADIUS+f.rules.width:
			return "空格冲穿主环" if g.dash_cd<=0 else "远离红色主环 · 等冲刺就绪"
	if _active(f,k):
		if turned==2:
			if k.notice_left>0: return k.notice
			return "双钟已转 · 主环碰钟才消散"
		if f.phase=="ring" and f.p.distance_to(f.bells[0])-f.radius<147:
			for i in f.bells.size():
				if k.owner[i]>=0: continue
				var a=f.bells[i]
				var b=k.end_point(g,i)
				var q=a if a==b else Geometry2D.get_closest_point_to_segment(g.hero,a,b)
				if q.distance_to(g.hero)<=k.width(i)+g.PLAYER_RADIUS:
					return "侧移离开红线 · 副钟即将发波"
		var msg="左键瞄副钟转向" if turned==0 else "再转一钟 · 消环并使击钟人易伤"
		if turned==1 and k.notice_left>0: msg=k.notice
		if k.skill_target(g)>=0: msg+=" / E 转向"
		elif g.current()==g.STAG and turned==0: msg+=" / 钟旁雷柱也能传电"
		elif f.phase=="warn" and turned==0: msg+=" · 双钟齐反可破防"
		return msg
	if f.phase=="idle" and f.notice_left>0: return f.notice
	if k.notice_left>0: return k.notice
	if f.phase=="ring" and not f.hit: return "副钟已响 · 仍要躲开红色主环"
	if f.notice_left>0: return f.notice
	if f.phase=="idle" and f.index==0:
		if g.current()==g.FOX and g.imprint_form(g.FOX)==g.growth.WIDE: return "站在两钟之间 · 左键满月斩可同时转向"
		return "左键瞄副钟反打 · 空格冲穿主环"
	return ""

func hud(g,show_hint=true):
	var f=g.dock
	var k=g.chimes
	var turned=int(k.owner[0]>=0)+int(k.owner[1]>=0)
	var c=g.GOLD
	if f.phase!="idle":
		var title="转钟 %d / 2"%turned
		var left=f.left
		# One continuous countdown to the instant both bells sound.
		if f.phase=="warn":
			left+=f.p.distance_to(f.bells[0])*f.rules.ring/f.rules.radius
		if f.phase=="ring":
			if turned==2 and g.hero.distance_to(f.p)>f.p.distance_to(f.bells[0])+g.PLAYER_RADIUS+f.rules.width:
				c=g.MINT
			elif not f.hit or (not k.spent and turned<2): c=g.RED
			if k.spent: title="余波"
			else: left=maxf(0.0,f.bells[0].distance_to(f.p)-f.radius)*f.duration/f.rules.radius
		elif f.phase=="rest":
			c=g.MINT if k.duet else g.GOLD
			title="双钟易伤" if k.duet else "收锤"
		elif turned==2: c=g.MINT
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(left*10)/10),896,48,16,g.WHITE,true)
	if show_hint:
		var msg=_hint(g,f,k,turned)
		if not msg.is_empty(): g.draw_encounter_label(msg,c)
