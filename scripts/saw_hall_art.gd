extends RefCounted

const PAL={"#":"070b21","b":"273560","s":"5676ad","m":"99c6dc","w":"fff7d4",
	"o":"af5b36","g":"ffc655","v":"552e60","r":"dc3855","d":"1c1940"}
const THROWER=[
	"...........#",".........##g","....#...#gog","...#w#.#goog",
	"..#mw###sbgg",".#mm#ssbbsgw","#wm#bsbssmgw","#s#bssgwwggo",
	"#b##ogodb###",".#gobb##wrr#",".#mgbbd###gg","..#mgbsbvvog",
	".#wmsb#rgggr","#wmm##brrvor","#ss#gw#bggbo","#b#oosmbddbb",
	".#mgob##bbgo",".#sbb##vgoow","..###bvbbsbg","...#vbssg##b",
	"..#gogbb#..#","..#mgob#....",".#sbdd#.....",".######....."
]
var hall
var mask

func _sprite():
	if mask!=null: return mask
	var img=Image.create(23,THROWER.size(),false,Image.FORMAT_RGBA8)
	for y in THROWER.size():
		for x in 12:
			var key=THROWER[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(PAL[key]))
			img.set_pixel(22-x,y,Color(PAL[key]))
	mask=ImageTexture.create_from_image(img)
	return mask

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _gear(img,x,y):
	for i in 12:
		var d=Vector2.from_angle(i*PI/6)
		for r in range(14,21):
			_box(img,x+roundi(d.x*r)-2,y+roundi(d.y*r)-2,5,5,"65506a")
	for j in range(-17,18):
		var w=roundi(sqrt(289-j*j))
		_box(img,x-w,y+j,w*2+1,1,"a27059" if j<0 else "503849")
		if absi(j)>14: continue
		w=roundi(sqrt(196-j*j))
		_box(img,x-w,y+j,w*2+1,1,"181730")
	for i in 6:
		var d=Vector2.from_angle(i*PI/3)
		for r in 14: _box(img,x+roundi(d.x*r)-1,y+roundi(d.y*r)-1,3,3,"674e58")
	_box(img,x-4,y-4,9,9,"a97051")
	_box(img,x-2,y-2,5,5,"2c243e")

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=118009
	img.fill(Color("0c152d"))
	for i in 20:
		for j in 16:
			var x=i*31+8
			var y=42+j*17
			_box(img,x,y,30,16,["192743","14203e","162543"][rng.randi_range(0,2)])
			_box(img,x+1,y+1,2,13,"213353")
			_box(img,x+2,y,27,1,"304065")
			_box(img,x+rng.randi_range(4,17),y+10,8,1,"12203b")
	for x in [107,194,281,358,445,532]:
		_box(img,x-3,45,6,260,"12192f")
		_box(img,x-1,45,1,260,"34415d")
		for y in range(58,310,41):
			for i in 6:
				_box(img,x-i,y+i,1,2,"684550")
				_box(img,x+i,y+i,1,2,"684550")
	for y in [37,306]:
		_box(img,0,y,640,14,"0b1127")
		for x in range(0,640,13):
			_box(img,x,y+2,11,11,"364162")
			_box(img,x+2,y+2,7,2,"68758b")
			_box(img,x+4,y+7,3,3,"131931")
	for x in [23,617]:
		for y in range(56,320,47):
			_box(img,x-15,y-24,31,47,"0e1125")
			_box(img,x-10,y-24,21,47,"352945")
			_box(img,x-6,y-24,12,47,"755262")
			_gear(img,x,y)
			for i in 9:
				var offset=x+signi(320-x)*(25+i)
				_box(img,offset,y-13+i,1,34-i*2,"76203e" if i<7 else "bb7044")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if hall==null: hall=_paint()
	g.draw_texture_rect(hall,g.SCREEN,false)

func enemy(g,e,p,tint):
	var f=g.saw
	var side=1 if p.x<g.CENTER.x else -1
	var wrist=p+Vector2(side*21,4)
	var end=wrist+Vector2(side*9,-18 if f.phase=="warn" else 9)
	g.draw_line(wrist,end,g.INK,10)
	g.draw_line(wrist,end,Color("ba663a"),6)
	g.diamond(end,8,g.GOLD)
	g.diamond(end,4,g.INK)
	g.sprite(_sprite(),p,2,tint)

func _arrow(g,at,d,c):
	if at.distance_to(g.hero)<27: return
	for side in [-1,1]:
		var a=at-d.rotated(side*0.61)*13
		g.draw_line(a,at,g.INK,6)
		g.draw_line(a,at,c,3)

func _lane(g,a,b,r,c,forecast):
	var length=a.distance_to(b)
	if length<3: return
	var d=a.direction_to(b)
	g.draw_line(a,b,Color(c,0.075 if forecast else 0.15),r*2)
	for side in [-1,1]:
		var offset=d.orthogonal()*side*r
		if forecast: g.draw_dashed_line(a+offset,b+offset,Color(c,0.77),2,9)
		else:
			g.draw_line(a+offset,b+offset,g.INK,5)
			g.draw_line(a+offset,b+offset,c,2)
		var angle=d.angle()-PI*side/2
		g.draw_arc(a if side<0 else b,r,angle,angle+PI,24,Color(c,0.72),2)
	var count=maxi(1,floori(length/90))
	for i in count:
		_arrow(g,a.lerp(b,(i+0.65)/count),d,c)

func _disc(g,p,r,c,reverse,stuck):
	var angle=0.0 if stuck or g.subtle else g.elapsed*(-7 if reverse else 7)
	var rotation=-1 if reverse else 1
	g.draw_circle(p,r*0.84,g.INK)
	for j in 10:
		var d=Vector2.from_angle(angle+j*TAU/10)
		var a=(p+d.rotated(-0.27)*r*0.68).round()
		var b=(p+d.rotated(0.27)*r*0.68).round()
		var tip=(p+d.rotated(rotation*0.27)*r).round()
		g.draw_colored_polygon(PackedVector2Array([a,b,tip]),Color("899dcc"))
		g.draw_line(a if reverse else b,tip,g.WHITE,3)
	g.draw_circle(p,r*0.72,c)
	g.draw_circle(p,r*0.58,g.INK)
	for j in 3:
		var d=Vector2.from_angle(angle+j*TAU/3)
		g.draw_line(p+d*5,p+d.rotated(0.38)*r*0.52,c,4)
	g.diamond(p,8,Color("55719a"))
	g.diamond(p,5,g.WHITE)
	if not stuck and not g.subtle:
		for j in 3:
			var a=angle+j*TAU/3
			g.draw_arc(p,r+3,a,a+0.9,9,Color(c,0.8),2)

func _landing(g,f):
	var origin=g.bell_saw.origin
	if origin.distance_to(f.start)>16:
		g.draw_dashed_line(origin,f.start,Color(g.GOLD,0.65),2,9)
		_arrow(g,origin.lerp(f.start,0.76),origin.direction_to(f.start),g.GOLD)
	g.draw_arc(f.start,f.foe.r+7,0,TAU,32,g.GOLD,2)
	g.sprite(g.bell_art._glyph(g.SAW),f.start,2)

func _volley(g,f):
	var rays=g.bell_saw.rays
	if rays.is_empty(): return
	var radius=g.SHOT_HIT_RADIUS
	var gap_distance=f.goal.distance_to(g.hero)
	var gap=g.bell_saw.nearest_gap(g)
	for velocity in rays:
		var d=velocity.normalized()
		var a=f.goal+d*(f.foe.r+4)
		var b=f.goal+d*maxf(velocity.length()*1.45,gap_distance+75)
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,f.goal,b)
		var danger=foot.distance_to(g.hero)<=radius
		if danger:
			g.draw_line(a,b,Color(g.RED,0.15),radius*2)
			g.draw_line(a,b,g.RED,3)
		else: g.draw_dashed_line(a,b,Color(g.RED,0.84),2,9)
		_arrow(g,a.lerp(b,0.22+f.progress*0.25),d,g.RED)
	if gap!=null:
		g.draw_arc(gap,15,0,TAU,20,g.INK,7)
		g.draw_arc(gap,15,0,TAU,20,g.MINT,3)
		if gap.distance_to(g.hero)>22: g.diamond(gap,5,g.MINT)

func world(g):
	var f=g.saw
	if f.phase in ["idle","rest"]: return
	if f.phase=="step":
		_landing(g,f)
		return
	if f.phase=="volley":
		_volley(g,f)
		return
	var r=f.rules.radius+g.PLAYER_RADIUS
	var own=f.phase in ["bend","returning"]
	var c=g.RED
	match f.phase:
		"warn": _lane(g,f.start,f.wall,r,g.GOLD,true)
		"out","back":
			if not f.hit: _lane(g,f.p,f.wall if f.phase=="out" else f.goal,r,g.RED,false)
			else: c=Color("859ada")
		"stick":
			c=g.MINT
			_lane(g,f.wall,f.goal,r,g.RED,true)
			if f.foe!=null and f.foe.p.distance_to(f.goal)>13:
				g.draw_dashed_line(f.foe.p,f.goal,g.GOLD,2,8)
				_arrow(g,f.goal,f.foe.p.direction_to(f.goal),g.GOLD)
			g.draw_arc(f.goal,f.foe.r+3 if f.echo else 24,0,TAU,24,g.RED,2)
		"bend","returning":
			c=g.MINT
			var width=g.saw_counter.width
			if f.phase=="bend" and f.via!=null:
				_lane(g,f.p,f.via,width,c,false)
				_lane(g,f.via,f.goal,width,c,true)
				g.diamond(f.via,8,g.WHITE)
			else: _lane(g,f.p,f.goal,width,c,false)
	if f.phase in ["warn","out"]:
		g.draw_arc(f.wall,f.rules.radius,0,TAU,28,g.GOLD,2)
		g.diamond(f.wall,8,g.GOLD)
	if f.phase!="warn": _disc(g,f.p,f.rules.radius,c,own,f.phase=="stick")

func overlay(g):
	var f=g.saw
	if f.phase!="stick": return
	var ready=g.saw_counter.can_cast(g)
	var aimed=g.saw_counter.preview(g)
	var p=f.wall
	var inwards=f.wall.direction_to(f.start)
	for side in [-1,1]:
		var at=p+Vector2.RIGHT*side*39
		if at.distance_to(g.hero)<24: continue
		_arrow(g,at,Vector2.LEFT*side,g.MINT if aimed else g.GOLD)
	var r=f.rules.radius+5
	if f.left>0.001:
		var half=PI*(1-f.progress)
		g.draw_arc(p,r,inwards.angle()-half,inwards.angle()+half,40,g.INK,6)
		g.draw_arc(p,r,inwards.angle()-half,inwards.angle()+half,40,g.MINT,3)
	if ready:
		var q=p+inwards*52
		if q.distance_to(g.hero)<29: q+=Vector2.RIGHT*36
		g.draw_circle(q,12,g.INK)
		g.mid("E",q.x,q.y+5,16,g.GOLD,true)

func _extra(g):
	var f=g.free_build
	if g.card_cd>0: return ""
	if g.next_card()==g.WIND:
		if f.wind[g.hand]==1: return " / E 风盾挡盘"
		if f.wind[g.hand]==2: return " / 游龙碰盘带走"
	if g.next_card()==g.THROW and f.returns[g.hand]: return " / 回刃相交夺盘"
	if g.next_card()==g.BAIT: return " / E 留假身拦盘"
	if g.next_card()==g.FUSE: return " / 反斩可引爆引信"
	return ""

func hud(g,show_hint=true):
	var f=g.saw
	var k=g.saw_counter
	var title=""
	var c=g.GOLD
	var msg=""
	match f.phase:
		"step":
			title="旋刃回响"
			msg="守钟者后跳 · 夺刃反斩可打断钟弹"
		"warn":
			title="旋刃将至"
			msg="横移避开直线 · 等刀盘嵌墙再夺刃"
			if g.card_cd<=0 and g.next_card()==g.BAIT: msg="按 E 留假身拦飞盘 · 横移避开直线"
			if g.card_cd<=0 and g.next_card()==g.FUSE: msg="横移避开直线 · 先挂引信，夺刃反斩可引爆"
		"out","back":
			var out=f.phase=="out"
			title="去程" if out else "斜向回程"
			c=g.PALE if f.hit else g.RED
			msg="侧移避开红线" if out else "刀盘斜向弹回 · 避开红线"
			if f.hit: msg="去程已过 · 等青圈亮起夺刃" if out else "本次回程不再伤人"
			elif _extra(g)!="": msg+=_extra(g)
			elif out: msg+=" · 留意对面落点"
		"stick":
			title="嵌墙可夺"
			c=g.MINT
			msg="按住左键瞄青盘 · 留意红色回程线"
			if k.preview(g): msg="已对准 · 按住左键夺刃"
			if k.can_cast(g):
				msg+=" / E 聚风折返" if g.next_card()==g.WIND else " / E 远投反击"
			elif f.left<=0.45:
				c=g.RED
				msg="即将斜向弹回 · 离开红线"
		"bend","returning":
			title="折向" if f.phase=="bend" else "反斩"
			c=g.MINT
			msg="刀盘已夺 · 青线扫敌"
			if k.partner>=0: msg+=" / "+g.MASKS[k.partner]+k.rules.tips[k.partner]
		"volley":
			title="环形钟弹"
			c=g.RED
			msg="拉开距离 · 移入青色空隙"
			var gap=g.bell_saw.nearest_gap(g)
			if gap==null or gap.distance_to(g.hero)>f.left*g.hunter.walk_speed*g.free_build.speed()+18:
				msg="看准红线 · 来不及走就冲刺穿弹"
		"rest":
			if f.echo and g.bell_saw.broken:
				title="反斩破甲"
				c=g.MINT
				msg="钟弹已打断 · 趁易伤追击守钟者"
			elif f.echo and g.bell_saw.fired:
				title="钟弹散开"
				c=g.RED
				msg="侧移躲弹 · 贴身可冲刺穿过"
		_:
			if f.index==0: msg="侧移躲刀盘 · 嵌墙后按住左键夺刃反斩"
	if k.notice_left>0 and (f.phase in ["idle","bend","returning"] or (f.phase=="rest" and not f.echo)):
		msg=k.notice
		c=g.MINT
	if f.phase in ["bend","returning"] and f.foe!=null and f.foe.mark>0:
		msg="反斩将引爆引信 · "+g.MASKS[k.partner]+k.rules.tips[k.partner]
	if not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not show_hint or msg.is_empty(): return
	# The launch and wall are both on the usual message baselines.
	# Place one compact label alongside the corridor rather than over it.
	var y=105 if g.hero.y>=162 else 593
	var width=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	var x=640
	var focus=f.goal if f.phase in ["volley","rest","returning","bend"] else f.start
	if f.phase!="idle" and absf(focus.x-640)<width*0.5+100:
		x=935 if focus.x<640 else 345
	if g.hit_left>0 and y==105 and x-width/2<222: y=151
	g.draw_rect(Rect2(x-width/2,y-25,width,37),Color("080e20ef"))
	g.mid(msg,x,y,18,c,true)
