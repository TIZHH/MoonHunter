extends RefCounted

const PAL={"#":"080b22","d":"26203a","v":"514266","s":"8582aa","b":"254569",
	"c":"66b6cb","r":"a72b45","a":"69213c","o":"ed6228","g":"ffc347","w":"fff1ce"}
const RAT=[
	"..###......",".#ssv##....","#swvvvs#...","#svrrvv####",
	"#svrrvvsbbc",".#vavsbccbg","..##vbbgogb","...#svddddd",
	"..#ss##ww##","..#vv#og#vv",".#ssvv##ssw","###vssssswd",
	"..#d##www##","..#vbb##w#w",".#gobcc####",".#dbbodrrog",
	"#ssvgadbbgo","#vw#drraggd",".##dd#bbbaa","..#vvd#d###",
	".#ssvd#....",".######...."
]
const KEG=[
	"........##",".......#og","...#######","..#ogggggg",
	".#gaorraao","#wcccbbbbb","#cdssvvvvd","#goraaaorr",
	"#goorarrgo","#goaoagoww","#goarogwgg","#gorrarggg",
	"#goarrgogg","#goorrrgao","#goaoaorrr","#cccbbbbbb",
	"#sddddvvvd",".#oaaooaaa","..#ogggggg","...#######"
]
var rat
var keg
var floor_tex

func _stamp(rows):
	var n=rows[0].length()
	var img=Image.create(n*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in n:
			var key=rows[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(PAL[key]))
			img.set_pixel(n*2-2-x,y,Color(PAL[key]))
	return ImageTexture.create_from_image(img)

func _bar(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _crate(img,x,y):
	_bar(img,x,y,24,22,"0b1026")
	_bar(img,x+2,y+2,20,18,"492f42")
	for i in 18:
		for dx in [i,17-i]: _bar(img,x+dx+2,y+i+2,3,1,"80504d")
	for dx in [1,19]:
		_bar(img,x+dx,y+1,4,20,"394366")
		for dy in [2,18]: _bar(img,x+dx+1,y+dy,2,2,"ae835d")

func _vault():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("0c1329"))
	var rng=RandomNumberGenerator.new()
	rng.seed=11797
	for j in 21:
		for i in 15:
			var x=i*46-23*(j%2)
			var y=54+j*13
			_bar(img,x,y,45,12,["162643","192643","1a2947"][rng.randi_range(0,2)])
			_bar(img,x+1,y,43,1,"293957")
			_bar(img,x+rng.randi_range(4,21),y+7,19,1,"122139")
	for y in [37,302]:
		_bar(img,0,y,640,23,"16152b")
		for x in range(0,640,29):
			_bar(img,x,y+3,28,12,"343458")
			_bar(img,x,y+4,28,2,"4c4d75")
			if x%58==0: _crate(img,x,y-5)
			else:
				for j in 4: _bar(img,x+6+j*4,y+6,2,8,"0f102a")
		_bar(img,0,y+18,640,3,"775044")
	for side in [-1,1]:
		var x=320+side*296
		for j in 6:
			var y=66+j*41
			_crate(img,x-14,y+12)
			_crate(img,x-14-side*23,y+16)
			_crate(img,x-14-side*10,y-1)
			if j%2==1: continue
			_bar(img,x-4,y-22,6,32,"a26143")
			_bar(img,x-10,y-13,18,6,"50283b")
			for i in 9:
				var h=15+rng.randi_range(-7,4)
				_bar(img,x-9+2*i,y-13-h,2,h,"cf5231")
				_bar(img,x-9+2*i,y-13-int(h/2),2,int(h/2),"f6ae43")
	for i in 300:
		var x=rng.randi_range(35,605)
		var y=rng.randi_range(63,308)
		_bar(img,x,y,rng.randi_range(1,4),2,"0b162f")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if floor_tex==null: floor_tex=_vault()
	g.draw_texture_rect(floor_tex,g.SCREEN,false)
	if g.subtle: return
	for i in 28:
		var t=fmod(g.elapsed*0.39+i*0.62,1.0)
		var p=Vector2(47+(i%2)*1184+23*sin(i*8+t*5),151+(i*113)%464-t*84)
		g.draw_rect(Rect2(p,Vector2(3,4)),Color(g.GOLD,0.8*(1-t)))

func enemy(g,e,p,tint):
	if rat==null: rat=_stamp(RAT)
	var side=1 if p.x>g.CENTER.x else -1
	var prev=p+Vector2(0,10)
	for j in 8:
		var q=p+Vector2(side*(10+3*j),14+roundf(5*sin(j*0.64+g.elapsed*4))-0.48*j*j)
		g.draw_line(prev,q,g.INK,7)
		g.draw_line(prev,q,Color("db7790"),3)
		prev=q
	g.sprite(rat,p,2,tint)
	var hand=p+Vector2(-side*17,11)
	var tip=hand+Vector2(-side*8,-24 if g.powder.phase=="warn" else -13)
	g.draw_line(hand,tip,g.INK,7)
	g.draw_line(hand,tip,Color("bc7643"),4)
	g.diamond(tip,8,g.FLAME)
	g.diamond(tip+Vector2.UP*2,5,g.GOLD)

func _wire(g,a,b,c,live):
	var d=a.direction_to(b)
	var length=a.distance_to(b)
	if length<2: return
	g.draw_line(a,b,g.INK,8)
	g.draw_dashed_line(a,b,c,4,5)
	if not live: return
	for j in 3:
		var at=a.lerp(b,(j+0.54)/3)
		if at.distance_to(a)<22 or at.distance_to(b)<29: continue
		for side in [-1,1]:
			g.draw_line(at,at-d.rotated(side*0.64)*10,g.GOLD,3)

func _circle(g,p,r,c,t):
	g.draw_circle(p,r,Color(c,0.12))
	g.draw_arc(p,r,0,TAU,80,g.INK,7)
	g.draw_arc(p,r,0,TAU,80,c,3)
	if t>0 and r>9: g.draw_arc(p,r-6,-PI/2,t*TAU-PI/2,80,g.GOLD,3)

func _ashes(g,p):
	g.draw_circle(p,21,Color("070e21bd"))
	for i in 7:
		var d=Vector2.from_angle(i*TAU/7)
		var q=p+d*(12+5*(i%2))
		g.draw_line(q,q+d*8,Color("91533d"),4)

func world(g):
	var f=g.powder
	var k=g.kegs
	if f.phase=="idle" or f.barrels.size()<2: return
	if keg==null: keg=_stamp(KEG)
	var burn=f.phase=="burn"
	var claim=f.phase=="claimed"
	if f.phase=="warn" or burn:
		var p=f.barrels[f.slot]
		_circle(g,p,f.rules.radius,g.RED if burn else g.GOLD,f.progress if burn else 0)
		for i in 2:
			var a=f.start if i==0 else f.barrels[0]
			var b=f.barrels[i]
			if i==f.slot and burn:
				_wire(g,a,f.spark,Color("5c4755"),false)
				_wire(g,f.spark,b,g.FLAME,true)
			else: _wire(g,a,b,Color("57425a") if i<f.slot else Color("bc955e"),false)
	elif claim and k.next>=0 and k.wait>0:
		var p=f.barrels[k.next]
		_circle(g,p,k.radius,g.MINT,0)
		if k.first!=k.next: _wire(g,f.barrels[k.first],p,g.MINT,true)
	if f.flash>0 and f.blast_slot>=0:
		var p=f.barrels[f.blast_slot]
		var t=clampf(1-f.flash/f.rules.flash,0,1)
		g.draw_circle(p,f.rules.radius,Color(g.FLAME,0.23*(1-t)))
		g.draw_arc(p,f.rules.radius,0,TAU,80,Color(g.RED,1-t),5)
		for i in (8 if g.subtle else 19):
			var d=Vector2.from_angle(i*2.4)
			var at=p+d*f.rules.radius*(0.15+t*0.85)
			g.draw_line(at-d*24,at,Color(g.GOLD,1-t),4)
	for i in 2:
		var p=f.barrels[i]
		var active=(burn and i==f.slot) or (claim and k.next==i and k.wait>0)
		if (claim and not active) or (not claim and i<f.slot):
			_ashes(g,p)
			continue
		if active: g.draw_circle(p,24,Color(g.MINT if claim else g.GOLD,0.3))
		g.sprite(keg,p,2,g.WHITE if active else Color("9b92a7"))

func overlay(g):
	var f=g.powder
	# The final keg starts under the hunter. Float a numbered marker
	# above an occluded keg and leave the real circle at its true center.
	if f.phase in ["warn","burn","claimed"]:
		for i in 2:
			if i<f.slot or (f.phase=="claimed" and i!=g.kegs.next): continue
			var at=f.barrels[i]
			if at.distance_to(g.hero)>44: continue
			var sign_y=1 if at.y<170 or (g.hero.y<at.y and at.y<540) else -1
			var mark=at+Vector2(36 if at.x<g.CENTER.x else -36,sign_y*57)
			var hue=g.MINT if f.phase=="claimed" else (g.GOLD if i==f.slot else g.PALE)
			g.draw_line(mark,mark.lerp(at,0.45),g.INK,5)
			g.draw_line(mark,mark.lerp(at,0.45),hue,2)
			g.draw_circle(mark,17,g.INK)
			g.draw_arc(mark,17,0,TAU,20,hue,2)
			g.sprite(keg,mark,1)
			g.mid(str(i+1),mark.x+19,mark.y+6,16,hue,true)
	if f.phase!="burn": return
	var k=g.kegs
	var p=f.barrels[f.slot]
	var q=f.spark
	var aim=k.aim_point(g)
	for i in 4:
		var angle=i*PI/2+PI/4
		if (p+Vector2.from_angle(angle)*28).distance_to(g.hero)<20: continue
		var c=g.MINT if aim!=null else g.GOLD
		g.draw_arc(p,28,angle-0.32,angle+0.32,7,g.INK,6)
		g.draw_arc(p,28,angle-0.32,angle+0.32,7,c,3)
	if q.distance_to(g.hero)>15:
		g.diamond(q,12,g.INK)
		g.diamond(q,10,g.FLAME)
		g.diamond(q+Vector2.UP*3,7,g.GOLD)
		g.diamond(q,4,g.WHITE)
		if not g.subtle:
			for i in 6:
				var t=fposmod(g.elapsed*3+i/6.0,1)
				g.diamond(q+Vector2(9*sin(i*5),-9-t*21),3-t*2,Color(g.GOLD,1-t))
	if aim!=null:
		g.draw_arc(aim,17,0,TAU,24,g.INK,5)
		g.draw_arc(aim,17,0,TAU,24,g.MINT,3)
	if k.can_cast(g):
		for side in [-1,1]:
			var badge=p+Vector2.DOWN*side*40
			if badge.distance_to(g.hero)<35 or badge.y<140 or badge.y>585: continue
			g.draw_circle(badge,12,g.INK)
			g.mid("E",badge.x,badge.y+5,16,g.GOLD,true)
			break

func hud(g,show_hint=true):
	var f=g.powder
	var k=g.kegs
	var msg=""
	var title=""
	var left=f.left
	var c=g.GOLD
	if f.phase=="warn":
		title="准备点火"
		msg="等引线燃起后夺火 · 也可击倒引火鼠熄火"
	elif f.phase=="burn":
		var p=f.barrels[f.slot]
		title="第 %d 桶"%(f.slot+1)
		var danger=p.distance_to(g.hero)<=f.rules.radius
		if danger: c=g.RED
		if danger and f.left<=0.72: msg="快离开红圈 · 或冲刺避爆"
		elif k.aim_point(g)!=null: msg="已对准 · 按住左键夺火反炸"
		else: msg="左键瞄火头或亮桶反炸"
		if k.can_cast(g):
			match g.free_build.links[g.hand]:
				g.ECHO: msg+=" / E 回响双爆"
				g.FIRE: msg+=" / E 烧整段线"
				g.SHADE: msg+=" / E 拉怪入桶"
				_: msg+=" / E 夺火"
		elif f.left>0.72 and g.free_build.links[g.hand]==g.FIRE: msg+=" / 余火踩过引线"
	elif f.phase=="claimed" and k.next>=0 and k.wait>0:
		left=k.wait
		title="反炸第%d桶"%(k.next+1)
		c=g.MINT
		msg="留身聚怪 · 拉开夹击可提前引爆" if k.link==g.SHADE else "回响追加 · 青圈只炸敌人"
	elif k.notice_left>0:
		c=g.MINT
		msg=k.notice
	elif f.index==0: msg="引线燃起后，左键夺火反炸 · 击倒引火鼠可熄火"
	if not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty():
		g.draw_encounter_label(msg,c,f.start.y<180 and g.hero.y<510)
