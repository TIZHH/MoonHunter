extends RefCounted

# A hooded bandit with a striped tail. The two stride frames share the body.
const INKS={
	"#":"070d20","d":"342449","v":"673984","p":"a16bd1","w":"fff3d5",
	"s":"8796b8","b":"28334f","y":"ffcb58","o":"b86a32","r":"e95d55"
}
const BODY=[
	"....#.......#....",
	"....#p##..##p#...",
	"....#vvppppvv#...",
	"....#vpwwwwpv#...",
	"...#vpwsssssvp#..",
	"...#v########v#..",
	"...#d#yy##yy#d#..",
	"....#wsw##wsw#...",
	".##..#vswwwv#....",
	"#ww##rrooyorr##..",
	"#bsb#rvvdbb#vvw#.",
	".#wwbvdyoybd###..",
	"..##dbbvvvbb#...."
]
const STRIDE=[
	["....#sb####bs#...","...#bo#....#ob#..","...###......###.."],
	[".....#bss#bs#....","......#bo##bo#...","......###.###...."]
]
const EXIT=[
	"...yyyyyyy...","..yyooyooyy..",".yyyyyyyyyyy.","oo#########oo",
	"..o#.....#o..","..y#.....#y..","..o#.....#o..","..o#.....#o..",
	"..o#.....#o..",".ooo.....ooo.","#####...#####"
]
var stamps={}

func _stamp(id):
	if not stamps.has(id):
		var rows=EXIT if id==2 else BODY+STRIDE[id]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var symbol=rows[y][x]
				if symbol!=".": img.set_pixel(x,y,Color(INKS[symbol]))
		stamps[id]=ImageTexture.create_from_image(img)
	return stamps[id]

func _bolt(g,tip,dir,hue):
	var tail=tip-dir*36
	g.draw_line(tail,tip,g.INK,7)
	g.draw_line(tail,tip,hue,3)
	for side in [-1,1]:
		var barb=dir.rotated(side*0.6)
		g.draw_line(tip,tip-barb*13,g.INK,9)
		g.draw_line(tip,tip-barb*13,hue,5)
		g.draw_line(tail+dir*7,tail+dir*7-barb*8,hue,3)
	g.diamond(tip,4,g.WHITE)

func monster(g,e,p,tint):
	var t=g.thief
	var left=e.p.x>t.end.x
	var frame=0 if g.subtle or e.ice>0 or t.delay>0 else int(g.elapsed*12)%2
	g.sprite(_stamp(frame),p+Vector2.DOWN*frame*2,3,tint,left)

func _carried(g,t,p):
	# Render above the outgoing turret flash and beneath enemy attack warnings.
	var sign_x=1 if p.x>t.end.x else -1
	if p.distance_to(g.hero)<64 and (g.hero.x-p.x)*sign_x>0: sign_x=-sign_x
	var dir=Vector2(sign_x,-1.2).normalized()
	var tip=p+Vector2(34*sign_x,-28)
	if not g.subtle: g.draw_circle(tip,12+2*sin(10*g.elapsed),Color(g.GOLD,0.22))
	if t.echo: _bolt(g,tip+Vector2(sign_x*6,10),dir,g.MINT)
	_bolt(g,tip,dir,g.GOLD)
	g.diamond(tip-dir*26,4,g.HUES[t.owner])

func _route(g,a,b,preview):
	var distance=a.distance_to(b)
	if distance<1: return
	var d=a.direction_to(b)
	var color=Color(g.GOLD,0.50 if preview else 0.92)
	var start=a+d*minf(distance,36)
	var end=b-d*18
	if distance>62:
		g.draw_dashed_line(start,end,Color(g.INK,0.8),5,10)
		g.draw_dashed_line(start,end,color,2,10)
		var count=ceili(distance/138)
		var shift=0.5 if g.subtle else fposmod(g.elapsed*1.35,1)
		for i in count:
			var tip=start.lerp(end,(i+0.25+shift*0.72)/count)
			if tip.distance_to(g.hero)<32: continue
			for side in [-1,1]: g.draw_line(tip,tip-d.rotated(side*0.64)*12,color,3)
	if b.distance_to(g.hero)>32 and distance>34:
		g.draw_rect(Rect2(b-Vector2(22,19),Vector2(44,38)),Color("080e20e8"))
		g.sprite(_stamp(2),b,3)

func _preview(g,t):
	return not t.attempted and not t.guarded and g.outpost.sentry<0 and g.outpost.phase=="held" and g.outpost.fired==1 and not t.hint.is_empty() and t.start!=t.end

func _throw(g,t):
	var p=t.throw_point(g)
	var reachable=t.can_throw(g)
	var col=g.MINT if reachable else g.GOLD
	for i in 8:
		var a=i*PI/4
		g.draw_arc(p,t.throw_radius,a+0.065,a+0.72,8,g.INK,5)
		g.draw_arc(p,t.throw_radius,a+0.065,a+0.72,8,col,2)
	if p.distance_to(t.foe.p)>32 and p.distance_to(g.hero)>28:
		g.diamond(p,8,g.INK)
		g.diamond(p,5,col)
	if reachable:
		var at=t.foe.p+Vector2(0,47 if t.foe.p.y<155 else -49)
		if at.distance_to(g.hero)>62:
			g.draw_rect(Rect2(at-Vector2(41,12),Vector2(82,24)),Color("06182af2"))
			g.mid("E 夺箭",at.x,at.y+6,16,col,true)
	return reachable

func _tripwire(g,t):
	if g.thread_anchor==null or g.hero.distance_to(g.thread_anchor)<=g.silk.width: return
	var a=t.foe.p
	if a.distance_to(t.end)<1: return
	var points=[g.thread_anchor,g.hero]
	if g.thread_corner!=null: points.append(g.thread_corner)
	var crossing=null
	for i in (3 if points.size()==3 else 1):
		var p=points[i]
		var q=points[(i+1)%points.size()]
		if p.is_equal_approx(q): continue
		var hit=Geometry2D.get_closest_points_between_segments(a,t.end,p,q)
		if hit[0].distance_to(hit[1])>g.silk.width+t.foe.r: continue
		if crossing==null or a.distance_to(hit[0])<a.distance_to(crossing): crossing=hit[0]
	if crossing==null or a.distance_to(crossing)<32 or g.hero.distance_to(crossing)<30: return
	g.diamond(crossing,12,g.INK)
	g.diamond(crossing,9,g.PIGMENT[g.SILK])
	g.diamond(crossing,5,g.WHITE)

func _pincer(g,t):
	if not g.free_build.active or g.wave!=2: return false
	var z=g.pending_pincer()
	if z==null or z.anchor.distance_to(g.hero)<4: return false
	# Preview the same ray as the existing leave-the-circle guide. The
	# interception is resolved using the thief's remaining route, not its body.
	var d=z.anchor.direction_to(g.hero)
	var end=z.anchor+d*g.shade_rules.radius
	if not end.is_equal_approx(g.bound(end)): return false
	var hit=t.crossing(z.anchor,end)
	if hit==null: return false
	# Keep the projected cut visible even when the hero covers the crossing.
	var reach=z.anchor.distance_to(g.hero)+24
	if reach<g.shade_rules.radius-8:
		var start=z.anchor+d*reach
		g.draw_line(start,end,g.INK,6)
		g.draw_line(start,end,g.MINT,3)
	var near=hit.distance_to(g.hero)<33 or hit.distance_to(t.foe.p)<33 or hit.distance_to(z.anchor)<27
	if not near:
		g.diamond(hit,12,g.INK)
		g.diamond(hit,9,g.MINT)
		g.diamond(hit,5,g.INK)
		g.diamond(hit,3,g.WHITE)
	# Bracket the exit instead of covering a hunter already on the gold line.
	var flank=d.orthogonal()
	for side in [-1,1]:
		var tip=end+flank*(side*14)
		if tip.distance_to(g.hero)<25 or tip.distance_to(t.foe.p)<25: continue
		var tail=tip-d*9+flank*(side*7)
		g.draw_line(tip,tail,g.INK,6)
		g.draw_line(tip,tail,g.MINT,3)
	return true

func overlay(g):
	var t=g.thief
	if not t.active: return
	if t.foe==null:
		if _preview(g,t):
			_route(g,t.start,t.end,true)
			g.draw_arc(t.start,t.catch_radius,0,TAU,20,Color(g.GOLD,0.72),2)
			_bolt(g,t.start+Vector2(10,-14),Vector2(0.6,-0.8),g.GOLD)
		return
	if t.foe.hp<=0: return
	var p=t.foe.p
	_route(g,p,t.end,false)
	_tripwire(g,t)
	var ready=g.next_card()==g.THROW and g.card_cd<=0 and _throw(g,t)
	if _pincer(g,t): ready=true
	var color=g.MINT if ready else (g.RED if t.left<1 else g.GOLD)
	for i in 4:
		var a=PI/2*i
		g.draw_arc(p,t.catch_radius,a-0.37,a+0.37,7,g.INK,6)
		g.draw_arc(p,t.catch_radius,a-0.37,a+0.37,7,color,3)
	_carried(g,t,p)

func clock(g):
	var t=g.thief
	if not t.active: return
	if t.foe==null:
		if _preview(g,t):
			g.mid("即将盗箭",899,26,17,g.GOLD,true)
			g.mid("守住金线",899,50,16,g.PALE)
		elif t.guarded and t.notice_left>0:
			g.mid("驻弩挡贼",899,26,17,g.MINT,true)
			g.mid("保住第二箭",899,50,16,g.WHITE,true)
		return
	var remaining=t.time_to_escape()
	var color=g.RED if remaining<=1 else (g.MINT if t.echo else g.GOLD)
	g.mid("复射 ×2" if t.echo else "盗弩贼",899,24,17,color,true)
	g.mid("%.1f 秒"%(ceilf(remaining*10)/10),899,48,16,g.WHITE,true)
	g.draw_rect(Rect2(851,54,96*clampf(remaining/t.duration,0,1),3),color)
