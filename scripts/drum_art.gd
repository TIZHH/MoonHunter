extends RefCounted

const INK={"#":"090b22","d":"22203e","b":"3c3c6b","v":"68649a","s":"8da8ce",
	"r":"9b2440","f":"ff5545","o":"a84b2a","g":"f4a330","w":"fff5d7","y":"ffde78"}
const ARMOR=[
	"...........#r","..........#rf",".........#frf",
	".........#rfy","......###r#yg",".....#vbbyggy",
	"....#svbboywg","...#vsbbbogyy","...#oyggggoyg",
	"..#ggoddddd#o",".#og#bb#ww#db",".##b#ob#gf#db",
	".#vb#oo####oy","#svbboogggggg","#vboy#vooooob",
	"#oygo#bbrroob","##od#bbddggdd","#bb#bbdoyyygo",
	"#dd#vgogggggg",".##gg#roddddd","..#bb#ddddddd",
	"..#vb#ogggggg","..#boo##bbbbb","..#ddbb###...",
	".#bbddd#.....",".#######....."
]
var armor
var ridge

func _armor():
	if armor!=null: return armor
	var half=ARMOR[0].length()
	var img=Image.create(half*2-1,ARMOR.size(),false,Image.FORMAT_RGBA8)
	for y in ARMOR.size():
		for x in half:
			var key=ARMOR[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(INK[key]))
			img.set_pixel(2*half-2-x,y,Color(INK[key]))
	armor=ImageTexture.create_from_image(img)
	return armor

func _stone(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _banner(img,x,y,side):
	# Silk standards with torn hems and a gold studded drum insignia.
	_stone(img,x-2,y-58,5,65,"0c1129")
	_stone(img,x-1,y-62,2,65,"91634c")
	for i in range(-5,6):
		var w=3-floori(absf(i)*0.5)
		_stone(img,x-w,y-59+i,2*w+1,1,"d59147")
	for i in 26:
		var dx=x+side*(2+i)
		var top=y-52+roundi(2*sin(i*0.26))
		var length=43-roundi(absf(i-13)*0.65)-(i*17)%4
		if i==6 or i==19: length-=9
		var fold="6e1d3f" if i<5 or (i>12 and i<19) else "932c48"
		_stone(img,dx,top,1,length,fold)
		_stone(img,dx,top,1,2,"cf674f")
		_stone(img,dx,top+length-3,1,2,"ce7748")
		if absi(i-12)<=8:
			var h=roundi(sqrt(64-(i-12)*(i-12)))
			_stone(img,dx,top+16-h,1,2,"ffbe63")
			_stone(img,dx,top+16+h,1,2,"ffbe63")
		if absi(i-12)<4: _stone(img,dx,top+16-absi(i-12),1,4,"eca549")

func _mountains():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=96017
	for y in 360:
		var sky=Color("101435").lerp(Color("855075"),clampf((y-20)/53.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),sky)
	for i in 90: _stone(img,rng.randi_range(0,639),rng.randi_range(37,73),1,1,"bfabdc")
	for y in range(-22,23):
		var r=roundi(sqrt(484-y*y))
		_stone(img,438-r,60+y,2*r+1,1,"ffdcac")
	for i in 24:
		_stone(img,rng.randi_range(315,462),rng.randi_range(61,76),rng.randi_range(11,50),1,"bd7e89")
	for layer in 3:
		var jag=0
		for x in 640:
			jag=clampi(jag+rng.randi_range(-1,1),-3,3)
			var wave=absf(sin(x*0.03+layer*1.4))+absf(sin(x*0.074+layer))*0.45
			var ridge_y=53+layer*14+roundi(wave*11)+jag
			_stone(img,x,ridge_y,1,360-ridge_y,["443965","252751","101935"][layer])
			if x%29==5 and layer==1:
				_stone(img,x-1,ridge_y-5,7,10,"1b1c39")
				_stone(img,x-2,ridge_y-7,9,2,"1b1c39")
				_stone(img,x+1,ridge_y-4,2,2,"e69a53")
	for y in range(86,322):
		var edge=clampf(absf(189-y)/104,0,1)
		var col=Color("1a2847").lerp(Color("13172f"),edge)
		img.fill_rect(Rect2i(15,y,610,1),col)
	for i in 1400:
		var x=rng.randi_range(19,614)
		var y=rng.randi_range(89,307)
		var w=rng.randi_range(2,15)
		_stone(img,x,y,w,1,"243353" if i%3==0 else "161d38")
		if i%5==0:
			_stone(img,x+w,y-1,4,1,"10162d")
			_stone(img,x+1,y+1,w,1,"0e192f")
	for side in [-1,1]:
		var x=320+302*side
		for j in 15:
			var y=83+j*16
			for i in 16:
				var width=roundi(14+sin(i*0.2)*4)+rng.randi_range(0,2)
				_stone(img,x-width,y+i,2*width,1,"181934")
				_stone(img,x-side*width,y+i,4,1,"363758" if i<9 else "292b49")
		for y in [97,211,317]: _banner(img,x+side*13,y,-side)
	for y in [89,318]:
		_stone(img,27,y-3,586,7,"090f28")
		_stone(img,27,y-3,586,1,"564465")
		for x in range(37,610,32):
			_stone(img,x,y-7,9,14,"0f142e")
			_stone(img,x,y-7,9,2,"825544")
			_stone(img,x+3,y-4,3,3,"d09354")
	for side in [-1,1]:
		var x=320+side*255
		_banner(img,x,88,-side)
		_banner(img,x-side*43,96,-side)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if ridge==null: ridge=_mountains()
	g.draw_texture_rect(ridge,g.SCREEN,false)
	var center=g.FIELD.get_center()
	# Faded lacquer and studs set into the hilltop parade ground.
	for i in 24:
		var angle=TAU*i/24
		var col=Color("b37f5d44")
		g.draw_arc(center,171,angle+0.03,angle+0.225,5,col,3)
		g.diamond(center+Vector2.from_angle(angle)*182,5,col)
	if g.subtle: return
	for i in 23:
		var t=fposmod(g.elapsed*0.3+i*0.87,1)
		var x=fposmod(91*i+128*t,1220)+30
		var y=601-107*t+roundf(sin(i+t*8)*6)
		g.draw_rect(Rect2(x,y,4,2),Color("ffb859",sin(PI*t)*0.72))

func _drum(g,p,claimed):
	var hue=g.MINT if claimed else g.GOLD
	g.draw_circle(p,18,g.INK)
	g.draw_circle(p,16,Color("166965" if claimed else "a42c3a"))
	for i in 10:
		g.diamond(p+Vector2.from_angle(TAU*i/10)*13,2,hue)
	g.draw_circle(p,10,hue)
	g.draw_circle(p,7,g.INK)
	g.diamond(p,5,g.WHITE)

func enemy(g,e,p,tint):
	var f=g.drum
	var claimed=f.owner>=0
	var face=p+Vector2.DOWN*9
	g.sprite(_armor(),p+Vector2.UP*4,2,tint)
	var lift=f.progress if f.phase=="raise" else 1.0
	if f.phase in ["flash","rush"]: lift=0
	for side in [-1,1]:
		var hand=p+Vector2(side*19,2)
		var tip=p+Vector2(side*(10+lift*21),8-39*lift)
		g.draw_line(hand,tip,g.INK,8)
		g.draw_line(hand,tip,g.GOLD,4)
		g.draw_circle(tip,7,g.INK)
		g.draw_circle(tip,5,g.WHITE if not claimed else g.MINT)
		g.diamond(hand,6,Color("99463d"))
	_drum(g,face,claimed)

func _chevron(g,p,d,color):
	for side in [-1,1]:
		var tail=p-d.rotated(side*0.65)*12
		g.draw_line(p,tail,g.INK,7)
		g.draw_line(p,tail,color,3)

func _rush(g,f,e):
	var running=f.phase=="rush"
	if f.will_stop(g,e) or f.hits>0: return
	var a=e.p if running else e.start
	var b=e.end
	var d=a.direction_to(b)
	var length=a.distance_to(b)
	var radius=e.r+g.PLAYER_RADIUS
	var tracking=f.phase=="raise"
	var color=g.GOLD if tracking else g.RED
	if length<1:
		g.draw_arc(a,radius,0,TAU,24,color,2)
		return
	g.draw_line(a,b,Color(color,0.075 if tracking else 0.17),radius*2)
	for side in [-1,1]:
		var edge=d.orthogonal()*radius*side
		g.draw_line(a+edge,b+edge,Color(g.INK,0.83),5)
		if tracking: g.draw_dashed_line(a+edge,b+edge,color,2,10)
		else: g.draw_line(a+edge,b+edge,color,3)
		var angle=d.angle()+side*PI/2
		g.draw_arc(b if side>0 else a,radius,angle-PI,angle,16,color,2)
	var count=ceili(length/142.0)
	var slide=0.5 if g.subtle else fposmod(g.elapsed*1.75,1)
	for i in count:
		var at=a.lerp(b,(i+0.27+slide*0.58)/count)
		if at.distance_to(g.hero)>36: _chevron(g,at,d,color)

func _hue(g,f):
	if f.owner>=0: return g.MINT
	if f.hits>0: return g.PALE
	return g.GOLD if f.phase=="raise" else g.RED

func draw(g):
	var f=g.drum
	if f.phase in ["idle","flash"]: return
	var owned=f.owner>=0
	var color=_hue(g,f)
	for e in f.members:
		if e.hp<=0: continue
		if owned:
			if e.p.distance_to(f.source)>52:
				g.draw_dashed_line(f.source,e.p,Color(g.MINT,0.65),2,9)
		else: _rush(g,f,e)
	# Claiming the beat removes the charge guides on the very same frame.
	if f.phase=="rush": return
	var origin=f.source
	if not owned and f.target.distance_to(g.hero)>37:
		g.draw_arc(f.target,21,0,TAU,16,color,3)
		g.diamond(f.target,6,g.GOLD)
	if owned and (f.foe==null or f.foe.hp<=0): _drum(g,origin,true)
	var ring=f.rules.radius+19
	g.draw_arc(origin,ring,0,TAU,48,g.INK,7)
	g.draw_arc(origin,ring,0,TAU,48,Color(color,0.4),3)
	var charge=1-f.progress
	if owned: charge=(f.left+(f.rules.lock if f.phase=="raise" else 0.0))/(f.rules.raise+f.rules.lock)
	if charge>0:
		g.draw_arc(origin,ring,-PI/2,TAU*charge-PI/2,48,color,4)
	for side in [-1,1]:
		g.diamond(origin+Vector2(side*ring,0),6,color)
	if owned and not g.subtle:
		g.draw_arc(origin,45+fposmod(g.elapsed*45,24),0,TAU,36,Color(g.MINT,0.38),2)

func _member(g,f,e):
	var flip=1 if e.p.y<147 else -1
	var at=(e.p+Vector2(0,(e.r+14)*flip)).round()
	if at.distance_to(g.hero)<28: return
	var color=_hue(g,f)
	if f.owner>=0:
		g.diamond(at,10,g.INK)
		g.diamond(at,7,g.MINT)
		g.diamond(at,4,g.HUES[f.owner])
	elif f.will_stop(g,e) or f.hits>0:
		g.draw_rect(Rect2(at-Vector2(8,3),Vector2(16,6)),g.INK)
		g.draw_rect(Rect2(at-Vector2(6,1),Vector2(12,2)),g.HUES[g.CROW] if e.ice>0 else g.PALE)
	else:
		var d=e.start.direction_to(e.end)
		if d!=Vector2.ZERO:
			g.draw_circle(at,11,g.INK)
			_chevron(g,at+d*5,d,color)

func overlay(g):
	var f=g.drum
	if f.phase in ["idle","flash"]: return
	for e in f.members:
		if e.hp>0: _member(g,f,e)
	if f.phase=="rush": return
	var at=f.source
	if f.owner<0:
		var aimed=g.manual and g.drum_aim()
		var hue=g.WHITE if aimed else g.GOLD
		for i in 4:
			var d=Vector2.from_angle(i*PI/2+PI/4)
			var tip=at+d*(32 if aimed else 46)
			if tip.distance_to(g.hero)>29: _chevron(g,tip,-d,hue)
	else:
		var ready=g.card_cd<=0
		# Keep the captured partner below the drum, away from passive-hit popups.
		for dy in [66,-66]:
			var badge=at+Vector2(0,dy)
			if badge.y<126 or badge.y>610 or badge.distance_to(g.hero)<64: continue
			g.draw_rect(Rect2(badge-Vector2(54,15),Vector2(108,30)),g.INK)
			g.sprite(g.players[f.owner],badge-Vector2(36,0),1)
			g.mid("E 落槌" if ready else "已夺拍",badge.x+11,badge.y+6,17,g.MINT,true)
			break

func _risk(g,f):
	if f.hits>0: return false
	for e in f.members:
		if e.hp<=0 or f.will_stop(g,e): continue
		var a=e.p if f.phase=="rush" else e.start
		var foot=a if a==e.end else Geometry2D.get_closest_point_to_segment(g.hero,a,e.end)
		if foot.distance_to(g.hero)<=g.PLAYER_RADIUS+e.r: return true
	return false

func hud(g,top_free=true):
	var f=g.drum
	if f.phase in ["idle","flash"]:
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT if f.owner>=0 else g.GOLD)
		elif f.index==0: g.draw_encounter_label("鼓手举槌时 · 按住左键瞄准鼓手夺拍",g.GOLD)
		return
	var color=_hue(g,f)
	var title="举槌追踪" if f.phase=="raise" else "落槌倒计时"
	var msg=f.hint
	var seconds=f.left
	if f.owner>=0:
		title=g.MASKS[f.owner]+"夺拍"
		var move=g.drum_beat.rules.masks[f.owner]
		var skill=move.name+" · "+move.tip
		if f.phase=="raise": seconds+=f.rules.lock
		if g.card_cd<=0: msg=skill+" · 等鼓响或按 E 提前触发"
		elif g.other_card_cd<=0 and g.mask_cd<=0: msg=skill+" / Q 换面再按 E"
		else: msg=skill+" / 等鼓响反击"
	elif f.phase=="rush":
		title="冲锋"
		if f.hits>0: msg="本轮已受击 · 余下冲锋不再伤人"
		elif _risk(g,f): msg="快离开红道 · 或冲刺穿过" if g.dash_cd<=0 else "快离开红道"
		else:
			color=g.MINT
			msg="已避开 · 等冲锋结束"
	elif f.phase=="lock":
		if _risk(g,f): msg="移出红道 · 或立刻手瞄鼓手夺拍"
		else:
			color=g.MINT
			msg="保持在红道外 · 按住左键打鼓手夺拍"
	elif g.manual and g.drum_aim(): msg="已瞄准鼓手 · 普攻命中夺拍，后备反击"
	elif f.lured: msg="假身引兵 · 手瞄鼓手夺拍"
	else: msg="按住左键瞄准鼓手夺拍 · 红箭锁定后侧移"
	if top_free:
		g.mid(title,896,25,17,color,true)
		g.mid("%.1f 秒"%(ceilf(seconds*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty(): g.draw_encounter_label(msg,color,f.source.y<175 and g.hero.y<510)
