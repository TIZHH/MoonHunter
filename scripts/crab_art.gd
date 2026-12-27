extends RefCounted

# Both life stages share the coral claws and amber eyes.
const PALETTE={
	"#":"080f26", "b":"204075", "s":"356ca5", "t":"45b5cc", "c":"86f4ff",
	"w":"f0fffc", "d":"85254a", "r":"e44950", "o":"ff8849", "y":"ffe084"
}
const SHELL=[
	".........w...........",
	"........wc.....w.....",
	".....c..wct...wc.....",
	"....wc.wccttwwct.....",
	"....wcwccccccctt.w...",
	"...#wwccttttttcwwc...",
	"..#wccttsssssttct#...",
	"..#wctsscccccsttct#..",
	".#wctsccwwwwccsstc#..",
	".#cctscwttttwccstct#.",
	".#cctscwtssttwcstct#.",
	".#ctsscwtccssccsttt#.",
	".#tstsscwcccccbstts#.",
	"..#tsbssccccssbtts#..",
	"..#sstbbssssbbttss#..",
	"...#bsttttttttssb#...",
	"..#rr#bbsssssbb#rr#..",
	".#dro##y#####y##ord#.",
	".#rd###r#####r###dr#.",
	"..##..###...###..##.."
]
const HALF_CRAB=[
	"..o......c",".oor...#cc","#orr..#ctb","#rr.r.#stb",
	"#rdrr#bsss",".#dd#orrro","..##rr###r",".ror#oy#yo",
	"#dd#ro###o","..#drroooo",".rdd#drroo","#d#..#dddd",
	"...#rr####","..#r#...#r"
]
const SHIELD=[
	"....c....","..ccwcc..","ccwwwwwcc","cctttttcc","ccttttwcc",
	"cctctwtcc",".ctwwttc.",".cctttcc.","..cctcc..","...ccc...","....c...."
]
var stamps={}

func _stamp(key):
	if not stamps.has(key):
		var rows=SHELL if key=="shell" else SHIELD
		if key=="crab":
			rows=[]
			for row in HALF_CRAB: rows.append(row+row.reverse())
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var symbol=rows[y][x]
				if symbol!=".": img.set_pixel(x,y,Color(PALETTE[symbol]))
		stamps[key]=ImageTexture.create_from_image(img)
	return stamps[key]

func _refuge(g,r,landing):
	if not r.has_area(): return
	var a=r.position
	var b=r.end
	var mint=Color("65ffbc")
	# Mask the tide arrows inside the usable shelter, preserving the exact bounds.
	g.draw_rect(r,Color("062b30f5"))
	g.draw_rect(r,g.INK,false,6)
	g.draw_rect(r,mint,false,3)
	for x in [a.x,b.x]:
		for y in [a.y,b.y]:
			var p=Vector2(x,y)
			var dx=1 if x==a.x else -1
			var dy=1 if y==a.y else -1
			var tip=p+Vector2(5*dx,5*dy)
			g.draw_line(tip,tip+Vector2(12*dx,0),mint,3)
			g.draw_line(tip,tip+Vector2(0,12*dy),mint,3)
	var middle=r.get_center()
	if r.size.x<45: return
	# Keep the sign clear of both the player and the wind landing preview.
	var room=-1.0
	for share in [0.5,0.21,0.79]:
		var point=Vector2(a.x+r.size.x*share,middle.y)
		if minf(point.x-a.x,b.x-point.x)<21: continue
		var gap=point.distance_to(g.hero)
		if landing!=null: gap=minf(gap,point.distance_to(landing))
		if gap>room:
			middle=point
			room=gap
	if room<44: return
	if landing!=null and r.size.x>=160:
		# A wind preview frequently crosses the middle of the refuge.
		var at=middle+Vector2(0,30 if landing.y<=middle.y else -30)
		if at.distance_to(g.hero)<48: return
		g.sprite(_stamp("shield"),at-Vector2(22,0),2)
		g.mid("避潮",at.x+10,at.y+6,16,mint,true)
		return
	g.sprite(_stamp("shield"),middle-Vector2(0,11),2)
	if r.size.x>=64: g.mid("避潮",middle.x,middle.y+23,17,mint,true)

func _label(g,p,msg,tint,gap=47):
	var w=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+18
	var top=Vector2(clampf(p.x,w/2+10,1270-w/2),p.y-gap)
	var bottom=Vector2(top.x,p.y+gap)
	var at=top
	if top.y<133 or (top.distance_to(g.hero)<52 and bottom.y<624): at=bottom
	if at.distance_to(g.hero)<42: return
	g.draw_rect(Rect2(at-Vector2(w/2,12),Vector2(w,24)),Color("081223f1"))
	g.mid(msg,at.x,at.y+6,15,tint,true)

func _wind(g,c,goal):
	var d=c.p.direction_to(goal)
	if c.p.distance_to(goal)>55:
		g.draw_dashed_line(c.p+d*30,goal,g.INK,6,8)
		g.draw_dashed_line(c.p+d*30,goal,g.MINT,3,8)
		g.sprite(_stamp("shell"),goal,3,Color(g.MINT,0.40))
		for s in [-1,1]:
			g.draw_line(goal,goal-d.rotated(s*0.62)*15,g.MINT,4)

func _blast(g,c):
	for i in 24:
		var start=i*TAU/24
		g.draw_arc(c.p,c.blast_radius,start,start+0.16,3,Color(g.GOLD,0.76),2)
	for i in 4:
		var dir=Vector2.from_angle(i*PI/2+PI/4)
		g.diamond(c.p+dir*(c.radius+12),5,g.GOLD)

func shelter(g):
	var c=g.crab
	if not c.shelled: return
	var pull=c.can_pull(g)
	var shatter=c.ready(g)
	var landing=c.wind_destination(g) if pull else null
	_refuge(g,c.safe,landing)
	if pull: _wind(g,c,landing)
	elif shatter: _blast(g,c)
	g.draw_circle(c.p+Vector2(0,13),c.radius,Color("061326b8"))
	g.sprite(_stamp("shell"),c.p,3)
	if not g.subtle:
		var shine=sin(g.elapsed*7)
		for side in [-1,1]:
			var at=c.p+Vector2(side*19,-13+side*7)
			g.diamond(at,3+side*shine*1.5,g.WHITE)
	var msg="冰壳"
	var tint=g.HUES[g.CROW]
	if not g.stage.warning:
		msg="退潮后冲撞"
		tint=g.GOLD
	elif pull:
		msg="E 移壳"
		tint=g.MINT
	elif shatter:
		msg="E 碎壳 · 撤去掩护"
		tint=g.GOLD
	elif g.card_cd<=0:
		if g.next_card()==g.WIND: msg="靠近移壳"
		elif c.can_break(g.current(),g.next_card()): msg="靠近碎壳"
	_label(g,c.p,msg,tint,c.safe.size.y/2+17)

func monster(g,e,p,tint):
	var braced=e.crab_phase=="warn"
	var running=e.crab_phase=="rush"
	var stride=0.0 if g.subtle or e.ice>0 else sin(g.elapsed*19)
	var at=p+Vector2.DOWN*4 if braced else p
	if running: at+=e.dir*3
	for side in [-1,1]:
		for i in 2:
			var knee=at+Vector2(side*(21-i*6),6+i*4)
			var foot=knee+Vector2(side*(7+roundf(stride*3)),7)
			g.draw_line(knee,foot,g.INK,6)
			g.draw_line(knee,foot,Color("ee6246")*tint,3)
	g.sprite(_stamp("crab"),at,3,tint)
	if braced: g.diamond(at-Vector2(0,7),4,g.GOLD)

func warning(g,e):
	if e.crab_phase not in ["warn","rush"] or e.crab_hit: return
	var braced=e.crab_phase=="warn"
	var start=e.launch if braced else e.p
	var color=g.RED if braced and e.crab_progress<0.75 else Color("ff9676")
	var marker=g.MINT if e.lured else g.GOLD
	var width=g.crab.width
	var delta=e.dir.orthogonal()*width
	var shade=Color(g.RED,0.17 if braced else 0.26)
	# Only the part of the dash the crab still has ahead of it is dangerous.
	g.draw_line(start,e.lock,shade,width*2)
	for side in [-1,1]:
		var a=start+delta*side
		var b=e.lock+delta*side
		var center=e.lock if side==1 else start
		var angle=e.dir.angle()-side*PI/2
		g.draw_line(a,b,g.INK,6)
		g.draw_line(a,b,color,3)
		var cap=PackedVector2Array([center])
		for j in 13: cap.append(center+Vector2.from_angle(angle+j*PI/12)*width)
		g.draw_colored_polygon(cap,shade)
		g.draw_arc(center,width,angle,angle+PI,12,g.INK,6)
		g.draw_arc(center,width,angle,angle+PI,12,color,3)
	if start.distance_to(e.lock)>40:
		g.draw_dashed_line(start,e.lock,Color(marker,0.6),2,7)
		for i in 3:
			var step=(i+0.8)/3.0
			var tip=start.lerp(e.lock,step)
			for side in [-1,1]:
				g.draw_line(tip,tip-e.dir.rotated(side*0.63)*17,color if braced and e.crab_progress<step else marker,4)
	# The caster remains legible on top of its own red lane.
	var tint=Color(5,5,5) if e.hurt>0 else Color.WHITE
	monster(g,e,e.p+Vector2(0,2*sin(g.elapsed*7+e.phase)),tint)
	if braced:
		var p=e.p-Vector2(0,21) if e.mark>0 else e.p
		_label(g,p,"假身引蟹" if e.lured else "寄居蟹",marker)
