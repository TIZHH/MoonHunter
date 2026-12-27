extends RefCounted

const INKS={"#":"080e23","b":"1c1d46","p":"503981","v":"8a6dc7","h":"d3bdf1",
	"o":"955128","y":"f5bf5f","i":"87e6ee","w":"fff5d5","t":"26748d"}
# The scribe wears the crescent from the basin as a gold-edged headdress.
const ROBES=[
	"....#......","....#y.....","....#oy...#",
	"....#oyy##v",".....#oyyvv","....##pywwy",
	"...#vvppoyy","..#vppvvvvv","..#ppoyyyyy",
	".#vvob#####",".#ppob##ii#",".#bbob#bww#",
	".#ppobbbbbb",".#vo#ipppoy","..#p#tiip#y",
	".#vpp#tiiy#","#vppbb#tyyh","#vhpp#v#pyw",
	"#hvp#vvpp#y","#vv#vvppb#y",".##vpppb#iy",
	".#pvppb#iti","#ypvbb#vtii",".#yyoobvyyo",
	"..#bbbyyoo#","..#bb##....","..###......"
]
var stage
var scribe

func _robe():
	if scribe!=null: return scribe
	var w=ROBES[0].length()
	var img=Image.create(w*2-1,ROBES.size(),false,Image.FORMAT_RGBA8)
	for y in ROBES.size():
		for x in w:
			var key=ROBES[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(INKS[key]))
			img.set_pixel(w*2-2-x,y,Color(INKS[key]))
	scribe=ImageTexture.create_from_image(img)
	return scribe

func _box(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _pillar(img,x,y):
	for j in 13:
		var span=mini(7,2+mini(j,12-j))
		_box(img,x-span,y+12+j,span*2+1,1,"4d7893" if j%3==1 else "214262")
	for i in 3:
		_box(img,x-12+i*2,y+5-i*3,25-i*4,6,"0c152f")
		_box(img,x-11+i*2,y+5-i*3,23-i*4,2,"564871")
		_box(img,x-10+i*2,y+5-i*3,13-i,1,"9888a3")
	_box(img,x-6,y-20,13,20,"0e172f")
	_box(img,x-5,y-19,11,17,"226080")
	_box(img,x-3,y-16,7,12,"5bcddd")
	_box(img,x-1,y-14,3,8,"fff7ca")
	for i in 10:
		var w=2+i
		_box(img,x-w,y-29+i,w*2+1,1,"172244")
		_box(img,x-w,y-29+i,w,1,"475487")
	_box(img,x-12,y-19,25,2,"8a6354")
	_box(img,x-1,y-32,3,4,"ecb467")

func _water():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=9416
	for y in 360:
		var fade=clampf((y-30)/55.0,0,1)
		var col=Color("111a43").lerp(Color("4b649a"),fade)
		if y>=81: col=Color("162c55").lerp(Color("101434"),clampf((y-81)/120.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),col)
	for i in 152: _box(img,rng.randi_range(0,639),rng.randi_range(29,76),1,1,"bdbada")
	# Crescent and its broken reflection run down the western side.
	for y in range(-20,21):
		var w=roundi(sqrt(400-y*y))
		_box(img,107-w,58+y,w*2+1,1,"fff0c3")
		var cut=y+6
		if absi(cut)<=18:
			var r=roundi(sqrt(324-cut*cut))
			_box(img,114-r,58+y,r*2+1,1,"303d70")
	for x in 640:
		var crest=75+roundi(5*cos(x*0.05)+3*sin(x*0.145))
		_box(img,x,crest,1,84-crest,"233262")
		_box(img,x,83,1,1,"577eb3")
	for i in 1600:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(85,358)
		var w=rng.randi_range(2,20)
		_box(img,x,y,w,1,"224069" if y<153 else "19305a")
	for i in 110:
		var y=85+i*2
		var w=rng.randi_range(1,18)
		_box(img,107+rng.randi_range(-22,21)-floori(w*0.5),y,w,1,"7391ab" if y<111 else "345581")
	# Water trapped between octagonal paving stones.
	for j in 20:
		for i in 43:
			var y=108+j*10
			var x=40+i*13
			var alpha=0.43 if y<133 else 0.65
			var ink=img.get_pixel(x,y).lerp(Color("0c1a35"),alpha)
			img.fill_rect(Rect2i(x+2,y,9,9),ink)
			img.fill_rect(Rect2i(x,y+2,13,5),ink)
	for side in [-1,1]:
		var x=320+side*302
		_box(img,x-3,86,7,233,"08142e")
		_box(img,x,87,2,232,"906c61")
		for y in [98,173,250,313]: _pillar(img,x,y)
	for j in 5:
		_box(img,23+j*9,308+4*j,594-j*18,4,"10172d")
		_box(img,23+j*9,308+4*j,594-j*18,1,"76658a")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if stage==null: stage=_water()
	g.draw_texture_rect(stage,g.SCREEN,false)
	# The pool's bronze frame stays dimmer than a cast telegraph.
	var p=g.FIELD.get_center()
	for i in 16:
		var a=i*TAU/16
		var d=Vector2.from_angle(a)
		var col=Color("b4bad04e")
		g.draw_arc(p,203,a+0.02,a+0.37,5,col,2)
		g.draw_arc(p,190,a+0.06,a+0.33,5,Color("8cbed340"),4)
		g.diamond(p+d*203,5,col)
		g.draw_line(p+d*192,p+d*213,col,2)
	if not g.subtle:
		for i in 30:
			var t=fposmod(i*0.18+0.49*g.elapsed,1.0)
			var at=Vector2(58+i*39+14*t,110+fposmod(i*107,475))
			g.draw_line(at,at+Vector2(11+(i%7)*4,0),Color("84dfff",0.25*sin(PI*t)),2)

func enemy(g,e,p,tint):
	var side=1 if p.x>g.hero.x else -1
	var bob=0 if g.subtle else roundf(2*sin(g.elapsed*6))
	var at=p+Vector2(0,bob)
	# Polished bronze hand mirror with a crescent in its face.
	var face=at+Vector2(-24*side,-2)
	g.draw_line(face,face+Vector2(6*side,22),g.INK,8)
	g.draw_line(face,face+Vector2(6*side,22),g.GOLD,4)
	g.sprite(_robe(),at,2,tint)
	g.draw_circle(face,13,g.INK)
	g.draw_circle(face,11,g.GOLD)
	g.draw_circle(face,9,Color("25739c"))
	g.draw_arc(face,6,0.55,3.9,12,g.WHITE,3)
	g.diamond(face+Vector2(3,-3),3,g.MINT)

func _disk(g,p,r,ink,wash):
	if r<=0: return
	g.draw_circle(p,r,wash)
	g.draw_arc(p,r,0,TAU,48,g.INK,6)
	g.draw_arc(p,r,0,TAU,48,ink,3)

func _fan(g,s,ink,wash):
	if s.arc>=TAU-0.001:
		_disk(g,s.origin,s.reach,ink,wash)
		return
	var start=s.dir.angle()-s.arc*0.5
	var points=PackedVector2Array([s.origin])
	for i in 41:
		points.append(s.origin+Vector2.from_angle(start+s.arc*i/40.0)*s.reach)
	g.draw_colored_polygon(points,wash)
	points.append(s.origin)
	g.draw_polyline(points,g.INK,6)
	g.draw_polyline(points,ink,3)

func _lane(g,a,b,width,ink,wash):
	if a.distance_squared_to(b)<1:
		_disk(g,a,width,ink,wash)
		return
	var d=a.direction_to(b)
	var n=d.orthogonal()*width
	g.draw_line(a,b,wash,width*2)
	for signum in [-1,1]:
		var side=n*signum
		g.draw_line(a+side,b+side,g.INK,5)
		g.draw_line(a+side,b+side,ink,2)
		var tip=b if signum>0 else a
		var angle=d.angle()+PI*0.5*signum
		g.draw_arc(tip,width,angle-PI,angle,12,ink,2)
	if not g.subtle: g.draw_dashed_line(a,b,Color(ink,0.67*ink.a),2,8)

func _shade(g,f,hue):
	var s=f.shape
	var p=s.origin
	var close=p.distance_to(g.hero)<45
	var alpha=0.22 if close else 0.76
	if f.phase=="flash": alpha*=1-f.progress
	var tint=Color(0.80,0.92,1.3,alpha)
	if not close:
		g.draw_circle(p,26,Color(g.INK,0.64*alpha))
		g.sprite(g.players[s.mask],p,3,tint,s.dir.x<0)
		var arms=g.arms[s.mask]
		var index=posmod(roundi(s.dir.angle()*arms.size()/TAU),arms.size())
		g.sprite(arms[index],p+s.dir*28,2,tint)
	if f.phase!="flash":
		g.draw_arc(p,32,0,TAU,40,g.INK,6)
		if f.progress<1:
			g.draw_arc(p,32,-PI/2,TAU*(1-f.progress)-PI/2,40,hue,3)
		g.diamond(p+s.dir*32,6,g.INK)
		g.diamond(p+s.dir*32,4,g.WHITE)

func _landing(g,f):
	# A mirror step cannot hurt the hunter. Show the remaining travel on
	# glass and leave all red telegraphs to the later locked attack.
	var p=f.landing
	var now=f.source
	var hue=g.bell_art.TINT[g.IMPRINT]
	if not g.subtle and now.distance_to(f.start)>12:
		for i in 4:
			var at=f.start.lerp(now,(i+0.5)/4.0)
			g.diamond(at,5+i,Color(hue,0.15+0.1*i))
	if now.distance_to(p)>65:
		var d=now.direction_to(p)
		g.draw_dashed_line(now,p,Color(hue,0.78),3,9)
		var at=p-d*46
		for side in [-1,1]:
			g.draw_line(at,at-d.rotated(side*0.64)*13,hue,4)
	g.draw_circle(p,39,Color(g.INK,0.76))
	g.draw_arc(p,39,0,TAU,8,hue,3)
	g.draw_arc(p,30,0,TAU,8,g.GOLD,2)
	g.bell_art.mirror(g,p)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2)
		var r=48 if g.subtle else 48+roundf(13*(1-f.progress))
		g.diamond(p+d*r,6,g.INK)
		g.diamond(p+d*r,4,hue)

func _lock_tip(g,s):
	# Even with many overlapping pellets, mark the captured aim once.
	var tip=s.origin+s.dir*58
	if tip.distance_to(g.hero)<34 or not g.FIELD.has_point(tip): return
	for side in [-1,1]:
		var tail=tip-s.dir.rotated(0.68*side)*14
		g.draw_line(tip,tail,g.INK,7)
		g.draw_line(tip,tail,g.WHITE,3)

func draw(g):
	var f=g.imprint
	if f.phase=="idle": return
	if f.phase=="step":
		_landing(g,f)
		return
	var s=f.shape
	if s.mask<0: return
	var hue=g.GOLD if f.phase=="record" else g.RED
	var wash=Color(hue,0.13 if f.phase=="record" else 0.23)
	if f.phase=="flash":
		hue=Color(g.MINT if f.counter else g.WHITE,1-f.progress)
		wash=Color(hue,0.22*(1-f.progress))
	for p in s.rays: _lane(g,s.origin,p,s.width,hue,wash)
	for p in s.circles: _disk(g,p,s.radius,hue,wash)
	if s.arc>0 and s.reach>0: _fan(g,s,hue,wash)
	_shade(g,f,hue)
	if f.echo and f.phase=="lock" and s.arc<TAU-0.001: _lock_tip(g,s)

func _matches(f):
	return f.foe!=null and f.foe.hp>0 and f.shape.contains(f.foe.p,f.foe.r)

func _escape(g,s):
	# Test the hunter's full radius. A nearby ray of the same fan can still
	# cover the point just beyond a single visible line.
	var field=g.FIELD.grow(-7)
	for step in [55,79,114,154,196,224]:
		for i in 8:
			var d=s.dir.orthogonal().rotated(i*PI/4)
			var at=g.hero+d*step
			if not field.has_point(at) or s.contains(at,g.PLAYER_RADIUS+6): continue
			var open=true
			for e in g.enemies:
				if e.hp<=0: continue
				# A full-circle dodge can end beyond the Keeper while crossing his body.
				var closest=Geometry2D.get_closest_point_to_segment(e.p,g.hero,at) if e.k==g.BOSS else at
				if closest.distance_to(e.p)<e.r+g.PLAYER_RADIUS+8:
					open=false
					break
			if open: return at
	return null

func _arrow(g,s):
	var at=_escape(g,s)
	if at==null: return
	var d=g.hero.direction_to(at)
	if at.distance_to(g.hero)>75:
		g.draw_dashed_line(g.hero+d*32,at-d*15,Color(g.MINT,0.82),2,6)
	for i in 2:
		var tip=at-d*i*10
		for side in [-1,1]:
			var tail=tip-d.rotated(side*0.68)*12
			g.draw_line(tip,tail,g.INK,6)
			g.draw_line(tip,tail,g.MINT,3)

func overlay(g):
	var f=g.imprint
	if f.phase not in ["record","lock"] or f.shape.mask<0: return
	if _matches(f):
		# Use four small corners rather than a second disc. Only the actor
		# is marked; the band underneath is still dangerous to the hunter.
		for i in 4:
			var d=Vector2.from_angle(i*PI/2+PI/4)
			var at=f.foe.p+d*(f.foe.r+9)
			if f.echo: at=f.foe.p+Vector2.UP*10+d*maxf(69,f.foe.r+18)
			if at.distance_to(g.hero)<35: continue
			for side in [-1,1]:
				var tail=at-d.rotated(side*PI/4)*(21 if f.echo else 12)
				g.draw_line(tail,at,g.INK,9 if f.echo else 7)
				g.draw_line(tail,at,g.MINT,5 if f.echo else 3)
			g.diamond(at,6 if f.echo else 4,g.WHITE)
	if f.phase=="lock" and f.shape.contains(g.hero,g.PLAYER_RADIUS):
		_arrow(g,f.shape)

func hud(g,top_free=true):
	var f=g.imprint
	if f.phase in ["idle","flash"]:
		if f.notice_left>0:
			g.draw_encounter_label(f.notice,g.MINT if f.counter else g.GOLD)
			if top_free and f.echo and f.counter and g.boss!=null and g.boss.hp>0:
				g.sprite(g.players[f.partner],Vector2(862,31),2)
				g.mid(g.post_shot.rules[f.partner].name,916,37,17,g.HUES[f.partner],true)
		elif not f.echo and f.phase=="idle" and f.index==0: g.draw_encounter_label("金影记录普攻 · 对准照影师，变红后躲开",g.GOLD)
		return
	if f.phase=="step":
		var glass=g.bell_art.TINT[g.IMPRINT]
		if top_free:
			g.mid("踏镜",896,25,17,glass,true)
			g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
		g.draw_encounter_label("踏镜 · 瞄准铜镜，按住左键",glass,f.landing.y<170 and g.hero.y<520)
		return
	var title="录招"
	var hue=g.GOLD
	var msg=f.hint
	var caster="守钟者" if f.echo else "照影师"
	var s=f.shape
	if s.mask>=0:
		title=g.MASKS[s.mask]+title
		if f.phase=="lock":
			title=g.MASKS[s.mask]+"锁招"
			if s.contains(g.hero,g.PLAYER_RADIUS):
				hue=g.RED
				msg="已对准"+caster+" · 马上离开红影" if _matches(f) else "马上离开红影 · 锁招后方向固定"
			elif _matches(f):
				hue=g.MINT
				msg="保持在红影外 · "+g.MASKS[f.partner]+"即将反击"
			else: msg="已避开 · 下次录招瞄准"+caster
			if g.next_card()==g.WIND and g.card_cd<=0 and g.wind_on_imprint():
				hue=g.MINT
				var name=g.free_build_art.WINDS[g.free_build.wind[g.hand]]
				msg="E "+name+"拉敌入影 · "+(g.MASKS[f.partner]+"待援" if _matches(f) else "保持在红影外")
		elif f.sampled and _matches(f):
			msg="已对准"+caster+" · 变红后离开攻击范围"
			if f.manual: msg="已录手瞄 · 红影锁定后走开"
		if s.form in [g.growth.FOCUSED,g.growth.WIDE]:
			title=g.growth.card(s.mask,s.form).name
			if f.echo: title=("锁招" if f.phase=="lock" else "录招")+"·"+title
	if top_free:
		g.mid(title,896,25,15 if f.echo and title.length()>5 else 17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty():
		var low=(s.origin.y<158 or (f.foe!=null and f.foe.p.y<158)) and g.hero.y<520
		g.draw_encounter_label(msg,hue,low)
