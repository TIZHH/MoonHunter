extends RefCounted

# The king carries the same moonstone in its brow, mantle and hammer.
# Each row is the left half, including the centre pixel.
const PALETTE={
	"#":"070e25","d":"162046","b":"284779","s":"527da0","i":"93bdd0",
	"o":"833c31","a":"cc692b","g":"ffb23f","y":"ffea95","w":"fff9de",
	"v":"0b434f","t":"168782","l":"4aefc5","c":"bffff1"
}
const CROWN=[
	".....#..........",
	"....#y#.........",
	"...#yg#.........",
	".#.#ga#..#......",
	"#y##ga#.#y#.....",
	"#g##gao#yg#.....",
	"#ag#ygoyg#.....#",
	".#gywygg#.....#y",
	"..#aggga##...#yg",
	"...##oyygg###ygo",
	"..####oaaggygob#",
	".#itbi###oggy#b#",
	"..#ltvbyyo#db#tc",
	"...#tb#ogyybd#lt",
	"....##bb#ogybb#v",
	".....#sb##ogyi#b",
	"....#sb#lc##yygi",
	"....#bdb#lcc##yi",
	".....#osb####sbb",
	"....#bdg#iibdbsi",
	".....#da#ybib###",
	"......#o#gb#iddd",
	".......##a##bggo",
	"........##.##bdb",
	".............###"
]
const MANTLE=[
	"......##########",
	"....##lltsbbbdbd",
	"...#ciibbddbbdbb",
	"..#lbddbvvlldbbb",
	".#tddbs#bbtttlsb",
	".#idvvsb#bbbbttt",
	"#sb#sbbbb#ddbbbb",
	"#bd#gayygggyyyoo",
	"#d#baogaagggyg#c",
	"##db##oobbb#ag#l",
	".#d#blt##dbd#a#t",
	".##bt#bdb##bd#gg",
	"..#b#s#tbb##t#oa",
	"...##b#dtb#b#ld#",
	".....#dd#d#b#d#.",
	"......##.#.##..."
]
const PLATE=[
	"....#######",
	"..##yywwyyg",
	".#yggaaaogg",
	"#ygao##boag",
	"#gob#lt#boa",
	"#gaob##d#oa",
	"#oyyggaoo##",
	".#oagyygo#.",
	".##boooo#..",
	"..######..."
]
const PAW=[
	"..#####..",
	".#bsbbd#.",
	".#dgaaod#",
	"#baoyga#.",
	"#bdbddd#.",
	"#ybgybyg#",
	"##o##o###"
]
const MAUL=[
	"..##....###",
	".#gy#..#ywy",
	"#ywy####gag",
	"#ygayyyggao",
	"#gsaooaab#c",
	"#yl#ddbb#cl",
	"#gi#tll#clt",
	"#gs#ddbb#cl",
	"#gaooooab#c",
	"#oyggaagggo",
	".#yo####ogo",
	"..##....###"
]

var stamps={}

func _stamp(id,rows,mirror=true):
	if stamps.has(id): return stamps[id]
	var width=rows[0].length()
	var image=Image.create(width*2-1 if mirror else width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in width:
			var key=rows[y][x]
			if key==".": continue
			var color=Color(PALETTE[key])
			image.set_pixel(x,y,color)
			if mirror: image.set_pixel(2*width-2-x,y,color)
	stamps[id]=ImageTexture.create_from_image(image)
	return stamps[id]

func _shaft(g,grip,head,tint):
	var axis=grip.direction_to(head)
	var side=axis.orthogonal()
	var tail=grip-axis*14
	g.draw_line(tail,head,g.INK,11)
	g.draw_line(tail,head,Color("a45633")*tint,6)
	g.draw_line(tail+side*2,head+side*2,g.GOLD*tint,2)
	g.diamond(tail,7,g.INK)
	g.diamond(tail,4,g.GOLD*tint)
	g.sprite(_stamp("maul",MAUL),head.round(),3,tint)

func _broken(g,p,u):
	# Shed the shoulder plates once, keeping the stars in reduced FX.
	if not g.subtle and u<0.32:
		var spread=u/0.32
		for i in 8:
			var axis=Vector2.from_angle((i+0.5)*TAU/8)
			var at=p+axis*(29+47*spread)+Vector2.DOWN*26*spread*spread
			g.diamond(at,8,Color(g.INK,1-spread))
			g.diamond(at,5,Color(g.GOLD,1-spread))
	var ring=p+Vector2.UP*34
	for i in 3:
		var angle=i*TAU/3+(0 if g.subtle else g.elapsed*4)
		var star=ring+Vector2(cos(angle)*28,sin(angle)*7)
		g.diamond(star,7,g.INK)
		g.diamond(star,5,g.MINT)
		g.diamond(star,2,g.WHITE)

# Share the drill's directional cue, with the reward on a separate line.
# Avoid placing banners over a hammer's radius or the pounce line.
func hud(g):
	var n=g.night
	var k=n.king
	var remaining=n.rules.duration-g.elapsed
	g.mid(g.night_art._clock(remaining),640,36,33,g.GOLD if remaining<=60 else g.WHITE,true)
	if n.gold+n.pending>0 and k.defer_choices():
		g.mid("稍后选 ×%d"%(n.gold+n.pending),640,57,15,g.GOLD,true)
	g.sprite(g.night_art.stamps[3],Vector2(306,20),3)
	g.label("月角王",329,28,20,g.WHITE,true)
	var hp=ceili(maxf(0,k.foe.hp))
	g.mid("%d / %d"%[hp,k.foe.maxhp],484,27,17,g.PALE,true)
	health(g,k,Rect2(294,38,252,12))
	cue(g,k,900)
	if g.hit_left>0:
		g.mid("−1    "+g.last_hit,900,52,16,g.RED,true)
	elif k.phase!="retreat":
		var reward="击败月角王再掉金星" if k.rewarded else "截停飞扑得金星"
		if k.phase=="rest": reward="击败月角王掉金星"
		g.mid(reward,900,52,16,g.GOLD,true)

func health(g,k,bar):
	var width=ceili(bar.size.x*clampf(k.foe.hp/float(k.foe.maxhp),0,1))
	var hue=g.MINT if k.phase=="stun" else Color("ff745c")
	g.draw_rect(bar.grow(2),g.BLUE)
	g.draw_rect(bar,g.INK)
	if width>0:
		g.draw_rect(Rect2(bar.position,Vector2(width,bar.size.y)),hue)
		g.draw_rect(Rect2(bar.position,Vector2(width,3)),hue.lightened(0.55))
	for i in range(1,4):
		g.draw_rect(Rect2(bar.position.x+i*bar.size.x/4,bar.position.y,3,bar.size.y),g.INK)

func cue(g,k,x):
	var text=""
	var hue=g.GOLD
	match k.phase:
		"approach":
			text="重锤将落 · 等红圈出现再走"
		"hammer":
			if g.hero.distance_squared_to(k.slam)<=k.rules.radius**2:
				text="快走出红圈 · 靠近萤草"
				hue=g.RED
			else:
				text="已在圈外 · 让萤草挡在身前"
				hue=g.MINT
		"track":
			if g.glade.aligned:
				text=("雷网" if g.glade.wire_trip else "萤草")+"能截停飞扑 · 等红线"
				hue=g.MINT
			else:
				text="引它扑向萤草 · 等红线再侧移"
		"lock","rush":
			var f=g.glade
			var foot=Geometry2D.get_closest_point_to_segment(g.hero,f.p,f.end) if f.p!=f.end else f.end
			if g.hero.distance_squared_to(foot)<=f.width*f.width and not f.hit:
				text="扑击锁定 · 横移躲开红线"
				hue=g.RED
			else:
				text="留在线外 · 等它破甲" if f.aligned else "留在线外 · 等它收势"
				hue=g.MINT
		"stun":
			var attack="E 已就绪，趁现在反击" if g.card_cd<=0 else "靠近用普攻追击"
			text="破甲 %.1f 秒 · "%(ceilf(k.left*10)/10)+attack
			hue=g.MINT
		"rest":
			text="收势 · 趁现在追击"
			hue=g.MINT
		"retreat":
			text="月角王撤离 · 坚持到天亮"
			hue=g.MINT
		"lost":
			text="被重锤击中 · 红圈出现就侧移" if g.last_hit.ends_with("重锤") else "被飞扑击中 · 让萤草挡在身前"
	g.mid(text,x,27,18,hue,true)

func monster(g,e):
	var k=g.night.king
	var u=clampf(1-k.left/maxf(k.duration,0.001),0,1)
	var p=e.p.round()
	var down=k.phase=="stun"
	var leap=k.phase=="rush"
	var charging=k.phase in ["track","lock"]
	var side=1 if g.hero.x>=p.x else -1
	if k.phase=="hammer": side=1 if k.slam.x>=p.x else -1
	elif charging or leap: side=1 if g.glade.dir.x>=0 else -1
	var stride=sin(g.elapsed*14) if k.phase=="approach" and not g.subtle else 0.0
	var crouch=1.0 if down else (0.55 if charging else 0.0)
	var lift=0.0
	var swing=0.0
	if k.phase=="hammer":
		lift=smoothstep(0.0,0.42,u)
		swing=smoothstep(0.79,1.0,u)
		crouch=0.55*swing
		lift-=swing
	elif k.phase=="lock":
		crouch+=0.25*u
	var height=17*sin(PI*u) if leap else 0.0
	var body=p+Vector2(side*(crouch*5+8*swing),crouch*15-height-3*absf(stride)-4*lift)
	var tint=Color.WHITE
	if e.hurt>0: tint=Color(2.6,2.6,2.6)
	elif e.ice>0: tint=Color(0.7,1.2,1.5)
	if leap and not g.subtle:
		for i in 3:
			var tail=body+g.glade.dir.orthogonal()*(i-1)*18
			g.draw_line(tail,tail-g.glade.dir*(86-i*12),Color(g.MINT,0.52),5)
	# Separate paws, shoulder armour and headdress keep the silhouette
	# legible while the hammer rises or the beast drops onto all fours.
	for s in [-1,1]:
		var paw=p+Vector2(s*(19+crouch*13),28+s*stride*5-height)
		g.sprite(_stamp("paw",PAW,false),paw,3,tint,s>0)
	g.sprite(_stamp("mantle",MANTLE),body+Vector2.DOWN*8,3,tint)
	var grip=body+Vector2(side*(42+8*swing+6*lift),9-28*lift)
	var head=grip+Vector2(side*(26-10*lift),-26-16*lift)
	if charging or leap:
		grip=body+Vector2(-side*38,9)
		head=grip+Vector2(-side*35,4)
		_shaft(g,grip,head,tint)
	elif down: head=grip+Vector2(side*32,1)
	elif swing>0: head=head.lerp(grip+Vector2(side*34,13),swing)
	for s in [-1,1]:
		var shoulder=body+Vector2(s*35,-1)
		var hand=shoulder+Vector2(s*4,18-9*crouch)
		if s==(-side if charging or leap else side): hand=grip
		g.draw_line(shoulder,hand,g.INK,23)
		g.draw_line(shoulder,hand,Color("284779")*tint,16)
		if not down: g.sprite(_stamp("plate",PLATE,false),shoulder,3,tint,s>0)
		g.sprite(_stamp("paw",PAW,false),hand,3,tint,s>0)
	var face=body+Vector2(side*(4+3*crouch),-23+10*crouch)
	g.sprite(_stamp("crown",CROWN),face,3,tint)
	if not g.subtle and not down:
		for s in [-1,1]:
			var glow=0.5+0.5*sin(g.elapsed*6+s)
			var at=face+Vector2(s*30,-33)
			g.draw_circle(at,8+glow*6,Color(g.GOLD,0.16))
			g.diamond(at,3+glow*2,g.WHITE)
	if not charging and not leap: _shaft(g,grip,head,tint)
	if down: _broken(g,p,u)

func ground(g):
	var k=g.night.king
	if k.phase in ["track","lock"]:
		var hue=g.GOLD if k.phase=="track" else g.RED
		var progress=clampf(k.left/maxf(k.duration,0.001),0,1)
		var a=g.glade.dir.angle()+0.6*PI
		# Keep the countdown arc behind the horns and the maul.
		var p=k.foe.p
		g.draw_arc(p,65,a,a+0.8*PI,36,g.INK,7)
		if progress>0: g.draw_arc(p,65,a,a+0.8*PI*progress,36,hue,3)
	elif k.phase=="hammer":
		g.draw_circle(k.slam,k.rules.radius,Color(g.RED,0.2))
		g.draw_dashed_line(k.foe.p,k.slam,Color(g.GOLD,0.68),3,9)

func warning(g):
	var k=g.night.king
	if k.phase!="hammer": return
	var p=k.slam
	var radius=k.rules.radius
	var t=clampf(k.left/maxf(0.001,k.duration),0,1)
	var edge=g.WHITE if k.left<0.23 else g.GOLD
	# Fixed perimeter is the real damage radius. The contracting ring
	# counts down to the impact, independent of the hunter's movement.
	g.draw_arc(p,radius,0,TAU,64,g.INK,8)
	g.draw_arc(p,radius,0,TAU,64,g.RED,4)
	var inner=maxf(2,(radius-8)*t)
	g.draw_arc(p,inner,0,TAU,48,g.INK,5)
	g.draw_arc(p,inner,0,TAU,48,edge,2)
	for i in 8:
		var axis=Vector2.from_angle(TAU*i/8)
		var tip=p+axis*(radius-18)
		if tip.distance_to(g.hero)>30: g.night.forms.chevron(g,tip,-axis,8,edge)
	if t<0.23 and p.distance_to(g.hero)>40:
		var head=p+Vector2.UP*t*260
		g.sprite(_stamp("maul",MAUL),head,3,Color(1,1,1,0.8))

func impact(g,p,t):
	if t<0.42:
		g.sprite(_stamp("maul",MAUL),p,3,Color(1.4,1.4,1.4,1-t/0.42))
