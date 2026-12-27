extends RefCounted

# Pixel scenery is painted once. Only ripples, sparks and the ferry lantern move.
const PALETTE={
	"#":"090e23", "b":"1d2949", "v":"493265", "p":"a278b1", "r":"db3850",
	"h":"912e48", "d":"593347", "o":"ae6936", "y":"ffc659", "w":"fff5c9",
	"c":"63efe3", "s":"4984ac", "t":"1c726d", "f":"ff7733", "i":"defff4"
}
const ART={
	"keeper":[
		"......y...........", ".....oyo..........", "....oyyyo.........",
		"..ooyyyyyoo..ooo..", ".oyyoyyyoyyo.o.y..", "oyoooooooooyoo.o..",
		".##b#####b##.o###.", "..#bwy#ywb#..oywy.", "..#vb###bv#..oywy.",
		".#pvrrhrrvp##o#y#.", ".#vybrrbbyvvyohhh.", ".#bvpbybpvb##o.r..",
		".#bbvbobvbb#.o....", "#bvvbbobvvbb#o....", "#vpbb###bbpv#o....",
		"###bb#.#bb###o....", "..#yy#.#yy#..o...."
	],
	"lamp":[
		".....y.....","....y.y....","..#######..",".#oyyyyyo#.",
		".#hrrrrrh#.","#hrroyorrh#","#rrowwworr#","#rrowwworr#","#hrroworrh#",
		".#hrrorrh#.",".#oyyyyyo#.","..#######..","....ryr....","....r.r...."
	],
	"brand":[
		"........f......",".......ff......","......fyf..f...",
		"...f.ffyyfff...","...fyfywyyf....","...fyywwwyf....",
		"..##yooyoooy#..",".#c#########c#.","#ci#ffywyff#ic#",
		".#c#fywwwyf#c#.","..#oywwwwwyo#..","..#ofywwwyfo#..",
		".#c#ffywyff#c#.","#ci#oyyyyyo#ic#",".#c#########c#.",
		"..##cccyccc##..","......cyc......",".......i......."
	],
	"lotus":[
		"....p....",".p.pwp.p.","..pwwwp..","ppwwywwpp",".ppwywpp.",
		"..thhht..","ttctttctt",".ttttttt."
	]
}
const DOCKS=[Vector2(164,183),Vector2(1116,509)]
var stamps={}
var bank

func _stamp(id,captured=false):
	var key=id+("+" if captured else "")
	if not stamps.has(key):
		var rows=ART[id]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var k=rows[y][x]
				if k==".": continue
				if captured: k={"r":"c","h":"s","o":"t"}.get(k,k)
				img.set_pixel(x,y,Color(PALETTE[k]))
		stamps[key]=ImageTexture.create_from_image(img)
	return stamps[key]

func _block(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _reeds(img,x,y,side,rng):
	for j in 9:
		var base=x+rng.randi_range(-9,9)
		var height=rng.randi_range(11,31)
		var bend=rng.randi_range(-8,12)*side
		var c=["0d393e","215456","123844","337065"][j%4]
		for i in height:
			var at=base+roundi(bend*pow(float(i)/height,2))
			_block(img,at,y-i,1 if i>height-6 else 2,1,c)
		if j%4==0:
			_block(img,base+bend-1,y-height-6,3,8,"774739")
			_block(img,base+bend,y-height-6,1,6,"c08052")
	for i in 4: _block(img,x-13+i*3,y+i,24-4*i,1,"0a2336" if i%2 else "235368")

func _dock(img,end,top,d,rng):
	# Board ends and wet planks reach into the shallows from opposite banks.
	for i in 9:
		var x=end+d*i*11
		var y=top+rng.randi_range(-1,1)
		_block(img,x-6,y-1,12,52,"081422")
		_block(img,x-5,y,10,45,"2c3344" if i%2 else "252f40")
		_block(img,x-5,y,1,44,"554950")
		_block(img,x-5,y,10,2,"60535a")
		for j in 5:
			_block(img,x+rng.randi_range(-3,3),y+rng.randi_range(4,30),1,rng.randi_range(2,11),"1c2334")
		for dy in [4,40]: _block(img,x-1,y+dy,2,2,"121c2e")
	for i in [0,5]:
		var x=end+d*i*11
		for y in [top+2,top+43]:
			_block(img,x-6,y-11,13,19,"090e21")
			_block(img,x-4,y-10,9,16,"453142")
			_block(img,x-4,y-8,2,14,"735144")
			for off in [-4,-1]: _block(img,x-5,y+off,11,2,"937054")
			_block(img,x-5,y-11,11,4,"a68059")
			_block(img,x-3,y-10,7,2,"543745")

func _water():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=40127
	# Moon broken into horizontal ribbons, then scattered reed reflections.
	for y in 360:
		var fade=clampf(absf(y-165)/170,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("0c253c").lerp(Color("071529"),fade))
	for i in 760:
		var y=rng.randi_range(30,324)
		var x=320+rng.randi_range(-90,90)+rng.randi_range(-55,55)
		_block(img,x,y,rng.randi_range(2,17),1,"102c47" if i%3 else "14334d")
	for i in range(-34,35):
		var radius=roundi(sqrt(35*35-i*i))
		var drift=rng.randi_range(-8,8)
		if i%5: _block(img,320-radius+drift,97+i,2*radius,1,"17415e" if i%3 else "214562")
	for i in 850:
		var x=rng.randi_range(0,630)
		var y=rng.randi_range(32,322)
		_block(img,x,y,rng.randi_range(2,17),1,"1b3b52" if i%3 else "0a1b32")
	for side in [-1,1]:
		for i in 15:
			var x=rng.randi_range(4,34)
			_reeds(img,x if side==1 else 640-x,62+i*19,side,rng)
		for i in 10:
			var x=rng.randi_range(2,211)
			_reeds(img,x if side==1 else 640-x,337-rng.randi_range(0,12),side,rng)
	_dock(img,82,106,-1,rng)
	_dock(img,558,269,1,rng)
	return ImageTexture.create_from_image(img)

func _ripple(g,p,width,color):
	for side in [-1,1]:
		for i in 3:
			var x=width*(0.5-0.16*i)
			g.draw_rect(Rect2(p.x-x,p.y+side*(i+1)*2,x*2,1),color)

func floor_art(g):
	if bank==null: bank=_water()
	g.draw_texture_rect(bank,g.SCREEN,false)
	var time=0.0 if g.subtle else g.elapsed
	for i in 2:
		var p=DOCKS[i]
		var side=-1 if i==0 else 1
		var arm=p+Vector2(side*21,-23)
		g.draw_line(arm,arm+Vector2.DOWN*48,g.INK,7)
		g.draw_line(arm,p+Vector2.UP*23,Color("ac7953"),4)
		g.draw_line(p+Vector2.UP*23,p+Vector2.UP*10,g.GOLD,2)
		g.draw_circle(p,39,Color("ed883410"))
		g.draw_circle(p,24,Color("ffab5120"))
		g.sprite(_stamp("lamp"),p,2,Color("eebea2"))
		for j in 10:
			var x=p.x-side*25+roundf(5*sin(time*3+j))
			g.draw_rect(Rect2(x-9,p.y+32+j*4,6+j,2),Color(g.GOLD,0.28-j*0.023))
	for p in [Vector2(92,420),Vector2(211,559),Vector2(1174,282),Vector2(1038,132)]:
		_ripple(g,p+Vector2.DOWN*9,46,Color("39898d88"))
		g.sprite(_stamp("lotus"),p,2,Color("b1b6db"))
	if not g.subtle:
		for i in 56:
			var x=640+sin(i*43)*118+cos(time*1.3+i)*14
			var y=113+i*9
			g.draw_rect(Rect2(roundf(x),y,5+i%13,2),Color("7dcedb23"))
		_ripple(g,g.hero+Vector2.DOWN*22,40+6*sin(time*8),Color("5fb5bd70"))

func monster(g,e,p,tint):
	g.sprite(_stamp("keeper"),p,3,tint,e.dir.x<0)

func _arrow(g,p,d,color):
	for side in [-1,1]:
		g.draw_line(p,p-d.rotated(side*0.68)*12,color,4)

func _wick(g,f):
	# Show where a manually aimed pellet could touch the wick. Do not turn
	# the hostile lane green until a real projectile actually hits.
	var r=f.rules.brand.radius
	var lined=false
	if g.manual:
		var w=g.next_weapon()
		var half=floori(w.count*0.5)
		for j in range(-half,half+1):
			var axis=g.aim.rotated(j*w.spread)
			var reach=clampf((f.p-g.hero).dot(axis),0,w.reach)
			var point=g.hero+axis*reach
			if point.distance_squared_to(f.p)>r*r: continue
			lined=true
			if reach>72:
				g.draw_dashed_line(g.hero+axis*30,point-axis*34,Color(g.WHITE,0.82),2,6)
			break
	var hue=g.WHITE if lined else g.GOLD
	for i in 4:
		var d=Vector2.from_angle(i*PI/2+PI/4)
		var point=f.p+d*r
		for signum in [-1,1]:
			var tip=point+d.rotated(signum*0.62)*10
			g.draw_line(point,tip,g.INK,6)
			g.draw_line(point,tip,hue,3)
	g.diamond(f.p,7,g.INK)
	g.diamond(f.p,5,hue)
	g.diamond(f.p,2,g.FLAME)

func _fire_path(g,f):
	var length=f.p.distance_to(f.end)
	if length<1: return
	var n=f.dir.orthogonal()
	var wide=f.brand_form==g.growth.WIDE
	var pierce=f.brand_form==g.growth.FOCUSED
	# Sample the moving front's actual radius. In the spread form, the
	# fan levels off at a fixed width instead of widening to the screen edge.
	var steps=ceili(length/32.0) if wide else 1
	for side in [-1,1]:
		var rim=PackedVector2Array()
		for j in range(steps+1):
			var at=f.p.lerp(f.end,float(j)/steps)
			rim.append(at+n*side*f.burn_radius(at))
		g.draw_polyline(rim,Color(g.INK,0.7),5)
		g.draw_polyline(rim,Color(g.MINT,0.8),2)
	var flow=0.5 if g.subtle else fposmod(g.elapsed*1.8,1)
	var total=ceili(length/138)
	if length>50:
		var start=f.p+f.dir*28
		g.draw_dashed_line(start,f.end,Color(g.GOLD,0.78),3,10)
		for j in total:
			var at=start.lerp(f.end,(j+0.23+flow*0.53)/total)
			if at.distance_to(g.hero)<26: continue
			_arrow(g,at,f.dir,g.MINT)
			if pierce: _arrow(g,at-f.dir*14,f.dir,g.GOLD)
			if wide and f.burn_radius(at)>40:
				for side in [-1,1]:
					var wing=at+n*side*f.burn_radius(at)*0.66
					if wing.distance_to(g.hero)>27: _arrow(g,wing,f.dir,g.GOLD)

func _fire_lamp(g,f):
	_fire_path(g,f)
	var r=f.burn_radius(f.p)
	var n=f.dir.orthogonal()
	var moving=f.phase=="fly"
	if moving:
		var reach=minf(58,f.brand_start.distance_to(f.p))
		var count=4 if g.subtle else 8
		for i in range(-count,count+1,2):
			var at=f.p+n*r*i/count
			var flicker=0.68 if g.subtle else 0.7+0.24*sin(g.elapsed*29+i*43)
			var tail=at-f.dir*reach*flicker
			if reach>2:
				g.draw_line(tail,at,Color(g.FLAME,0.67),6)
				g.draw_line(tail.lerp(at,0.54),at,g.GOLD,3)
			g.diamond(at,5,g.WHITE)
		g.draw_line(f.p-n*r,f.p+n*r,g.GOLD,3)
		for side in [-1,1]:
			var edge=f.p+n*r*side
			g.diamond(edge,8,g.INK)
			g.diamond(edge,6,g.MINT)
	else:
		g.draw_arc(f.p,34,0,TAU,32,g.INK,6)
		g.draw_arc(f.p,34,-PI/2,-PI/2+TAU*(1-clampf(f.progress,0,1)),32,g.MINT,4)
	if not g.subtle: g.draw_circle(f.p,30+3*sin(g.elapsed*14),Color(g.FLAME,0.15))
	g.sprite(_stamp("brand"),f.p,3)

func _path(g,f,ink,finish):
	var tracking=f.phase=="track"
	var flying=f.phase=="fly"
	var length=f.p.distance_to(finish)
	if length<1: return
	var normal=f.dir.orthogonal()
	var start=f.p+f.dir*minf(25,length)
	if not f.friendly and not f.hit_player:
		g.draw_line(f.p,finish,Color(g.RED,0.06 if tracking else 0.16),f.width*2)
		for side in [-1,1]:
			var a=f.p+normal*f.width*side
			var b=finish+normal*f.width*side
			if tracking:
				g.draw_dashed_line(a,b,Color(ink,0.6),2,8)
			else:
				g.draw_line(a,b,g.INK,4)
				g.draw_line(a,b,Color(ink,0.85),2)
	if length>25: g.draw_dashed_line(start,finish,Color(ink,0.8),2,10)
	var count=ceili(length/156.0)
	var flow=0.0 if g.subtle else fposmod(g.elapsed*1.8,1)
	if length>60:
		for i in count:
			var t=(i+0.35+flow*0.55)/count
			_arrow(g,start.lerp(finish,t),f.dir,ink)
	if tracking:
		for i in 4:
			var a=i*PI/2
			g.draw_arc(f.target,28,a+0.27,a+1.30,7,g.MINT if f.lured else ink,3)
	elif flying:
		# The line is only a future route; the light itself is the collision.
		for side in [-1,1]:
			var p=f.p+normal*side*9
			g.draw_line(p,p-f.dir*41+normal*side*12,Color(ink,0.7),3)
		if not g.subtle:
			for i in 9:
				var d=fposmod(g.elapsed*3+i/9.0,1.0)
				# Stop at one pixel; a nearly collapsed quad cannot be triangulated.
				if d>=0.75: continue
				var p=f.p-f.dir*(13+52*d)+normal*11*sin(i*9)
				g.diamond(p,4*(1-d),Color(ink,1-d))

func overlay(g):
	var f=g.ferry
	if f.phase=="idle": return
	if f.branded:
		_fire_lamp(g,f)
		return
	var moving=f.phase=="fly"
	var ink=g.GOLD if f.phase=="track" else g.RED
	if f.friendly: ink=g.MINT
	elif f.hit_player: ink=g.PALE
	var at=f.wall_preview(g)
	_path(g,f,ink,f.end if at==null else at)
	if at!=null:
		g.diamond(at,17,g.INK)
		g.diamond(at,14,g.MINT)
		g.diamond(at,10,g.INK)
		var toward=at.direction_to(g.lamp.point) if g.lamp.anchored(g.lamp.foe) else -f.dir
		_arrow(g,at+toward*6,toward,g.GOLD)
	var glow=0 if g.subtle else sin(g.elapsed*10)*3
	g.draw_circle(f.p,f.radius+18+glow,Color(ink,0.13))
	g.draw_circle(f.p,f.radius+5,Color(g.INK,0.78))
	_ripple(g,f.p+Vector2.DOWN*26,54,Color(ink,0.28))
	g.sprite(_stamp("lamp",f.friendly),f.p,3,Color("9aa6bc") if f.hit_player else Color.WHITE)
	if moving:
		g.draw_arc(f.p,f.width,0,TAU,28,g.INK,5)
		g.draw_arc(f.p,f.width,0,TAU,28,ink,3)
		if f.friendly:
			var hue=g.HUES[f.owner]
			for side in [-1,1]:
				var tip=f.p+f.dir.orthogonal()*side*(f.width+5)
				g.diamond(tip,8,g.INK)
				g.diamond(tip,6,hue)
	else:
		g.draw_arc(f.p,f.width,0,TAU,32,g.INK,6)
		g.draw_arc(f.p,f.width,-PI/2,-PI/2+TAU*(1-clampf(f.progress,0,1)),32,ink,4)
		g.diamond(f.p+Vector2.UP*f.width,4,g.WHITE)
		if f.can_brand(g): _wick(g,f)

func clock(g):
	var f=g.ferry
	if f.branded:
		var shape="火扇" if f.brand_form==g.growth.WIDE else ("贯火" if f.brand_form==g.growth.FOCUSED else "点燃")
		g.mid("烬狼火灯",888,26,17,g.MINT,true)
		g.mid(shape+" · %d 敌"%f.seen.size() if f.phase=="fly" else shape+" %.1f 秒"%(ceilf(f.left*10)/10),888,49,16,g.GOLD,true)
		return
	var tag="假身引灯" if f.lured else ("聚风移灯" if f.pulled else "漂灯追踪")
	var color=g.GOLD
	if f.friendly:
		tag="撞灯改向" if f.redirected else "夺灯成功"
		color=g.MINT
	elif f.phase=="lock":
		tag="假身锁定" if f.lured else ("移灯锁定" if f.pulled else "灯路锁定")
		color=g.RED
	elif f.phase=="fly":
		tag="漂灯掠过" if f.hit_player else "迎灯冲刺"
		color=g.PALE if f.hit_player else g.RED
	g.mid(tag,888,26,17,color,true)
	g.mid(g.post_shot.rules[f.owner].name if f.friendly else "%.1f 秒"%(ceilf(f.left*10)/10),888,49,16,g.WHITE,true)

func hud(g):
	var f=g.ferry
	if f.hint.is_empty(): return
	var color=g.MINT if f.friendly else (g.GOLD if f.phase=="track" else Color("ff8c78"))
	if f.hit_player and not f.branded: color=g.PALE
	var msg=f.hint
	if f.wall_preview(g)!=null:
		msg="火墙能拦灯 · 退到墙后等反击"
	elif f.can_brand(g):
		msg="按住左键射灯芯 · 借烬狼点灯反击"
		if f.phase=="lock": msg="按住左键射灯芯，或冲刺撞灯改向"
	elif f.phase=="fly" and not f.friendly and not f.hit_player and g.free_build.active and g.WOLF in g.pair:
		msg="冲刺穿灯夺取，或用火墙拦截点灯"
	if f.phase=="lock": msg+="    %.1f 秒"%(ceilf(f.left*10)/10)
	var w=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42
	var y=595 if g.hero.y<165 or (f.p.y<158 and g.hero.y<540) else 105
	g.draw_rect(Rect2(640-w/2,y-25,w,37),Color("080e20ef"))
	g.mid(msg,640,y,18,color,true)
