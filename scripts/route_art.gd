extends RefCounted

# Two-pixel scenery and three-pixel actors keep the playable plane distinct.
# The local seed is decorative only; drawing cannot advance the hunt RNG.
const COLORS={
	"#":"090e23", "b":"28609a", "t":"38b6d2", "c":"56d8dc", "w":"fff3d8",
	"g":"82de85", "d":"327668", "x":"373251", "m":"6a7899", "s":"a4c7d2",
	"r":"ec3654", "o":"ff792e", "y":"ffd36e", "h":"9f453a", "v":"551f37"
}
const FIGURES={
	"clasp":[
		"...#####.......","..#wwyyh#......",".#wyhhyyh#####.",
		"#wy#..#wwwwyyh#","#yy#.##yh##hyy#","#yh##yyh##.#yw#",
		"#hyywwww#..#yw#",".#####hyyhhyw#.","......#hyyyy#..",
		".......#####..."
	],
	"hook":[
		"......##........", "....##ww##......", "...#wccctt#.....",
		"..#wtttttb#.....", ".#ct######b#..w.", ".#t#yy##yy##..y.",
		"..#b#r##r#b#..w.", "...##cccc##...w.", "..#wc#yy#ct##.y.",
		".#tcby##ybct##w.", ".#c#bctttb#c#yy.", ".##btbybtb##..w.",
		"..#ct###tc#wy.w.", ".#bc#...#cb.wyw.", ".###....###..w.."
	],
	"frog":[
		"..###......###..", ".#ggg#....#ggg#.", ".#y#y#gggg#y#y#.",
		".#yyy#cddc#yyy#.", ".#dgdd#dd#ddgd#.", "..#c########c#..",
		".#dg#rrrrrr#gd#.", "#gd#cyyyyyyc#dg#", "#dd#dcwwwwcd#dd#",
		".##gg#dddd#gg##.", ".#d#d######d#d#.", "#gg#cc#..#cc#gg#"
	],
	"smith":[
		".....#y#........", "....#oyo#.......", "...##hhh##......",
		"..#smmmmmx#..##.", "..#mxx#xxx#.#ys#", "..#x#r#r###.#hm#",
		".#sm#y#y#ms#hyx#", "#mxm##o##xm#yhm#", "#xx#mhymhmxhoyw#",
		".##m#hooh#x#yhm#", "..#xm#yy#mx#hyx#", "..#hxmxxmxh##hm#",
		".#x##hhhh##x#ys#", ".#mh#....#hm###.", ".####....####..."
	],
	"core":[
		"..y............y..", "..yo....oo....oy..", "..#yo..oyyo..oy#..",
		"..#hys######syh#..", ".#smxxmssssmxxms#.", ".#mx###ommo###xm#.",
		"..#xyrr#xx#rryx#..", ".##m###hyyh###m##.", "#ssmx#hoyyoh#xmss#",
		"#mmm#vrywwyrv#mmm#", "#xxm#vrywwyrv#mxx#", "#xhx##hoyyoh##xhx#",
		".##hxm#hyyh#mxh##.", "..#mmxx####xxmm#..", "..#xxhh#..#hhxx#..",
		".#ssmmm#..#mmmss#.", ".#######..#######."
	]
}
var figures={}
var floors={}

func _figure(key):
	if not figures.has(key):
		var rows=FIGURES[key]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var symbol=rows[y][x]
				if symbol!=".": img.set_pixel(x,y,Color(COLORS[symbol]))
		figures[key]=ImageTexture.create_from_image(img)
	return figures[key]

func monster(g,e):
	var pulse=sin(g.elapsed*7+e.phase)
	var at=e.p+Vector2.DOWN*roundf(pulse*2)
	var tint=Color.WHITE
	if e.ice>0: tint=Color(1.3,1.8,2.8)
	elif e.windup>0:
		at.y+=3
		tint=Color(1.4,1.0,1.0)
	if e.hurt>0: tint=Color(4,4,4)
	if e.breed=="frog" and e.charge>0:
		var t=clampf(1-e.charge/g.foes.rules.frog.duration,0,1)
		at.y-=roundf(29*sin(PI*t))
		if not g.subtle: g.draw_line(e.p,at,Color("69edba66"),3)
	var flip=e.dir.x<0 if e.windup>0 or e.charge>0 else e.p.x>g.hero.x
	g.sprite(_figure(e.breed),at,3,tint,flip)
	if e.ice<=0 and e.breed=="core":
		g.diamond(at+Vector2(0,5),5 if g.subtle else 6+pulse*2,g.WHITE)

func _tile(img,x,y,w,h,hex):
	img.fill_rect(Rect2i(x,y,w,h),Color(hex))

func _bridge(img,rng):
	# Dark water and surf peeking between the piles.
	img.fill(Color("092035"))
	for i in 960:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(0,359)
		if x>26 and x<614 and y>42 and y<308: continue
		_tile(img,x,y,rng.randi_range(2,15),1,"1e5265" if i%4 else "34788a")
	for row in 19:
		var y=42+row*14
		var left=22
		while left<618:
			var w=mini(618-left,rng.randi_range(39,110))
			if 618-left-w<19: w=618-left
			_tile(img,left,y,w,14,"081324")
			_tile(img,left+1,y+1,w-1,12,["12283d","122339","102539","112338"][rng.randi_range(0,3)])
			_tile(img,left+1,y+1,w-1,1,"1a3549")
			for i in 8:
				var x=left+rng.randi_range(2,w-3)
				_tile(img,x,y+rng.randi_range(3,11),mini(w+left-x,rng.randi_range(2,27)),1,"162e43" if i%2 else "0e2034")
			for x in [left+3,left+w-4]:
				_tile(img,x,y+6,2,2,"09192d")
				_tile(img,x,y+6,1,1,"335268")
			left+=w
	for edge in [40,310]:
		for x in range(23,618,66):
			for i in mini(66,618-x):
				var dy=roundi(4*sin(PI*i/66.0))*(1 if edge==40 else -1)
				_tile(img,x+i,edge+dy,1,3,"081422")
				_tile(img,x+i,edge+dy,1,1,"486074")
			_pile(img,x,edge)
	for x in [22,617]:
		for y in range(94,305,54):
			_pile(img,x,y)
			_tile(img,x-2,y-5,5,9,"4ac7ce")
			_tile(img,x-1,y-4,3,6,"b5fff2")

func _pile(img,x,y):
	_tile(img,x-6,y-8,13,19,"071325")
	_tile(img,x-4,y-6,9,15,"273349")
	_tile(img,x-5,y-7,11,5,"495369")
	_tile(img,x-3,y-6,7,3,"1b243d")
	for j in [0,3]: _tile(img,x-5,y+j,11,2,"876756")

func _forge(img,rng,lanes):
	img.fill(Color("260f29"))
	for i in 1100:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(0,359)
		if x>23 and x<616 and y>40 and y<312: continue
		_tile(img,x,y,rng.randi_range(2,9),rng.randi_range(1,4),["5c2232","923033","eb5d27","ffaf49"][i%4])
	_tile(img,18,38,604,275,"080f21")
	for j in 9:
		var y=41+30*j
		var left=21
		while left<619:
			var w=mini(619-left,31 if j%2 and left==21 else 62)
			_tile(img,left+1,y+1,w-1,29,["191d32","181c32","171c2f"][rng.randi_range(0,2)])
			_tile(img,left+2,y+1,w-3,1,"292c40")
			for dx in [3,w-4]:
				for dy in [4,25]: _tile(img,left+dx,y+dy,2,2,"303046")
			for i in 4:
				var x=left+rng.randi_range(3,w-5)
				_tile(img,x,y+rng.randi_range(4,26),mini(w+left-x,8),1,"1d2038")
			left+=w
	for lane in lanes:
		var x=roundi(lane.get_center().x/2)
		_tile(img,x-14,42,28,267,"292639")
		_tile(img,x-12,42,24,267,"0c1021")
		for y in range(42,307,7):
			_tile(img,x-9,y,18,1,"582334" if rng.randi_range(0,2)==1 else "31192c")
			_tile(img,x-11,y+2,22,4,"1f2136")
			_tile(img,x-10,y+2,20,1,"323145")
		for y in [42,303]:
			_tile(img,x-14,y,28,5,"442536")
			for i in 4: _tile(img,x-12+7*i,y+1,3,2,"bc543c")
	for x in [15,624]:
		for side in [-1,1]:
			var px=x+side*5
			_tile(img,px-3,34,7,286,"080f1f")
			_tile(img,px-2,34,4,286,"372537")
			_tile(img,px-2,34,1,286,"884438")
			for y in range(39,314,34):
				_tile(img,px-4,y,9,6,"080b1c")
				_tile(img,px-4,y+1,9,3,"5b3843")
				_tile(img,px-3,y+1,2,3,"b36446")

func _backdrop(g):
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=34812+g.stage.id
	if g.stage.id==1: _bridge(img,rng)
	else: _forge(img,rng,g.stage.lanes)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	var id=g.stage.id
	if id==0: return
	if not floors.has(id): floors[id]=_backdrop(g)
	g.draw_texture_rect(floors[id],g.SCREEN,false)
	if id==1:
		# Painted anchor in the worn middle of the deck.
		var center=g.CENTER
		var paint=Color("5386a43a")
		g.draw_arc(center,82,0,TAU,40,paint,4)
		g.draw_arc(center+Vector2.UP*47,11,0,TAU,16,paint,6)
		g.draw_line(center+Vector2.UP*36,center+Vector2.DOWN*49,paint,8)
		g.draw_line(center+Vector2(-31,-20),center+Vector2(31,-20),paint,7)
		g.draw_arc(center,50,0,PI,28,paint,8)
		for side in [-1,1]:
			g.draw_line(center+Vector2(side*50,-6),center+Vector2(side*34,10),paint,7)
		for i in range(1,g.stage.lanes.size()):
			var y=g.stage.lanes[i].position.y
			g.draw_dashed_line(Vector2(53,y),Vector2(1227,y),Color("4a8fa041"),3,15)
	if not g.subtle:
		for i in 42:
			if id==1:
				var x=fposmod(i*187+g.elapsed*19,1320)-32
				var y=86+fposmod(i*79,527)+sin(i+g.elapsed)*6
				g.draw_rect(Rect2(roundf(x),roundf(y),10+i%6*8,2),Color("80defb21"))
			else:
				var x=(22 if i%2 else 1258)+sin(g.elapsed*2+i)*16
				var y=645-fposmod(i*47+g.elapsed*48,577)
				g.draw_rect(Rect2(roundf(x),roundf(y),3,5),Color("ffae5099"))
	draw_lanes(g,g.stage)

func draw_lanes(g,source):
	for lane in source.rects:
		if source==g.stage and g.stage.disconnected(g,lane): continue
		if source==g.bell_lanes and g.bell_forge.safe and lane==g.bell_forge.lane: continue
		_lane(g,lane,source)

func _lane(g,r,source):
	var water=source.id==1
	var warning_phase=source.warning
	var progress=clampf(source.progress,0,1)
	var color=Color("48d4f5") if water else Color("ff682d")
	var edge=Color("ffa258") if warning_phase else color
	if warning_phase and progress>0.7: edge=Color("ff5262")
	g.draw_rect(r,Color(color,0.08+progress*0.1 if warning_phase else 0.28))
	g.draw_rect(r,g.INK,false,6)
	g.draw_rect(r,edge,false,3)
	var d=source.direction
	var mid=r.get_center()
	var extent=r.size.x if water else r.size.y
	var cross_size=r.size.y if water else r.size.x
	var perp=d.orthogonal()
	for side in [-1,1]:
		var a=mid+perp*(cross_size/2-6)*side-d*(extent/2-5)
		var b=a+d*(extent-10)
		g.draw_line(a,a.lerp(b,progress if warning_phase else 1-progress),Color(g.WHITE,0.86),3)
	# Centre chevrons show current direction even with motion effects turned off.
	for i in (9 if water else 4):
		var shift=0.0 if g.subtle else progress*(12 if warning_phase else 44)
		var p=mid+d*((i-4 if water else i-1.5)*extent/(9 if water else 4)+shift)
		for side in [-1,1]:
			g.draw_line(p,p-d*14+perp*side*16,Color(edge,0.85),5)
	if warning_phase: return
	var t=0.5 if g.subtle else progress
	for i in (16 if g.subtle else 40):
		var along=fposmod(i*0.387+t*0.65,1.0)-0.5
		var across=fposmod(i*0.737,1.0)-0.5
		var pos=(mid+d*along*(extent-58)+perp*across*(cross_size-32)).round()
		if water:
			g.draw_line(pos-d*19,pos+d*11,Color("60d8ed9a"),4)
			g.draw_line(pos+d*11,pos+d*18+perp*5,Color("c8fcffb0"),3)
		else:
			g.draw_rect(Rect2(pos.x-4,pos.y-10,9,21),Color("ff572f9c"))
			g.draw_rect(Rect2(pos.x-2,pos.y-18,5,16),Color("ff832eac"))
			g.draw_rect(Rect2(pos.x-2,pos.y,5,11),Color("ffc556dd"))

func warning(g,e):
	if e.windup<=0 and e.charge<=0: return
	var rule=g.foes.rules[e.breed]
	var left=e.windup/rule.windup
	if e.breed=="frog": left=(e.windup+(e.charge if e.charge>0 else rule.duration))/(rule.windup+rule.duration)
	var edge=g.RED if left>0.25 else Color("ff957b")
	var inner=g.MINT if e.lured else g.GOLD
	var ink=Color(g.INK,0.87)
	var wash=Color(g.RED,0.12 if left>0.25 else 0.23)
	var angle=e.dir.angle()
	match e.breed:
		"hook":
			var side=e.dir.orthogonal()*rule.radius
			g.draw_line(e.launch,e.lock,wash,rule.radius*2)
			for s in [-1,1]:
				var a=e.launch+side*s
				var b=e.lock+side*s
				g.draw_line(a,b,ink,6)
				g.draw_line(a,b,edge,3)
				var end=e.lock if s==1 else e.launch
				var start=angle-PI/2*s
				g.draw_arc(end,rule.radius,start,start+PI,16,edge,3)
			g.draw_dashed_line(e.launch,e.lock,Color(inner,0.6),2,7)
			var tip=e.launch.lerp(e.lock,1-left)
			for s in [-1,1]:
				g.draw_line(tip,tip-e.dir*13+s*side*0.56,inner,4)
			if g.reversal.valid() and is_same(e,g.reversal.foe):
				_clasp(g,e,g.reversal)
		"frog","core":
			var frog=e.breed=="frog"
			if frog and e.windup>0: g.draw_dashed_line(e.launch,e.lock,Color(inner,0.6),2,7)
			g.draw_circle(e.lock,rule.radius,wash)
			g.draw_arc(e.lock,rule.radius,0,TAU,48,ink,7)
			g.draw_arc(e.lock,rule.radius,0,TAU,48,edge,3)
			g.draw_arc(e.lock,rule.radius-6,-PI/2,-PI/2+left*TAU,48,inner,3)
			for i in (4 if frog else 8):
				var dir=Vector2.from_angle(i*TAU/(4 if frog else 8))
				var near=e.lock+dir*(rule.radius-11)
				var far=near-dir*14
				g.draw_line(near,far,edge,4)
				for s in [-1,1]:
					var point=far if frog else near
					g.draw_line(point,point+dir.rotated(s*0.64)*(10 if frog else -10),edge,3)
		"smith":
			var hull=PackedVector2Array([e.launch])
			for i in 25:
				hull.append(e.launch+e.dir.rotated(rule.half_angle*(i/12.0-1))*rule.reach)
			g.draw_colored_polygon(hull,wash)
			hull.append(e.launch)
			g.draw_polyline(hull,ink,6)
			g.draw_polyline(hull,edge,3)
			var front=30+(rule.reach-30)*(1-left)
			g.draw_arc(e.launch,front,angle-rule.half_angle,angle+rule.half_angle,24,inner,3)
			for s in [-1,0,1]:
				var dir=e.dir.rotated(rule.half_angle*0.6*s)
				var tip=e.launch+dir*(rule.reach-10)
				for signum in [-1,1]: g.draw_line(tip,tip-dir.rotated(signum*0.62)*14,edge,3)
	# These shapes begin inside their caster. Keep the weapon and face in front
	# while leaving projectile cores, the player and incoming hits to the HUD.
	if e.windup>0:
		if e.breed!="frog": monster(g,e)
		_name_plate(g,e,rule.name)

func _clasp(g,e,knot):
	var p=knot.p
	var radius=knot.rules.radius
	var axis=e.launch.direction_to(p)
	if axis==Vector2.ZERO: axis=e.dir
	var tide=knot.in_tide(g)
	var accent=g.MINT if tide else g.GOLD
	# Leave gaps where the two edges of the dangerous hook pass the clasp.
	for side in [0.0,PI]:
		var a=axis.angle()+side
		g.draw_arc(p,radius,a-0.76,a+0.76,10,g.INK,7)
		g.draw_arc(p,radius,a-0.76,a+0.76,10,g.GOLD,3)
		for signum in [-1,1]:
			var stud=p+Vector2.from_angle(a+signum*0.76)*radius
			g.diamond(stud,3,g.WHITE)
	var alpha=0.55 if p.distance_to(g.hero)<27 else 1.0
	g.draw_circle(p,16,Color(g.INK,0.85*alpha))
	g.sprite(_figure("clasp"),p,2,Color(Color.WHITE,alpha),axis.x<0)
	var available=e.launch.distance_to(p)-radius-40
	if available<14: return
	var step=0.5 if g.subtle else fposmod(g.elapsed*2.3,1)
	for i in (2 if available>=44 else 1):
		var tip=p-axis*(radius+6+i*15+(1-step)*8)
		if tip.distance_to(g.hero)<31: continue
		for signum in [-1,1]:
			var back=tip-axis.rotated(signum*0.70)*13
			g.draw_line(back,tip,g.INK,7)
			g.draw_line(back,tip,accent,4)

func reversal_hud(g):
	var knot=g.reversal
	var msg=knot.notice
	var hue=g.MINT
	var below=false
	if knot.valid():
		var action="左键瞄金结"
		if g.card_cd<=0 and g.next_card()==g.WIND and knot.crosses(g.hero,g.hero,g.WIND_REACH):
			action+=" / E 聚风"
		elif g.card_cd<=0 and g.next_card()==g.THROW:
			action+=" / E 远投砸结"
		elif g.dash_cd<=0 and knot.crosses(g.hero,g.dash_end(g.dash_heading()),g.PLAYER_RADIUS):
			action+=" / 空格穿结"
		msg=action+("  →  反拉入潮" if knot.in_tide(g) else "  →  反拉钩手")+("  ·  侧移躲钩" if g.stage.rects.is_empty() else "")
		hue=g.GOLD
		below=knot.p.y<152 and g.hero.y<548
	elif knot.notice_left<=0: return
	if not g.stage.rects.is_empty():
		var safe="回中路避潮" if g.stage.rects.size()==2 else "上下换道避潮"
		if g.crab.shelled:
			safe="青框避潮" if g.crab.protects(g.hero) else "进青框或上下换道"
		msg+="  ·  "+safe
	g.draw_encounter_label(msg,hue,below)

func _name_plate(g,e,title):
	var center=e.p+Vector2.UP*(65 if e.mark>0 else 47)
	if center.y<85 or (center.y<131 and absf(center.x-640)<295):
		center=e.p+Vector2.DOWN*46
	if center.y>626 or center.distance_squared_to(g.hero)<65*65: return
	for other in g.enemies:
		if is_same(e,other) or other.hp<=0: continue
		var offset=(center-other.p).abs()
		if offset.x<52 and offset.y<36: return
		if other.has("breed") and other.windup>0 and other.p.x<e.p.x:
			if absf(other.p.x-e.p.x)<72 and absf(other.p.y-e.p.y)<32: return
	center=center.round()
	var tint=g.MINT if e.lured else (Color("95efff") if e.breed in ["frog","hook"] else g.GOLD)
	g.draw_rect(Rect2(center-Vector2(31,12),Vector2(62,23)),Color("070e20ed"))
	g.mid(title,center.x,center.y+6,15,tint,true)
