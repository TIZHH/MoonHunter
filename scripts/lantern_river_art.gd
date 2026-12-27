extends RefCounted

const COLORS={
	"#":"080d21","d":"272239","v":"483455","b":"334775","s":"6a96ba",
	"c":"68d7da","w":"fff7d0","g":"ffd66b","o":"c57235","a":"884030",
	"r":"d43945","y":"ff9a35","p":"90314a"
}
const PIXELS={
	"archer":[
		"....rr.......gg..","..rrrpr.....gy...","..p..#rp###go....",
		"....#ooogyyg#....","...#ogccygogo#...","..#obcbbggsobg#..",
		".#ogbbgggoyygog#.","#gggggoyyoaaoygg#","##aoddddddddoa###",
		".#bbdd#sw#swd#...","..#bsd#cc#ccd#...","..#ggb##dd##o#...",
		".#vbyrroogyyg#...","##bsbbyrpprygo#..","#scbgooggogyggg#.",
		"#bbgoosbvgobbgo#.","#bgobggddg#gg##..",".##ovvogooggg#...",
		"..#bsbbbgobb#....","..#obbbb#dbbo#...","..#gg###.##gg#...",
		"..###.....####..."
	],
	"raft":[
		".........g","........gg",".......gww","......gooy",
		".....goarp","....goaggg","...goagooy","..goaggyww",
		"..goagwwww",".gorggywww",".goragoggg","ggorpaaoyy",
		"ggopdddddd","gygdoooooo","gggddaaaaa","ogoaaaaaaa",
		".oggyyyyyy",".ooaaggggg","..oaaorrrr","...goooooy",
		"....gggoyy","......oggg","........gg",".........o"
	]
}
var sprites={}
var backdrop

func _sprite(id):
	if sprites.has(id): return sprites[id]
	var rows=PIXELS[id]
	var w=rows[0].length()
	var img=Image.create(w*2-1 if id=="raft" else w,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(COLORS[k]))
			if id=="raft": img.set_pixel(2*w-2-x,y,Color(COLORS[k]))
	sprites[id]=ImageTexture.create_from_image(img)
	return sprites[id]

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _lantern(img,x,y):
	_box(img,x-2,y-20,5,24,"221d36")
	_box(img,x-6,y-20,13,3,"713e40")
	_box(img,x-5,y-16,11,11,"912f47")
	_box(img,x-4,y-15,9,9,"e17445")
	_box(img,x-2,y-15,5,9,"ffcf77")
	_box(img,x-6,y-5,13,2,"b16645")
	for j in 4: _box(img,x-4+j,y+j*3,8-j*2,1,"ac5049")

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=105772
	img.fill(Color("0b2038"))
	for i in 2000:
		var x=rng.randi_range(10,630)
		var y=rng.randi_range(35,323)
		var w=rng.randi_range(3,13)
		_box(img,x,y,w,1,"163c55" if i%4==0 else "0b2a44")
		if i%7==0: _box(img,x+w-2,y+2,w,1,"1c4561")
	# Paired stepped banks and a string of festival lights.
	for side in [0,1]:
		for i in 19:
			var w=31+roundi(9*sin(i*0.62+side*3))
			var x=640-w if side else 0
			var y=34+i*16
			_box(img,x,y,w,16,"0c122b")
			_box(img,x+1,y+1,w-2,14,"273354" if i%2 else "212846")
			_box(img,x+1,y+1,w-2,2,"455780")
			var lip=x-3 if side else x+w
			_box(img,lip,y,3,16,"4d7390")
			if i%3==0: _lantern(img,lip+(-5 if side else 6),y+12)
			for j in 7:
				var height=rng.randi_range(4,16)
				_box(img,lip+rng.randi_range(-6,6),y-height,2,height,"25565c")
	for row in [45,321]:
		_box(img,0,row-4,640,8,"111831")
		for x in range(0,640,32):
			for j in 32:
				var y=row-6+roundi(5*sin(PI*j/32))
				_box(img,x+j,y,1,2,"714550")
			if x%64==0: _lantern(img,x,row+4)
			else: _box(img,x-3,row-8,6,15,"483044")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if backdrop==null: backdrop=_paint()
	g.draw_texture_rect(backdrop,g.SCREEN,false)
	if g.subtle: return
	for i in 20:
		var t=fmod(g.elapsed*0.35+i*0.731,1.0)
		var p=Vector2(104+i*53,125+(i*103)%405+roundi(t*27))
		g.draw_rect(Rect2(p,Vector2(15,2)),Color("87c8ec",0.4*sin(PI*t)))

func enemy(g,e,p,tint):
	var f=g.river
	g.sprite(_sprite("archer"),p,2,tint,f.dir.x<0)
	var base=p+f.dir*20
	var notch=base-f.dir*minf(19,7+14*f.progress)
	var drawn=f.phase=="drift"
	for side in [-1,1]:
		var end=base+Vector2.DOWN*side*25
		var elbow=end.lerp(base,0.5)+f.dir*8
		for q in [base+f.dir*7,end]:
			g.draw_line(q,elbow,g.INK,7)
			g.draw_line(q,elbow,g.GOLD,3)
		g.draw_line(end,notch,Color("c6c2ac"),2)
		g.diamond(end,4,g.RED)
	if drawn:
		g.draw_line(notch,base+f.dir*20,g.WHITE,2)
		g.diamond(base+f.dir*20,6,g.RED)

func _arrow(g,p,d,c):
	for side in [-1,1]:
		var a=p-d.rotated(side*0.65)*11
		g.draw_line(a,p,g.INK,6)
		g.draw_line(a,p,c,3)

# A single pooled effect keeps the impact line fixed while the boat moves on.
func counter(g,fx,t):
	var d=fx.p.direction_to(fx.to)
	var u=0.65 if g.subtle else 1.0-pow(1.0-t,2.0)
	var a=clampf((1-t)*2.5,0.0,1.0)
	var n=int(fx.r)
	for i in n:
		var side=-d.orthogonal()*(i-(n-1)*0.5)
		var origin=fx.p+side*20
		var tip=origin.lerp(fx.to,u)+side*24*sin(PI*u)
		var axis=(d+side*0.18*cos(PI*u)).normalized()
		var tail=tip-axis*31
		g.draw_line(origin,tip,Color(g.GOLD,0.55*a),3)
		g.draw_line(tail,tip,Color(g.INK,a),8)
		g.draw_line(tail,tip,Color(g.WHITE,a),3)
		for sign_y in [-1,1]:
			var wing=tip-axis.rotated(sign_y*0.56)*16
			g.draw_line(wing,tip,Color(g.INK,a),8)
			g.draw_line(wing,tip,Color(g.GOLD,a),4)
		g.diamond(tail,6,Color(g.INK,a))
		g.diamond(tail,4,Color(fx.c,a))

func _strip(g,f,area,flash):
	var rect=area.intersection(g.FIELD)
	if not rect.has_area(): return
	var hot=f.phase=="drift" and f.until_shot()<0.45
	var c=g.RED if hot or flash>0 else Color("ff9775")
	var alpha=0.12 if hot else 0.045
	if flash>0: alpha=0.14 if g.subtle else 0.19+flash*0.11
	g.draw_rect(rect,Color(c,alpha))
	if rect.size.y<21 or rect.size.x<38: return
	var rows=maxi(1,floori(rect.size.y/(39 if flash>0 else 110)))
	for i in rows:
		var y=rect.position.y+rect.size.y*(i+0.5)/rows
		var a=Vector2(rect.position.x,y)
		var b=Vector2(rect.end.x,y)
		if flash>0:
			var t=0.56 if g.subtle else 0.04+(1-flash)*0.92
			var tip=a.lerp(b,t if f.dir.x>0 else 1-t)
			g.draw_line(a,b,Color(c,0.68),3)
			g.draw_line(tip,tip-f.dir*minf(36,rect.size.x*t),g.GOLD,3)
			_arrow(g,tip,f.dir,g.WHITE)
		else:
			var count=maxi(1,floori(rect.size.x/270))
			for j in count:
				var p=a.lerp(b,(j+0.55)/count)
				if p.distance_to(g.hero)>38: _arrow(g,p,f.dir,Color(c,0.84 if hot else 0.42))

func _rain(g,f,boat,flash):
	var field=g.FIELD
	var r=f.rules.cover
	var top=boat.y-r
	var bottom=boat.y+r
	var left=field.position.x if f.dir.x>0 else boat.x
	var right=field.end.x if f.dir.x<0 else boat.x
	_strip(g,f,Rect2(field.position.x,field.position.y,field.size.x,maxf(0,top-field.position.y)),flash)
	_strip(g,f,Rect2(left,top,right-left,r*2),flash)
	_strip(g,f,Rect2(field.position.x,bottom,field.size.x,maxf(0,field.end.y-bottom)),flash)

func _next_boat(f):
	return f.start.lerp(f.end_pos,clampf(f.progress+f.until_shot()/f.duration,0,1))

func _shelter(g,f):
	var edge=g.FIELD.position.x if f.dir.x<0 else g.FIELD.end.x
	var r=f.rules.cover
	var lane=Rect2(minf(edge,f.boat.x),f.boat.y-r,absf(edge-f.boat.x),2*r).intersection(g.FIELD)
	if not lane.has_area(): return
	g.draw_rect(lane,Color("21e5b933"))
	g.draw_rect(lane,g.INK,false,6)
	g.draw_rect(lane,g.MINT,false,3)
	var travel=signf(f.end_pos.y-f.start.y)
	var step=maxi(1,floori(lane.size.x/130))
	for i in step:
		var x=lane.position.x+(i+0.5)*lane.size.x/step
		var q=Vector2(x,f.boat.y+travel*(r-9))
		if q.distance_to(g.hero)>32: _arrow(g,q,Vector2.DOWN*travel,g.MINT)
	if f.sealed: return
	# The gold mark shows the centre of the safe lane at the next
	# impact and gives the player a destination while the boat drifts.
	var future=_next_boat(f)
	var point=Vector2(clampf(g.hero.x,lane.position.x+18,lane.end.x-18),future.y)
	if point.distance_to(g.hero)>35:
		if not f.covered(g.hero):
			var d=g.hero.direction_to(point)
			_arrow(g,g.hero+d*33,d,g.MINT)
		g.diamond(point,10,g.INK)
		g.diamond(point,7,g.GOLD)
		g.diamond(point,4,g.INK)

func world(g):
	var f=g.river
	if f.phase=="idle": return
	var path=f.start.direction_to(f.end_pos)
	var a=f.start-path*38
	var b=f.end_pos+path*38
	g.draw_line(a,b,Color("0c52836e"),79)
	for side in [-1,1]:
		var offset=Vector2(side*40,0)
		g.draw_dashed_line(a+offset,b+offset,Color("7ec9e588"),2,9)
	if f.sweep_flash>0:
		_rain(g,f,f.flash_boat,clampf(f.sweep_flash/f.rules.flash,0,1))
	elif f.sealed:
		var ice=g.HUES[g.CROW]
		var from=f.source+f.dir*32
		var to=f.boat-f.dir*42
		g.draw_dashed_line(from,to,ice,2,8)
		for i in 4:
			var t=fmod(i*0.25+(0.0 if g.subtle else g.elapsed*0.62),1.0)
			var p=from.lerp(to,t)
			for j in 3:
				var v=Vector2.from_angle(j*PI/3)*8
				g.draw_line(p-v,p+v,ice,2)
	elif f.phase=="drift": _rain(g,f,f.boat,0.0)
	if f.phase=="drift": _shelter(g,f)
	if not g.subtle:
		for i in 6:
			var t=fmod(g.elapsed*1.9+i/6.0,1)
			var q=f.boat-path*(16+34*t)
			var w=14+19*t
			g.draw_line(q-Vector2(w,0),q+Vector2(w,0),Color(g.GOLD,0.52*(1-t)),2)
	g.draw_circle(f.boat,36,Color("091528b8"))
	g.sprite(_sprite("raft"),f.boat,3,g.WHITE)

func overlay(g):
	var f=g.river
	if f.phase=="idle": return
	var l=g.lantern
	var p=f.boat
	var aimed=l.stock>0 and l.aimed(g)
	var rack=p+Vector2(0,9)
	if rack.distance_to(g.hero)<34: rack+=Vector2(0,-43)
	for i in int(l.rules.capacity):
		var q=rack+Vector2((i-(l.rules.capacity-1)*0.5)*13,0)
		var c=g.GOLD if i<l.stock else Color("636380")
		g.draw_rect(Rect2(q-Vector2(5,11),Vector2(11,23)),g.INK)
		g.draw_line(q+Vector2.DOWN*9,q-Vector2.DOWN*4,c,3)
		g.diamond(q+Vector2.UP*5,5,g.WHITE if i<l.stock else c)
	if f.phase=="drift":
		var t=clampf(f.until_shot(),0.0,1.0)
		if t>0.002:
			g.draw_arc(p,39,-PI/2,TAU*t-PI/2,42,g.INK,5)
			g.draw_arc(p,39,-PI/2,TAU*t-PI/2,42,g.HUES[g.CROW] if f.sealed else (g.RED if t<0.45 else g.GOLD),2)
	if l.stock<=0: return
	for j in 4:
		var angle=PI/4+j*PI/2
		var q=p+Vector2.from_angle(angle)*l.rules.radius
		if q.distance_to(g.hero)<22: continue
		g.draw_arc(p,l.rules.radius,angle-0.3,angle+0.3,7,g.INK,5)
		g.draw_arc(p,l.rules.radius,angle-0.3,angle+0.3,7,g.MINT if aimed else g.GOLD,3)

func _shoot(g,l):
	var msg="按住左键瞄船反射"
	if l.aimed(g): msg="已瞄船 · 左键反射"
	elif not l.in_range(g): msg="靠近后左键瞄船"
	if g.card_cd<=0: msg+=" / E 后备加持"
	elif g.mask_cd<=0 and g.other_card_cd<=0: msg+=" / Q 换面再 E"
	return msg

func hud(g,show_hint=true):
	var f=g.river
	var l=g.lantern
	var c=g.GOLD
	var msg=""
	var drift=f.phase=="drift"
	var left=f.until_shot() if drift else f.left
	if f.phase!="idle":
		var action="反射 " if l.stock>0 else "追击 "
		if drift:
			action="箭雨 "
			c=g.MINT if f.covered(g.hero) else g.RED
		if f.sealed:
			action="冰封 "
			c=g.HUES[g.CROW]
		g.mid("存箭 %d / %d"%[l.stock,l.rules.capacity],896,25,17,g.GOLD,true)
		g.mid(action+"%.1f"%(ceilf(left*10)/10),896,48,16,c,true)
	if not show_hint: return
	var drift_y=_next_boat(f).y-g.hero.y if drift else 0.0
	var ahead=(g.hero.x-f.boat.x)*f.dir.x<0
	if f.sealed:
		msg="弓弦冻结 · 下轮自动接箭，可离开青带"
	elif drift and (ahead or absf(drift_y)>f.rules.cover):
		if ahead:
			msg="向左进船后青带" if f.dir.x<0 else "向右进船后青带"
		else: msg="向下跟船" if drift_y>0 else "向上跟船"
		msg+=" · 下一轮站在青带内"
		c=g.RED
	elif drift and not f.covered(g.hero):
		msg="等青带移到脚下 · 站稳接箭"
		c=g.GOLD
	elif drift and left<=0.48:
		msg="保持在青带内 · 准备接箭"
	elif l.notice_left>0: msg=l.notice
	elif l.stock>0 and f.phase!="idle": msg=_shoot(g,l)
	elif f.phase=="open": msg="箭雨已停 · 追击放灯弓手"
	elif f.notice_left>0: msg=f.notice
	elif drift: msg="跟船留在青带 · 存满三箭自动反击"
	elif f.index==0: msg="跟船上下移动 · 青带挡箭，满三箭后备助攻"
	if not msg.is_empty(): g.draw_encounter_label(msg,c,f.boat.y<167 and g.hero.y<516)
