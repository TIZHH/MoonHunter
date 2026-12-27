extends RefCounted

# Preview stationary contacts with 60 Hz samples and central arrow priority.
const LANES=[0,-1,1]
var _rays=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _points=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _radii=[0.0,0.0,0.0]
var _times=[INF,INF,INF]

func sight(g,w):
	var wide=w.count>1
	var n=3 if wide else 1
	_times.fill(INF)
	for i in n: _rays[i]=g.aim.rotated(LANES[i]*w.spread)
	var step=w.speed/60.0
	for e in g.enemies:
		if e.hp<=0: continue
		var d=e.p-g.hero
		var radius=e.r+g.SHOT_RADIUS
		var best=INF
		var lane=-1
		for i in n:
			var ray=_rays[i]
			var across=absf(d.cross(ray))
			if across>radius: continue
			var along=d.dot(ray)
			var half=sqrt(maxf(0,radius*radius-across*across))
			var entry=maxf(step,ceilf((along-half)/step)*step)
			if entry>along+half or entry>w.reach or entry>=best: continue
			lane=i
			best=entry
		if lane<0: continue
		if not wide:
			if best<_times[0]:
				_times[1]=_times[0]
				_points[1]=_points[0]
				_radii[1]=_radii[0]
			else: lane=1
		if best<_times[lane]:
			_times[lane]=best
			_points[lane]=e.p
			_radii[lane]=e.r
	var first=_times.find(_times.min())
	_times[first]=INF
	var next=_times.find(_times.min())
	if _times[next]==INF: return
	var hue=g.HUES[g.pair[1-g.hand]]
	for i in [first,next]:
		for side in [-1,1]:
			var center=_points[i].round()+Vector2.UP*(_radii[i]+8)*side
			g.diamond(center,6,g.INK)
			g.diamond(center,4,hue)
			if i==first: g.diamond(center,2,g.INK)

# The cyan shaft still identifies the main weapon. After first contact, the
# fletching lights up in the reserve's colour until the second hit.
func feather(g,b):
	if b.volley.hits.is_empty() or b.volley.linked: return
	var axis=b.v.normalized()
	var tail=b.p-axis*(48 if b.volley.form==4 else 22)
	var hue=g.HUES[b.volley.sub]
	for side in [-1,1]:
		var edge=tail-axis*12+axis.orthogonal()*side*8
		g.draw_line(tail,edge,g.INK,6)
		g.draw_line(tail,edge,hue,4)

func fuse(g):
	if not g.crow_links.pending: return
	var rule=g.crow_links.rule(g.WOLF,4)
	for line in g.crow_links.lines:
		if line.left<=0: continue
		var t=clampf(1.0-line.left/rule.delay,0.0,1.0)
		var light=g.FLAME.lerp(g.GOLD,t)
		g.draw_line(line.a,line.b,Color(g.FLAME,0.16),rule.width*2)
		g.draw_line(line.a,line.b,g.INK,7)
		g.draw_line(line.a,line.b,light,3)
		for point in [line.a,line.b]:
			g.diamond(point,8,g.INK)
			g.diamond(point,5,light)
		if g.subtle: continue
		for i in 4:
			var p=line.a.lerp(line.b,(i+t)/4.0).round()
			g.draw_rect(Rect2(p-Vector2(3,8),Vector2(6,9)),g.FLAME)
			g.draw_rect(Rect2(p-Vector2(2,4),Vector2(4,5)),g.GOLD)

func feedback(g,f):
	var t=1.0-f.t/f.life
	var alpha=clampf(f.t*6.0,0,1)
	var hue=Color(f.c,alpha)
	if not g.subtle and t<0.52:
		for point in [f.to,f.p]:
			for side in [-1,1]:
				var edge=point+Vector2(side*(16+22*t),0)
				var corner=edge+Vector2(side*6,0)
				g.draw_line(edge+Vector2.UP*7,corner,Color(f.c,1-t*1.9),3)
				g.draw_line(edge+Vector2.DOWN*7,corner,Color(f.c,1-t*1.9),3)
	if f.text.is_empty(): return
	var p=f.p.lerp(f.to,0.35)
	var side=1 if p.y<200 else -1
	# Keep the badge away from the arrow path and the top warning strip.
	var at=Vector2(clampf(p.x,84,1196),clampf(p.y+side*(74 if g.subtle else 67+t*18),155,590)).round()
	if at.distance_to(g.hero)<60: at.x+=85 if at.x<640 else -85
	g.draw_rect(Rect2(at-Vector2(52,15),Vector2(104,30)),Color(g.INK,0.92*alpha))
	g.draw_rect(Rect2(at-Vector2(52,15),Vector2(3,30)),hue)
	g.sprite(g.players[int(f.r)],at+Vector2.LEFT*32,1,Color(g.WHITE,alpha))
	g.mid(f.text,at.x+11,at.y+6,17,hue,true)
