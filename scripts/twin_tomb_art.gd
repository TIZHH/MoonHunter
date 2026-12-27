extends RefCounted

const INK={"#":"080d24","b":"1f2850","s":"43669c","m":"3296a7","c":"60ffdc",
	"w":"fff7d9","a":"773244","o":"b95829","g":"ffb942","y":"ffe99a","v":"522b54"}
const GUARDIANS=[
	[
		"..#.........","..#c#.......","..#cm#......",
		"..#mwc##...#","..#mbmc####m","...#bbscmmsw",
		".###smccccwm",".#cmsbbb#bsc","..#cb#ww#bms",
		"...#m#cc##bm","..#scsbbsmmc",".#scb#wws##b",
		"#cbb#b#w#cc#","##bsc##mcccc",".#cmbccbbmwc",
		"..#bs##cbbmc","..#bm##smssc","..#sm###bbb#",
		".#bcbs#.####",".#wccw#.....",".######....."
	],
	[
		"..........#g",".#g#.....#gy",".#yg#..##goy",
		"#gyog##ogoga","#ggoaaoygoyo",".#gaogyvvgog",
		".#aggygggoya","#ggoa#ww#oag","#ygav#yg##ao",
		".#oagooooggw","#oga##oyy###","#yga#w#wagoo",
		"#goabww#aa##",".#gvv#yygggy","..#gvaooagog",
		".#bgvaooyogy",".#vbg##oggoa",".#goa###aoog",
		"#gygob#..###","#yyggg#.....","#######....."
	]
]
const TONES=[Color("65fadd"),Color("ffcd67")]
var beasts=[null,null]
var backdrop

func _beast(i):
	if beasts[i]!=null: return beasts[i]
	var rows=GUARDIANS[i]
	var n=rows[0].length()
	var img=Image.create(n*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in n:
			var key=rows[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(INK[key]))
			img.set_pixel(2*n-2-x,y,Color(INK[key]))
	beasts[i]=ImageTexture.create_from_image(img)
	return beasts[i]

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _shrine(img,x,y,cyan):
	var stone="26425c" if cyan else "50354e"
	var metal="5296a7" if cyan else "bb7748"
	var glow="70e6e3" if cyan else "ffd07d"
	for i in 4:
		var r=39-i*3
		_block(img,x-r,y-i*5,2*r,6,"0c1228")
		_block(img,x-r+1,y-i*5,2*r-2,2,stone)
	_block(img,x-23,y-71,46,56,"0a132b")
	for side in [-1,1]:
		var wall=x+side*20
		_block(img,wall-5,y-71,10,55,stone)
		_block(img,wall-4,y-68,2,53,metal)
		for top in [y-65,y-26]:
			_block(img,wall-7,top,14,7,"111831")
			_block(img,wall-7,top,14,2,metal)
		# Split stone doors with an incised lunar seal.
		var door=x+side*7
		_block(img,door-6,y-64,12,47,"202645")
		_block(img,door-5,y-63,9,42,"141e37")
		for j in range(-9,10):
			_block(img,x+side*(10-absi(j)),y-42+j,2,1,metal)
		_block(img,x+side*3,y-46,1,9,glow)
	for j in 25:
		var r=4+j+int(j*j/85)
		_block(img,x-r,y-94+j,2*r,1,"0c132a" if j%4==2 else stone)
		if j>7: _block(img,x-r+2,y-94+j,2,1,metal)
	_block(img,x-38,y-71,76,3,metal)
	_block(img,x-4,y-97,8,4,glow)

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=114002
	for y in 360:
		var c=Color("10122e").lerp(Color("495489"),clampf(y/87.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),c)
	for i in 125:
		_block(img,rng.randi_range(0,638),rng.randi_range(32,77),1,1,"a2b4e1")
	for j in range(-21,22):
		var r=roundi(sqrt(441-j*j))
		_block(img,320-r,60+j,r*2+1,1,"c1d8ee")
	for layer in 3:
		for x in 640:
			var y=roundi(76+layer*12+9*sin(layer*2+x*0.04)+4*cos(x*0.09))
			_block(img,x,y,1,360-y,["303863","232e55","101932"][layer])
		for i in 30:
			_block(img,rng.randi_range(0,620),rng.randi_range(62,73)+14*layer,rng.randi_range(12,54),1,"556187")
	for j in 16:
		for i in 23:
			var x=i*30-15*(j%2)
			var y=102+j*14
			_block(img,x,y,29,13,["152343","152541","172846"][rng.randi_range(0,2)])
			_block(img,x+1,y,27,1,"233756")
			_block(img,x+rng.randi_range(1,16),y+7,10,1,"1a2e4c")
	for side in [-1,1]:
		var x=320+side*254
		_shrine(img,x,136,side<0)
		for j in 9:
			var y=147+j*22
			var q=x+side*rng.randi_range(20,52)
			_block(img,q-8,y-13,16,19,"0b142e")
			_block(img,q-6,y-12,12,17,"2a3956")
			_block(img,q-1,y-10,3,9,"465375")
			_block(img,q-9,y+4,18,3,"111d35")
		for j in 130:
			var q=x+side*rng.randi_range(-45,62)
			var y=rng.randi_range(120,314)
			_block(img,q,y,2,rng.randi_range(4,10),"164152")
			if j%5==0: _block(img,q-1,y-2,4,3,"3e97ae" if side<0 else "a16953")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if backdrop==null: backdrop=_paint()
	g.draw_texture_rect(backdrop,g.SCREEN,false)
	if g.subtle: return
	for i in 24:
		var t=fmod(g.elapsed*0.29+i*0.73,1.0)
		var x=100+(i%2)*1080+roundf(79*sin(i*7+t*1.6))
		var y=300+i*13-48*t
		g.draw_rect(Rect2(x,y,4,6),Color(TONES[i%2],sin(t*PI)*0.6))

func enemy(g,e,p,tint):
	var slot=e.tomb_slot
	var revived=e.get("tomb_copy",false)
	var hue=TONES[slot]
	var run=0 if g.subtle or e.ice>0 else roundi(3*sin(g.elapsed*18+e.phase))
	for side in [-1,1]:
		var paw=p+Vector2(14*side,17+side*run)
		g.draw_rect(Rect2(paw-Vector2(6,4),Vector2(12,9)),g.INK)
		g.draw_rect(Rect2(paw-Vector2(4,2),Vector2(8,4)),hue)
	if revived: tint=tint*Color("b4b4ec")
	g.sprite(_beast(slot),p,2,tint)
	var top=p+Vector2(0,-31 if p.y>g.FIELD.position.y+53 else 31)
	var other=g.tomb.members[1-slot]
	if other!=null and absf(other.p.x-e.p.x)<55 and absf(other.p.y-e.p.y)<48:
		var above=e.p.y<other.p.y or (e.p.y==other.p.y and slot==0)
		top.y=clampf(p.y+(-31 if above else 31),g.FIELD.position.y+7,g.FIELD.end.y-7)
	g.draw_rect(Rect2(top-Vector2(25,5),Vector2(50,10)),g.INK)
	g.draw_rect(Rect2(top-Vector2(23,3),Vector2(46*clampf(float(e.hp)/e.maxhp,0,1),6)),hue)
	if revived:
		g.diamond(top+Vector2(-26,0),7,g.INK)
		g.diamond(top+Vector2(-26,0),4,Color("ce99ff"))

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<22: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.64)*10
		g.draw_line(q,p,g.INK,5)
		g.draw_line(q,p,c,2)

func _ghost(g,f):
	var p=f.ghost
	var color=TONES[f.down_slot]
	var remaining=clampf(1.0-f.progress,0,1)
	var shift=0 if g.subtle else roundi(3*sin(g.elapsed*6))
	g.draw_circle(p,29,Color("0b1434b8"))
	g.sprite(_beast(f.down_slot),p+Vector2(0,shift),2,Color(color,0.57))
	g.draw_arc(p,30,0,TAU,32,g.INK,6)
	if remaining>0.001:
		g.draw_arc(p,30,-PI/2,TAU*remaining-PI/2,38,color if f.left>0.7 else g.RED,4)
	if g.subtle: return
	for i in 6:
		var t=fposmod(g.elapsed*0.92+i/6.0,1)
		var q=p+Vector2(19*sin(i*8+t),12-t*45)
		g.diamond(q,3,Color(color,1-t))

func _partner(g,at,d,r,sub,color):
	var side=d.orthogonal()
	match sub:
		g.CROW:
			for i in 3:
				var edge=d.rotated(i*PI/3)*9
				g.draw_line(at-edge,at+edge,color,3)
		g.FOX:
			var cut=side*r*0.7+d*12
			g.draw_line(at-cut,at+cut,color,6)
			g.draw_line(at-cut*0.86,at+cut*0.86,g.WHITE,2)
		g.WOLF:
			g.diamond(at,10,color)
			g.diamond(at+Vector2.DOWN*2,5,g.GOLD)
			g.draw_line(at,at-d*7+Vector2.UP*16,color,4)
		g.STAG:
			var a=at-d*15+side*9
			var b=at-d*2-side*5
			g.draw_line(a,b,color,4)
			g.draw_line(b,2*at-b,color,4)
			g.draw_line(2*at-b,2*at-a,color,4)

# Use the same extended endpoints for the preview and the finishing sweep.
func _sweep(g,a,b,r,active):
	var s=g.soul
	var length=a.distance_to(b)
	if length<1.0: return
	var d=a.direction_to(b)
	var sub=s.partner if active else g.pair[1-g.hand]
	var color=g.HUES[sub] if sub>=0 else g.MINT
	var t=clampf(1-s.flash/s.rules.flash,0,1) if active else 0.0
	var opacity=1-t*0.85
	g.draw_line(a,b,Color(color,0.27*opacity if active else 0.09),2*r)
	for side in [-1,1]:
		var edge=d.orthogonal()*r*side
		if active: g.draw_line(a+edge,b+edge,Color(color,opacity),4)
		else: g.draw_dashed_line(a+edge,b+edge,Color(g.MINT,0.76),2,8)
		var center=a if side==-1 else b
		var angle=d.angle()-PI/2*side
		g.draw_arc(center,r,angle,angle+PI,18,Color(color if active else g.MINT,opacity*0.78),2)
	if not active:
		g.draw_dashed_line(a,b,Color(color,0.78),2,11)
		return
	var lead=g.HUES[s.owner] if s.owner>=0 else g.WHITE
	g.draw_line(a,b,Color(lead,opacity),8)
	g.draw_line(a,b,Color(g.WHITE,opacity),3)
	var count=clampi(ceili(length/75),2,12)
	for i in count:
		var u=(i+(0.5 if g.subtle else t))/count
		_partner(g,a.lerp(b,u),d,r,sub,Color(color,opacity))

func world(g):
	var f=g.tomb
	var s=g.soul
	if s.flash>0: _sweep(g,s.a,s.b,s.width,true)
	if f.phase=="pair":
		var a=f.members[0]
		var b=f.members[1]
		if a==null or b==null or a.p.distance_to(b.p)<45: return
		var mid=a.p.lerp(b.p,0.5)
		var ready=s.can_cast(g)
		for i in 2:
			var p=f.members[i].p
			g.draw_dashed_line(p,mid,Color(TONES[i],0.78 if ready else 0.5),2,8)
			if ready and p.distance_to(mid)>43:
				var t=0.72 if g.subtle else 0.52+0.33*fposmod(g.elapsed*1.8,1)
				_arrow(g,p.lerp(mid,t),p.direction_to(mid),TONES[i])
		g.diamond(mid,7,g.INK)
		g.diamond(mid,5,g.GOLD)
		g.diamond(mid,3,g.MINT)
	elif f.phase=="down" and f.down_slot>=0:
		var line=g.soul.preview(g)
		if line.size()>=3: _sweep(g,line[0],line[1],line[2],false)
		_ghost(g,f)
		var other=f.members[1-f.down_slot]
		if other==null or not s.can_cast(g): return
		var d=other.p.direction_to(f.ghost)
		var length=other.p.distance_to(f.ghost)
		if length<80: return
		var steps=clampi(floori(length/55),2,8)
		for j in steps:
			var t=0.5 if g.subtle else fposmod(g.elapsed*1.9,1)
			_arrow(g,other.p+d*(30+(length-60)*(j+t)/steps),d,g.GOLD)

func overlay(g):
	var f=g.tomb
	if f.phase=="pair" and g.soul.can_cast(g):
		var a=f.members[0].p
		var b=f.members[1].p
		var p=a.lerp(b,0.5)
		if p.distance_to(g.hero)>33 and a.distance_to(b)>85:
			g.draw_circle(p,13,g.INK)
			g.draw_arc(p,12,0,TAU,16,g.GOLD,2)
			g.mid("E",p.x,p.y+6,16,g.GOLD,true)
		return
	if f.phase!="down" or f.down_slot<0: return
	var e=f.members[1-f.down_slot]
	if e==null: return
	var ready=g.soul.can_cast(g)
	for i in 4:
		var angle=i*PI/2+PI/4
		var at=e.p+Vector2.from_angle(angle)*30
		if g.hero.distance_to(at)<25: continue
		g.draw_arc(e.p,30,angle-0.22,angle+0.22,6,g.INK,6)
		g.draw_arc(e.p,30,angle-0.22,angle+0.22,6,g.GOLD if ready else g.MINT,3)
	if ready:
		for side in [1,-1]:
			var q=e.p+Vector2.RIGHT*side*40
			if not g.FIELD.has_point(q) or q.distance_to(g.hero)<35 or q.distance_to(f.ghost)<40: continue
			g.draw_circle(q,12,g.INK)
			g.mid("E",q.x,q.y+6,16,g.GOLD,true)
			break
	for side in [-1,1]:
		var p=f.ghost+Vector2.DOWN*side*47
		if p.y<144 or p.y>594 or p.distance_to(g.hero)<49 or p.distance_to(e.p)<56: continue
		g.draw_rect(Rect2(p-Vector2(40,12),Vector2(80,24)),Color("081123e8"))
		var hue=g.RED if f.left<0.7 else TONES[f.down_slot]
		g.mid("复生 %.1f"%(ceilf(f.left*10)/10),p.x,p.y+5,15,hue,true)
		break

func hud(g,show_hint=true):
	var f=g.tomb
	var s=g.soul
	var msg=""
	var c=g.GOLD
	if f.phase=="down" and f.down_slot>=0:
		c=g.RED if f.left<0.7 else g.MINT
		g.mid("复生倒计时",896,25,16,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
		var name="金兽" if f.down_slot==0 else "青兽"
		msg="击杀"+name+" · "+g.MASKS[g.pair[1-g.hand]]+"沿线反扫"
		if s.can_cast(g): msg="E 拉近"+name+" · 复生前击杀触发反扫"
		elif g.card_cd<=0: msg="靠近并瞄准"+name+"按 E 拉向残影"
		if f.left<0.7: msg="快击杀"+name+" · 复生前触发反扫"
	elif s.notice_left>0:
		c=g.MINT
		msg=s.notice
	elif f.phase=="pair" and s.can_cast(g):
		msg="E 聚拢双兽 · 首只倒下后 %.1f 秒内再杀可反扫"%f.rules.window
	elif f.notice_left>0: msg=f.notice
	elif f.phase=="spent" and f.revived: msg="已残血复生 · 不会再复生"
	elif f.phase=="pair" or (f.phase=="idle" and f.index==0):
		msg="先压低双兽血量 · 首只倒下后 %.1f 秒内击杀另一只"%f.rules.window
	if show_hint and not msg.is_empty(): g.draw_encounter_label(msg,c)
