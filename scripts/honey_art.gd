extends RefCounted

const INKS={"#":"0a0b22","v":"27204b","p":"52327d","l":"aa70cc","i":"f0afdf",
	"o":"a24929","a":"ee882f","y":"ffd153","w":"fff6cc","b":"7f9fce","c":"d3f8ff"}
# Half of a veiled beekeeper with a tiered straw skep for a hood.
const KEEPER=[
	".........###",".......##yww","......#oyyyy",".....##aoooo",
	"....#oywwwyy","....#ayyyyaa","...#aooooooo","..#wywwwwyyy",
	".#yayyyyyyaa","##oooooooooo","..#olv######","..#opv##ww##",
	"..#opv##yy##","..#opvv#####","..#ovppvvvvv",".#avlpppvyoy",
	".#y#vvplp#yw","#pp#vppplp#y","#vv#vpppplp#","###vpyppvplp",
	"...#vpaapvpp","..#vvppoyyyy","..#pvvppaaaa",".#pvppvvpppp",
	".#vppyyoooaa","..###vv#####",".....###...."
]
const DRONE=[
	"...##...##...","..#cw#.#wc#..","..#bc###cb#..",
	"...##yyy###..","..#ay#yy#yy#.",".#oay#yy#w###",
	"##oya#ya#yy#.","..###ooo###..",".....###....."
]
const PETALS=[
	["312659","624394","ae73c8","ffdda2"],
	["193b65","286d92","7ad8da","ffebb0"],
	["482861","913a81","eb80a3","ffd364"]
]
var sprites={}
var meadow

func _stamp(kind):
	if sprites.has(kind): return sprites[kind]
	var keeper=kind=="keeper"
	var rows=KEEPER if keeper else DRONE
	var span=rows[0].length()
	var img=Image.create(2*span-1 if keeper else span,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in span:
			var key=rows[y][x]
			if key==".": continue
			var ink=Color(INKS[key])
			if kind=="mint" and key in ["a","y","o"]: ink=Color("69f0d0") if key=="y" else Color("268ca9")
			img.set_pixel(x,y,ink)
			if keeper: img.set_pixel(2*span-2-x,y,ink)
	sprites[kind]=ImageTexture.create_from_image(img)
	return sprites[kind]

func _box(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _flower(img,x,y,r,hue):
	# Five folded petals on a tilted plane. Keep their pale centres at the
	# edge of the meadow, away from ground warnings and bright missiles.
	for i in 5:
		var d=Vector2.from_angle(1.257*i-PI/2)
		for j in r:
			var a=roundi(x+d.x*j)
			var b=roundi(y+d.y*j*0.84)
			var w=1+roundi(sin(PI*j/r)*r*0.32)
			_box(img,a-w,b-w,2*w+1,2*w+1,hue[0])
			_box(img,a-w+1,b-w,2*w-1,2*w,hue[2] if j>r*0.67 else hue[1])
	_box(img,x-2,y-1,5,3,hue[0])
	_box(img,x-1,y-2,3,3,hue[3])

func _hive(img,x,y):
	for j in 18:
		_box(img,x-2,y-18+j,4,1,"14182e")
		_box(img,x-1,y-18+j,1,1,"8e604a")
	for j in 6:
		var w=[6,10,13,15,13,9][j]
		_box(img,x-w-1,y+5*j,2*w+3,6,"2f1935")
		_box(img,x-w,y+5*j,2*w+1,4,"8e4436")
		_box(img,x-w+1,y+5*j,roundi(1.5*w),3,"c5783a")
		_box(img,x-w+3,y+5*j,5,1,"ffce65")
	_box(img,x-4,y+15,9,8,"eb9635")
	_box(img,x-3,y+16,7,7,"2e182c")
	_box(img,x-2,y+15,5,1,"2e182c")
	_box(img,x-7,y+29,3,7,"f6ac35")
	_box(img,x+2,y+29,2,3,"f6ac35")

func _valley():
	var rng=RandomNumberGenerator.new()
	rng.seed=93684
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	for y in 360:
		var col=Color("11163b").lerp(Color("774c8f"),clampf((y-29)/64.0,0,1))
		if y>90: col=Color("172646").lerp(Color("101732"),clampf((y-109)/107.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),col)
	for i in 105:
		_box(img,rng.randi_range(0,639),rng.randi_range(32,78),1,1,"ffcfa5")
	for y in range(-20,21):
		var r=roundi(sqrt(400-y*y))
		_box(img,155-r,58+y,2*r+1,1,"ffdbab")
	for i in 20:
		_box(img,rng.randi_range(71,174),rng.randi_range(61,79),rng.randi_range(12,51),1,"b88198")
	for x in 640:
		var crest=79+roundi(6*cos(x*0.034)+3*sin(x*0.126))
		_box(img,x,crest,1,93-crest,"393364")
		var bank=89+roundi(5*sin(x*0.07)+4*cos(x*0.19))
		_box(img,x,bank,1,103-bank,"201e48")
	for i in 1450:
		var x=rng.randi_range(25,615)
		var y=rng.randi_range(105,313)
		_box(img,x,y,rng.randi_range(2,10),1,"21304c" if i%3 else "182442")
		if i%3==1:
			_box(img,x-2,y-2,3,2,"3e345d")
			_box(img,x+2,y-3,2,2,"235069")
	for side in [-1,1]:
		var edge=319+side*317
		for j in 84:
			var h=48+roundi(j*0.22+4*sin(j*0.06))
			_box(img,edge-j*side,h,2,9-floori(j/12),"11152e")
		_hive(img,edge-side*62,77)
		for y in 280:
			var w=14+roundi(5*sin(y*0.045)+6*cos(y*0.016))
			var x=0 if side<0 else 640-w
			_box(img,x,y+42,w,1,"101329")
			_box(img,edge-side*(w-6),y+42,3,1,"39234a")
	for i in 530:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(89,103) if i%2 else rng.randi_range(305,341)
		if i%4==0:
			x=rng.randi_range(0,25)
			if i%8: x=639-x
			y=rng.randi_range(74,326)
		for j in 7:
			var dx=rng.randi_range(-11,11)
			for k in 8:
				_box(img,x+roundi(dx*k/8.0),y-k,2,3,"1c4860" if j%2 else "172745")
		if i%3==0 and not (y<116 and (abs(x-65)<18 or abs(x-574)<18)):
			_flower(img,x,y,rng.randi_range(3,7),PETALS[rng.randi_range(0,2)])
	for i in 27:
		_flower(img,5+24*i,319+rng.randi_range(-4,7),rng.randi_range(8,14),PETALS[i%3])
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if meadow==null: meadow=_valley()
	g.draw_texture_rect(meadow,g.SCREEN,false)
	if g.subtle: return
	for i in 24:
		var t=fposmod(g.elapsed*0.21+i*0.618,1.0)
		var at=Vector2(32+i*51+16*sin(i+t*6),605-97*t if i%2 else 206-96*t)
		g.draw_rect(Rect2(at.round(),Vector2(3,3)),Color("fed78c",sin(PI*t)*0.63))

func enemy(g,e,p,tint):
	var side=1 if p.x<g.hero.x else -1
	var bob=0 if g.subtle else roundf(2*sin(g.elapsed*7))
	var cap=p+Vector2(side*24,-15+bob)
	var foot=p+Vector2(side*19,25)
	g.draw_line(cap,foot,g.INK,7)
	g.draw_line(cap,foot,g.GOLD,3)
	g.draw_arc(cap,9,0,TAU,6,g.INK,7)
	g.draw_arc(cap,9,0,TAU,6,g.GOLD,3)
	g.diamond(cap,4,g.WHITE)
	g.sprite(_stamp("keeper"),p+Vector2(0,bob),2,tint)
	g.diamond(p+Vector2(0,5+bob),5,g.GOLD)

func _arrow(g,p,dir,hue):
	for side in [-1,1]:
		var tail=p-dir.rotated(0.59*side)*13
		g.draw_line(tail,p,g.INK,6)
		g.draw_line(tail,p,hue,3)

func _hue(g,f):
	if f.phase=="return": return g.MINT
	if f.phase=="warn": return g.GOLD
	return g.RED

func draw(g):
	var f=g.honey
	if f.phase in ["idle","rest"]: return
	var hue=_hue(g,f)
	var locked=f.phase in ["lock","dash"]
	var finish=f.end if locked else f.target
	var d=f.p.direction_to(finish)
	var length=f.p.distance_to(finish)
	var reach=f.radius+g.PLAYER_RADIUS
	if f.phase=="return":
		g.draw_circle(f.target,f.rules.blast,Color(g.MINT,0.09))
		g.draw_arc(f.target,f.rules.blast,0,TAU,40,Color(g.MINT,0.76),2)
	if locked and length>=2:
		g.draw_line(f.p,finish,Color(hue,0.19),reach*2)
		var side=d.orthogonal()*reach
		for v in [side,-side]:
			g.draw_line(f.p+v,finish+v,g.INK,6)
			g.draw_line(f.p+v,finish+v,hue,3)
		g.draw_arc(finish,reach,d.angle()-PI/2,d.angle()+PI/2,16,hue,3)
	if length<36: return
	g.draw_dashed_line(f.p,finish,g.INK,5,9)
	g.draw_dashed_line(f.p,finish,hue,2,9)
	if length>95:
		var steps=ceili(length/155)
		var slide=0.5 if g.subtle else fposmod(g.elapsed*1.7,1)
		for i in steps:
			var at=f.p.lerp(finish,(i+0.26+slide*0.59)/steps)
			_arrow(g,at,d,hue)

func _pollen(g,f,hue):
	var p=f.target
	var size=30
	if f.phase=="return" and f.victim!=null: size=maxi(27,int(f.victim.r+10))
	# Petals and centre stay attached to the carrier. The marker vanishes
	# on lock: the fixed lights on the red lane then take over.
	if f.lured and f.phase!="return": hue=g.GOLD
	for i in 4:
		var a=i*PI/2
		g.draw_arc(p,size,a+0.41,a+1.16,7,g.INK,6)
		g.draw_arc(p,size,a+0.41,a+1.16,7,hue,3)
	var badge=p+Vector2.UP*(size+19)
	if badge.y<91 or (g.manual and g.cursor.distance_to(badge)<23):
		badge=p+Vector2((1 if p.x<640 else -1)*(size+19),0)
	if badge.distance_to(f.p)<34 or badge.distance_to(g.hero)<28: return
	g.draw_circle(badge,14,g.INK)
	for i in 5:
		var petal=badge+Vector2.from_angle(i*TAU/5-PI/2)*8
		g.diamond(petal,5,hue)
	g.diamond(badge,5,g.WHITE)

func overlay(g):
	var f=g.honey
	if f.phase in ["idle","rest"]: return
	var hue=_hue(g,f)
	var friendly=f.phase=="return"
	var held=f.phase in ["warn","lock"]
	if f.marked() or friendly: _pollen(g,f,hue)
	var reach=f.radius+g.PLAYER_RADIUS
	var dir=f.dir
	if f.phase in ["warn","chase","return"]: dir=f.p.direction_to(f.target)
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var tint=Color.WHITE if f.p.distance_to(g.hero)>34 else Color(1,1,1,0.55)
	var tex=_stamp("mint" if friendly else "bee")
	# Flanking bees are cosmetic and remain inside the collision halo.
	g.draw_circle(f.p,reach,Color(hue,0.14))
	g.draw_arc(f.p,reach,0,TAU,32,g.INK,6)
	g.draw_arc(f.p,reach,0,TAU,32,hue,3)
	if held and f.progress<1:
		g.draw_arc(f.p,reach+4,-PI/2,TAU*(1-f.progress)-PI/2,32,g.WHITE,3)
	if not g.subtle:
		for i in 5:
			var a=i*TAU/5+g.elapsed*3
			var at=f.p+Vector2.from_angle(a)*(19+sin(6*g.elapsed+i)*3)
			g.sprite(tex,at,1,tint,dir.x<0)
	g.sprite(tex,f.p+Vector2(0,2),2,tint,dir.x<0)
	var tip=f.p+dir*(reach+7)
	if tip.distance_to(g.hero)>23: _arrow(g,tip,dir,hue)

func hud(g,top_free=true):
	var f=g.honey
	if f.phase=="idle":
		if f.reason=="bait" and g.live_decoy()==null: return
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.GOLD)
		elif f.index==0: g.draw_encounter_label("身上有花粉时 · 按住左键打敌人，把蜂群引过去",g.GOLD)
		return
	var title="花粉标记"
	var msg=f.hint
	var hue=_hue(g,f)
	match f.phase:
		"chase": title="蜂群追击"
		"lock": title="锁定直线"
		"dash": title="蜂群突袭"
		"return": title="花粉转移"
		"rest":
			if f.reason=="bait":
				if g.live_decoy()==null: return
				if g.dash_cd>0:
					g.draw_encounter_label("假身已收蜂，冲刺冷却中",g.GOLD)
					return
			if f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT if f.owner>=0 else g.GOLD)
			return
	if f.marked():
		if f.lured: title="假身引蜂"
		elif g.next_card()==g.BAIT and g.card_cd<=0:
			msg="按 E 留下假身引蜂 · 先走开，收蜂后再冲刺"
		elif g.next_card()==g.WIND and g.card_cd<=0 and f.p.distance_to(g.hero)<=g.WIND_REACH:
			msg="蜂群已在范围内 · 按 E 聚风反吹"
		elif f.phase=="chase" and f.p.distance_to(g.hero)<=f.radius+g.PLAYER_RADIUS+f.rules.speed*0.40:
			title="蜂群近身"
			msg="按空格冲过蜂群" if g.dash_cd<=0 else "快远离红圈 · 手瞄打敌转移花粉"
		elif f.phase=="chase" and f.armed:
			msg="普攻手瞄转移花粉 · 也能让追兵挡蜂"
	elif f.phase=="return" and not g.honey_sting.marked.is_empty():
		msg="花粉已转移 · 青花标记的敌人会被蜂刺击中"
	if top_free:
		g.mid(title,896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not msg.is_empty(): g.draw_encounter_label(msg,hue,g.hero.y<504 and minf(f.target.y,f.p.y)<164)
