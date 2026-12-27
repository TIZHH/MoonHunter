extends RefCounted

# A little acorn hood with a pair of leaves and paper-thin seed wings.
# The orb grows between its hands and trails below the body in flight.
const INK={
	"#":"080e23","d":"271c43","v":"633679","p":"bd72bd","h":"efb9de",
	"s":"18556a","t":"1f986c","l":"97e85d","y":"ffbd47","w":"fff4c2"
}
const HOOD=[
	".............","..ll......ll.",".ltll....llt.","..stsl..lts..",
	"....ss##s....","....#yly#....","...#yywyy#...","..#ywyyyvy#..",
	".#yvyvvvyvy#.","..#d#####d#..","..#ddwdwdd#..","...#dwdwd#...",
	"...#sddds#...","..#hpllltph#.","..#hvtttvph#.","...#vdddvv#..",
	"....#d.d#...."
]
const WING=[
	"hh.....","hphh...","hppph..",".hpvph.","..hvpv#",
	"....#v#","..hhpp#",".hppv#.",".hv##.."
]
var stamps={}

func _sprite(id):
	if stamps.has(id): return stamps[id]
	var rows=HOOD if id=="hood" else WING
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var k=rows[y][x]
			if k!=".": img.set_pixel(x,y,Color(INK[k]))
	stamps[id]=ImageTexture.create_from_image(img)
	return stamps[id]

func _orb(g,p,r,col):
	if not g.subtle: g.draw_circle(p,r+7,Color(col,0.16))
	g.diamond(p,r+3,g.INK)
	g.diamond(p,r,col)
	g.diamond(p,r*0.58,g.WHITE)
	g.draw_rect(Rect2(p.x-1,p.y-r-1,2,2*r+2),g.WHITE)

func monster(g,e):
	var w=g.wisp
	var t=0.0 if g.subtle or e.ice>0 else g.elapsed
	var col=g.GOLD if g.grass_fire[w.patch_index]>0 else g.MINT
	var tint=Color(1.4,1.7,2.3) if e.ice>0 else Color.WHITE
	if e.hurt>0: tint=Color(4,4,4)
	var height=roundf(sin(t*12)*3)
	var body=e.p+Vector2(0,height-(6 if w.carrying else 1))
	g.draw_circle(body,26,Color(g.INK,0.8))
	for side in [-1,1]:
		var at=body+Vector2(21*side,roundf(7*sin(t*27)))
		g.sprite(_sprite("wing"),at,3 if w.carrying else 2,tint,side>0)
	g.sprite(_sprite("hood"),body,3,tint)
	var carry=1.0 if w.carrying else clampf(w.progress,0,1)
	var light=body+Vector2(0,14+8*carry)
	if w.carrying:
		light-=w.dir*9
		g.draw_line(body+Vector2.DOWN*11,light,g.INK,6)
		g.draw_line(body+Vector2.DOWN*11,light,col,2)
		if not g.subtle:
			for i in 5:
				var flight=fposmod(t*2.3+i*0.2,1)
				var at=light-w.dir*(14+34*flight)+w.dir.orthogonal()*6*sin(i+flight*PI)
				g.diamond(at,4-2*flight,Color(col,1-flight))
	_orb(g,light,4+7*carry,col)
	# The hunter draws over enemies. Retain a small pointer when standing
	# on the wisp without shifting the apparent centre of the hitbox.
	if g.hero.distance_squared_to(e.p)<38*38:
		var pin=e.p+Vector2.UP*67
		g.draw_circle(pin,16,g.INK)
		g.sprite(_sprite("hood"),pin,2,tint)
		g.diamond(pin+Vector2.DOWN*21,6,g.INK)
		g.diamond(pin+Vector2.DOWN*21,4,col)

func _route(g,a,b,color):
	var length=a.distance_to(b)
	if length<60: return
	var d=a.direction_to(b)
	var start=a+d*32
	var end=b-d*18
	g.draw_dashed_line(start,end,g.INK,5,9)
	g.draw_dashed_line(start,end,color,2,9)
	var phase=0.5 if g.subtle else fposmod(g.elapsed*1.7,1)
	var count=ceili(length/110)
	for i in count:
		var tip=start.lerp(end,(i+0.26+phase*0.7)/count)
		if tip.distance_to(g.hero)<28: continue
		for side in [-1,1]: g.draw_line(tip,tip-d.rotated(side*0.67)*12,color,4)

func ground(g):
	var w=g.wisp
	if w.foe==null or w.phase not in ["gather","flee"]: return
	var pull=w.can_pull(g)
	var r=g.glade.rules.radius+6
	var hue=g.MINT if pull else g.GOLD
	if w.carrying:
		if pull:
			_route(g,w.p,w.home,g.MINT)
		else:
			_route(g,w.p,w.end,Color(g.GOLD,0.87))
			if w.end.distance_to(g.hero)>33:
				g.diamond(w.end,12,g.INK)
				g.diamond(w.end,9,g.GOLD)
				g.diamond(w.end,6,g.INK)
		for j in 4:
			var a=PI/2*j
			g.draw_arc(w.p,37,a+0.48,a+1.09,7,g.INK,6)
			g.draw_arc(w.p,37,a+0.48,a+1.09,7,hue,3)
	if not w.carrying or pull:
		for j in 4:
			var d=Vector2.from_angle(PI/2*j)
			var at=w.home+d*r
			g.diamond(at,8,g.INK)
			g.diamond(at,5,hue)
	if not w.carrying:
		g.draw_arc(w.home,r,0,TAU,44,g.INK,6)
		if w.progress>0:
			g.draw_arc(w.home,r,-PI/2,-PI/2+TAU*w.progress,44,g.GOLD,3)
		if g.subtle: return
		for i in 5:
			var t=fposmod(g.elapsed*1.5+i*0.2,1)
			var d=Vector2.from_angle(TAU*(i*0.2+t*0.085))
			_orb(g,w.home+d*(r-5-22*t),3,g.MINT)

func hud(g):
	var w=g.wisp
	if w.hint.is_empty(): return
	var pulling=w.can_pull(g)
	var hue=g.MINT if pulling or w.captured else g.GOLD
	var hint=w.hint
	if w.phase in ["gather","flee"]:
		var wind=g.next_card()==g.WIND and g.card_cd<=0
		if pulling: hint+=" · 现在按 E 拉回草圈"
		elif wind: hint+=" · 靠近按 E 追回" if w.carrying else " · 等起飞再按 E 聚风"
		elif g.grass.frost[w.patch_index]>0:
			hint+=" · 击落引爆冰火草" if g.grass_fire[w.patch_index]>0 else " · 击落触发冰草群冻"
		elif g.grass_fire[w.patch_index]>0: hint+=" · 击落引爆火草"
		else: hint+=" · 击落触发"+g.MASKS[g.current()]+"反击"
		hint+=("    %.1f 秒后逃脱" if w.carrying else "    %.1f 秒后起飞")%(ceilf(maxf(0,w.left)*10)/10)
	g.draw_encounter_label(hint,hue)
