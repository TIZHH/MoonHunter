extends RefCounted

const INK={"#":"060c24","b":"263962","s":"4278b0","v":"6451ab","m":"76e7f7","c":"49bacd",
	"w":"fff9de","o":"cc6933","g":"ffde56","d":"312853","r":"ff4755"}
const EEL=[
	".#w#........",".#gg#.......","..#og#..#g..","..#ggg##gg..",
	"..#oboggog##","..#smboovvvg",".##smmsvbsmg","#g#bssbbmcwg",
	"#ogv#ww##msg",".#ov#ggw##ms","..#bs##gbbmm","..#smmmssmbb",
	"...#ww####ww","...#bw#rrd#w","....#b#rdrdd","....#mwwwwww",
		".....#bssmmm",".....#vbggoo","......#vvggg",".......#bmmm"
]
var eel
var backdrop

func _head():
	if eel!=null: return eel
	var img=Image.create(23,EEL.size(),false,Image.FORMAT_RGBA8)
	for y in EEL.size():
		for x in 12:
			var k=EEL[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(INK[k]))
			img.set_pixel(22-x,y,Color(INK[k]))
	eel=ImageTexture.create_from_image(img)
	return eel

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=116004
	for y in 360:
		var c=Color("0b1b36").lerp(Color("394769"),clampf(1-absf(69-y)/68.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),c)
	for layer in 3:
		for x in 640:
			var y=44+layer*12+roundi(7*cos(x*0.033+layer)+4*sin(x*0.107))
			_box(img,x,y,1,14,["292d55","232a51","161f41"][layer])
	for x in [97,475]:
		for j in 22:
			var shift=-j if j<12 else 10-j
			_box(img,x+shift,46+j,3,1,"adb4e5")
		_box(img,x-12,57,10,2,"bccff8")
	for i in 2100:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(78,334)
		_box(img,x,y,rng.randi_range(3,18),1,"23395b" if i%6==0 else "142946")
	for side in [-1,1]:
		for j in 23:
			var x=320+side*roundi(273+28*sin(j*0.49+side))
			var y=89+j*11
			for row in range(-9,10):
				var w=36-2*absi(row)
				_box(img,x-w,y+row,2*w,1,"24596a" if row>=7 else "122c3d")
			for i in 11:
				var stem=x+rng.randi_range(-24,24)
				var h=rng.randi_range(6,31)
				for t in h: _box(img,stem+int(t/5),y-t,2,1,"20616b" if i%3 else "173d54")
				if i%3==0: _box(img,stem+int(h/5),y-h-4,3,8,"ad7156")
		for i in 32:
			var x=320+side*rng.randi_range(162,282)
			var y=rng.randi_range(85,310)
			for j in range(-3,4):
				var w=8-absi(j)
				_box(img,x-w,y+j,2*w if j>0 else w,1,"205965" if j<2 else "123747")
			if i%4==0:
				_box(img,x-3,y-6,7,4,"7161a4")
				_box(img,x-1,y-8,3,6,"c192d4")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if backdrop==null: backdrop=_paint()
	g.draw_texture_rect(backdrop,g.SCREEN,false)
	if g.subtle: return
	for i in 64:
		var t=fposmod(g.elapsed*1.64+i*0.719,1)
		var p=Vector2(28+(163*i)%1224,113+(87*i)%465)
		if t<0.7:
			var q=p+Vector2(41,-142)*(0.7-t)
			g.draw_line(q,q+Vector2(4,-15),Color("9ad9fc50"),1)
		else:
			var r=2+(t-0.7)*28
			g.draw_line(p-Vector2(r,0),p+Vector2(r,0),Color("73cce877"),2)

func _bolt(g,a,b,c,seed_index):
	var d=a.direction_to(b).orthogonal()
	var previous=a
	for i in range(1,7):
		var offset=0 if i==6 else (5 if (i+seed_index)%2 else -5)
		var p=a.lerp(b,i/6.0)+d*offset
		g.draw_line(previous,p,c,3)
		previous=p

func _body(g,p,tint):
	var f=g.marsh
	var c=g.MINT if f.friendly else g.GOLD
	var wave=0 if g.subtle else g.elapsed*7
	for i in range(9,-1,-1):
		var at=p+Vector2(roundi(sin(wave+i*0.44)*i*3),15+i*2-i*i*0.29)
		var r=11-i
		g.draw_circle(at,r+2,g.INK)
		g.draw_circle(at,r,Color("475caf")*tint)
		g.diamond(at+Vector2.UP*r,maxf(2,r*0.55),c)
	g.sprite(_head(),p+Vector2.UP*6,2,tint)
	if f.phase=="charge" and f.progress>0.5:
		var offset=0 if g.subtle else int(g.elapsed*16)
		_bolt(g,p+Vector2(-19,-23),p+Vector2(19,-23),c,offset)

func enemy(g,e,p,tint):
	_body(g,p,tint)

# Cyan ripples show which pursuers have stepped into the water.
func contact(g,e,p):
	if e.get("bound_until",0)>g.elapsed:
		var top=p-Vector2(0,e.r+23)
		for side in [-1,1]:
			var b=top+Vector2(side*10,0 if g.subtle else roundf(sin(g.elapsed*20)*3)*side)
			g.diamond(b,6,g.INK)
			g.diamond(b,4,g.GOLD)
		g.draw_line(top-Vector2(3,-5),top+Vector2(3,-1),g.MINT,3)
		g.draw_line(top+Vector2(3,-1),top-Vector2(2,5),g.MINT,3)
	elif g.marsh.phase in ["charge","fly"] and g.marsh_surge.in_pool(g,e):
		g.draw_arc(p,e.r+6,PI*0.18,PI*0.82,12,g.INK,6)
		g.draw_arc(p,e.r+6,PI*0.18,PI*0.82,12,g.MINT,3)

func _path(g,f,goal,end,width,c,live):
	var d=f.p.direction_to(end)
	if d==Vector2.ZERO: return
	var axis=d.orthogonal()*width
	g.draw_line(f.p,end,Color(c,0.17 if live else 0.07),2*width)
	for side in [-1,1]:
		var edge=axis*side
		if live: g.draw_line(f.p+edge,end+edge,g.MINT,3)
		else: g.draw_dashed_line(f.p+edge,end+edge,Color(c,0.8),2,8)
	g.draw_arc(end,width,d.angle()-PI/2,d.angle()+PI/2,24,Color(g.MINT if live else c,0.7),2)
	var tip=goal-d*17
	if goal.distance_to(f.p)>57:
		g.draw_line(f.p+d*32,tip,g.INK,5)
		g.draw_line(f.p+d*32,tip,c,2)
		for side in [-1,1]:
			g.draw_line(tip,tip-d.rotated(side*0.6)*14,c,4)
	if end.distance_to(goal)>15: g.draw_dashed_line(goal,end,c,3,8)
	g.draw_arc(goal,13,0,TAU,12,g.INK,6)
	g.draw_arc(goal,13,0,TAU,12,c,3)
	if live: _bolt(g,f.p,end,c,int(f.progress*12))

func world(g):
	var f=g.marsh
	if f.phase in ["idle","rest"]: return
	var s=g.marsh_surge
	var r=f.rules.radius
	var c=g.MINT if f.friendly else (g.GOLD if f.phase=="rise" else g.RED)
	g.draw_circle(f.p,r,Color("20749a50"))
	g.draw_circle(f.p,r,Color(c,0.16 if f.phase=="shock" else 0.06))
	for i in 3:
		var t=(i+0.45)/3.0 if g.subtle else fposmod(g.elapsed*0.56+i/3.0,1)
		g.draw_arc(f.p,r*(0.25+t*0.74),0,TAU,48,Color("71dbe7",0.45*(1-t)),2)
	if f.phase in ["fly","shock"] and f.friendly:
		_path(g,f,s.goal,s.end,s.width,g.HUES[s.partner] if s.partner>=0 else g.MINT,true)
	elif f.phase=="charge":
		var aimed=s.preview(g)
		var cast=s.skill_goal(g)
		if aimed!=Vector2.ZERO:
			var lane=s.span(g,aimed)
			_path(g,f,aimed,lane[0],lane[1],g.MINT,false)
		if cast!=Vector2.ZERO and (aimed==Vector2.ZERO or cast.distance_to(aimed)>8):
			var lane=s.span(g,cast)
			_path(g,f,cast,lane[0],lane[1],g.GOLD,false)
	g.draw_arc(f.p,r,0,TAU,96,g.INK,7)
	g.draw_arc(f.p,r,0,TAU,96,c,3)
	if f.phase=="charge":
		if f.progress>0.001: g.draw_arc(f.p,r-6,-PI/2,f.progress*TAU-PI/2,96,g.GOLD,4)
		if f.frozen:
			for i in 12: g.diamond(f.p+Vector2.from_angle(i*PI/6)*r,5,g.HUES[g.CROW])
	elif f.phase=="shock":
		for i in (6 if g.subtle else 12):
			var d=Vector2.from_angle(i*TAU/(6 if g.subtle else 12))
			_bolt(g,f.p+d*22,f.p+d*(r-7),Color(c,1-f.progress*0.8),i)
	elif f.phase=="fly" and (f.foe==null or f.foe.hp<=0):
		_body(g,f.at,g.WHITE)

func overlay(g):
	var f=g.marsh
	if f.phase!="charge": return
	var aimed=g.marsh_surge.preview(g)!=Vector2.ZERO
	var goal=g.marsh_surge.skill_goal(g)
	if goal!=Vector2.ZERO and goal.distance_to(g.hero)>28:
		g.draw_circle(goal,11,g.INK)
		g.mid("E",goal.x,goal.y+6,16,g.GOLD,true)
	var c=g.MINT if aimed else g.GOLD
	for i in 4:
		var angle=(i+0.5)*PI/2
		if (f.p+Vector2.from_angle(angle)*33).distance_to(g.hero)<25: continue
		g.draw_arc(f.p,33,angle-0.24,angle+0.24,8,g.INK,6)
		g.draw_arc(f.p,33,angle-0.24,angle+0.24,8,c,3)

func hud(g,show_hint=true):
	var f=g.marsh
	var s=g.marsh_surge
	var title=""
	var msg=""
	var c=g.GOLD
	if f.phase=="charge":
		title="延缓放电" if f.frozen else "即将放电"
		var inside=g.hero.distance_to(f.p)<=f.rules.radius
		var ready=s.skill_goal(g)!=Vector2.ZERO
		var aimed=s.preview(g)!=Vector2.ZERO
		if inside: c=g.RED
		if inside and f.left<0.76:
			msg="快出红圈 · 或冲刺躲过放电"
		else:
			msg="按住左键击飞雷鳗" if not aimed else "已瞄准 · 左键沿青线击飞"
			if ready:
				msg+=" / E 聚风拉回" if g.next_card()==g.WIND else " / E 远投推开"
			elif inside: msg+=" · 或离开红圈"
			elif g.current()==g.FOX and not aimed: msg="靠近按住左键挥刀击飞 · 或留在圈外"
	elif f.phase=="rise":
		title="水面异动"
		msg="引追兵入水 · 击飞雷鳗电晕脚下有青弧的敌人"
	elif s.notice_left>0:
		c=g.MINT
		msg=s.notice
	elif f.friendly:
		c=g.MINT
		msg="水洼反击 · 后备"+g.MASKS[s.partner]+s.rules.tips[s.partner] if s.partner>=0 else "雷鳗上岸"
	elif f.phase=="idle" and f.index==0:
		msg="按住左键瞄准雷鳗 · 击飞上岸或离开水洼"
	if not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty():
		g.draw_encounter_label(msg,c,f.p.y<212 and g.hero.y<514)
