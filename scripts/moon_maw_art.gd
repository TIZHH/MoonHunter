extends RefCounted

const PALETTE={
	"#":"06081d","d":"191935","b":"2c3059","s":"555899","l":"858ac1",
	"r":"cc315c","v":"6d274c","w":"fff2cb","y":"ffbb53","o":"ae6338",
	"t":"8ec5d8","g":"fff3a3","m":"ed6ca4"
}
const UPPER=[
	"..##...........","..#w#.........#","..#tw#.......#g",
	"..#ltw#....##gy","..#sltw####sygo","..#bslttslsgyo#",
	".##bdbssttsso#y","#slbdbbblsls##g","#blsslbbbslsb#o",
	".#bsltsso#bssbd","..#db#wwyo#bddd",".#bsv##ggyr#ddv",
	"#ssbbvv###vbbvv","#sldbbvrrvmrrmm","#bsbvrwwgwwwgww",
	".#vrrwtwwtw#wt#",".#vr#wt#wt#.wt.",
	".#v#wt#..w..#..","..##wt#........","...#w#........."
]
const LOWER=[
	".....#w#.......","..##.#tw#......",".#vr##tw#.#w#..",
	".#bvr#ttw##tw#w","..#bvrwwwwwwwww","..#sbvrrrrrmrrr",
	"...#sbboovvvvvv","...#lsbbbooovvv","....##ssbdbbooy",
		"......#bbdsbd#y",".......##bbd###",".........###..."
]
var cave
var upper
var lower

func _jaw(rows):
	var half=rows[0].length()
	var img=Image.create(half*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in half:
			var key=rows[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(PALETTE[key]))
			img.set_pixel(2*half-2-x,y,Color(PALETTE[key]))
	return ImageTexture.create_from_image(img)

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _rib(img,x,y,side,h):
	for i in h:
		var t=float(i)/h
		var a=x+roundi(side*h*(0.6*t*t-0.13*t))
		var w=maxi(1,roundi(6*(1-t*t)))
		_block(img,a-w-1,y-i,w*2+3,1,"090e23")
		_block(img,a-w,y-i,w*2,1,"544969")
		_block(img,a-w,y-i,w,1,"84728c")
		_block(img,a-w,y-i,1,1,"bd9a9a")
		if i==5 or i==8: _block(img,a-w,y-i,w*2,1,"5b334b")

func _den():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=104092
	img.fill(Color("0c112b"))
	# Scalloped slate around a low moon. Three layers of stone frame
	# an open floor, leaving the volley lanes unbroken.
	for y in range(30,101):
		var light=Color("292347").lerp(Color("6b4568"),(y-30)/70.0)
		img.fill_rect(Rect2i(0,y,640,1),light)
	for y in range(-28,29):
		var w=roundi(sqrt(29*29-y*y))
		_block(img,419-w,69+y,2*w+1,1,"d9a394")
		if y>-18: _block(img,430-w,64+y,2*w+1,1,"573657")
	for i in 23:
		_block(img,rng.randi_range(315,452),rng.randi_range(65,91),rng.randi_range(9,69),2,"85526b")
	for x in 640:
		var h=roundi(66+sin(x*0.047)*9+sin(x*0.237)*3)+rng.randi_range(0,3)
		_block(img,x,h,1,324-h,"29213f")
		_block(img,x,h+13,1,324-h,"131a34")
	for i in 500:
		var x=rng.randi_range(18,614)
		var y=rng.randi_range(83,317)
		var w=rng.randi_range(6,24)
		for j in rng.randi_range(2,7):
			_block(img,x+j,y+j,w,1,"19213d" if j else "242947")
	# Scored stone in the centre of the nest.
	for i in 22:
		var a=rng.randf_range(0,TAU)
		for j in 3:
			var r=rng.randi_range(56,132)
			for k in 23:
				var q=Vector2.from_angle(a+j*0.044+k*0.004)*(r+k)
				_block(img,320+q.x,187+q.y*0.75,2,1,"0c132b")
	for edge in [0,1]:
		for i in 16:
			var x=rng.randi_range(7,29)
			var y=53+i*18
			x=640-x if edge else x
			_block(img,x-22,y,44,22,"090e24")
			_block(img,x-18,y+2,36,16,"242543")
			_block(img,x-15,y+2,30,3,"413751")
			if i%2: _rib(img,x,y+11,-1 if edge else 1,rng.randi_range(31,46))
	for i in 14:
		_rib(img,62+i*39,330,1 if i<7 else -1,rng.randi_range(16,32))
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if cave==null: cave=_den()
	g.draw_texture_rect(cave,g.SCREEN,false)
	if g.subtle: return
	for i in 24:
		var t=fmod(g.elapsed*0.4+i*0.17,1.0)
		var x=(45 if i%2 else 1235)+sin(t*3+i)*27
		var y=146+floori(i/2.0)*44-63*t
		g.draw_rect(Rect2(x,y,3,4),Color("f79b78",0.75*sin(t*PI)))

func enemy(g,e,p,tint):
	if upper==null:
		upper=_jaw(UPPER)
		lower=_jaw(LOWER)
	var f=g.maw
	var inhale=f.phase=="draw"
	var primed=f.phase=="lock"
	var pulse=0 if g.subtle else roundi(sin(g.elapsed*9)*2)
	var gap=1
	if inhale: gap=6+roundi(f.progress*8)+pulse
	elif primed: gap=16
	var at=p+Vector2(0,7)
	g.draw_circle(at,33,Color("52132e"))
	g.draw_circle(at,28,Color("210b25"))
	g.draw_circle(at,22,Color("0b071b"))
	if primed:
		g.draw_circle(at,9+f.progress*9,Color("b02142"))
		g.diamond(at,7+f.progress*7,g.RED)
		g.diamond(at,3+f.progress*4,g.WHITE)
	elif inhale:
		for i in 3:
			var u=Vector2.from_angle(TAU*i/3+(0 if g.subtle else g.elapsed*4))
			g.diamond(at+u*15,3,Color("b5456b"))
	g.sprite(upper,p-Vector2(0,13+gap*0.64),3,tint)
	g.sprite(lower,p+Vector2(0,14+gap),3,tint)
	g.draw_rect(Rect2(p+Vector2(-34,51),Vector2(68,8)),g.INK)
	g.draw_rect(Rect2(p+Vector2(-32,53),Vector2(64*clampf(float(e.hp)/e.maxhp,0,1),4)),g.MINT if e.weak>0 else g.RED)
	if f.phase=="recover" and e.weak>0:
		for i in [-1,1]:
			var q=p+Vector2(i*39,-26+pulse)
			g.diamond(q,8,g.INK)
			g.diamond(q,6,g.MINT)

func _status(g,e):
	if e.ice>0: return g.HUES[g.CROW]
	if e.burn>0: return g.FLAME
	return g.GOLD

func _draw_food(g,f):
	for e in f.members:
		if e.hp<=0 or not e.has("maw_food"): continue
		var c=_status(g,e)
		# The outer two food slots approach at different angles. Follow
		# their individual landing marks, then lead into the jaws.
		var point=e.maw_end if e.p.distance_to(e.maw_end)>54 else f.source
		var d=e.p.direction_to(point)
		var start=e.p+d*(e.r+5)
		var end=point-d*(f.rules.radius+2) if point==f.source else point
		if (end-start).dot(d)<5: continue
		g.draw_line(start,end,Color(g.INK,0.8),5)
		g.draw_dashed_line(start,end,c,2,6)
		if e.ice>0: continue
		var n=ceili(start.distance_to(end)/75)
		for i in n:
			var t=0.6 if g.subtle else fposmod(g.elapsed*2,1.0)
			var q=start.lerp(end,(i+t)/n)
			if q.distance_to(g.hero)<23: continue
			for side in [-1,1]: g.draw_line(q-d.rotated(side*0.63)*9,q,c,3)

func _ray(g,f,v):
	if v.length_squared()<0.01: return
	var d=v.normalized()
	var room=g.FIELD.grow(16)
	var length=v.length()*6
	for axis in 2:
		if absf(d[axis])<0.00001: continue
		var edge=room.position[axis] if d[axis]<0 else room.end[axis]
		length=minf(length,(edge-f.source[axis])/d[axis])
	if length<=6: return
	var end=f.source+d*length
	var foot=Geometry2D.get_closest_point_to_segment(g.hero,f.source,end)
	var risk=g.hero.distance_to(foot)<=g.SHOT_HIT_RADIUS
	g.draw_line(f.source,end,Color(g.RED,0.14 if risk else 0.065),2*g.SHOT_HIT_RADIUS)
	g.draw_line(f.source,end,g.INK,5)
	if risk: g.draw_line(f.source,end,g.RED,3)
	else: g.draw_dashed_line(f.source,end,g.RED,2,10)
	var phase=0.5 if g.subtle else f.progress
	for i in ceili(length/143):
		var step=76+i*143+phase*54
		if step>length: break
		var q=f.source+d*step
		if q.distance_to(g.hero)<22: continue
		for side in [-1,1]:
			var tip=q-d.rotated(side*0.57)*10
			g.draw_line(tip,q,g.INK,5)
			g.draw_line(tip,q,g.WHITE if risk else g.RED,2)

func world(g):
	var f=g.maw
	if f.phase=="draw": _draw_food(g,f)
	elif f.phase=="lock":
		for v in f.rays: _ray(g,f,v)

func _food_mark(g,e):
	var c=_status(g,e)
	var r=e.r+6
	for side in [-1,1]:
		var angle=0 if side==1 else PI
		var q=e.p+Vector2(side*r,0)
		if q.distance_to(g.hero)<18: continue
		g.draw_arc(e.p,r,angle-0.64,angle+0.64,8,g.INK,5)
		g.draw_arc(e.p,r,angle-0.64,angle+0.64,8,c,2)
	var at=e.p+Vector2(0,-e.r-23)
	if at.y<79 or at.distance_to(g.hero)<24: return
	g.diamond(at,10,g.INK)
	if e.ice>0:
		for i in 3:
			var d=Vector2.from_angle(i*PI/3+PI/2)*7
			g.draw_line(at-d,at+d,c,2)
	elif e.burn>0:
		g.diamond(at-Vector2(0,1),7,c)
		g.diamond(at+Vector2(0,2),4,g.GOLD)
	else:
		g.diamond(at,6,c)
		g.diamond(at,3,g.INK)

func overlay(g):
	var f=g.maw
	if f.phase=="draw":
		for e in f.members:
			if e.hp>0 and e.has("maw_food"): _food_mark(g,e)
	elif f.phase=="lock":
		# Bright pips sit on the mouth rim where the volley exits, not
		# above the telegraph. One pip per shot, including the outermost.
		for v in f.rays:
			var q=f.source+v.normalized()*(f.rules.radius+9)
			if q.distance_to(g.hero)<20: continue
			g.diamond(q,6,g.INK)
			g.diamond(q,4,g.RED)
			g.diamond(q,2,g.WHITE)

func _food_hint(g,f):
	var left=0
	var iced=0
	var hot=0
	for e in f.members:
		if e.hp<=0 or not e.has("maw_food"): continue
		left+=1
		if e.ice>f.left: iced+=1
		elif e.burn>f.left: hot+=1
	var count=g.feast.can_pull(g)
	if count>0: return "按 E 聚风抢回 %d 只 · 清空触发后备援击"%count
	if left==0: return "食物已清空 · 等待后备援击"
	if iced==left: return "食物已冻住 · 无法吞食，准备追击"
	if hot>0: return "燃烧的追兵会反噬 · 清掉其余食物"
	if f.index==1: return "击杀或冻住金标追兵 · 清空触发后备援击"
	return "击杀或冻结食物阻止吞食 · 点火可反噬"

func hud(g,show_hint=true):
	var f=g.maw
	var c=g.GOLD
	var msg=""
	var title="吞月吸食"
	if f.phase=="draw":
		title="吸食 × %d"%f.members.size()
		msg=_food_hint(g,f)
		if g.feast.notice_left>0: msg=g.feast.notice
	elif f.phase=="lock":
		c=g.RED
		title="吞 %d · %d 弹"%[f.eaten,f.rays.size()]
		msg="假身诱喷 · 避开红线" if f.lured else "侧移到红线之间 · 远离兽口"
	else:
		c=g.MINT
		title="空腹" if f.eaten==0 else "喷吐结束"
		if g.feast.notice_left>0: msg=g.feast.notice
		elif f.notice_left>0: msg=f.notice
		elif f.phase=="idle" and f.index==0:
			c=g.GOLD
			msg="吞月兽吸食追兵 · 抢走食物能减少喷弹"
	if f.phase!="idle":
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty():
		g.draw_encounter_label(msg,c,f.source.y<182 and g.hero.y<505)
