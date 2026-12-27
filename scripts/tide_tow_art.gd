extends RefCounted

# Mint belongs to the live rope and the hunter's way out. A gold anchor
# marks the destination of the knot, never a safe place to stand.
const TEAL=Color("19636a")
const ANCHOR=[
	".....###.....","....#ywy#....","....#y#y#....","....#oyo#....",
	"...##oyo##...","..#yyyyyyy#..","...##oyo##...","....#oyo#....",
	".#..#oyo#..#.","#y#.#oyo#.#y#","#wy##oyo##yw#","#yooyyyyyooy#",
	".##ogwywgo##.","...##oyo##...",".....#y#.....","......#......"
]
const INK={"#":"071125","o":"88442e","g":"df813c","y":"ffd66b","w":"fff9dd"}
var anchors={}

func _anchor(latched):
	if anchors.has(latched): return anchors[latched]
	var img=Image.create(13,ANCHOR.size(),false,Image.FORMAT_RGBA8)
	var colours=INK.duplicate()
	if latched:
		colours.o="116373"
		colours.g="239d91"
		colours.y="6fffd9"
	for y in ANCHOR.size():
		for x in ANCHOR[y].length():
			var key=ANCHOR[y][x]
			if key!=".": img.set_pixel(x,y,Color(colours[key]))
	anchors[latched]=ImageTexture.create_from_image(img)
	return anchors[latched]

func _arrow(g,p,d,hue):
	for side in [-1,1]:
		var tip=p-d.rotated(side*0.72)*13
		g.draw_line(tip,p,g.INK,8)
		g.draw_line(tip,p,hue,4)

func _rope(g,f):
	var a=g.hero
	var b=f.p
	var length=a.distance_to(b)
	if length<1: return
	var dir=a.direction_to(b)
	var n=dir.orthogonal()
	var hue=g.MINT
	var full=g.reversal.pulled>=g.reversal.rules.limit
	if not full:
		# The capture strip follows the moving hunter to the current knot.
		# Drop its edges as soon as the last place has been taken.
		g.draw_line(a,b,Color(hue,0.10),2*f.rules.width)
		for side in [-1,1]:
			var offset=n*f.rules.width*side
			g.draw_dashed_line(a+offset,b+offset,Color(hue,0.48),2,7)
	g.draw_line(a,b,g.INK,9)
	g.draw_line(a,b,TEAL,6)
	g.draw_line(a,b,hue,3)
	if g.subtle or length<56: return
	var steps=mini(48,floori(length/14))
	for i in steps:
		var point=a.lerp(b,(i+0.5)/steps)
		var across=dir*2+n*3
		g.draw_line(point-across,point+across,g.WHITE if i%2 else TEAL,3)

func _drag(g,f):
	if f.latched:
		# Short horizontal rails at the knot say that only X follows now.
		for side in [-1,1]:
			var axis=Vector2.RIGHT*side
			var tip=f.p+axis*80
			if not g.FIELD.has_point(tip) or tip.distance_to(g.hero)<36: continue
			g.draw_line(f.p+axis*26,tip,g.INK,6)
			g.draw_line(f.p+axis*26,tip,g.MINT,2)
			_arrow(g,tip,axis,g.MINT)
		return
	if f.goal==null or f.p.distance_to(f.goal)<1: return
	var d=f.p.direction_to(f.goal)
	var dist=f.p.distance_to(f.goal)
	g.draw_dashed_line(f.p,f.goal,g.INK,7,8)
	g.draw_dashed_line(f.p,f.goal,g.GOLD,3,8)
	if dist>=75:
		var t=0.55 if g.subtle else 0.38+0.24*fposmod(g.elapsed*2.2,1)
		_arrow(g,f.p.lerp(f.goal,t),d,g.GOLD)
	if dist>43 and f.goal.distance_to(g.hero)>34:
		g.draw_circle(f.goal,18,g.INK)
		g.draw_arc(f.goal,18,0,TAU,16,g.GOLD,2)
		g.sprite(_anchor(false),f.goal.round(),2)

func draw(g):
	var f=g.tow
	if not f.active: return
	_rope(g,f)
	_drag(g,f)
	for e in f.targets:
		if not f.valid_target(e): continue
		if f.p.distance_to(e.p)>2:
			g.draw_line(f.p,e.p,g.INK,6)
			g.draw_line(f.p,e.p,g.MINT,3)
		g.draw_arc(e.p,e.r+5,0,TAU,16,g.INK,5)
		g.draw_arc(e.p,e.r+5,0,TAU,16,g.MINT,2)

func _risk(g):
	return not g.crab.protects(g.hero) and g.stage._inside(g,g.hero)

func _exit_point(g):
	var best=INF
	var exit=null
	for lane in g.stage.lanes:
		if g.stage.rects.has(lane): continue
		var at=Vector2(g.hero.x,clampf(g.hero.y,lane.position.y+26,lane.end.y-26))
		var dist=at.distance_squared_to(g.hero)
		if dist<best:
			exit=at
			best=dist
	if g.crab.shelled:
		var pocket=g.crab.safe.grow(-16)
		if pocket.has_area():
			var at=g.hero.clamp(pocket.position,pocket.end)
			if at.distance_squared_to(g.hero)<best: exit=at
	return exit

func _escape(g):
	var exit=_exit_point(g)
	if exit==null: return
	var dir=g.hero.direction_to(exit)
	if dir==Vector2.ZERO: return
	# Keep directions local to the hunter so the refuge label remains legible.
	var tip=g.hero+dir*minf(75,maxf(47,g.hero.distance_to(exit)))
	if tip.distance_to(g.tow.p)<28: tip+=dir.orthogonal()*24
	_arrow(g,tip,dir,g.WHITE)
	_arrow(g,tip-dir*11,dir,g.MINT)

func _knot(g,f):
	var hue=g.MINT if f.latched else g.GOLD
	# Shift the clasp away from the actual hooked body and any shelter sign.
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var p=f.p+axis*41
		if p.y<94 or p.y>603 or p.x<44 or p.x>1236: continue
		if p.distance_to(g.hero)<46: continue
		if p.y<136 and absf(p.x-640)<277: continue
		if g.crab.shelled and g.crab.safe.get_center().distance_to(p)<41: continue
		if f.goal!=null and f.goal.distance_to(p)<38 and f.goal.distance_to(f.p)>43: continue
		var available=true
		for e in f.targets:
			if e.hp>0 and e.p.distance_to(p)<e.r+19:
				available=false
				break
		if not available: continue
		g.draw_line(f.p+axis*20,p,g.INK,6)
		g.draw_line(f.p+axis*20,p,hue,3)
		g.draw_circle(p,17,g.INK)
		g.draw_arc(p,17,0,TAU,12,hue,2)
		if f.latched:
			g.sprite(_anchor(true),p.round(),2)
		else:
			g.diamond(p,11,g.GOLD)
			g.diamond(p,7,g.INK)
			g.diamond(p,4,g.WHITE)
		if f.partner>=0:
			var pip=p+Vector2(15,-10)
			g.diamond(pip,8,g.INK)
			g.diamond(pip,5,g.HUES[f.partner])
		break

func overlay(g):
	var f=g.tow
	if not f.active: return
	_knot(g,f)
	for e in f.targets:
		if not f.valid_target(e) or e.p.distance_to(g.hero)<34: continue
		# A pair of knots stays readable over the original enemy artwork.
		for side in [-1,1]:
			var p=e.p+Vector2(side*(e.r+4),0)
			g.diamond(p,6,g.INK)
			g.diamond(p,4,g.MINT)
	if _risk(g): _escape(g)

func _assist(g,f):
	if g.card_cd>0 or not g.stage.warning: return ""
	if g.tow_assist.can_wind(g): return " / E 聚风送入潮道"
	if g.next_card()!=g.THROW: return ""
	var near=null if g.manual else g.auto_target(g.hero,g.current())
	var point=g.aimed_point(g.THROW,near)
	if g.tow_assist.can_throw(g,point): return " / E 远投送入潮道"
	if f.p.distance_to(f.goal)<=g.tow_assist.rules.steer_reach:
		return " / 远投瞄结旁水道"
	return ""

func hud(g):
	var f=g.tow
	if not f.active: return
	var msg=""
	var hue=g.MINT
	var count="网住 %d/%d"%[g.reversal.pulled,int(g.reversal.rules.limit)]
	var partner=g.MASKS[f.partner] if f.partner>=0 else "后备"
	if _risk(g):
		hue=g.RED
		var exit=_exit_point(g)
		var action="上下换道避潮"
		if exit!=null:
			if g.crab.protects(exit): action="快进冰壳青框"
			else: action="向上避潮" if exit.y<g.hero.y else "向下避潮"
		msg=action+" · "+("绳结已锁，避潮让"+partner+"反击" if f.latched else "先保命，再拖结入潮")
	elif f.latched:
		var action="横移网怪" if g.reversal.pulled<g.reversal.rules.limit else "绳网已满"
		msg="已锁入潮 · "+action+" · 留在安全处等"+partner+"反击"
	elif f.goal!=null:
		hue=g.GOLD
		var direction="向上" if f.goal.y<f.p.y else "向下"
		msg=direction+"移动拖金结入潮"
		var assist=_assist(g,f)
		msg+=assist if not assist.is_empty() else " · 人留在水道外"
	else:
		var action="移动拖绳扫怪" if g.reversal.pulled<g.reversal.rules.limit else "移动拖走整队"
		msg=count+" · "+action+"  %.1f 秒"%(ceilf(f.left*10)/10)
	if f.latched and not _risk(g):
		var ready=false
		for e in f.targets:
			if f.valid_target(e) and e.immune<=0:
				ready=true
				break
		if g.stage.frozen>=g.stage.rules[g.stage.BRIDGE].freeze_limit:
			msg="本轮冰封已满 · 拖住追兵"
		elif not ready:
			msg="横移网住新敌人 · 借潮冰封" if g.reversal.pulled<g.reversal.rules.limit else "绳网已满 · 等待解冻"
		elif g.crab.protects(g.hero):
			var action="青框内横移网怪" if g.reversal.pulled<g.reversal.rules.limit else "留在青框"
			msg="冰壳掩护 · "+action+" · 等"+partner+"反击"
	g.draw_encounter_label(msg,hue,f.p.y<168 and g.hero.y<515)
