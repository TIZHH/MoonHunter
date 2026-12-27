extends RefCounted

const PALETTE={"#":"090e26","n":"202441","b":"424477","s":"7381aa","i":"a7c8e7",
	"w":"fffad4","g":"ffcb59","c":"69ffe9","t":"278fa5","o":"d27745","r":"8b294f"}
# Mirrored half portraits. The masks share the courtyard's crescent crown.
const PRIEST=[
	"..#g#.......","..#wg#......","..#wg#....##","..#og#...#gw",
	"..#ogg###gow","...#owgggwwg","....#ngggogn","...#sbnogggg",
	"...#ibnn#ooo","..#isbnwww#n","..#ibnn#ggno","..#bbr#nn#gw",
	".#ggobrrrrro","#woggn#rggrr","#gbnngo#nrrg","#onibngo#ogw",
	".#ibbn#gob#g",".#sbn#nbogbn",".#bb#bibb#og","#ssn#ibbnogg",
	"#bn#isbbnogn","###isbbnog#b","..#sbbnogo#n",".#bnnngo##..",
	".#oogg##....","..####......"]
const IDOL=[
	"..##.........","..#i#........","..#ic#.......","..#ti#.......",
	".#bit#....###",".#sitb##.#tic","..#sitt##icct","..#bsttiibtiw",
	"...#bsssbticw","...#niissbgtt","..#ibnsiiisss","..#sbnbbnnnnn",
	"..#bb#nccctnn",".#sbnbb#tt#bi",".#bbnsibnnbsi","..#nssb##nn#b",
	"...#bb##ssibb","..#ibbssbsibb",".#issbbbnnbss","#ibbnnnbbbnbb",
	"#snbbssbb#n#b","#bssbb##nbsib",".#nb##bsnbsib","..##ibssnbssb",
	"..#bsbbbnbnnb","..#bbnnnbbbbn",".#iiiisssssss",".#sbbbbbbbbbb",
	"#iiiissssssss","#bbbnnbbbbnnb","#############"]
const ICE=[
	"..........#",
	".........#w",
	"........#wc",
	".......#wci",
	".......#wct",
	"......#wcit",
	"......#ccit",
	"..##.#wcist",
	"..#w##wcist",
	"..#wc#cistt",
	"..#wcc#istb",
	"..#wcit#stb",
	"...#cit#btc",
	".#.#citb#cw",
	".#w##ist#ct",
	".#wc##tb#ti",
	"..#ci##b#is",
	"..#cis#t#st",
	"..#tisbt#tb",
	"...#tsbtbbs",
	"..#citsttit",
	".#wciitcttt",
	"..####tt###",
	"......##..."
]
var shard
var stone
var priest
var tiles

func _portrait(rows):
	var w=rows[0].length()
	var image=Image.create(w*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var key=rows[y][x]
			if key==".": continue
			var col=Color(PALETTE[key])
			image.set_pixel(x,y,col)
			image.set_pixel(2*w-2-x,y,col)
	return ImageTexture.create_from_image(image)

func _rect(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _court():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=120656
	img.fill(Color("0c1026"))
	for y in range(32,90):
		img.fill_rect(Rect2i(0,y,640,1),Color("121634").lerp(Color("755685"),(y-32)/58.0))
	for j in 135:
		_rect(img,rng.randi_range(0,639),rng.randi_range(35,72),1,1,"a4a6e8")
	# Amber corona over a skyline of vaulted colonnades.
	for r in [22,20,17]:
		for j in range(-r,r+1):
			var h=roundi(sqrt(r*r-j*j))
			var x=454 if r!=17 else 451
			_rect(img,x-h,55+j,h*2+1,1,"151837" if r==17 else ("dc9571" if r==22 else "ffffbc"))
	for x in range(0,640,34):
		if abs(x-454)<35: continue
		var y=46+rng.randi_range(0,12)
		_rect(img,x,y,9,39,"1c1d3e")
		_rect(img,x-3,y-3,15,4,"393059")
		for j in 14:
			_rect(img,x+8+j,y+j,3,5,"262144")
			_rect(img,x+34-j,y+j,3,5,"262144")
	for y in range(76,327,13):
		for x in range(15-y%2*14,630,30):
			var c=["1a2846","192642","1b2844","182440"][rng.randi_range(0,3)]
			_rect(img,x,y,29,12,c)
			_rect(img,x,y,28,1,"253254")
			_rect(img,x+rng.randi_range(2,19),y+3,6,1,"202d4b")
	for side in [-1,1]:
		var x=320+side*305
		for y in range(65,333,17):
			_rect(img,x-12,y,24,16,"18213b")
			_rect(img,x-9,y,18,2,"39446a")
			_rect(img,x-7,y+3,14,12,"10172d")
			_rect(img,x-1,y+6,2,5,"b57a61")
	for y in [75,317]:
		_rect(img,2,y,636,6,"0f1328")
		_rect(img,2,y,636,1,"756073")
		for x in range(30,634,48):
			_rect(img,x-5,y-11,11,18,"252444")
			_rect(img,x-6,y-12,13,2,"846770")
			_rect(img,x-3,y-9,7,9,"141532")
			_rect(img,x-1,y-9,3,5,"e4a96c")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if tiles==null: tiles=_court()
	g.draw_texture_rect(tiles,g.SCREEN,false)
	for i in 8:
		var angle=i*TAU/8
		var d=Vector2.from_angle(angle)
		var bronze=Color("6456778f")
		g.draw_arc(g.CENTER,127,angle+0.045,angle+PI/4-0.045,16,bronze,2)
		g.draw_arc(g.CENTER,115,angle+0.09,angle+PI/4-0.09,16,bronze,3)
		g.diamond(g.CENTER+d*127,6,bronze)
		g.draw_line(g.CENTER+d*98,g.CENTER+d*112,bronze,2)

func enemy(g,e,p,tint):
	if priest==null: priest=_portrait(PRIEST)
	var f=g.eclipse
	var c=g.GOLD if f.phase=="warn" else g.RED
	if f.checked or f.phase=="rest": c=g.PALE
	var at=p-Vector2(0,3)
	g.draw_circle(at,26,g.INK)
	g.draw_arc(at,29,0,TAU,28,c,2)
	if f.phase=="warn" and f.progress>0.001:
		g.draw_arc(at,33,-PI/2,TAU*f.progress-PI/2,32,c,3)
	g.sprite(priest,at,2,tint)
	g.diamond(at+Vector2.DOWN*5,5,c)
	g.diamond(at+Vector2.DOWN*5,2,g.WHITE)

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<26: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.65)*12
		g.draw_line(q,p,g.INK,6)
		g.draw_line(q,p,c,3)

func _shade(g,f,p,w,statue,chosen):
	var axis=f.dir
	var side=axis.orthogonal()
	var distance=(g.FIELD.get_center()-p).dot(axis)+absf(g.FIELD.size.dot(axis))/2
	if distance<=0: return
	var tip=p+axis*distance
	var bright=chosen or statue
	var color=g.MINT if bright else Color("69e7ea")
	var alpha=0.21 if statue else (0.14 if chosen else 0.043)
	g.draw_line(p,tip,Color(color,alpha),w*2)
	for signum in [-1,1]:
		var offset=side*w*signum
		if bright:
			g.draw_line(p+offset,tip+offset,g.INK,5)
			g.draw_line(p+offset,tip+offset,color,2)
		else:
			g.draw_line(p+offset,tip+offset,Color(color,0.24),1)
	if bright:
		for j in range(65,int(distance),130):
			_arrow(g,p+axis*j,axis,Color(color,0.75))
	# Mask only the lit front inside this projected shadow.
	var reach=(f.front-p).dot(axis)
	if f.phase=="sweep" and reach>=0 and reach<=distance:
		var at=p+axis*reach
		g.draw_line(at-side*w,at+side*w,g.INK,11)
		g.draw_line(at-side*w,at+side*w,color,4)

func _crystal(g,p):
	if shard==null: shard=_portrait(ICE)
	g.sprite(shard,p-Vector2(0,20),2)
	g.draw_line(p+Vector2(-19,2),p+Vector2(19,2),g.MINT,3)

func world(g):
	var f=g.eclipse
	if f.phase not in ["warn","sweep"]: return
	if stone==null: stone=_portrait(IDOL)
	var side=f.dir.orthogonal()
	var length=absf(g.FIELD.size.dot(side))
	var warning=f.phase=="warn"
	var light=g.GOLD if warning else g.RED
	if f.checked: light=g.PALE
	var a=f.front-side*length/2
	var b=f.front+side*length/2
	if warning:
		g.draw_dashed_line(a,b,light,3,10)
	elif not f.checked:
		g.draw_line(a,b,Color(light,0.24),26)
		g.draw_line(a,b,light,9)
		g.draw_line(a,b,g.WHITE,3)
	else: g.draw_line(a,b,Color(light,0.44),3)
	if warning:
		for j in range(40,int(length),90):
			_arrow(g,a+side*j+f.dir*53,f.dir,light)
	if f.checked:
		for idol in f.statues: g.sprite(stone,idol-Vector2(0,21),2,g.PALE)
		for crystal in f.crystals: _crystal(g,crystal)
		return
	var blocker=f.cover(g,g.hero)
	for e in g.enemies:
		var w=f.shadow_width(g,e)
		if w>0: _shade(g,f,e.p,w,false,blocker==e.p)
	for crystal in f.crystals:
		_shade(g,f,crystal,f.rules.ice,true,blocker==crystal)
		_crystal(g,crystal)
	for p in f.statues:
		_shade(g,f,p,f.rules.radius,true,blocker==p)
		g.draw_line(p-side*f.rules.radius,p+side*f.rules.radius,g.MINT,3)
		g.sprite(stone,p-Vector2(0,21),2)

func overlay(g):
	var f=g.eclipse
	if f.checked or f.phase not in ["warn","sweep"]: return
	var reply=g.eclipse_reply
	var safe=f.cover(g,g.hero)!=null
	var hue=g.MINT if safe else (g.GOLD if f.phase=="warn" else g.RED)
	# Brackets at the player's feet stay clear of the scarf and the aiming reticle.
	for signum in [-1,1]:
		var a=Vector2(g.hero.x+signum*22,g.hero.y+8)
		var b=a+Vector2.DOWN*11
		for thick in [true,false]:
			var col=g.INK if thick else hue
			var w=6 if thick else 3
			g.draw_line(a,b,col,w)
			g.draw_line(b,b-Vector2.RIGHT*signum*9,col,w)
	if safe:
		var q=g.hero+Vector2.DOWN*22
		g.diamond(q,9,g.INK)
		g.diamond(q,6,g.MINT)
	if reply.preview(g):
		for i in 4:
			var d=Vector2.from_angle(i*PI/2+PI/4)
			_arrow(g,f.p+d*27,-d,g.MINT)

func hud(g,top_free=true):
	var f=g.eclipse
	var reply=g.eclipse_reply
	var live=f.phase in ["warn","sweep"] and not f.checked
	var msg=""
	var color=g.MINT
	if live:
		var shield=f.cover(g,g.hero)
		var span=absf(g.FIELD.size.dot(f.dir))
		var until=maxf(0,(g.hero-f.front).dot(f.dir))/span*f.rules.sweep
		if f.phase=="warn": until+=f.left
		var can_cast=reply.can_cast(g)
		if shield!=null:
			msg="留在青影等折光" if shield in f.statues else "借追兵挡光 · 跟住它的影子"
			if shield in f.crystals: msg="借冰晶挡光 · 等待折光"
			if can_cast: msg+=" / E 影袭照月使"
			else: msg+=" · "+g.MASKS[g.pair[1-g.hand]]+"自动反击"
		elif reply.preview(g): msg="已对准照月使 · 按住左键打断"
		elif can_cast: msg="靠近照月使 · 按 E 打断扫光"
		else:
			color=g.RED if f.phase=="sweep" else g.GOLD
			if until<0.6: msg="快进青影" if g.dash_cd>0 else "快进青影 · 或冲刺穿光"
			elif reply.flank(g): msg="侧面按住左键瞄照月使 · 或进青影"
			else: msg="站进石像背后的青影 · 等光扫过自动反击"
		if top_free:
			g.mid("影中" if shield!=null else "扫光将至",896,25,17,g.MINT if shield!=null else g.GOLD,true)
			g.mid("%.1f 秒"%(ceilf(until*10)/10),896,48,16,g.WHITE,true)
	elif reply.notice_left>0: msg=reply.notice
	elif f.index==0: msg="站进石像青影 · 也可让追兵挡光"
	elif f.phase!="idle":
		msg=f.hint
		if f.hits>0: color=g.PALE
	if msg.is_empty(): return
	var y=105 if g.hero.y>=162 else 593
	var x=640
	if live and absf(y-f.p.y)<64:
		x=338 if g.hero.x>=640 else 942
	var width=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	g.draw_rect(Rect2(x-width/2,y-25,width,37),Color("080e20ed"))
	g.mid(msg,x,y,18,color,true)
