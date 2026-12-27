extends RefCounted

# Reuse the weapon's target order, including the selected first point.
var _picked=[]
var predicted=[]
var glyphs=[null,null,null]
const SIGILS=[
	["....x....",".x..x..x.","..x.x.x..","...xxx...","xxxxxxxxx","...xxx...","..x.x.x..",".x..x..x.","....x...."],
	[".......xx","......xxx",".....xxx.","....xxx..",".x.xxx...","..xxx....","..xxx....",".x...x...","x........"],
	["....x....","...xx....","...xxx.x.",".x.xxxxx.",".xxxxxxx.","xxxx.xxxx","xxx...xxx",".xx...xx.","..xx.xx.."]
]

func _sigil(sub):
	if glyphs[sub]==null:
		var img=Image.create(11,11,false,Image.FORMAT_RGBA8)
		for y in 9:
			for x in 9:
				if SIGILS[sub][y][x]!="x": continue
				for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
					img.set_pixel(1+x+d.x,1+y+d.y,Color("091227"))
		for y in 9:
			for x in 9:
				if SIGILS[sub][y][x]=="x": img.set_pixel(1+x,1+y,Color.WHITE)
		glyphs[sub]=ImageTexture.create_from_image(img)
	return glyphs[sub]

func _corner(g,p,hue):
	for signum in [-1,1]:
		var at=p+Vector2.RIGHT*signum*23
		g.draw_line(at+Vector2.UP*6,at+Vector2.DOWN*6,g.INK,5)
		g.draw_line(at+Vector2.UP*6,at+Vector2.DOWN*6,hue,2)

func _thread(g,a,b,hue):
	if a.distance_to(b)<14: return
	g.draw_dashed_line(a,b,Color(g.INK,0.87),4,7)
	g.draw_dashed_line(a,b,hue,2,7)

func triangle(g,origin,target):
	predicted.clear()
	_picked.append(target)
	for i in int(g.stag_links.rules.wide_count)-1:
		var e=g.nearest(origin,g.ARC_REACH,_picked)
		if e==null:
			_picked.clear()
			return
		_picked.append(e)
	var hue=g.HUES[g.pair[1-g.hand]]
	for i in _picked.size():
		var p=_picked[i].p
		predicted.append(p)
		_thread(g,p,_picked[i-1].p,hue)
		_corner(g,p,hue)
	_picked.clear()

func beam(g,origin,direct):
	predicted.clear()
	var links=g.stag_links
	var relay=origin!=g.hero
	if direct.size()<(links.rules.relay_count if relay else links.rules.focused_count): return
	var p=direct[0].p
	for e in direct:
		if origin.distance_squared_to(p)<origin.distance_squared_to(e.p): p=e.p
	var sub=g.pair[1-g.hand]
	var flank=links.preview_target(g,sub,p,direct,origin)
	if flank==null: return
	var hue=g.HUES[sub]
	predicted.append(p)
	predicted.append(flank.p)
	_thread(g,p,flank.p,hue)
	_corner(g,flank.p,hue)
	var a=p.lerp(flank.p,0.56)
	var dir=flank.p.direction_to(p)
	for signum in [-1,1]:
		var b=a+dir.rotated(0.6*signum)*14
		g.draw_line(a,b,g.INK,6)
		g.draw_line(a,b,hue,3)
	if relay: g.relay_hint="接力 · 直击一敌可折射"

func node(g,f):
	var t=1.0-f.t/f.life
	var alpha=clampf(f.t*9,0,1)
	var size=2 if not g.subtle else 1
	var pos=f.p.round()+Vector2.UP*(37 if f.p.y>153 else -37)
	if pos.distance_to(g.hero)<28: pos.x+=36
	if not g.subtle:
		pos.y-=roundf(t*9)
		g.draw_arc(f.p,20+17*t,-PI/2,TAU-PI/2,6,Color(f.c,(1-t)*0.8),2)
	g.sprite(_sigil(int(f.r)),pos,size,Color(f.c,alpha))

func badge(g,f):
	var alpha=minf(1.0,f.t*6.0)
	var offset=Vector2.DOWN*84 if f.p.y<240 else Vector2.UP*87
	if f.a==g.growth.FOCUSED and absf(f.p.direction_to(f.to).dot(Vector2.UP))>0.75:
		offset=Vector2.LEFT*120 if f.p.x>640 else Vector2.RIGHT*120
	var at=(f.p+offset).clamp(Vector2(106,140),Vector2(1174,588)).round()
	if at.distance_to(g.hero)<68: at.x+=115 if at.x<640 else -115
	var width=162 if f.text.length()>4 else 100
	g.draw_rect(Rect2(at-Vector2(width/2,15),Vector2(width,30)),Color(g.INK,0.92*alpha))
	g.sprite(g.players[int(f.r)],at+Vector2.LEFT*(width/2-17),1,Color(g.WHITE,alpha))
	g.mid(f.text,at.x+12,at.y+6,17,Color(f.c,alpha),true)
