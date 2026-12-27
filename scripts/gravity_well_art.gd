extends RefCounted

const INK={"#":"080b21","d":"23204c","b":"44358b","v":"8553d4","s":"be99ff",
	"t":"77e5ff","w":"fff7d6","o":"96543c","g":"ed9e49","y":"ffe788"}
const ORACLE=[
	"............#","...........#y","..##......#gy",
	"..#g#....#gvw","..#oy#..#gvsb","...#gy##svbbd",
	"...#oygyvbddd","....#gybbbbgo","...#svbdoogyg",
	"..#svbo#####y",".#vbbo##tt###",".#bbdd##www##",
	"..##gyod####g",".#vbogyyooogy","#svbbbogggggd",
	"#vbbb#bdooodg","#dgg#obddddgy","#oy#vy#boogo#",
	".##d#og#ddogo","#t#vb#dyg#bdg","#w#bbdd##vbdd",
	".#d#bdb#vbbdd","..#vbdd#bdddo","..#dddg#dddog",
	".#vbdg#dddo##",".#bdg#ddo##..","#bo##d###...."
]
var caster
var sky

func _mage():
	if caster!=null: return caster
	var half=ORACLE[0].length()
	var img=Image.create(half*2-1,ORACLE.size(),false,Image.FORMAT_RGBA8)
	for y in ORACLE.size():
		for x in half:
			var key=ORACLE[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(INK[key]))
			img.set_pixel(half*2-2-x,y,Color(INK[key]))
	caster=ImageTexture.create_from_image(img)
	return caster

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _spire(img,x,y):
	for j in range(-22,23):
		var r=1+floori((22-absi(j))*0.38)
		_box(img,x-r-2,y+j,2*r+5,1,"10112d")
		_box(img,x-r,y+j,r,1,"49358a")
		_box(img,x,y+j,r+1,1,"27214f")
		_box(img,x-r,y+j,1,1,"a481e6")
		if absi(j)<9:
			var w=1+floori((9-absi(j))*0.36)
			_box(img,x-w,y+j,2*w+1,1,"9475ec")
			_box(img,x,y+j,1,1,"daf9ff")
	for j in 3:
		_box(img,x-8-j*3,y+19+j*5,17+j*6,5,"161537")
		_box(img,x-8-j*3,y+19+j*5,17+j*6,1,"765b69")

func _observatory():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=98014
	img.fill(Color("0c0d28"))
	for y in range(27,332):
		var rim=roundi(34*pow(absf(y-177)/150.0,4))
		_box(img,26+rim,y,588-rim*2,1,"302e58")
		if y<40 or y>314: continue
		_box(img,29+rim,y,582-rim*2,1,"151935")
		for x in range(34+rim,605-rim,3):
			var r=Vector2(x-320,y-177).length()
			if r>263: continue
			var a=atan2(y-177,x-320)
			if absf(sin(r/19.0-3*a))<0.36:
				_box(img,x,y,3,1,"201c42" if r>72 else "282252")
	for i in 760:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(30,321)
		_box(img,x,y,1,1,"9286c0" if i%8==0 else "443c76")
		if i%43==0:
			_box(img,x-2,y,5,1,"675393")
			_box(img,x,y-2,1,5,"8473b2")
	for r in [37,43,92,120,124,204,259]:
		for i in range(r*7):
			var u=Vector2.from_angle(TAU*i/(r*7))
			var p=Vector2(320,177)+Vector2(u.x,u.y*0.5).rotated(-0.19)*r
			_box(img,p.x,p.y,1,1,"514059" if r==124 else "38305d")
			if i%floori(r*1.75)==0: _box(img,p.x-1,p.y-1,3,3,"735879")
	for j in range(-25,26):
		var w=roundi(sqrt(625-j*j))
		_box(img,320-w,177+j,2*w+1,1,"352664")
		if w>0: _box(img,320-w,177+j,2*w,1,"131431")
	for x in [21,619]:
		for y in [76,173,270]: _spire(img,x,y)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if sky==null: sky=_observatory()
	g.draw_texture_rect(sky,g.SCREEN,false)

func _star(g,p,r,c):
	g.diamond(p,r,g.INK)
	g.diamond(p,r*0.7,c)
	g.draw_line(p-Vector2(0,r+2),p+Vector2(0,r+2),c,2)
	g.draw_line(p-Vector2(r,0),p+Vector2(r,0),c,2)
	g.draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)),g.WHITE)

func enemy(g,e,p,tint):
	var f=g.well
	var c=g.MINT if f.phase=="open" else Color("ce92ff")
	var rise=0 if g.subtle else roundi(2*sin(g.elapsed*4))
	var center=p+Vector2(0,rise-3)
	g.draw_arc(center,30,0,TAU,36,g.INK,5)
	g.draw_arc(center,30,0,TAU,36,c,2)
	for i in 3:
		var u=Vector2.from_angle(TAU*i/3.0+g.elapsed*0.85)
		_star(g,center+u*30,5,g.GOLD)
	g.sprite(_mage(),center,2,tint)
	_star(g,center+Vector2(0,9),6,c)
	var bar=Vector2(clampf(p.x,83,1197),p.y-48 if p.y>147 else p.y+46)
	g.draw_rect(Rect2(bar-Vector2(45,5),Vector2(90,10)),g.INK)
	g.draw_rect(Rect2(bar-Vector2(43,3),Vector2(86,6)),Color("482047"))
	g.draw_rect(Rect2(bar-Vector2(43,3),Vector2(86*clampf(e.hp/e.maxhp,0,1),6)),g.HUES[g.CROW] if e.ice>0 else g.RED)
	for i in [-1,0,1]:
		g.draw_rect(Rect2(bar+Vector2(21*i-1,-3),Vector2(2,6)),g.INK)

func _arrow(g,p,d,c):
	var n=d.orthogonal()
	for side in [-1,1]:
		var q=p-d*8+side*n*6
		g.draw_line(q,p,g.INK,5)
		g.draw_line(q,p,c,2)

func _launch_path(g,f):
	if f.foe==null or f.foe.hp<=0: return
	var d=f.p.direction_to(f.foe.p)
	var a=f.p+d*(f.rules.core+8)
	var b=f.foe.p-d*40
	if (b-a).dot(d)<15: return
	g.draw_line(a,b,Color(g.MINT,0.17),10)
	g.draw_dashed_line(a,b,g.MINT,2,8)
	for i in 3:
		var t=(i+0.5)/3.0 if g.subtle else fmod(i/3.0+g.elapsed*0.95,1.0)
		_arrow(g,a.lerp(b,t),d,g.MINT)

func draw(g):
	var f=g.well
	if f.phase in ["idle","resolve"]: return
	var p=f.p
	var r=f.rules.core
	var live=f.phase=="open"
	var c=g.MINT if live else (g.GOLD if f.phase=="track" else g.RED)
	if live:
		if not f.members.is_empty() and g.sling.remaining(f)>0: _launch_path(g,f)
	else:
		var outer=f.rules.radius
		var lilac=Color("b595ff")
		g.draw_circle(p,outer,Color(lilac,0.06))
		for i in 16:
			var a=i*TAU/16
			g.draw_arc(p,outer,a,a+0.30,6,Color(lilac,0.76),2)
			if i%2==1: continue
			var u=Vector2.from_angle(a)
			var t=0.28 if g.subtle or f.phase!="pull" else fmod(f.progress*2,1.0)
			_arrow(g,p+u*lerpf(outer-10,r+23,t),-u,lilac)
	g.draw_circle(p,r,Color(c,0.18))
	g.draw_arc(p,r,0,TAU,64,g.INK,7)
	g.draw_arc(p,r,0,TAU,64,c,3)
	if f.left>0 and f.progress<0.996:
		g.draw_arc(p,r+6,-PI/2,TAU*(1-f.progress)-PI/2,64,g.WHITE,2)
	for i in 4:
		var u=Vector2.from_angle(i*PI/2)
		if live: _arrow(g,p+u*(r-9),-u,c)
		else: _arrow(g,p+u*(r+15),u,c)
	if not g.subtle:
		for i in 3:
			var a=i*TAU/3+g.elapsed*1.9
			var q=p+Vector2.from_angle(a)*12
			for j in range(1,14):
				var v=p+Vector2.from_angle(a+j*0.12)*(12+j*4)
				g.draw_line(q,v,Color(c,0.38),3)
				q=v
	g.draw_circle(p,19,Color("10122c"))
	_star(g,p,12,c)

func overlay(g):
	var f=g.well
	if f.phase in ["pull","open"]:
		for e in f.members:
			if not e.has("star_core"): continue
			var hue=g.FLAME if e.burn>0 else (g.HUES[g.CROW] if e.ice>0 or e.frost>0 else g.GOLD)
			g.draw_circle(e.p,16,g.INK)
			g.draw_arc(e.p,15,0,TAU,8,hue,2)
			_star(g,e.p,12,hue)
			if e.burn>0 and (e.ice>0 or e.frost>0): g.diamond(e.p,5,g.HUES[g.CROW])
	if f.phase!="open" or f.members.is_empty() or g.sling.remaining(f)<=0: return
	if f.foe!=null and f.foe.hp>0:
		for i in 4:
			var u=Vector2.from_angle(PI/4+i*PI/2)
			_arrow(g,f.foe.p+u*34,-u,g.MINT)
	for e in f.members:
		if e.hp>0 and e.get("orbiting",false):
			_star(g,e.p+Vector2(0,-e.r-8),5,g.MINT)
	if g.sling.preview(g):
		for i in 4:
			var u=Vector2.from_angle(PI/4+i*PI/2)
			_star(g,f.p+u*f.rules.core,6,g.WHITE)

func hud(g,show_hint=true):
	var f=g.well
	if f.phase=="resolve": return
	if f.phase=="idle":
		if show_hint and f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT)
		elif show_hint and f.index==0: g.draw_encounter_label("引追兵入井 · 躲过红心再手瞄青井反击",g.GOLD)
		return
	var c=g.GOLD
	var title="井心追踪"
	var msg="金圈跟随 · 锁定后走出井心" if not f.lured else "假身引井 · 远离金色井心"
	if f.phase=="open":
		c=g.MINT
		var remaining=g.sling.remaining(f)
		title="可投 × %d"%mini(f.members.size(),remaining)
		var action="左键瞄青井 · 单发更重"
		if g.sling.preview(g): action="已瞄准 · 普攻逐个重投"
		if remaining<=0: msg="本轮已射完 · 追击引星师"
		elif f.members.is_empty():
			msg="井中已空 · 追击引星师"
			if g.card_cd<=0: msg="井中已空 · 附近有追兵时按 E 补抓齐射"
		elif g.card_cd<=0: msg=action+" / E 齐射"
		elif g.other_card_cd<=0 and g.mask_cd<=0: msg=action+" / Q 换面再 E 齐射"
		else: msg=action
	elif f.phase in ["lock","pull"]:
		c=g.RED
		title="引力锁定" if f.phase=="lock" else "井心爆发"
		if f.p.distance_to(g.hero)<=f.rules.core:
			msg="快移出红心 · 空格冲刺脱身" if g.dash_cd<=0 else "朝外移动 · 离开红心"
		else:
			msg="抵住吸力 · 保持在红心外，等井心转青"
			if f.phase=="pull" and f.members.any(func(e):return e.has("star_core")):
				msg="井中击杀留下星核 · 转青后手瞄反投"
			c=g.MINT
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint: g.draw_encounter_label(msg,c,f.p.y<192 and g.hero.y<500)
