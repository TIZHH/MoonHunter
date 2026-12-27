extends RefCounted

# Preview the nearest contact in each pellet lane, or the slug's first
# three collisions. Positions are sampled in the same 60 Hz steps as combat.
var times=[INF,INF,INF,INF,INF,INF,INF]
var rays=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var targets=[null,null,null,null,null,null,null]
var predicted=0

func _marker(g,p,n,hue):
	p=p.round()
	g.diamond(p,15,g.INK)
	g.diamond(p,12,hue)
	g.diamond(p,10,g.INK)
	g.mid(str(n),p.x,p.y+5,14,g.WHITE,true)

func sight(g,w):
	var wide=w.count>1
	var lanes=int(w.count)
	var needed=int(g.wolf_links.rules.threshold)
	var hue=g.HUES[g.pair[1-g.hand]]
	var step=w.speed/60.0
	predicted=0
	times.fill(INF)
	for i in lanes: rays[i]=g.aim.rotated((i-int(lanes/2))*w.spread)
	for e in g.enemies:
		if e.hp<=0: continue
		var d=e.p-g.hero
		var radius=e.r+g.SHOT_RADIUS
		if d.length_squared()>(w.reach+radius)**2: continue
		for i in lanes:
			var across=absf(d.cross(rays[i]))
			if across>radius: continue
			var along=d.dot(rays[i])
			var half=sqrt(maxf(0,radius*radius-across*across))
			var entry=minf(w.reach,maxf(step,ceilf((along-half)/step)*step))
			if entry>along+half or entry<along-half: continue
			if wide:
				if entry>=times[i]: continue
				times[i]=entry
				targets[i]=e
			else:
				var slot=needed
				while slot>0 and entry<times[slot-1]: slot-=1
				if slot==needed: continue
				for j in range(needed-1,slot,-1):
					targets[j]=targets[j-1]
					times[j]=times[j-1]
				targets[slot]=e
				times[slot]=entry
	if wide:
		var best=null
		for e in targets:
			if e==null: continue
			var count=targets.count(e)
			if count>predicted:
				predicted=count
				best=e
		if best!=null:
			var center=best.p+Vector2.UP*(best.r+19)
			var active=predicted>=needed
			for j in needed:
				var at=(center+Vector2.RIGHT*(j-(needed-1)*0.5)*10).round()
				g.draw_rect(Rect2(at-Vector2(5,8),Vector2(10,16)),g.INK)
				var col=hue if active else (g.GOLD if j<predicted else g.BLUE)
				g.draw_rect(Rect2(at-Vector2(3,5),Vector2(6,11)),col)
				g.draw_rect(Rect2(at-Vector2(1,7),Vector2(2,3)),col)
	else:
		for i in needed:
			var e=targets[i]
			if e==null: break
			predicted+=1
			_marker(g,e.p+Vector2.UP*(e.r+21),i+1,hue if targets[needed-1]!=null else g.PALE)
	targets.fill(null)

func fuses(g):
	for slot in g.wolf_links.slots:
		if slot.index<0: continue
		var hue=g.HUES[slot.sub]
		var t=clampf(1.0-slot.left/g.wolf_links.rules.interval,0,1)
		for i in slot.index+1:
			var a=slot.sites[i+1]
			var b=slot.sites[i]
			if a==b: continue
			g.draw_dashed_line(a,b,g.GOLD,2,7)
			if i!=slot.index: continue
			var at=a.lerp(b,t)
			g.draw_line(a,at,hue,4)
			g.diamond(at,10,g.INK)
			g.diamond(at,7,g.FLAME)
			g.diamond(at,4,g.WHITE)

func ignite(g,f):
	var t=1-f.t/f.life
	var alpha=minf(1.0,f.t*10)
	var p=f.p.round()
	var hue=Color(f.c,alpha)
	if not g.subtle:
		for i in 4:
			var axis=Vector2.from_angle(PI*0.25+i*PI*0.5)
			var start=p+axis*(8+30*t)
			g.draw_line(start,start+axis*10,hue,4)
	var at=p+Vector2.DOWN*(42 if p.y<540 else -42)
	_marker(g,at,int(f.r),hue)

func badge(g,f):
	var alpha=minf(1.0,f.t*6)
	var hue=Color(f.c,alpha)
	var offset=Vector2.DOWN*86 if f.p.y<225 else Vector2.UP*94
	var at=(f.p+offset).clamp(Vector2(75,148),Vector2(1205,580)).round()
	if at.distance_to(g.hero)<62: at.x+=90 if at.x<640 else -90
	g.draw_rect(Rect2(at-Vector2(54,15),Vector2(108,30)),Color(g.INK,0.93*alpha))
	g.draw_rect(Rect2(at-Vector2(54,15),Vector2(3,30)),hue)
	g.sprite(g.players[int(f.r)],at+Vector2.LEFT*32,1,Color(g.WHITE,alpha))
	g.mid(f.text,at.x+12,at.y+6,17,hue,true)
