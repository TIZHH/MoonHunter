extends RefCounted

# One upper limb per model. Reflect it around the stock before baking the
# rotated sprites. All four crossbows use the hunter's shared pixel palette.
const TRACK_LIMB=[
	".............#y#",
	"............#wy#",
	"...........#ygg#",
	"..........#ygla#",
	".......#.#ygl##",
	"......#g#ygl#..#y#",
	"......#ywyga##gyg#",
	"......#lgiggggla#"
]
const TRACK_STOCK=[
	"....###dlgyl########",
	"...#iyyygyywgggggyg#",
	"###gyllgygiiiiiiiiyw#",
	"#gyyaaayggbggbggbgl#",
	"#la#..#lywglaaaaa##",
	"##....#lgiggggla#"
]
const STAR_LIMB=[
	"...........#i#",
	"...........#ih#",
	"..........#qhd#",
	"..........#ihb#",
	".......#.#iqe#",
	"......#q##hdb#..#h#",
	"......#ih#hb#.#iqd#",
	".......#ihdb##ihd#"
]
const STAR_STOCK=[
	".....###bqhbhqed#",
	"...#ihddhiiqdb#####",
	"###hdhhqiwwiqihhqiqi#",
	"#chhdbbqiiqdbdhhdhb#",
	"#bb#..#bhqhbhqed###",
	"##.....#ihdb##ihd#"
]
const MOON_LIMB=[
	".............#ii#",
	"...........#iih#",
	"..........#ihd#",
	".........#ihd#",
	"........#iwk#",
	".......#iiu#..w",
	".......#iuk#",
	"......#iih#...#i#"
]
const MOON_STOCK=[
	".....##iuh#..#ih#",
	"...#iihiiuh##ih#####",
	"###duuiiywiyiiiuiiwi#",
	"#hucbb#ihgiuuuhhhhk#",
	"#bb#..#iuh#..#ih###",
	"##....#iih#...#i#"
]

const INK=Color("080e22")
const SNOW=Color("f3faff")
const STEEL=Color("9fe8ff")
const GOLD=Color("ffce54")
const AZURE=Color("63dfff")
const SILVER=Color("dbcaff")
const INDIGO=Color("8f80fb")
const BLUE=Color("2785ed")
const COPPER=Color("ff9151")
const JADE=Color("70ffab")
const ICE=Color("54f6ed")
const IRIS=Color("ca91ff")
const CURVE=[0,0.25,1,2]
const DENSE_FLIGHT=72
var _bows={}

func hue(w):
	if w.pin: return COPPER
	if w.relay: return JADE
	if w.crescent: return ICE
	if w.lance: return IRIS
	if w.volley: return GOLD
	if w.star: return AZURE
	if w.moon: return SILVER
	return STEEL

func _frames(art,w):
	var key=1 if w.volley else (2 if w.star else (3 if w.moon else 0))
	if not _bows.has(key):
		if key==0:
			_bows[key]=art._orient(art.XB,16)
		else:
			var limb=[[],TRACK_LIMB,STAR_LIMB,MOON_LIMB][key]
			var stock=[[],TRACK_STOCK,STAR_STOCK,MOON_STOCK][key]
			var rows=limb+stock
			for i in range(limb.size()-2,-1,-1): rows.append(limb[i])
			# A 22 x 22 padded source shares the 26 x 26 atlas's half-pixel
			# centre. This preserves both limb tips at cardinal directions.
			_bows[key]=art._orient(rows,22,22)
	return _bows[key]

func preview(art,g,w,center):
	var tex=_frames(art,w)[0]
	if w.dual:
		g.sprite(tex,center+Vector2(-20,-13),1)
		center+=Vector2(5,3)
	g.sprite(tex,center,2)
	_inlay(g,w,center,Vector2.RIGHT)

func _inlay(g,w,p,axis):
	if not (w.pin or w.relay or w.crescent or w.lance): return
	var color=hue(w)
	var n=axis.orthogonal()
	for side in [-1,1]:
		var end=(p+axis*7+n*side*16).round()
		g.diamond(end,5,INK)
		g.diamond(end,4,color)
		g.diamond(end,2,SNOW)

func bow(art,g,w,center,angle,tint,recoil):
	var tex=_frames(art,w)[angle]
	var axis=Vector2.from_angle(TAU*angle/art.DIRECTIONS)
	var n=axis.orthogonal()
	var rapid=g.firearm.rapid_left>0
	var color=hue(w)
	var evolved=w.volley or w.star or w.moon
	var tip=center+axis*(20 if evolved else 17)
	if w.dual:
		# Keep the floating second stock across the hunter from the first
		# and on the same side of the firing axis as the parallel bolt.
		var mini_bow=(g.hero-axis*(30+3*recoil)+n*14).round()
		g.sprite(tex,mini_bow,1,tint)
		if recoil>0.4:
			g.diamond((mini_bow+axis*11).round(),4*recoil,color)
	if not g.subtle:
		# The trigger slides back and pulls the string taut between shots.
		var pull=center+axis*(-11+recoil*12)
		var height=20 if evolved else 14
		for side in [-1,1]:
			var limb=(center+axis*(3 if w.star else 7)+n*height*side).round()
			g.draw_line(limb,pull.round(),Color(color,0.91 if rapid else 0.49)*tint,2)
			if rapid: g.diamond(limb,4,SNOW*tint)
	g.sprite(tex,center,2,tint)
	_inlay(g,w,center,axis)
	if w.volley:
		var block=(center-axis*(5+recoil*6)).round()
		g.draw_line(block-n*3,block+n*3,INK*tint,6)
		g.draw_line(block-n*2,block+n*2,GOLD*tint,3)
	if recoil>0.3:
		g.diamond(tip.round(),(8 if rapid else 6)*recoil,color*tint)
		g.diamond(tip.round(),4*recoil,SNOW*tint)

# A short, pixel-stepped crescent. Its tips point back along the actual
# return velocity, so a large change of direction stays easy to follow.
func _crescent(g,p,dir,r,subtle):
	var n=dir.orthogonal()
	var size=maxf(2,roundf(r*0.48))
	var point=p+dir*size
	if subtle:
		for side in [-1,1]:
			g.draw_line(point,(p+n*side*size*3-dir*size).round(),SILVER,size)
		return
	for side in [-1,1]:
		g.draw_line(p+n*side*r,p-dir*r*3+n*side*r*1.4,Color(INDIGO,0.60),size)
	for i in range(-3,4):
		var delta=abs(i)
		var at=(point+n*i*size-dir*size*CURVE[delta]).round()
		var block=Rect2(at-Vector2.ONE*size*0.5,Vector2.ONE*(size+1))
		g.draw_rect(Rect2(block.position-dir*size,block.size),INDIGO)
		g.draw_rect(block,SNOW if delta<3 else SILVER)

# Build the notches from the same hit counter as the damage rule. Place
# them underneath the target, clear of both its life bar and the horns.
func focus(g,weapon,pos,r):
	var hits=weapon.rules.mods.pin
	var total=int(hits.rapid_hits if weapon.rapid_left>0 else hits.hits)
	for sign_x in [-1,1]:
		var edge=pos+Vector2(sign_x*(r+4),0)
		for dy in [-1,1]:
			var end=edge+Vector2(sign_x*5,dy*5)
			g.draw_line(edge,end,INK,5)
			g.draw_line(edge,end,GOLD,3)
	for i in total:
		var at=(pos+Vector2((i-(total-1)*0.5)*9,r+6)).round()
		g.diamond(at,6,INK)
		g.diamond(at,4,GOLD if weapon.pin_count>i else Color("675156"))
		if weapon.pin_count>i: g.diamond(at,2,SNOW)

# The tabletop and battlefield use the same small impact silhouettes.
func branch_hit(g,kind,p,t):
	var alpha=1-t
	var span=0.6 if g.subtle else 1.0
	match kind:
		"pin":
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				for side in [-1,1]:
					var ray=axis*side*span
					var tip=p+ray*(21+t*16)
					g.draw_line(p+ray*5,tip,Color(INK,alpha),8)
					g.draw_line(p+ray*7,tip,Color(COPPER,alpha),5)
					g.draw_line(p+ray*5,tip,Color(SNOW,alpha),2)
					if not g.subtle: g.diamond(tip.round(),4,Color(GOLD,alpha))
			g.diamond(p,12*alpha,GOLD)
			g.diamond(p,7*alpha,SNOW)
		"relay":
			for i in 4:
				var ray=Vector2.from_angle(i*PI*0.5+PI*0.25)
				g.diamond((p+ray*(7+t*13)*span).round(),4,Color(JADE,alpha))
		"crescent","lance":
			var color=ICE if kind=="crescent" else IRIS
			var radius=(7+13*t)*span
			for side in [-1,1]:
				var a=side*PI*0.5
				g.draw_arc(p,radius,a-0.87,a+0.87,6,Color(color,alpha),3)
				g.diamond((p+Vector2(0,radius*side)).round(),3,Color(SNOW,alpha))

func _blade(g,p,dir,r,subtle):
	var n=dir.orthogonal()
	var unit=maxf(2,roundf(r/5.0))
	for side in [-1,1]:
		for i in 5:
			var a=p+n*side*i*unit+dir*(1-roundf(i*i*0.18))*unit
			var b=p+n*side*(i+1)*unit+dir*(1-roundf((i+1)*(i+1)*0.18))*unit
			g.draw_line(a,b,INK,unit+4)
	for i in range(-5,6):
		var bend=roundf(i*i*0.18)
		var point=(p+n*i*unit+dir*(1-bend)*unit).round()
		var size=Vector2.ONE*(unit+1)
		g.draw_rect(Rect2(point-size*0.5-dir*unit,size),ICE)
		g.draw_rect(Rect2(point-size*0.5,size),SNOW)
		if not subtle and absi(i) in [0,3]:
			g.draw_line(point-dir*unit*2,point-dir*unit*5,Color(ICE,0.5),3)

func _spear(g,p,dir,r,span,subtle):
	var n=dir.orthogonal()
	var tip=p+dir*r
	var tail=p-dir*minf(60,span)
	g.draw_line(tip,tail,INK,9)
	g.draw_line(tip,tail,IRIS,6)
	g.draw_line(tip,tail,SNOW,2)
	for side in [-1,1]:
		var fin=p+side*n*r-dir*r
		g.draw_line(tip,fin,INK,8)
		g.draw_line(tip,fin,GOLD,4)
		g.draw_line(fin,p-dir*r*0.5,SNOW,2)
		if not subtle: g.draw_line(fin,tail+n*side*r,Color(IRIS,0.58),3)
	g.diamond(p,r*0.48,SNOW)

func arrow(g,b,p,r,span,preview=false):
	var dir=b.dir
	var color=hue(b)
	var subtle=g.subtle or (not preview and g.firearm.bullets.size()>DENSE_FLIGHT)
	if b.crescent and b.returning:
		_blade(g,p,dir,13 if preview else minf(34,b.r),subtle)
		return
	if b.lance and b.charged:
		_spear(g,p,dir,maxf(6,r),span,subtle)
		return
	var feather=b.feather and not b.fragment
	var heavy=b.heavy
	var length=10 if b.fragment else (24 if heavy else 16)
	var speed=clampf(b.speed/600.0,0.7,2.5)
	var fade=minf(span,(length+(18 if feather else 4))*speed)
	if not subtle:
		var trail=color
		if b.relay and b.hops>0:
			fade=minf(span,160)
			if not preview and span<100:
				g.draw_line(b.prev_pivot,b.pivot,Color(JADE,0.53*(1-span/100)),3)
		elif b.star and b.pivot!=b.origin:
			fade=minf(span,160)
			trail=BLUE
			# Hold one previous segment so quick ricochets read as a zigzag.
			# The card handles the transform and draws its own connections.
			if not preview and b.prev_pivot!=b.origin and span<110:
				g.draw_line(b.prev_pivot,b.pivot,Color(AZURE,0.47*(1-span/110)),2)
		elif b.returning:
			trail=INDIGO
			fade=minf(span,58)
			for side in [-1,1]:
				var edge=p+dir.orthogonal()*side*minf(9,r*1.8)
				g.draw_line(edge,edge-dir*fade*0.7,Color(SILVER,0.6),2)
		elif b.volley and not (b.pin or b.relay):
			trail=Color("ff9d32")
		g.draw_line((p-dir*fade).round(),p,Color(trail,0.48),maxf(3,r*0.88))
	if b.returning:
		_crescent(g,p,dir,r,subtle)
		return
	var n=dir.orthogonal()
	var tail=(p-dir*minf(span,length)).round()
	g.draw_line(tail,p,color,maxf(2,r*0.78))
	if not subtle: g.draw_line(tail,p,SNOW,2)
	if feather and not subtle:
		for side in [-1,1]:
			var vane=(tail-dir*6+n*4*side).round()
			g.draw_line(tail,vane,color,3)
	if b.relay:
		for side in [-1,1]:
			g.draw_line(p,p-dir*10+side*n*6,JADE,4)
		g.diamond(p,3,SNOW)
	elif b.pin:
		g.diamond(p,r+2,COPPER)
		g.diamond(p,r,SNOW)
		g.draw_line(tail-n*5,tail+n*5,COPPER,4)
	elif b.star:
		g.diamond(p,r+1,BLUE)
		for axis in [dir,n]: g.draw_line(p-axis*(r+2),p+axis*(r+2),color,2)
		g.diamond(p,r*0.70,SNOW)
	elif b.moon:
		g.diamond(p,r+1,color if b.lance or b.crescent else INDIGO)
		g.diamond(p,r,SNOW)
		g.diamond((p-dir*r).round(),r*0.55,SILVER)
	else:
		if heavy: g.diamond(p,r+2,INK)
		g.diamond(p,r+1,color)
		g.diamond((p+dir).round(),maxf(1,r-1),SNOW)
		if b.volley: g.draw_line(tail-n*2,tail+n*2,GOLD,3)
