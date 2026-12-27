extends RefCounted

# Two painted wooden faces, one fitted with a brass hook and one with a silver hook.
const MASK=[
	".##........",".#y#....###",".#oy#..#wyw","..#oy##oyo#",
	"..#nooy#bbl","...#nbblwww","...#boyyyoy","..#r##swwws",
	".#rr#nb##w#","#orv#nwff#f",".##r#nsww#s","..##y#bsyyy",
	".#osy#n##b#","#yoolrrr#y#","#sbnnvvrywy",".##ns##nbyb",
	".#o#nv#nlsb","..##or#nbbn","..#or#nbyoy","..#v##sb#n#",
	"..##.##n#.#","......##..."
]
const HOOK=[
	"......########.","....##wwwwwsys#","..##wwwlssboyo#",
	".#wwwlsb###syo#","#wwlb###..#syo#","#wl##......###.",
	"#s#............","##............."
]
const COLORS={
	"#":"080c22","n":"1c193c","b":"344268","s":"7384ac","l":"aecaea",
	"w":"fff4d7","y":"ffca65","o":"ae5738","r":"cd3359","v":"76284b","f":"ff603d"
}
var court
var faces=[]
var hooks=[]

func _stamp(rows,reflect,silver):
	var width=rows[0].length()
	var img=Image.create(width*2-1 if reflect else width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in width:
			var key=rows[y][x]
			if key==".": continue
			var color=Color(COLORS[key])
			if silver:
				if key=="r": color=Color("675ad1")
				elif key=="v": color=Color("372b7e")
				elif key=="y": color=Color("68dbfe")
				elif key=="o": color=Color("346398")
			img.set_pixel(x,y,color)
			if reflect: img.set_pixel(img.get_width()-1-x,y,color)
	return ImageTexture.create_from_image(img)

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _floor():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=7901
	img.fill(Color("0e1831"))
	# A paved yard between two shuttered galleries. Copper crescents in the
	# paving face one another, kept well below the contrast of the live rings.
	for row in 16:
		for col in 18:
			var x=32*col+32
			var y=57+15*row
			_block(img,x,y,31,14,["16243e","192843","162640"][rng.randi_range(0,2)])
			_block(img,x+1,y,29,1,"273755")
			_block(img,x+rng.randi_range(1,12),y+rng.randi_range(2,11),12,1,"1d2f4b")
	for side in [-1,1]:
		for y in range(-62,63):
			var r=roundi(sqrt(64*64-y*y))
			var inset=maxi(0,roundi(sqrt(63*63-y*y))-21)
			var x=320+side*(48+inset)
			if side<0: x-=r-inset
			_block(img,x,177+y,r-inset,1,"31324d")
			_block(img,320+side*(48+r),177+y,2,1,"524464")
		var post=320+side*301
		_block(img,post-9,60,18,238,"131328")
		for j in 8:
			var y=63+j*32
			_block(img,post-9,y,18,6,"4b354a")
			_block(img,post-6,y+1,12,2,"855249")
			_block(img,post-4,y+8,8,13,"362034")
			_block(img,post-3,y+9,6,9,"bd6347")
			_block(img,post-2,y+10,4,7,"ffc583")
	for y in [35,299]:
		_block(img,0,y,640,23,"10152b")
		for x in range(0,640,8):
			_block(img,x,y+3,7,13,"27304b")
			_block(img,x+2,y+3,1,12,"485475")
		_block(img,0,y+17,640,2,"784147")
		for x in range(24,640,74):
			_block(img,x-2,y+1,5,21,"502843")
			_block(img,x-3,y+17,7,2,"c67b50")
			_block(img,x+5,y+7,62,7,"101832")
			for j in 3:
				_block(img,x+7+j*19,y+8,16,1,"7181a5")
				_block(img,x+7+j*19,y+11,16,1,"425175")
	# Wind-torn streamers suspended from the eaves.
	for x in [54,138,502,586]:
		for j in range(-8,9):
			var h=21+absi(j)
			_block(img,x+j,49,1,h,"5e2544" if x<320 else "35306a")
			_block(img,x+j,47+h,1,1,"af704c")
			if absi(j)<6:
				_block(img,x+j,55+absi(j),1,2,"d99866")
				_block(img,x+j,65-absi(j),1,2,"d99866")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if court==null: court=_floor()
	g.draw_texture_rect(court,g.SCREEN,false)
	if g.subtle: return
	for i in 12:
		var x=fposmod(i*209+g.elapsed*19,1280)
		var y=130+fposmod(i*179+g.elapsed*29,450)+sin(g.elapsed*3+i)*8
		g.draw_rect(Rect2(roundf(x),roundf(y),5,3),Color("d86f8088"))

func monster(g,e,p,tint):
	if faces.is_empty():
		for silver in [false,true]:
			faces.append(_stamp(MASK,true,silver))
			hooks.append(_stamp(HOOK,false,silver))
	var f=g.twin
	var right=is_same(e,f.b)
	var side=1 if right else -1
	var index=int(right)
	var raised=f.phase=="inner" or f.phase=="outer"
	var h=19 if raised else 8
	var shaft=p+Vector2(side*22,0)
	var pivot=shaft+Vector2(side*3,-h)
	var end=shaft+Vector2(-side*7,20)
	g.draw_line(pivot,end,g.INK,7)
	g.draw_line(pivot,end,Color("b77854")*tint,3)
	g.sprite(hooks[index],pivot+Vector2(side*10,-3),2,tint,right)
	g.sprite(faces[index],p,2,tint)
	g.diamond(shaft,5,g.INK)
	g.diamond(shaft,3,g.GOLD if not right else g.PALE)

func _rim(g,center,r,hue):
	g.draw_arc(center,r,0,TAU,96,g.INK,7)
	g.draw_arc(center,r,0,TAU,96,hue,3)

func _exit(g,f,inner):
	# Four escape arrows point across the shared boundary. Hide directions
	# blocked by the edge when the pair spawns next to a wall.
	var r=f.rules.inner_radius
	for i in 4:
		var d=Vector2.from_angle(PI*0.25+i*PI*0.5)
		var travel=d if inner else -d
		var edge=f.center+d*r
		if not g.FIELD.has_point(edge+travel*26): continue
		var shift=0 if g.subtle else fposmod(f.progress*3,1.0)*9
		var tip=edge+travel*(14+shift)
		if tip.distance_to(g.hero)<28: continue
		for side in [-1,1]:
			var tail=tip-travel.rotated(side*0.72)*14
			g.draw_line(tip,tail,g.INK,7)
			g.draw_line(tip,tail,g.MINT,4)

func _sweep(g,f):
	# Keep the fading slash silver so it cannot be mistaken for a second
	# danger zone when the inside becomes safe on the very same frame.
	var t=1-f.flash/f.rules.flash
	var r=f.rules.inner_radius
	if f.last_zone=="inner": r=lerpf(r,16.0,t)
	else: r=lerpf(r,f.rules.outer_radius,t)
	for side in [0,PI]:
		var angle=side+t*2.1
		g.draw_arc(f.center,r,angle,angle+2.25,32,Color(g.WHITE,(1-t)*0.85),4)
		if not g.subtle:
			g.draw_arc(f.center,r-7,angle+0.45,angle+2,24,Color(g.PALE,(1-t)*0.64),2)

func draw(g):
	var f=g.twin
	if f.phase=="idle": return
	if f.flash>0: _sweep(g,f)
	if f.glow>0:
		var fade=f.glow/f.rules.sweep_flash
		var small_r=f.rules.inner_radius
		var big_r=f.rules.outer_radius
		var radius_now=lerpf(small_r,big_r,1-fade)
		var hue=g.HUES[f.owner]
		g.draw_arc(f.center,(small_r+big_r)*0.5,0,TAU,120,Color(g.MINT,0.11*fade),big_r-small_r)
		g.draw_arc(f.center,big_r,0,TAU,120,Color(g.MINT,fade),3)
		for i in 4:
			var angle=i*PI/2-fade*0.9
			g.draw_arc(f.center,radius_now,angle,angle+1.26,24,Color(hue,fade),6)
			g.draw_arc(f.center,radius_now,angle+0.81,angle+1.26,10,Color(g.WHITE,fade),3)
	if f.phase=="rest": return
	var inner=f.phase=="inner"
	var small=f.rules.inner_radius
	var big=f.rules.outer_radius
	var warning=Color(g.RED,0.14+0.09*f.progress)
	if inner:
		g.draw_circle(f.center,small,warning)
		_rim(g,f.center,small,g.RED)
	else:
		# A thick arc leaves the safe disk transparent, including in reduced FX.
		g.draw_arc(f.center,(small+big)*0.5,0,TAU,128,warning,big-small)
		g.draw_circle(f.center,small,Color(g.MINT,0.08))
		_rim(g,f.center,big,g.RED)
		_rim(g,f.center,small,g.MINT)
	var radius=small if inner else big
	for side in [0,PI]:
		var a=side-PI*0.5
		if f.progress>0.002:
			g.draw_arc(f.center,radius-7,a,a+PI*f.progress,48,g.GOLD,3)
		g.diamond(f.center+Vector2.from_angle(a+PI*f.progress)*(radius-7),5,g.WHITE)
	_exit(g,f,inner)
	if not inner and g.card_cd<=0 and f.center.distance_to(g.hero)>38:
		g.diamond(f.center,19,g.INK)
		g.diamond(f.center,17,g.MINT)
		g.diamond(f.center,14,g.INK)
		g.mid("E",f.center.x,f.center.y+6,17,g.WHITE,true)

func overlay(g):
	var f=g.twin
	if f.phase not in ["inner","outer"]: return
	# Matching clasps on both puppets. An interrupted outer attack splits
	# them apart, but the inner ring and its countdown remain untouched.
	for e in [f.a,f.b]:
		if e==null or e.hp<=0: continue
		var at=e.p+e.p.direction_to(f.center)*31
		if at.distance_to(g.hero)<28: continue
		if f.cut_ready:
			for side in [-1,1]:
				var half=at+Vector2(5*side,-3*side)
				g.diamond(half,6,g.INK)
				g.diamond(half,4,g.MINT)
			g.draw_line(at+Vector2(-5,-8),at+Vector2(5,8),g.WHITE,2)
		else:
			g.diamond(at,9,g.INK)
			g.diamond(at,7,g.RED)
			g.diamond(at,4,g.WHITE if f.left<0.3 else g.INK)

func hud(g,show_clock=true):
	var f=g.twin
	if f.phase=="idle":
		if f.index==0: g.draw_encounter_label("双镰傀将至 · 先出红圈，再回圈按 E 反击",g.GOLD)
		return
	var low=f.center.y<174 and g.hero.y<520
	if f.phase=="rest":
		g.draw_encounter_label(f.hint,g.HUES[f.owner] if f.owner>=0 else g.PALE,low)
		return
	var inner=f.phase=="inner"
	var danger=f.danger(g.hero)
	var hue=g.RED if danger else g.MINT
	if show_clock:
		g.mid("内斩" if inner else "外扫",896,25,17,g.RED,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	var text=f.hint
	if inner:
		if f.cut_ready:
			if not danger: text="外环已断 · 等内斩结束"
		elif not danger:
			text="内斩后再回圈按 E · 击倒一傀也可中止"
			if g.current()==g.FOX and g.fox_links.armed:
				text="回斩穿过任一傀儡可断外环 · 别进红圈"
	elif f.inside(g.hero):
		if g.card_cd<=0:
			text="按 E 让后备"+g.MASKS[g.pair[1-g.hand]]+"反扫外环"
		elif g.other_card_cd<=0 and g.mask_cd<=0:
			text="已回内圈 · Q 换面再按 E 反击"
		else: text="已回内圈 · 留在青圈内躲外扫"
	elif not danger: text="已避开外扫 · 回青圈按 E 可反击"
	elif g.card_cd>f.left and (g.other_card_cd>f.left or g.mask_cd>f.left):
		text="回到青圈，或退到红环外"
	g.draw_encounter_label(text,hue,low)
