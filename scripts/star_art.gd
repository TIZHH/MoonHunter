extends RefCounted

# A single eye below the brass diadem. The meteor has the same star-shaped
# heart so its silhouette is recognisable even against the keeper's arena.
const PALETTE={
	"#":"090b20","d":"262045","b":"41356e","l":"664ca2","v":"aa77d7",
	"s":"65618a","h":"b8c9f5","o":"a35432","r":"d83244","f":"f66b2e",
	"y":"ffb630","w":"fff4be"
}
const ORACLE=[
	"...........y","..y.......yw","..yy.....yww","..oyy...#yyw",
	"...oyy##vlyy","...#oyyyvlyw","....#lloyyyy","....#vlddodd",
	"...#vlo##yyy","...#lb#yywww","...#bb#wwy#r","..#vlb#yywr#",
	"..#byobd#yyy",".#vlloyybb##",".#lb#vloyyyo","#vy##llb#oyw",
	"#y#.##lbd#yy","##...#vldbod","....#vllddbo","....#ybbd#ll",
	".....#dd#..#","......##...."
]
const ROCK=[
	"......fff....","....ffyyff...","...fywwyyff..","..ryyhbyyfyf.",
	".rfysbbohbyf.",".fwhsbydbbyff","ryyssywyyhoyf","rybbywwwysoyf",
	"rydbdywydbyfr",".fydboydbyyr.",".rfydbbbyyfr.","..rfyyyffrr..",
	"....rrrfr...."
]
var sprites={}
var landscape

func _sprite(id):
	if sprites.has(id): return sprites[id]
	var rows=ORACLE if id=="oracle" else ROCK
	var width=rows[0].length()*2-1 if id=="oracle" else rows[0].length()
	var img=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var row=rows[y]+rows[y].reverse().substr(1) if id=="oracle" else rows[y]
		for x in width:
			var k=row[x]
			if k!=".": img.set_pixel(x,y,Color(PALETTE[k]))
	sprites[id]=ImageTexture.create_from_image(img)
	return sprites[id]

func _ellipse(img,x,y,w,h,color):
	for j in range(-h+1,h):
		var half=roundi(w*sqrt(1-pow(float(j)/h,2)))
		img.fill_rect(Rect2i(x-half,y+j,half*2+1,1),Color(color))

func _crater(img,x,y,r,rng):
	var h=roundi(r*0.46)
	_ellipse(img,x,y+4,r+5,h+2,"0a1023")
	_ellipse(img,x,y,r+3,h+2,"242440")
	_ellipse(img,x,y-2,r,h,"464064")
	_ellipse(img,x,y-1,r-2,h-1,"292849")
	_ellipse(img,x,y-2,r-4,h-2,"0c1026")
	_ellipse(img,x+1,y+1,r-7,h-4,"151835")
	for i in r:
		var a=rng.randf_range(0,TAU)
		var d=rng.randf_range(0.86,1.34)
		var px=x+roundi(cos(a)*r*d)
		var py=y+roundi(sin(a)*h*d)
		var n=rng.randi_range(2,6)
		img.fill_rect(Rect2i(px,py,n,2),Color("16172f"))
		img.fill_rect(Rect2i(px,py,n-1,1),Color("474365" if i%6 else "8a5253"))

func _waste():
	# Separate terrain seed; entering this room cannot alter the run's draws.
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=46026
	img.fill(Color("151931"))
	for y in 84:
		var horizon=clampf((y-26.0)/52,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("0a0f2a").lerp(Color("704378"),horizon))
	for i in 165:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(34,71)
		img.fill_rect(Rect2i(x,y,1,1),Color("b9abc8" if i%3 else "6968ab"))
		if i%16==0:
			img.fill_rect(Rect2i(x-2,y,5,1),Color("968fc1"))
			img.fill_rect(Rect2i(x,y-2,1,5),Color("ded3cd"))
	_ellipse(img,121,61,21,21,"bbb3d7")
	_ellipse(img,128,55,20,20,"412d59")
	# Broken mesa silhouettes and low violet foothills.
	for layer in 3:
		var ridge=0
		var step=0
		for x in 640:
			if step<=0:
				step=rng.randi_range(8,41)
				ridge=rng.randi_range(2,17)
			step-=1
			var y=72+layer*9-ridge+roundi(2*sin(x*0.095+layer))
			var col=["382b58","252240","14162e"][layer]
			img.fill_rect(Rect2i(x,y,1,95-y),Color(col))
			if step<3: img.fill_rect(Rect2i(x,y,1,mini(4,95-y)),Color("483257"))
	for i in 760:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(92,327)
		var w=rng.randi_range(2,18)
		img.fill_rect(Rect2i(x,y,w,1),Color("1c203b" if i%3 else "10152d"))
		if i%13==0:
			img.fill_rect(Rect2i(x,y-2,4,3),Color("0e1128"))
			img.fill_rect(Rect2i(x,y-3,3,1),Color("3b3557"))
	for crater in [[48,147,42],[183,306,60],[339,124,29],[567,161,39],[606,292,55],[326,278,17],[228,177,14],[65,273,20],[530,101,17]]:
		_crater(img,crater[0],crater[1],crater[2],rng)
	return ImageTexture.create_from_image(img)

func _star(g,p,r,color):
	g.draw_rect(Rect2(p.x-r,p.y-1,2*r,2),color)
	g.draw_rect(Rect2(p.x-1,p.y-r,2,2*r),color)
	g.diamond(p,maxf(2,r*0.56),color)
	g.diamond(p,maxf(1,r*0.28),g.WHITE)

func floor_art(g):
	if landscape==null: landscape=_waste()
	g.draw_texture_rect(landscape,g.SCREEN,false)
	if g.subtle: return
	for i in 3:
		var t=fposmod(g.elapsed*0.24+i*0.52,1)
		if t>0.47: continue
		var head=Vector2(328+390*i-203*t,69+133*t).round()
		for j in 12:
			g.draw_rect(Rect2(head+Vector2(3*j,-2*j),Vector2(4,2)),Color("a99ada",0.8-j*0.065))
		_star(g,head,4,Color("dfc6dd"))

func monster(g,e,p,tint):
	var s=g.star
	var charging=s.phase=="track" or s.phase=="lock"
	var time=0 if g.subtle or e.ice>0 else g.elapsed
	if charging:
		var hue=g.GOLD if s.phase=="track" else g.RED
		for signum in [-1,1]:
			var a=signum*PI/2
			var hand=p+Vector2(35*signum,roundf(sin(time*5)*3))
			g.draw_arc(p,35,a+0.52,a+PI-0.52,16,Color(hue,0.7),2)
			g.diamond(hand,10,g.INK)
			_star(g,hand,8,hue)
	g.sprite(_sprite("oracle"),p,3,tint)

func _fall(g,p,t):
	# Shallow diagonal entry near the top edge keeps the rock below the HUD.
	var height=clampf(p.y-116,0,204)
	var side=1 if p.x<640 else -1
	var offset=Vector2(side*(176-height*0.42),-height)
	var head=p+offset*(1-t*t)
	var trail=offset.normalized()
	var across=trail.orthogonal()
	if not g.subtle:
		for i in range(12,0,-1):
			var at=head+trail*(i*6)+across*roundf(3*sin(t*24+i))
			if at.y<86 or at.distance_squared_to(g.hero)<23*23: continue
			var r=14-i
			g.diamond(at.round(),r,Color(g.RED,0.83-i*0.056))
			g.diamond(at.round(),maxf(1,r*0.55),Color(g.GOLD,0.94-i*0.068))
	var alpha=0.48 if head.distance_squared_to(g.hero)<36*36 else 1.0
	g.sprite(_sprite("rock"),head,3,Color(Color.WHITE,alpha))

# The keeper borrows this telegraph without requiring an oracle instance.
func meteor(g,p,r,progress,locked):
	var t=clampf(progress,0,1)
	var hue=g.RED if locked else g.GOLD
	g.draw_circle(p,r,Color(hue,0.14 if locked else 0.07))
	g.draw_arc(p,r,0,TAU,64,g.INK,6)
	if locked:
		g.draw_arc(p,r,0,TAU,64,hue,3)
	else:
		for i in 16:
			var a=i*PI/8
			g.draw_arc(p,r,a+0.04,a+0.35,5,hue,3)
	if t<1:
		g.draw_arc(p,r-6,-PI/2,TAU*(1-t)-PI/2,60,g.WHITE if locked else hue,2)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2)
		var tip=p+d*(r-15)
		for side in [-1,1]:
			g.draw_line(tip,tip+d.rotated(side*0.61)*13,hue,4)
	if p.distance_squared_to(g.hero)>28*28:
		g.diamond(p,11,g.INK)
		_star(g,p,10,hue)
	if locked: _fall(g,p,t)

func impact(g,p,r,progress):
	var t=clampf(progress,0,1)
	var size=r*(1-pow(1-t,3))
	g.draw_circle(p,r,Color(g.FLAME,0.15*(1-t)))
	if size>2:
		g.draw_arc(p,size,0,TAU,48,Color(g.GOLD,1-t),5)
		g.draw_arc(p,size*0.82,0,TAU,48,Color(g.RED,1-t),3)
	if g.subtle: return
	for i in 13:
		var d=Vector2.from_angle(TAU*i/13)
		var at=p+d*size*(0.60+(i%4)*0.11)+Vector2.UP*32*sin(t*PI)
		if at.distance_squared_to(g.hero)<25*25: continue
		var w=3+i%5
		g.draw_line(at,at-d*12,Color(g.FLAME,1-t),w)
		g.diamond(at,w,Color(g.WHITE,1-t))

func overlay(g):
	var s=g.star
	# A committed star keeps falling after its caster dies.
	if s.phase=="impact":
		impact(g,s.p,s.radius,s.progress)
		return
	if s.phase not in ["track","lock"]: return
	var locked=s.phase=="lock"
	if s.foe!=null:
		var dist=s.source.distance_to(s.p)
		if dist>s.radius+48:
			var d=s.source.direction_to(s.p)
			g.draw_dashed_line(s.source+d*42,s.p-d*(s.radius+3),Color(g.RED if locked else g.GOLD,0.65),2,8)
		if s.aligned:
			for i in 4:
				var a=PI/2*i
				g.draw_arc(s.source,40,a+0.44,a+1.13,8,g.INK,6)
				g.draw_arc(s.source,40,a+0.44,a+1.13,8,g.MINT,3)
	meteor(g,s.p,s.radius,s.progress,locked)

func clock(g):
	var s=g.star
	if s.phase not in ["track","lock"]: return
	var locked=s.phase=="lock"
	var text="落星锁定" if locked else ("假身引星" if s.lured else "落星追踪")
	var hue=g.RED if locked else g.GOLD
	g.mid(text,900,26,17,hue,true)
	g.mid("%.1f 秒"%(ceilf(maxf(s.left,0)*10)/10),900,49,16,g.WHITE,true)
