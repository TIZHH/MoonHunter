extends RefCounted

# The chamber, muzzle and ejected shell use the same state as the next shot.
# No separate animation timer owns a charge or a stationary casing.
const INK=Color("080e22")
const SNOW=Color("fff7e4")
const BRASS=Color("ffb34d")
const EMBER=Color("ff6b33")
const HEAT=Color("ffa4b8")
const HOT=Color("f14961")
const JADE=Color("6bfff2")
const TEAL=Color("179da6")
const STEEL=Color("9fe8ff")
const SHELL=[
	"....####",
	"...#ieeq#",
	"..#iqqe#",
	".#iqeeq#",
	"#wqeeq#",
	"#gyqe#",
	".#gyy#",
	"..###"
]
var _shell

func attachment(g,gun,tip,axis,n,px,tint):
	var w=gun.profile
	if w.breach:
		# A flared brass brake, lit only while the opener is ready.
		var lit=gun.breach_ready()
		for side in [-1,1]:
			var start=tip-axis*4*px+n*side*2*px
			var end=tip+n*side*5*px
			g.draw_line(start.round(),end.round(),INK*tint,4*px)
			g.draw_line(start.round(),end.round(),(BRASS if lit else EMBER)*tint,2*px)
			if lit: g.diamond(end.round(),px+1,SNOW*tint)
	elif w.focus:
		# Three vent slots change from red to white as the barrel heats.
		for i in 3:
			var vent=(tip-axis*(7-3*i)*px+n*2*px).round()
			var edge=(vent+n*px*(i+1)).round()
			g.draw_line(vent,edge,INK*tint,3*px)
			g.draw_line(vent,edge,(SNOW if i<=gun.focus_level else HOT)*tint,px)
		if gun.focus_level>0:
			g.draw_line((tip-axis*px*8).round(),tip.round(),(HEAT if gun.focus_level==1 else SNOW)*tint,px)
	elif w.crossfire:
		var collar=tip-axis*6*px
		for side in [-1,1]:
			var edge=(axis+n*side)*px*2
			g.draw_line((collar-edge).round(),(collar+edge).round(),INK*tint,3*px)
			g.draw_line((collar-edge).round(),(collar+edge).round(),JADE*tint,px)
		g.diamond(collar.round(),px,SNOW*tint)

func casing(art,g,p,preview=false):
	if _shell==null: _shell=art._texture(SHELL)
	# The interrupted halo stays visible around the hunter even if the
	# player hasn't moved since emptying the magazine.
	var r=14 if preview else 23
	for i in 4:
		var a=PI*i*0.5
		g.draw_arc(p,r,a-0.44,a+0.44,6,INK,5)
		g.draw_arc(p,r,a-0.44,a+0.44,6,JADE,2)
	g.sprite(_shell,p,2)

func sprint(g,p,away,phase):
	for i in 3:
		var a=(p+away.orthogonal()*(i-1)*6+away*(9+phase*8)).round()
		var b=(a+away*(20 if i==1 else 11)).round()
		g.draw_line(a,b,Color(STEEL,0.62),3)
		g.draw_rect(Rect2(a-Vector2.ONE*2,Vector2.ONE*4),SNOW)

# Each direction has a distinct silhouette, including in reduced effects:
# tapered broad point, needle with a narrow white spine, or a hollow dart.
func tracer(g,b,p,r,flight):
	var dir=b.dir
	var n=dir.orthogonal()
	var hue=JADE if b.echo else (HEAT if b.focused else BRASS)
	var core=b.core or b.cannon
	var length=minf(flight,58 if core else (27 if b.echo else 15))
	var tail=(p-dir*length).round()
	var width=clampf(r*0.68,2,7)
	g.draw_line(tail,p,Color(hue,0.7),width*(2 if core else 1))
	if core:
		g.draw_line(tail,p,SNOW,width)
		if b.breach:
			for side in [-1,1]:
				var fin=(p-dir*(r+3)+n*side*(r+3)).round()
				g.draw_line(p+dir*r,fin,EMBER,width+2)
				g.draw_line(p+dir*r,fin,BRASS,width)
		elif b.focused:
			g.draw_line(p-dir*r,p+dir*(r+6),SNOW,width+1)
	elif b.echo:
		for side in [-1,1]:
			g.draw_line(p,(p-dir*7+n*side*4).round(),JADE,2)
	if b.explosive: g.diamond(p,r+2,EMBER)
	g.diamond(p,r+1,hue)
	g.diamond(p,maxf(1,r*0.65),TEAL if b.echo else SNOW)

func effect(art,g,kind,p,axis,t,scale_px=1.0):
	var alpha=1.0-t
	var m=g.firearm.rules.mods
	match kind:
		"breach":
			# Two outward-moving jaws leave a clear gap down the middle.
			var reach=m.breach.reach*scale_px
			var half=deg_to_rad(m.breach.angle)*0.5
			var radius=reach*(1.0-pow(alpha,4))
			var angle=axis.angle()
			for side in [-1,1]:
				var edge=angle+side*half
				var inner=angle+side*half*(0.06+t*0.70)
				g.draw_arc(p,radius,minf(inner,edge),maxf(inner,edge),8,Color(BRASS,alpha),4)
				var ray=Vector2.from_angle(angle+side*half*(0.14+0.8*t))
				var tip=p+ray*radius*0.78
				for j in [-1,1]:
					var back=(tip+ray*j*9+ray.orthogonal()*side*9).round()
					g.draw_line(back,tip.round(),Color(EMBER,alpha),6)
					g.draw_line(back,tip.round(),Color(SNOW,alpha),2)
		"focus":
			for side in [-1,1]:
				var normal=axis.orthogonal()*side
				var start=p+axis*27+normal*(16*alpha+4)
				var tip=p+axis*(42+t*47)+normal*4
				g.draw_line(start.round(),tip.round(),Color(HEAT,alpha),3)
				g.diamond(tip.round(),3,Color(SNOW,alpha))
		"crossfire","detonate":
			# Only the tabletop freezes a spent casing to explain where the
			# fan came from. Live shells disappear as soon as E loses them.
			if kind=="crossfire" and scale_px<1.0: casing(art,g,p,true)
			var size=24 if kind=="crossfire" else m.crossfire.radius
			var radius=size*(1.0-pow(alpha,4))
			for i in 6:
				var angle=i*TAU/6.0
				g.draw_arc(p,radius,angle,angle+0.68,6,Color(JADE,alpha),3)
				if not g.subtle:
					g.diamond((p+Vector2.from_angle(angle)*radius).round(),3,Color(SNOW,alpha))
		"sunder":
			# Two silver plate halves snap apart around a bright crack.
			for side in [-1,1]:
				var inner=p+Vector2(side*(3+12*t),-8)
				var corner=inner+Vector2(side*9,1)
				var edge=corner+Vector2(-side*2,12)
				var tip=inner+Vector2(0,17)
				var plate=PackedVector2Array([inner,corner,edge,tip])
				g.draw_polyline(plate,Color(INK,alpha),7)
				g.draw_polyline(plate,Color(STEEL,alpha),3)
			g.draw_line(p+Vector2(4,-13),p-Vector2(4,-13),Color(SNOW,alpha),4)
