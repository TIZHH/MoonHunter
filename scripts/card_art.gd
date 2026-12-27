extends RefCounted

# Shared pixel stamps. Build each texture once, never allocate scene nodes on cast.
const PALETTE = {
	"#":"101933", "w":"fff9dc", "y":"ffcf59", "b":"b75b37",
	"r":"ef473a", "d":"982749", "c":"60f9e1", "a":"3087be",
	"v":"9c8aff", "p":"ff81b9", "l":"ffd0eb", "m":"b14480"
}
const STAMPS = {
	"mask":[
		"#...........#", "#y#.......#y#", "#wy#######yw#", ".#ywywwywwy#.",
		".#byywyywyb#.", ".#b##yyy##b#.", "..#w##y##w#..", "..#bywwwyb#..",
		"...#by#yb#...", "....#byb#....", ".....###....."
	],
	"charge":[
		"...#####...", ".###wrdr##.", "#wr#wr#wr#.", "#wr#wr#wr#.",
		"#yybyyyyy#.", "#bbbbbbbb#.", "#wr#wr#wr#.", "#rr#rr#rd#.",
		"#dd#dd#dd#.", ".########.."
	],
	"wing":[
		".........##", "......###w#", "....##wwc#.", "..##wwcc###",
		".#wwwcaaww#", "#wwcaaacc#.", "#ccaacc##..", "#aaacww#...",
		".######...."
	],
	"spool":[
		".#########.", "#wyyyyyyyb#", ".#bbbbbbb#.", "..#llppm#..",
		"..#pplll#..", "..#llppm#..", "..#pplll#..", "..#llppm#..",
		".#yyyyyyy#.", "#ybbbbbbbb#", ".#########."
	],
	"glass":[
		"###########", "#wwyyyyyyb#", ".#########.", ".#c.....c#.",
		".#a.....a#.", "..#c...c#..", "...#c.c#...", "....#a#....",
		"...#c.c#...", "..#c...c#..", ".#a.....a#.", ".#c.....c#.",
		".#########.", "#wyyyyyyyb#", "###########"
	],
	"shell":[
		"....##.", "..##wy#", ".#wyy#.", ".#ybby#", "#wy##b#", "#ywyy#.",
		".#byyb#", "#wybb#.", "#ybbyy#", ".#wyb#.", ".#byyb#", "..####."
	],
	"shuttle":[
		"......######......", "...###wyyyyb###...", ".##yy#llllpp#yb##.",
		"#wwwy#pppppm#yyyb#", ".##yb#pmmmmm#bb##.", "...###bbbbbb###...",
		"......######......"
	]
}

var stamps = {}

func _stamp(g,key,p,scale_px,opacity=1.0,flip=false):
	if not stamps.has(key):
		var rows=STAMPS[key]
		var pixels=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var k=rows[y][x]
				if k!=".": pixels.set_pixel(x,y,Color(PALETTE[k]))
		stamps[key]=ImageTexture.create_from_image(pixels)
	g.sprite(stamps[key],p,scale_px,Color(Color.WHITE,opacity),flip)

func _charge(g,p,s,left,opacity,hits=-1):
	_stamp(g,"charge",p,s,opacity)
	# The belt lights one stud per hit, independent of the wick timer.
	if hits>=0:
		var count=int(g.Book.actions.ranked_fuse_hits if g.ranked(g.FUSE) else g.Book.actions.fuse_hits)
		var start=p-Vector2(count*3,3)
		g.draw_rect(Rect2(start,Vector2(count*6,6)),g.INK)
		for i in count:
			var lit=i<hits
			var stud=start+Vector2(i*6+1,1)
			g.draw_rect(Rect2(stud,Vector2(4,4)),g.GOLD if lit else Color("645577"))
			if lit: g.draw_rect(Rect2(stud,Vector2(3,2)),Color.WHITE)
	# The lit wick physically shortens as the fuse expires.
	var base=p+Vector2(-1,-4)*s
	var spark=base+Vector2(roundf(4*left),-1-roundf(3*left))*s
	g.draw_line(base,spark,Color(g.INK,opacity),s*2)
	g.draw_line(base,spark,Color(g.GOLD,opacity),s)
	var pulse=1 if g.subtle else int(g.elapsed*13)%2
	g.diamond(spark,(2+pulse)*s,Color(Color("ff7237"),opacity))
	g.diamond(spark,1.45*s,Color(Color.WHITE,opacity))

func _wings(g,p,s,spread,opacity):
	for side in [-1,1]:
		_stamp(g,"wing",p+Vector2(side*spread,-spread*0.28),s,opacity,side<0)

func draw(g):
	if g.card_cd<=0 and g.next_card()==g.WIND:
		for shot in g.wind_counter.preview(g):
			# Keep the inner 16 px clear for the red core and gold parry cue.
			var phase=-0.55 if g.subtle else g.elapsed*4
			for side in [0.0,PI]:
				var start=phase+side
				for width in [5,2]:
					var color=g.INK if width==5 else g.MINT
					g.draw_arc(shot.p,20,start,start+1.42,6,color,width)
					var tip=Vector2.from_angle(start+1.42)
					g.draw_line(shot.p+tip*20,shot.p+tip.rotated(-0.28)*25,color,width)
	if g.dash_primed:
		var flap=0.0 if g.subtle else 3*sin(g.elapsed*9)
		_wings(g,g.hero+Vector2(0,12+flap),2,28,0.92)
	if g.thread_anchor!=null:
		_stamp(g,"spool",g.thread_anchor,2)
	for e in g.enemies:
		if e.hp>0 and e.mark>0:
			_charge(g,e.p+Vector2(0,-e.r-27),2,clampf(e.mark/g.fuse.duration,0,1),1.0,e.get("fuse_hits",0))

func _tornado(g,center,t,opacity):
	# Broken, stepped ribbons widen towards the crown. Alternating brightness
	# puts the back of the spiral behind its front without filling the cone.
	var lift=sin(t*PI*0.85)
	var count=4 if g.subtle else 7
	for i in count:
		var h=float(i)/(count-1)
		var radius=(10+49*h*h)*(0.6+0.4*lift)
		var origin=center+Vector2(sin(h*4+t*8)*9*h,8-h*(53+25*lift))
		for j in 22:
			var a=j*TAU/22+t*12-h*4
			var depth=sin(a)
			if depth<0 and (g.subtle or j%3==0): continue
			var offset=Vector2(cos(a)*radius,depth*radius*0.24-j*0.35)
			var p=((origin+offset)/2).round()*2
			var col=Color("3187bd") if depth<0 else Color("62eee6")
			if j%11<3 and depth>=0: col=Color("dcfff6")
			var w=4+roundf(absf(depth)*radius*0.22)*2
			g.draw_rect(Rect2(p.x-w/2,p.y,w,4),Color(col,opacity*(0.40 if depth<0 else 0.88)))

func _hourglass(g,p,t,opacity):
	_stamp(g,"glass",p,3,opacity)
	var gold=Color(g.GOLD,opacity)
	for i in 3:
		var w=3+6*i
		if t*3<=2-i: g.draw_rect(Rect2(p.x-w*0.5,p.y-6-3*i,w,3),gold)
		if t*3>=3-i: g.draw_rect(Rect2(p.x-w*0.5,p.y+4+3*i,w,3),gold)
	g.draw_rect(Rect2(p.x-1,p.y+int(t*24)%10,3,3),gold)

func draw_fx(g,f):
	var t=clampf(1-f.t/f.life,0,1)
	var opacity=minf(1.0,(1-t)*5)
	var card=int(f.r)
	var mask=int(f.text) if not f.text.is_empty() else g.current()
	var p=f.p
	var peak=sin(t*PI)
	if card==g.WIND:
		_tornado(g,f.to,t,opacity)
	elif card==g.THROW or card==g.FUSE:
		var travel=minf(1,t*1.18)
		var at=p.lerp(f.to,travel)+Vector2.UP*sin(travel*PI)*64
		if not g.subtle:
			for i in range(1,5):
				var u=maxf(0,travel-i*0.055)
				var tail=p.lerp(f.to,u)+Vector2.UP*sin(u*PI)*64
				g.diamond(tail,9-i,Color(g.GOLD,opacity*(1-i*0.19)))
		if card==g.THROW:
			_stamp(g,"mask",at,3,opacity)
		else:
			_charge(g,at,3,1,opacity)
	elif card==g.ECHO:
		if not g.subtle:
			for i in range(1,4):
				var pos=p+Vector2.from_angle(f.a)*i*21*(1-t)
				g.sprite(g.players[mask],pos,2,Color(f.c,opacity*0.44),cos(f.a)<0)
		_hourglass(g,p+Vector2(0,-42),t,opacity)
	elif card==g.SHADE:
		for side in [-1,1]:
			var pos=p+Vector2(side*peak*54,-peak*8)
			g.sprite(g.players[mask],pos,2,Color(f.c,opacity*0.85),side<0)
			if not g.subtle:
				for i in 3:
					g.draw_line(pos+Vector2(0,i*6),pos-Vector2(side*peak*(34-i*7),-i*6),Color(f.c,opacity*0.5),3)
	elif card==g.BAIT:
		var split=clampf((t-0.2)*1.25,0,1)
		for side in [-1,1]:
			var pos=p+Vector2(side*(9+split*39),split*29-peak*23)
			_stamp(g,"shell",pos,3,opacity,side>0)
			if not g.subtle:
				for i in range(1,5):
					g.diamond(pos+Vector2(side*i*6*split,-peak*i*8),5-i,Color(g.GOLD,opacity))
	elif card==g.PURSUIT:
		_wings(g,p+Vector2(0,16-peak*25),3,18+peak*36,opacity)
	elif card==g.SILK:
		var at=p+Vector2(sin(TAU*t)*53,-peak*41)
		g.draw_line(p,at,Color(f.c,opacity),3)
		if not g.subtle:
			g.draw_line(at,p+Vector2(-35*peak,0),Color(Color("ffd0eb"),opacity),2)
		_stamp(g,"shuttle",at,2,opacity,t>0.5)
