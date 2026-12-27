extends RefCounted

# Both the gold tether seals and the orbiting lamps use the same bronze
# frame. Only the claimed ones carry the colour of the stored partner.
const SHAPE=[
	"....###","...#gyy","...#g##","..##yyy",
	".#ggggg","##yyyyy","..#occc",".#occll",
	".#gccwl",".#gccww",".#goclw","..#oocc",
	"..#gyyy","...####",".....#y","....#gy",
	"....#c#"
]
const METAL={"#":Color("080f22"),"o":Color("733633"),"g":Color("c37d3f"),
	"y":Color("ffda77"),"w":Color("fffade")}
const AMBER=Color("ffb32e")
var _lamps={}

func _stamp(color:Color):
	if _lamps.has(color): return _lamps[color]
	var width=SHAPE[0].length()
	var img=Image.create(width*2-1,SHAPE.size(),false,Image.FORMAT_RGBA8)
	for y in SHAPE.size():
		for x in width:
			var ink=SHAPE[y][x]
			if ink==".": continue
			var value=METAL.get(ink,color)
			if ink=="l": value=color.lerp(Color.WHITE,0.55)
			img.set_pixel(x,y,value)
			img.set_pixel(img.get_width()-x-1,y,value)
	_lamps[color]=ImageTexture.create_from_image(img)
	return _lamps[color]

func _connected(g,e):
	return e.hp>0 and e.get("warded",false) and e.p.distance_to(g.hunt.foe.p)<=g.Hunt.WARD_RADIUS

func _guard(g,e,index):
	var origin=g.hunt.foe.p
	var ring=e.r+7
	var gold=g.Hunt.GOLD
	g.draw_line(origin,e.p,g.INK,6)
	g.draw_line(origin,e.p,gold,2)
	if not g.subtle:
		var spark=origin.lerp(e.p,fposmod(g.elapsed*1.35+index*0.33,1))
		g.diamond(spark,6,AMBER)
		g.diamond(spark,3,g.WHITE)
	# The golden corners stay visible on moving guards even when their
	# health bars overlap the upper half of the ring.
	g.draw_arc(e.p,ring,0,TAU,16,g.INK,5)
	g.draw_arc(e.p,ring,0,TAU,16,gold,2)
	for side in [-1,1]:
		var knot=e.p+Vector2(ring*side,0)
		g.diamond(knot,5,g.INK)
		g.diamond(knot,3,gold)
	var offset=Vector2(0,ring+9)
	var badge=e.p+offset
	if badge.y>g.FIELD.end.y+5 or badge.distance_to(g.hero)<27:
		badge=e.p-offset
	if badge.distance_to(g.hero)>26:
		g.sprite(_stamp(AMBER),badge.round(),1)

func _path(g,l,at):
	var dest=g.hunt.foe.p
	var dist=at.distance_to(dest)
	if dist<41: return
	var dir=at.direction_to(dest)
	var end=dest-dir*18
	var start=at+dir*9
	var hue=g.MINT
	# Keep the peril indicators red. Even a fox return uses a mint guide.
	if not g.subtle:
		var thickness=l.rules.masks[l.partner].width
		g.draw_line(start,end,Color(hue,0.11),thickness*2)
	g.draw_dashed_line(start,end,Color(g.MINT,0.83),2,9)
	if dist<75: return
	var shift=0.65 if g.subtle else 0.25+0.62*fposmod(g.elapsed*1.32,1)
	var point=start.lerp(end,shift)
	if point.distance_to(g.hero)<30: return
	for side in [-1,1]:
		var back=point-dir.rotated(side*0.59)*11
		g.draw_line(back,point,g.INK,6)
		g.draw_line(back,point,g.MINT,3)

func draw(g):
	var h=g.hunt
	if h.route!=1 or not h.active(): return
	var l=h.lantern
	if l.count>0:
		# This is the interception radius. Individual lamps orbit inside it.
		var radius=l.rules.radius
		var ratio=clampf(l.left/l.rules.duration,0,1)
		var ready=g.card_cd<=0
		g.draw_arc(g.hero,radius,0,TAU,48,Color(g.INK,0.64),5)
		g.draw_arc(g.hero,radius,0,TAU,48,Color(g.MINT,0.33),2)
		if ratio>0:
			g.draw_arc(g.hero,radius,-PI/2,TAU*ratio-PI/2,48,g.MINT,3)
		for i in l.count:
			var at=l.pos(g,i)
			if ready: _path(g,l,at)
			if not g.subtle:
				var angle=g.hero.angle_to_point(at)
				g.draw_arc(g.hero,l.rules.orbit,angle-0.68,angle,12,Color(g.HUES[l.partner],0.62),3)
	elif h.ward>0 and h.silence<=0:
		for i in h.links.size():
			var e=h.links[i]
			if _connected(g,e): _guard(g,e,i)

func overlay(g):
	var h=g.hunt
	if h.route!=1 or not h.active(): return
	var l=h.lantern
	if l.count<=0 or l.partner<0: return
	var hue=g.HUES[l.partner]
	for i in l.count:
		var at=l.pos(g,i).round()
		var tint=Color.WHITE
		# Hostile shots are drawn later. Keep the manual reticle legible too.
		if g.manual and g.cursor.distance_to(at)<21: tint.a=0.52
		if not g.subtle and tint.a==1:
			g.draw_circle(at,18,Color(hue,0.14))
			var sparkle=at+Vector2(0,-19-roundf(2*sin(g.elapsed*8)))
			g.diamond(sparkle,3,g.WHITE)
		g.sprite(_stamp(hue),at,2,tint)

func _lesson(g):
	var mask=g.current()
	var owned=g.growth.owned[mask]
	if g.growth.FOCUSED in owned:
		var name=g.growth.card(mask,g.growth.FOCUSED).name
		return name+" · 瞄准排成一线的两名金线兵，一击夺灯"
	if g.growth.WIDE in owned:
		var name=g.growth.card(mask,g.growth.WIDE).name
		if mask==g.FOX: return name+" · 贴近两名金线兵，一刀夺灯"
		return name+" · 同轮命中两名金线兵夺灯"
	match mask:
		g.CROW: return "瞄准同一直线 · 一箭穿两名金线兵夺灯"
		g.FOX: return "贴近金线兵 · 一刀斩中两名夺灯"
		g.WOLF: return "瞄准两名金线兵之间 · 一轮霰弹夺灯"
	return "瞄准成对的金线兵 · 一次连锁击中两名夺灯"

func hud(g):
	var h=g.hunt
	if h.route!=1 or not h.active() or not g.free_build.active: return
	var l=h.lantern
	var text=""
	var color=g.GOLD
	if l.count>0:
		color=g.MINT
		var guard="每盏挡一弹"
		if l.notice_left>0: guard="夺灯成功 · 每盏挡一弹" if l.count==2 else "挡下一弹 · 还剩一盏"
		if g.card_cd<=0:
			text=guard+" / 按 E 让"+g.MASKS[l.partner]+"反击 · "+l.rules.masks[l.partner].tip
		elif g.other_card_cd<=0 and g.mask_cd<=0:
			text=guard+" / Q 换面再按 E 反击"
		elif g.card_cd<l.left: text=guard+" · %.1f 秒后按 E 反击"%g.card_cd
		else: text=guard+" · 跟随你移动"
	elif l.notice_left>0:
		text=l.notice
		color=g.MINT
	elif h.ward>0 and h.silence<=0:
		var linked=0
		for e in h.links:
			if _connected(g,e): linked+=1
		if linked>=2: text=_lesson(g)
		else: text="金线兵不足两名 · 直攻祭司"
	if text.is_empty(): return
	var low=h.foe.p.y<162 and g.hero.y<510
	g.draw_encounter_label(text,color,low)
