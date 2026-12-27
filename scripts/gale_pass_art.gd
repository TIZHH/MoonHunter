extends RefCounted

const PALETTE={"#":"080c25","d":"182347","b":"315b85","s":"6d9fc7","c":"75eaff",
	"w":"fff7e3","g":"ffcb57","o":"d46736","v":"715498","p":"c39cfd","r":"ec4055"}
const FALCON=[
	"......#.....",".....#w####.",".....#swccw#","......#sbbsw",
	".....##bdsww","....#scdd#ww","...#swd#go#s","...#bcd##ogw",
	"..#bsdcdd#og","..#sdvsbds#g","..#bvpbbsbsw",".#bdsbbbsccs",
	".#sdbd#dsscs","#sd#b#.#bbsw","##.#s#..#dsb","...##...#g#d",
	".......#oo#s",".......#..#b","..........##"
]
const PLUME=["...........cw","........#ccwb","......#cswwb#","...##bbssbb#.",
	"..#pwsbbbdd#.","##vsbbddcc#..","#svddcswws...","#bddssbb#....",
	"#bdsbpw#.....","#bbdvs#......","#dbb#........",".##.........."]
const WIND=Color("a597ff")
const RETURN=Color("6dffda")
var gorge
var body
var wing

func _sprite(rows,mirror):
	var w=rows[0].length()
	var img=Image.create(w*2-1 if mirror else w,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var k=rows[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(PALETTE[k]))
			if mirror: img.set_pixel(2*w-2-x,y,Color(PALETTE[k]))
	return ImageTexture.create_from_image(img)

func _rock(img,x,y,w,h):
	img.fill_rect(Rect2i(x,y,w,h),Color("0e152e"))
	img.fill_rect(Rect2i(x+1,y+1,w-2,h-2),Color("212a50"))
	img.fill_rect(Rect2i(x+1,y+1,w-2,4),Color("465580"))
	img.fill_rect(Rect2i(x+4,y+5,2,h-7),Color("37406c"))
	img.fill_rect(Rect2i(x+7,y+5,1,h-9),Color("101d3b"))

func _paint():
	var rng=RandomNumberGenerator.new()
	rng.seed=11003
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	for y in 360:
		var color=Color("111634").lerp(Color("62598b"),clampf(float(y)/150,0,1))
		img.fill_rect(Rect2i(0,y,640,1),color)
	for i in 75:
		img.fill_rect(Rect2i(rng.randi_range(3,624),rng.randi_range(34,72),1,1),Color("9da2ce"))
	for i in 2:
		for x in 640:
			var y=roundi(58+22*i+13*sin(x*0.037+i*3)+5*cos(x*0.091))
			img.fill_rect(Rect2i(x,y,1,360-y),Color("303962" if i==0 else "202d4c"))
	for i in 120:
		var x=rng.randi_range(-41,630)
		var y=rng.randi_range(62,102)
		img.fill_rect(Rect2i(x,y,rng.randi_range(12,62),2),Color("454e72"))
	# A wind-scoured shelf between sheer columns, backed by distant stacks.
	for x in 640:
		var y=111+roundi(10*cos(x*0.049)+4*sin(x*0.19))+rng.randi_range(-3,2)
		img.fill_rect(Rect2i(x,y,1,360-y),Color("121e38"))
		img.fill_rect(Rect2i(x,y,1,3),Color("25445c"))
	for i in 730:
		var x=rng.randi_range(18,610)
		var y=rng.randi_range(113,321)
		var h=rng.randi_range(2,7)
		for j in h:
			var color=Color("1a3348" if i%2 else "1c2943")
			img.fill_rect(Rect2i(x+j*2,y-j,4,1),color)
	for side in [-1,1]:
		for i in 11:
			var x=320+side*rng.randi_range(297,313)
			var y=44+25*i
			_rock(img,x-16,y,33,35)
			if i%3==1:
				img.fill_rect(Rect2i(x,y-37,3,42),Color("875b52"))
				for j in 31:
					var top=y-36+roundi(3*sin(j*0.18))
					img.fill_rect(Rect2i(x-j*side,top,1,12-j%4),Color("743956"))
					img.fill_rect(Rect2i(x-j*side,top,1,1),Color("c28567"))
	for x in range(0,640,16): _rock(img,x,rng.randi_range(306,320),19,26)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if gorge==null: gorge=_paint()
	g.draw_texture_rect(gorge,g.SCREEN,false)
	if g.subtle: return
	for i in 17:
		var t=fmod(g.elapsed*0.35+i*0.746,1.0)
		var p=Vector2(110+i*71-90*t,135+(i*137)%441+9*sin(PI*t))
		g.draw_line(p,p-Vector2(18,2),Color("83a9d6",0.37*sin(t*PI)),2)

func _bird(g,f):
	if body==null:
		body=_sprite(FALCON,true)
		wing=_sprite(PLUME,false)
	var t=0 if g.subtle else roundf(6*sin(g.elapsed*9))
	var p=f.source
	g.draw_circle(p+Vector2(0,21),18,Color("05091c77"))
	for side in [-1,1]:
		var q=p+Vector2(side*27,t-5)
		g.sprite(wing,q,2,g.WHITE,side<0)
	g.sprite(body,p,2)
	g.diamond(p+Vector2(0,-1),5,g.GOLD)
	g.diamond(p+Vector2(0,-3),3,g.WHITE)

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<21: return
	for side in [-1,1]:
		var tail=p-d.rotated(side*0.7)*11
		g.draw_line(tail,p,g.INK,5)
		g.draw_line(tail,p,c,2)

func _band(g,f):
	var back=f.phase=="reverse"
	var d=-f.wind if back else f.wind
	var c=RETURN if back else WIND
	var box=f.band
	g.draw_rect(box,Color(c,0.16))
	for x in [box.position.x,box.end.x]:
		var a=Vector2(x,box.position.y)
		var b=Vector2(x,box.end.y)
		g.draw_line(a,b,g.INK,5)
		g.draw_line(a,b,c,2)
	var n=maxi(1,floori(box.size.y/93))
	var t=0.5 if g.subtle else fmod(g.elapsed*(2 if back else 1.2),1.0)
	for i in n:
		var p=box.get_center()+d*box.size.y*((i+t)/n-0.5)
		if p.y<box.position.y+17 or p.y>box.end.y-17: continue
		_arrow(g,p,d,c)
		_arrow(g,p+d*9,d,c)
	if g.subtle: return
	for i in 18:
		var at=fmod(g.elapsed*0.37+i*0.547,1.0)
		var p=box.get_center()+d*(box.size.y-48)*(at-0.5)
		p.x+=sin(i*7.12+at)*box.size.x*0.39
		g.draw_line(p-d*15,p+d*15,Color(c,0.5),2)
		g.draw_rect(Rect2(p.x-2,p.y-2,4,4),c)

func _enemy_path(g,path,warn):
	var c=g.GOLD if warn else g.RED
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var length=a.distance_to(b)
		if length<2: continue
		var at=Geometry2D.get_closest_point_to_segment(g.hero,a,b)
		var hazard=at.distance_to(g.hero)<=g.SHOT_HIT_RADIUS
		if hazard:
			g.draw_line(a,b,Color(c,0.14),g.SHOT_HIT_RADIUS*2)
			g.draw_line(a,b,Color(c,0.84),2)
		else:
			g.draw_dashed_line(a,b,Color(c,0.57),2,8)
		if length>72: _arrow(g,a.lerp(b,0.73),a.direction_to(b),c)
		if i<path.size()-1: g.diamond(b,4,c)

func _incoming(g,f):
	for b in g.shots:
		if b.mask!=-1 or b.get("gale_event",-1)!=f.index or b.t<=0: continue
		var changed=b.get("gale_bent",-1)==f.index
		var path=g.drift.path(g,b.p,b.v,minf(b.t,0.42),changed)
		for i in range(1,path.size()):
			var a=path[i-1]
			var end=path[i]
			var q=a if a==end else Geometry2D.get_closest_point_to_segment(g.hero,a,end)
			if g.hero.distance_to(q)<=g.SHOT_HIT_RADIUS: return true
	return false

func world(g,show_bird=true):
	var f=g.gale
	if f.phase=="idle": return
	_band(g,f)
	if f.phase=="reverse":
		# Empty pinions scatter away from the launch position on reversal.
		if f.progress<0.36 and not g.subtle:
			var t=f.progress/0.36
			for i in 8:
				var d=Vector2.from_angle(i*TAU/8)
				var p=f.source+d*(20+t*47)-f.wind*t*t*76
				g.draw_line(p-d*10,p,Color(RETURN,1-t),4)
				g.diamond(p,5-4*t,Color(g.WHITE,1-t))
		return
	if f.phase=="warn":
		for v in f.rays: _enemy_path(g,g.drift.path(g,f.source,v,1.5),true)
	elif f.phase=="blow":
		for b in g.shots:
			if b.mask!=-1 or b.get("gale_event",-1)!=f.index or b.t<=0: continue
			var changed=b.get("gale_bent",-1)==f.index
			_enemy_path(g,g.drift.path(g,b.p,b.v,minf(b.t,0.75),changed),false)
	if show_bird: _bird(g,f)

func _lane(g,path,hue,main):
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		if a.distance_to(b)<2: continue
		if main:
			g.draw_line(a,b,Color(g.INK,0.78),4)
			g.draw_dashed_line(a,b,hue,2,8)
			if i<path.size()-1:
				g.diamond(b,7,g.INK)
				g.diamond(b,5,hue)
				g.diamond(b,2,g.WHITE)
		else: g.draw_dashed_line(a,b,Color(hue,0.5),1,8)

func _sight(g,aligned):
	var w=g.next_weapon()
	var hue=g.MINT if aligned else g.WHITE
	var half=int(w.count/2)
	for i in range(-half,half+1):
		if i==0: continue
		var v=g.aim.rotated(i*w.spread)*w.speed
		var path=g.drift.sight(g,g.hero,v,w.reach/w.speed)
		_lane(g,path,hue,false)
	var center=g.drift.sight(g,g.hero,g.aim*w.speed,w.reach/w.speed)
	_lane(g,center,hue,true)
	if g.cursor.distance_to(g.hero)>30:
		for side in [-1,1]:
			var edge=g.cursor+Vector2.RIGHT*side*16
			g.draw_line(edge,edge+Vector2.RIGHT*side*6,hue,2)

func overlay(g,target_radius=0):
	var f=g.gale
	if f.phase=="idle": return
	var live=f.phase!="reverse"
	var aimed=live and g.drift.preview(g)
	if g.manual and g.current() in [g.CROW,g.WOLF]: _sight(g,aimed)
	if not live: return
	var spot=g.drift.guide_point(g)
	if spot!=null:
		g.draw_dashed_line(spot,f.source,Color(g.MINT,0.55),2,6)
		g.draw_arc(spot,16,0,TAU,24,g.INK,7)
		g.draw_arc(spot,16,0,TAU,24,g.MINT,3)
		for wing_dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			g.draw_line(spot+wing_dir*11,spot+wing_dir*20,g.MINT,3)
		if not aimed: g.diamond(spot,4,g.WHITE)
	var hue=g.MINT if aimed else (g.GOLD if f.phase=="warn" else g.RED)
	if g.current()==g.FOX:
		if aimed:
			g.draw_rect(f.band,g.MINT,false,3)
		else:
			var p=Vector2(f.band.get_center().x,g.hero.y)
			for side in [-1,1]:
				_arrow(g,p+Vector2.RIGHT*side*(f.band.size.x*0.5+5),Vector2.LEFT*side,g.GOLD)
	else:
		var radius=(target_radius if target_radius>0 else f.rules.radius)+6
		for i in 4:
			var a=i*PI/2+PI/4
			var q=f.source+Vector2.from_angle(a)*radius
			if q.distance_to(g.hero)<22: continue
			g.draw_arc(f.source,radius,a-0.29,a+0.29,8,g.INK,5)
			g.draw_arc(f.source,radius,a-0.29,a+0.29,8,hue,3)
			if aimed: g.diamond(q,5,g.WHITE)

func _aim_tip(g):
	if g.drift.preview(g): return "已对准 · 按住左键逆转风向"
	if g.current()==g.FOX: return "靠近风带 · 按住左键挥刀切风"
	if g.current()==g.STAG: return "左键瞄风隼 · 雷柱也能截断风带"
	if g.drift.guide_point(g)!=null: return "左键瞄青环 · 借风打中风隼"
	return "按住左键 · 让弹道穿过风隼"

func hud(g,show_hint=true):
	var f=g.gale
	var k=g.drift
	var c=g.GOLD
	var title="风隼蓄力"
	var msg=""
	if f.phase=="idle":
		if k.notice_left>0: msg=k.notice
		elif f.index==0: msg="风带会偏转弹道 · 逆转风向可弹回敌弹"
	elif f.phase=="reverse":
		c=g.MINT
		title="返弹 × %d"%k.reflected
		msg=k.notice if k.notice_left>0 else "风向已反转 · 追击剩余敌人"
	elif f.phase=="warn":
		var target="挥刀切风带" if g.current()==g.FOX else "瞄准风隼"
		msg="先侧移 · 风隼射击后按住左键"+target
	else:
		msg=_aim_tip(g)
		title="风向朝上" if f.wind.y<0 else "风向朝下"
		c=WIND
		if _incoming(g,f):
			c=g.RED
			msg="侧移躲开红线 · 留意过带后的转向"
		elif k.preview(g): c=g.MINT
		if k.can_cast(g): msg+=" / E 反转"
	if f.phase!="idle":
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty():
		g.draw_encounter_label(msg,c,f.source.y<172 and g.hero.y<515)
