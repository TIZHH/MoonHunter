extends RefCounted

# Shared stamps and a small pixel font, independent of the player's system fonts.
const DIGITS=[
	[14,27,27,27,27,27,14], [4,12,28,12,12,12,30],
	[30, 3, 3,14,24,24,31], [30, 3, 3,14, 3, 3,30],
	[ 6,14,22,22,31, 6, 6], [31,24,24,30, 3, 3,30],
	[14,24,24,30,27,27,14], [31, 3, 6, 6,12,12,12],
	[14,27,27,14,27,27,14], [14,27,27,15, 3, 3,14],
	[ 0,17,10, 4,10,17, 0] # multiplication sign
]
const STAR=[
	".......a.......",
	".......a.....y.",
	"..y....w....y..",
	"...y..awa..y...",
	"....y.awawy....",
	".....wwwww.....",
	"...ywwwwwwwy...",
	"yaawwwwwwwwwaay",
	"...ywwwwwwwy...",
	".....wwwww.....",
	"....ywawaya....",
	"...y..awa..y...",
	"..y....w....y..",
	".y.....a.......",
	".......a......."
]
const FIRE=[
	"......a....",
	".....aa....",
	".....ay....",
	"..r.aayr...",
	"..a.ayyarr.",
	".raayyya.a.",
	".aayywyyaa.",
	".ayywwwyya.",
	".raywwwyaar",
	"..rayyyyar.",
	"...raaar..."
]
# Ice leaves on the left, a single flame with a pale heart on the right.
const EMBER_BLOOM=[
	"........b....",
	".......byb...",
	"...b...byyb..",
	"..bwbb.byyrb.",
	"..bwab.bwyrb.",
	"b.bwaabwwyrbb",
	"babwaawwwyyyb",
	"bwaawaawwyyyb",
	".baaaaawyyyrb",
	".bdaaaayyyrb.",
	"..bddaarrrb..",
	"...bbbbbbb..."
]
const FLASH=[
	".....aa..",
	"....awa..",
	"...awwa..",
	"..awwa...",
	".awwwaaa.",
	"aawwwwwa.",
	"...awwa..",
	"..awwa...",
	".awa.....",
	".aa......"
]
# The same ice core sits between open wings or a pair of closing fangs.
const FROST_WINGS=[
	"...........",
	"bb...b...bb",
	"bab.bab.bab",
	"baabawabaab",
	".bwbwaabwb.",
	"..bbaadbb..",
	"....bab....",
	".....b.....",
	"..........."
]
const FROST_FANGS=[
	".b.......b.",
	"byb..b..byb",
	"byybbabbyyb",
	"bybbawabbyb",
	"bybbwaabbyb",
	".bybaadbyb.",
	".bybbabbyb.",
	"..bwwbwwb..",
	"...bb.bb..."
]
# A hot pellet in a chipped ice casing, repeated at the point of impact.
const ICE_SHELL=[
	"....b....",
	"...bwb...",
	"..bwaab..",
	".bwaydab.",
	"bwaywyadb",
	".baardab.",
	"..baadb..",
	"...bab...",
	"....b...."
]
const BROKEN_SHIELD=[
	"....bbb.b....",
	"..bbwwb.bbb..",
	"bbwaab.bawabb",
	"bwacb.bacccab",
	"baccbb.bcccab",
	"bacccbb.bccab",
	".bacb.bcccab.",
	".bacb.bccab..",
	"..bab.bcab...",
	"...bb.bab....",
	"......bb....."
]
const GOLD=Color("ffe960")
const AMBER=Color("ff8e2c")
const ORANGE=Color("ff5e23")
const VOLT=Color("bd8cff")
var _labels={}
var _star:Texture2D
var _fire:Texture2D
var _bloom:Texture2D
var _bolt:Texture2D
var _wings:Texture2D
var _fangs:Texture2D
var _shell:Texture2D
var _shield:Texture2D
var _hammer_bolt:Texture2D

func _label(mult:int):
	if _labels.has(mult): return _labels[mult]
	var digits=str(mult)
	var img=Image.create(6*(1+digits.length())+3,10,false,Image.FORMAT_RGBA8)
	# One dark pixel around the silhouette, a warm lower bevel, and a white cap.
	for layer in 3:
		for n in digits.length()+1:
			var glyph=DIGITS[10 if n==0 else int(digits[n-1])]
			for y in 7:
				for x in 5:
					if not (glyph[y] & (16>>x)): continue
					var col=1+n*6+x+int(y<3)
					if layer==0:
						img.fill_rect(Rect2i(col-1,y,3,4),Color("250f29"))
					elif layer==1:
						img.set_pixel(col,y+2,Color("b43e21"))
					else:
						img.set_pixel(col,y+1,Color.WHITE if y<3 else GOLD)
	_labels[mult]=ImageTexture.create_from_image(img)
	return _labels[mult]

func draw(g,f):
	var t=clampf(1.0-f.t/f.life,0.0,1.0)
	var p:Vector2=f.p.round()
	var alpha=clampf((1.0-t)*3.5,0.0,1.0)
	if _star==null:
		_star=g.Pixels.texture(STAR,GOLD)
		_fire=g.Pixels.texture(FIRE,ORANGE)
		_bolt=g.Pixels.texture(FLASH,VOLT)
	match f.k:
		"critical": _critical(g,p,t,alpha,int(f.r))
		"carry_fire": _carry(g,f.to,p,t,alpha)
		"grass_ember": _grass_ember(g,f.to,p,t,alpha)
		"arc_fire": _arc(g,f.to,p,t,alpha)
		"flare": _flare(g,p,t,alpha)
		"chain_label":
			if g.subtle: return
			var x=clampf(p.x,62,1218)
			var y=clampf(p.y+45-9*t,120,610)
			g.draw_rect(Rect2(x-46,y-18,92,26),Color(g.INK,alpha*0.87))
			g.draw_rect(Rect2(x-46,y-13,3,16),Color(f.c,alpha))
			g.mid(f.text,x+2,y+1,17,Color(f.c,alpha),true)

func draw_frost_mark(g,e,armed):
	if _wings==null:
		_wings=g.Pixels.texture(FROST_WINGS,g.HUES[g.CROW])
		_fangs=g.Pixels.texture(FROST_FANGS,g.HUES[g.CROW])
	# Bracket the actual target even when a crowd leaves no room for a stamp.
	var color=g.GOLD if armed else g.HUES[g.CROW]
	for side in [-1,1]:
		for height in [-1,1]:
			var p=(e.p+Vector2(side*(e.r+5),height*10)).round()
			var tip=p-Vector2(side*6,0)
			var foot=p-Vector2(0,height*6)
			g.draw_line(p,tip,g.INK,6)
			g.draw_line(p,foot,g.INK,6)
			g.draw_line(p,tip,color,3)
			g.draw_line(p,foot,color,3)
	var lift=e.r+(51 if e.get("night_elite",false) else 37)
	for direction in [Vector2.UP,Vector2(-0.75,-0.75),Vector2(0.75,-0.75),Vector2.DOWN]:
		var at=(e.p+direction*lift).round()
		if not g.FIELD.has_point(at) or at.distance_squared_to(g.hero)<42*42: continue
		var clear=true
		for other in g.enemies:
			if other.hp>0 and not is_same(other,e) and at.distance_squared_to(other.p)<(other.r+23)**2:
				clear=false
				break
		if clear:
			g.sprite(_fangs if armed else _wings,at,3)
			break

func draw_hammer_target(g,e,dir:Vector2):
	# Keep even vertical pushes beside the sprite, clear of its health and frost.
	var side=1 if dir.x>0 else -1
	var at=e.p+Vector2(side*(e.r+9),dir.y*8)
	g.night.forms.chevron(g,(at+dir*5).round(),dir,7,GOLD)

func _clash_guide(g,c):
	if not g.guide or c.guard==null or c.guard.hp<=0 or c.charger.lured: return
	# Guide the hunter onto the line between both bodies, away from contact.
	var axis=c.charger.p.direction_to(c.guard.p)
	var a=c.charger.p+axis*(c.charger.r+48)
	var b=c.guard.p-axis*(c.guard.r+48)
	if (b-a).dot(axis)<=0: return
	var p=Geometry2D.get_closest_point_to_segment(g.hero,a,b).round()
	if p.distance_to(g.hero)<33:
		p=p.move_toward(a if p.distance_to(a)>p.distance_to(b) else b,46).round()
	var toward=g.hero.direction_to(p)
	if g.hero.distance_to(p)>50:
		g.draw_dashed_line(g.hero+toward*30,p-toward*16,g.MINT,2,7)
		g.night.forms.chevron(g,p-toward*16,toward,6,g.MINT)
	g.diamond(p,14,g.INK)
	g.diamond(p,11,g.MINT)
	g.diamond(p,7,g.INK)
	g.diamond(p,3,g.WHITE)

func draw_clash(g,c):
	var e=c.charger
	if e==null or e.hp<=0: return
	var a=e.p
	var b=c.finish()
	var axis=a.direction_to(b)
	var tracking=c.phase=="track"
	var hue=GOLD if tracking else g.RED
	var width=e.r+g.PLAYER_RADIUS
	var side=axis.orthogonal()*width
	# Keep the danger band clipped at the first body contact. Its end cap
	# includes the hunter's own radius, as in normal charge warnings.
	if axis!=Vector2.ZERO:
		if not tracking:
			g.draw_line(a,b,Color(hue,0.20),2*width)
			for s in [-1,1]:
				g.draw_line(a+s*side,b+s*side,g.INK,6)
				g.draw_line(a+s*side,b+s*side,hue,3)
			g.draw_arc(b,width,axis.angle()-PI/2,axis.angle()+PI/2,20,hue,3)
		if a.distance_to(b)>e.r+4:
			var start=a+axis*(e.r+4)
			g.draw_dashed_line(start,b,g.INK,6,10)
			g.draw_dashed_line(start,b,hue,3,10)
			var count=ceili(start.distance_to(b)/116)
			for i in count:
				var tip=start.lerp(b,(i+0.68)/count)
				if tip.distance_squared_to(g.hero)>30**2:
					g.night.forms.chevron(g,tip,axis,8,hue if tracking else g.WHITE)
	if c.phase!="rush":
		var progress=1-clampf(c.left/(c.rules.track if tracking else c.rules.lock),0,1)
		g.draw_arc(a,width+15,0,TAU,32,g.INK,6)
		if progress>0: g.draw_arc(a,width+15,-PI/2,TAU*progress-PI/2,32,hue,3)
	if c.aligned and c.guard!=null and c.guard.hp>0:
		for i in 4:
			var spoke=Vector2.from_angle(PI/4+i*PI/2)
			g.night.forms.chevron(g,c.guard.p+spoke*(c.guard.r+3),-spoke,9,GOLD)
	elif tracking: _clash_guide(g,c)

func broken_armor(g,c):
	if _shield==null: _shield=g.Pixels.texture(BROKEN_SHIELD,g.MINT)
	for e in [c.charger,c.guard]:
		if e==null or e.hp<=0: continue
		var p=(e.p+Vector2.UP*(e.r+33)).round()
		if p.y<98: p=e.p+Vector2.DOWN*(e.r+29)
		g.sprite(_shield,p,2)
		g.draw_rect(Rect2(p.x-14,p.y+10,28,5),g.INK)
		g.draw_rect(Rect2(p.x-13,p.y+11,roundi(26*c.left/c.rules.stun),3),g.MINT)

func draw_armor_crash(g,f,t):
	if t<0 or t>=1: return
	var axis=Vector2.from_angle(f.a)
	var spread=1-pow(1-t,3)
	var alpha=minf(1,3*(1-t))
	var gold=Color(GOLD,alpha)
	# Gold plates split sideways. Keep the central glint in reduced FX.
	for s in [-1,1]:
		var side=s*axis.orthogonal()
		var tip=(f.p+side*(16+spread*39)).round()
		g.draw_line(f.p,tip,gold,6)
		g.draw_line(f.p,tip,Color(g.WHITE,alpha),2)
		if g.subtle: continue
		for j in [-1,1]:
			var chip=(tip+axis*j*(8+26*spread)-Vector2(0,19*sin(PI*t))).round()
			g.draw_rect(Rect2(chip-Vector2(6,5),Vector2(12,10)),Color(g.INK,alpha))
			g.draw_rect(Rect2(chip-Vector2(4,3),Vector2(8,6)),Color(AMBER,alpha))
			g.draw_rect(Rect2(chip-Vector2(4,3),Vector2(6,3)),gold)
	g.diamond(f.p,17*(1-t),Color(g.WHITE,alpha))

func draw_crossfire(g,e):
	var shot=g.night.crossfire
	var end=shot.endpoint(g,e)
	var axis=e.p.direction_to(end)
	if axis==Vector2.ZERO: return
	var start=e.p+axis*minf(e.r,e.p.distance_to(end))
	var left=clampf(e.windup/shot.rules.aim_time,0.0,1.0)
	var danger=Color("ff9574") if e.windup<0.2 else g.RED
	# An interrupted hammer can still leave a live shot. Keep its exact lane
	# visible until the counter actually resolves.
	g.draw_line(start,end,Color(g.RED,0.11),g.SHOT_HIT_RADIUS*2)
	g.draw_dashed_line(start,end,g.INK,7,11)
	g.draw_dashed_line(start,end,danger,3,11)
	var head=start+axis*minf(18+(0 if g.subtle else 24*left),start.distance_to(end))
	g.night.forms.chevron(g,head.round(),axis,7,danger)
	var cut=shot.crossing(g,e)
	if cut==null: return
	# Mark the real intersection, with a second cue beyond the hunter's feet.
	var p=cut.round()
	for signum in [-1,1]:
		var offset=Vector2(9,9*signum)
		g.draw_line(p-offset,p+offset,g.INK,8)
		g.draw_line(p-offset,p+offset,GOLD,4)
	g.diamond(p,4,g.WHITE)
	var reach=minf(cut.distance_to(e.p)-e.r-10,78)
	if reach<24: return
	var tip=(cut-axis*reach).round()
	g.draw_line(p-axis*14,tip,g.INK,7)
	g.draw_line(p-axis*14,tip,GOLD,3)
	g.night.forms.chevron(g,tip,-axis,8,GOLD)
	if reach>=50 and not g.subtle: g.night.forms.chevron(g,tip+axis*13,-axis,6,g.WHITE)

func draw_rebound(g,f,t):
	if t<0 or t>=1: return
	var axis=f.p.direction_to(f.to)
	var alpha=minf(1.0,3*(1-t))
	var gold=Color(GOLD,alpha)
	var bright=Color(g.WHITE,alpha)
	if axis==Vector2.ZERO:
		# The hammer can land directly on the shooter at the start of the line.
		g.diamond(f.p,12+10*t,gold)
		g.diamond(f.p,7,bright)
		return
	var side=axis.orthogonal()
	var tip=f.p.lerp(f.to,minf(1.0,t*1.65)).round()
	var tail=tip-axis*minf(f.p.distance_to(tip),42)
	g.draw_line(f.p,tip,Color(AMBER,alpha*0.6),2)
	g.draw_line(tail,tip,Color(g.INK,alpha),8)
	g.draw_line(tail,tip,gold,5)
	g.draw_line(tail-side,tip-side,bright,2)
	g.night.forms.chevron(g,tip,axis,9,gold)
	if g.subtle: return
	# Two halves of the snapped red shaft scatter away from the return path.
	for signum in [-1,1]:
		var chip=(f.p+(side*24+axis*16)*signum*t).round()
		var edge=chip+(axis*17+side*7)*signum
		g.draw_line(chip,edge,Color(g.INK,alpha),7)
		g.draw_line(chip,edge,Color(ORANGE,alpha),3)
		g.diamond(chip,4,bright)
		g.draw_rect(Rect2(chip+side*signum*14*t,Vector2(4,4)),gold)

func draw_hammer_charge(g,e):
	var tower=g.night.hammer.tower(g,e)
	if tower==null: return
	if _hammer_bolt==null: _hammer_bolt=g.Pixels.texture(FLASH,GOLD)
	var p=tower.p.round()
	var tip=p-Vector2(0,45)
	if not g.subtle: tip.y+=roundf(sin(g.elapsed*4.5+p.x)*2.0)
	# At the north wall the HUD can hide the antlers.
	if tip.y<82: tip=p+Vector2(32 if p.x<640 else -32,-6)
	# Keep the red rim from cutting through the lightning glyph.
	if absf(tip.distance_to(e.slam)-g.SLAM_RADIUS)<20:
		tip=(e.slam+e.slam.direction_to(tip)*(g.SLAM_RADIUS-22)).round()
	g.diamond(tip,18,g.INK)
	g.diamond(tip,16,VOLT)
	g.diamond(tip,13,Color("44247e"))
	g.sprite(_hammer_bolt,tip,2)
	if g.subtle: return
	var gap=17+roundi(10*e.windup/g.SLAM_WINDUP)
	for side in [-1,1]:
		var a=tip+Vector2(side*gap,0)
		g.night.forms.chevron(g,a,Vector2(-side,0),7,VOLT)

func draw_hammer_shock(g,h):
	var t=(g.elapsed-h.shock_at)/g.night.thunder.rules.hammer.flash
	if t<0 or t>=1: return
	var tip=h.shock_from-Vector2(0,44)
	var alpha=minf(1.0,(1.0-t)*2.4)
	g.diamond(tip,11,Color(VOLT,alpha))
	g.diamond(tip,6,Color(g.WHITE,alpha))
	_hammer_arc(g,tip,h.shock_guard,t,VOLT,alpha)
	if h.shock_shell!=null and t>=0.2:
		_hammer_arc(g,h.shock_guard,h.shock_shell,t-0.2,g.MINT,alpha)

func _hammer_arc(g,a:Vector2,b:Vector2,t,hue,alpha):
	# Opposite bends keep the return hop distinct even along the same line.
	var length_px=a.distance_to(b)
	var side=a.direction_to(b).orthogonal()
	var steps=clampi(ceili(length_px/21),4,12)
	var bend=minf(length_px*0.16,18)
	var travel=minf(1.0,t*5)
	var last=a.round()
	for i in range(1,steps+1):
		var u=minf(travel,float(i)/steps)
		var offset=sin(PI*u)*bend
		if not g.subtle: offset*=1.0+0.6*cos(PI*u*steps)
		var end=(a.lerp(b,u)+side*offset).round()
		if end!=last:
			g.draw_line(last,end,Color(g.INK,alpha),8)
			g.draw_line(last,end,Color(hue,alpha),6)
			g.draw_line(last,end,Color(g.WHITE,alpha),2)
		last=end
		if u>=travel: break
	g.diamond(last,8,Color(hue,alpha))
	g.diamond(last,5,Color(g.WHITE,alpha))
	if t<0.2 or g.subtle: return
	var burst=minf(1.0,(t-0.2)*2.5)
	for i in 6:
		var ray=Vector2.from_angle(i*TAU/6+0.3)
		var head=(b+ray*(14+26*burst)).round()
		g.draw_line(head-ray*(11-7*burst),head,Color(hue,alpha),4)
		g.draw_rect(Rect2(head-Vector2(2,2),Vector2(4,4)),Color(GOLD,alpha))

func draw_hammer_wave(g,f,t):
	if t<0 or t>=1: return
	var spread=1.0-pow(1.0-t,3)
	var alpha=minf(1.0,(1.0-t)*1.6)
	var gold=Color(GOLD,alpha)
	var amber=Color(AMBER,alpha)
	var count=3 if g.subtle else 6
	# Break only the middle band, leaving the hammer head and slam rim clear.
	for i in count:
		var axis=Vector2.from_angle(f.a+i*TAU/count)
		var side=axis.orthogonal()*(1 if i%2==0 else -1)
		var root=(f.p+axis*f.r*0.36).round()
		var bend=(f.p+axis*f.r*0.48+side*8).round()
		var split=(f.p+axis*f.r*0.53-side*3).round()
		var end=(f.p+axis*f.r*(0.60+spread*(0.18 if i%2==0 else 0.10))+side*5).round()
		g.draw_line(root,bend,amber,3)
		g.draw_line(bend,split,gold,3)
		g.draw_line(split,end,amber,2)
		if g.subtle: continue
		var chip=(split+axis*21*spread-side*9-Vector2(0,10*sin(PI*t))).round()
		g.draw_rect(Rect2(chip,Vector2(5,5)),amber)
		g.draw_rect(Rect2(chip,Vector2(3,2)),gold)

func _ice_shell(g,at,size,alpha):
	if _shell==null: _shell=g.Pixels.texture(ICE_SHELL,g.HUES[g.CROW])
	g.sprite(_shell,at,size,Color(Color.WHITE,alpha))

func draw_frost_pellet(g,b):
	# Leave the pellet head and the weapon's own silhouette intact.
	if not b.volley.has("frost_turn"): return
	var axis=b.v.normalized()
	var scale=clampf(b.volley.get("scale",1.0),1.0,1.5)
	var at=(b.p-axis*15*scale).round()
	if at.distance_squared_to(g.hero)<22*22: return
	# Five shells would overlap near the muzzle. Keep a single crest on
	# the centre pellet and cool the edges of the fan instead.
	if b.lane!=0:
		g.draw_line(at,at+axis*10,g.INK,6)
		g.draw_line(at,at+axis*10,g.HUES[g.CROW],3)
		return
	_ice_shell(g,at,2,1.0)
	if g.subtle: return
	var chip=(at-axis*12).round()
	g.draw_rect(Rect2(chip-Vector2(2,2),Vector2(4,4)),g.HUES[g.CROW])

func draw_grass_shatter(g,f,t):
	if t<0 or t>=1: return
	# The normal burst already covers the outside. Trace only the path
	# from the grass to its near side, clear of the target's centre.
	var distance=f.to.distance_to(f.p)
	var axis=f.to.direction_to(f.p) if distance>1 else Vector2.from_angle(f.a)
	var end=(f.p-axis*23).round()
	if distance<32 or end.distance_squared_to(g.hero)<32*32 or not g.FIELD.has_point(end):
		end=(f.p+axis.orthogonal()*25).round()
		if end.distance_squared_to(g.hero)<32*32 or not g.FIELD.has_point(end):
			end=(f.p-axis.orthogonal()*25).round()
	var alpha=minf(1.0,(1.0-t)*2.5)
	if not g.subtle and distance>40:
		var count=clampi(int(distance/24),1,5)
		for i in count:
			var u=(i+t*2.4)/count
			if u>=1: continue
			var at=f.to.lerp(end,u).round()
			if at.distance_squared_to(g.hero)<28*28: continue
			var tail=(at-axis*9).round()
			g.draw_line(tail,at,Color(g.INK,alpha),6)
			g.draw_line(tail,at,Color(f.c,alpha),3)
			g.draw_rect(Rect2(at-Vector2(2,2),Vector2(4,4)),Color(g.WHITE,alpha))
	if end.distance_squared_to(g.hero)>=28*28 and g.FIELD.has_point(end):
		_ice_shell(g,end,3,alpha)

func draw_shatter(g,f,t):
	if t<0 or t>=1: return
	var p:Vector2=f.p.round()
	var spread=1.0-pow(1.0-t,3)
	var alpha=minf(1.0,(1.0-t)*2.3)
	var ice=Color(g.HUES[g.CROW],alpha)
	var light=Color(g.WHITE,alpha)
	var ember=Color(g.HUES[g.WOLF],alpha)
	var count=4 if g.subtle else 8
	var step=TAU/count
	# Open gaps in the true hit boundary as the splinters fly through them.
	var gap=step*(0.06+0.36*spread)
	var rim=Color(ice,0.72*(1.0-t))
	for i in count:
		var angle=f.a+i*step
		g.draw_arc(p,f.r,angle+gap,angle+step-gap,8,rim,2)
		var axis=Vector2.from_angle(angle)
		var reach=f.r*(0.34+spread*(0.66 if i%2==0 else 0.43))
		var tip=p+axis*reach
		var length=minf(reach-f.r*0.18,(24 if i%2==0 else 16)*(1.0-t))
		var heel=tip-axis*length
		var ridge=heel+axis*length*0.3
		g.draw_line(heel.round(),ridge.round(),ice,6)
		g.draw_line(ridge.round(),tip.round(),ice,3)
		g.draw_line((ridge+axis.orthogonal()*2).round(),tip.round(),light,2)
		# The sparks on the outgoing side carry farther along the shot.
		var offset=(i+0.5)*step
		var spark_axis=Vector2.from_angle(f.a+offset)
		var spark=(p+spark_axis*f.r*(0.31+spread*(0.47+0.17*cos(offset)))).round()
		g.draw_line(spark-spark_axis*minf(f.r*0.13,12-10*t),spark,Color(ORANGE,alpha),3)
		g.draw_rect(Rect2(spark-Vector2(2,2),Vector2(4,4)),ember)
		if not g.subtle:
			var chip=(heel+axis.orthogonal()*(5+10*t)).round()
			g.draw_rect(Rect2(chip,Vector2(3,3)),ice)

func draw_arrow(g,f,t):
	if t<0: return
	var p=f.p.round()
	match f.k:
		"arrow_hit": _arrow_hit(g,f,p,t,minf(1,(1-t)*3.5))
		"arrow_bend": _bend(g,f,p,t)
		"arrow_turn": _turn(g,f,p,t)

func _arrow_hit(g,f,p,t,alpha):
	var axis=Vector2.from_angle(f.a)
	var side=axis.orthogonal()
	var hue=Color(f.c,alpha)
	var white=Color(g.WHITE,alpha)
	if f.r==g.growth.WIDE:
		# Keep a glancing hit's afterimage on the actual lane.
		var length=maxf(0,(p-f.to).dot(axis))
		g.night.forms.fan_trail(g,f.to+axis*length,axis,length,f.c,1-t)
	elif f.r==g.growth.FOCUSED:
		# A long exit streak and two shorter ice splinters point downstream.
		var reach=g.night.forms.art.pierce.spark
		var exit=p+axis*reach*(0.42+0.58*t)
		g.draw_line(p-axis*8,exit,hue,3)
		g.draw_line(p,exit,white,1)
		if not g.subtle:
			for i in 2:
				var dir=axis+side*(0.53 if i==0 else -0.53)
				var tip=p+dir*reach*(0.29+0.65*t)
				g.draw_line(tip-dir*(11-8*t),tip,hue,3)
	var ray=side*(1-t)*(7 if g.subtle else 13)
	g.draw_line(p-ray,p+ray,hue,3)
	g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color(g.INK,alpha))
	g.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),hue)
	g.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),white)

func _bend(g,f,p,t):
	var axis=Vector2.from_angle(f.a)
	var length=minf(p.distance_to(f.to),g.night.forms.art.wind.trail)
	var start=p+p.direction_to(f.to)*length
	var end=p+axis*f.r
	var hue=Color(f.c,1-t)
	g.draw_line(start,p,hue,3)
	g.draw_line(p,end,hue,3)
	g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color(g.WHITE,1-t))
	if not g.subtle: g.night.forms.chevron(g,end,axis,5,hue)

func _turn(g,f,p,t):
	var axis=Vector2.from_angle(f.a)
	var side=axis.orthogonal()*11
	var tip=p+axis*(12+17*t)
	var hue=Color(f.c,1-t)
	g.draw_line(p-side,p+side,Color(g.HUES[g.CROW],1-t),3)
	g.night.forms.chevron(g,tip,axis,7,hue)
	if not g.subtle: g.night.forms.chevron(g,tip+axis*10,axis,7,hue)

func _critical(g,p,t,alpha,mult):
	var pop=minf(1.0,t*2.3)
	if pop<1.0:
		var size=1 if g.subtle else (4 if pop<0.48 else 3)
		g.sprite(_star,p,size,Color(Color.WHITE,1-pop*pop))
		if not g.subtle:
			for i in 6:
				var dir=Vector2.from_angle(-0.64+i*TAU/6)
				var at=p+dir*(12+pop*23)
				g.draw_line(at,at+dir*(13-pop*9),Color(GOLD,1-pop),3)
	# Jump away from contact. Near the top edge, drop under the target instead.
	var rise=0.0 if g.subtle else 14*pop*(2-pop)+6*sin(PI*pop)
	var tag=Vector2(clampf(p.x+10,41,1239),p.y+(-1 if p.y>136 else 1)*(29+rise))
	g.sprite(_label(mult),tag,2 if g.subtle else (4 if t<0.18 else 3),Color(Color.WHITE,alpha))

func _carry(g,source,p,t,alpha):
	# A skipping ember traces the source without obscuring the receiving enemy.
	var u=minf(t*2.0,1.0)
	if not g.subtle and t<0.77 and source!=Vector2.ZERO and source!=p:
		var height=minf(31.0,p.distance_to(source)*0.27)
		for i in 6:
			var phase=maxf(0.0,u-0.065*i)
			var ember=source.lerp(p,phase)-Vector2(0,sin(PI*phase)*height)
			var color=GOLD if i<2 else ORANGE
			g.diamond(ember.round(),5-i*0.55,Color(color,(1-i*0.13)*minf(1.0,(0.77-t)*4)))
	g.sprite(_fire,p-Vector2(0,7+18*t),2,Color(Color.WHITE,alpha),t>0.58)

func _grass_ember(g,source,p,t,alpha):
	if _bloom==null: _bloom=g.Pixels.texture(EMBER_BLOOM,g.HUES[g.CROW])
	var axis=source.direction_to(p)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	var rise=0 if g.subtle else 10*t
	var flank=24 if p.x<g.CENTER.x else -24
	var lift=20 if p.y<g.FIELD.position.y+30 else -20
	for side in [flank,-flank]:
		var at=(p+Vector2(side,lift-rise)).round()
		if at.distance_squared_to(g.hero)<30*30: continue
		g.sprite(_bloom,at,2,Color(Color.WHITE,alpha))
		break
	if g.subtle: return
	# Keep the short splinters local even on shots from a distant patch.
	var spread=1.0-(1.0-t)*(1.0-t)
	for s in [-1,1]:
		var dir=axis.rotated(s*0.85)
		var tip=(p+dir*(11+22*spread)).round()
		if tip.distance_squared_to(g.hero)<27*27: continue
		var hue=g.HUES[g.CROW] if s<0 else ORANGE
		g.draw_line(tip-dir*(13-9*t),tip,Color(hue,alpha),4)
		g.draw_rect(Rect2(tip-Vector2(2,2),Vector2(4,4)),Color(g.WHITE,alpha))

func _arc(g,source,p,t,alpha):
	if not g.subtle and t<0.66 and source!=Vector2.ZERO and source!=p:
		var side=source.direction_to(p).orthogonal()
		var a:Vector2=source
		for i in range(1,7):
			var b=source.lerp(p,i/6.0)
			if i<6: b+=side*(6 if (i+int(t*9))%2==0 else -5)
			g.draw_line(a,b,Color(VOLT,1.0-t),5)
			g.draw_line(a,b,Color(Color.WHITE,1.0-t),2)
			a=b
	g.sprite(_fire,p+Vector2(0,5-11*t),2,Color(Color.WHITE,alpha))
	g.sprite(_bolt,p+Vector2(2,-16+t*6),2,Color(Color.WHITE,alpha))

func _flare(g,p,t,alpha):
	# The gold crit star owns the center. Send twin tongues of fire outwards.
	var spread=1.0-(1.0-t)*(1.0-t)
	for sign_x in [-1,1]:
		var at=p+Vector2(sign_x*(11+23*spread),8-23*t)
		g.sprite(_fire,at,1 if g.subtle else 2,Color(Color.WHITE,alpha),sign_x<0)
		if g.subtle: continue
		for i in 3:
			var dir=Vector2(sign_x*0.54,0.84).rotated(-sign_x*i*0.46)
			var spark=p+dir*(12+spread*28)
			g.draw_line(spark-dir*12,spark,Color(ORANGE,alpha),4)
			g.diamond(spark,3,Color(AMBER,alpha))
