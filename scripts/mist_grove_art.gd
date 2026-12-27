extends RefCounted

const COLORS={"#":"090a21","n":"191a39","b":"44416e","c":"938ab2","w":"fff9d9",
	"i":"fff5a5","a":"ffa560","o":"be5246","v":"7f3652","p":"46305e"}
const CAPS=[
	"........###........","......##iii##......","....##iaaaaai##....",
	"...#iaawwaaaaai#...","..#iaawwwaaoowai#..","..#aaawwaaoowwwa#..",
	".#iwaaaaaoooowaoa#.",".#wwaooowwoooooww#.","#iwaooowwwoovvoooi#",
	"#ooooovooooovvvvoo#","#v#####vvvvv#####v#","#biiiib#####biiiib#",
	".#bbaiaaaaaaaiabb#.","..##bbwwwwwwwbb##..","....##cwcccwc##....",
		".....#cw#cc#c#.....",".....#bw#cw#c#.....",".....#bccwwwc#.....",
		"....#bcccwcccb#....","...#bcbccbcbccb#...","...#############..."
]
const LIT={"i":"e4fff2","a":"67ffde","o":"21c7bc","v":"287d99","c":"99cbdc"}
const DUSK=Color("a69ad8")
const ARC=Color("c5a3ff")
var textures={}
var grove

func _cap(state):
	if textures.has(state): return textures[state]
	var img=Image.create(CAPS[0].length(),CAPS.size(),false,Image.FORMAT_RGBA8)
	for y in CAPS.size():
		for x in CAPS[y].length():
			var k=CAPS[y][x]
			if k==".": continue
			var c=COLORS[k]
			if state=="lit": c=LIT.get(k,c)
			if state=="lock": c={"a":"ff645c","o":"cb2346","v":"921b47"}.get(k,c)
			img.set_pixel(x,y,Color(c))
	textures[state]=ImageTexture.create_from_image(img)
	return textures[state]

func _box(img,x,y,w,h,col):
	img.fill_rect(Rect2i(x,y,w,h),Color(col))

func _flora(img,x,y,rng):
	for i in 13:
		var h=rng.randi_range(5,16)
		var shift=rng.randi_range(-16,16)
		var hue=["17335a","19485c","223957","20636d"][i%4]
		for j in h:
			var t=float(j)/h
			_box(img,x+roundi(shift*t),y-j-roundi(sin(t*PI)*3),3,2,hue)
	for i in 3:
		var at=x+rng.randi_range(-8,9)
		var height=rng.randi_range(6,16)
		var r=roundi(height*0.48)
		_box(img,at-1,y-height,3,height,"5475a1")
		_box(img,at,y-height,1,height,"7b99b3")
		for j in r:
			var w=roundi(sqrt(r*r-j*j))
			_box(img,at-w,y-height-j,2*w,1,"62458c" if i%2 else "3264a0")
		_box(img,at-r,y-height,r*2,1,"af96ef" if i%2 else "7cbfdb")
		_box(img,at-2,y-height-r+2,2,2,"bbd2e8")

func _paint():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=103506
	img.fill(Color("101631"))
	# Tree silhouettes fade into horizontal banks of lavender mist.
	for y in range(35,128):
		var sky=Color("132042").lerp(Color("48548c"),float(y-35)/93)
		img.fill_rect(Rect2i(0,y,640,1),sky)
	for i in 44:
		var x=rng.randi_range(0,634)
		var w=rng.randi_range(2,8)
		for y in range(33,125):
			var bend=roundi(sin(y*0.045+i)*5)
			_box(img,x+bend,y,w,1,"222d55" if i%2 else "161e43")
			if y<69: _box(img,x+bend+67-y,y,3,1,"252e58")
	for i in 130:
		var x=rng.randi_range(-42,640)
		var y=rng.randi_range(56,118)
		_box(img,x,y,rng.randi_range(16,83),rng.randi_range(1,3),"35416d" if i%2 else "404a7e")
	for x in 640:
		var y=roundi(83+8*sin(x*0.035)+4*sin(x*0.1))+rng.randi_range(-3,2)
		_box(img,x,y,1,330-y,"172542")
		_box(img,x,y+6,1,316-y,"111d36")
	for i in 1000:
		var x=rng.randi_range(4,634)
		var y=rng.randi_range(88,330)
		var c=["152b46","182a42","1c2545","0e172f"][i%4]
		for j in 3: _box(img,x+j*2,y-j,5,2,c)
	for side in [0,1]:
		for i in 12:
			var x=rng.randi_range(8,33)
			_flora(img,x if side==0 else 640-x,64+i*23,rng)
	for i in 18:
		_flora(img,i*37,330+rng.randi_range(-6,6),rng)
		if i%3==0: _flora(img,i*37+31,71,rng)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if grove==null: grove=_paint()
	g.draw_texture_rect(grove,g.SCREEN,false)
	if g.subtle: return
	for i in 16:
		var x=fposmod(i*87+g.elapsed*10,1420)-140
		var y=112+i%6*8
		g.draw_rect(Rect2(x,y,124,4),Color("a09de921"))
		var p=Vector2(59+i*73,330+227*sin(i*7.2+g.elapsed*0.16))
		g.draw_rect(Rect2(p,Vector2(3,3)),Color("a1c9ff80"))

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<25: return
	for side in [-1,1]:
		var start=p-d.rotated(side*0.58)*11
		g.draw_line(start,p,g.INK,6)
		g.draw_line(start,p,c,3)

func _shot(g,f,n):
	if n.dir.length_squared()<0.01: return
	var lock=f.phase=="lock"
	var start=n.p+n.dir*(f.rules.radius+5)
	var end=n.p+n.dir*(f.rules.speed*1.5)
	if not lock:
		g.draw_dashed_line(start,start+n.dir*50,Color(g.GOLD,0.7),2,6)
		_arrow(g,start+n.dir*53,n.dir,g.GOLD)
		return
	g.draw_line(start,end,Color(g.RED,0.12),g.SHOT_HIT_RADIUS*2)
	g.draw_line(start,end,Color(g.INK,0.75),4)
	g.draw_dashed_line(start,end,g.RED,2,8)
	for j in 3: _arrow(g,start.lerp(end,0.2+j*0.34),n.dir,g.RED)

func _connect(g,a,b,color,amount):
	var d=a.direction_to(b)
	if a.distance_to(b)<62: return
	var start=a+d*29
	var end=b-d*29
	g.draw_line(start,end,g.INK,6)
	if amount<0:
		g.draw_dashed_line(start,end,color,3,6)
		return
	g.draw_line(start,end,Color(color,0.65),3)
	_arrow(g,start.lerp(end,0.62),d,color)
	if not g.subtle:
		var q=start.lerp(end,amount)
		g.diamond(q,6,color)
		g.diamond(q,3,g.WHITE)

func _arc(g,a,b,t):
	var d=a.direction_to(b)
	var n=d.orthogonal()
	var start=a+d*30
	var end=b-d*30
	var prev=start
	for j in range(1,11):
		var p=start.lerp(end,j/10.0)
		if j<10: p+=n*(5 if j%2 else -5)
		g.draw_line(prev,p,g.INK,6)
		g.draw_line(prev,p,ARC,3)
		prev=p
	var mid=a.lerp(b,0.5)
	if mid.distance_to(g.hero)<39: mid=a.lerp(b,0.27)
	g.diamond(mid,15,g.INK)
	g.diamond(mid,12,ARC)
	g.draw_line(mid+Vector2(3,-8),mid+Vector2(-3,1),g.INK,3)
	g.draw_line(mid+Vector2(-3,1),mid+Vector2(3,-1),g.INK,3)
	g.draw_line(mid+Vector2(3,-1),mid+Vector2(-3,8),g.INK,3)
	if t>=0:
		_arrow(g,start.lerp(end,0.73),d,ARC)
		if not g.subtle: g.diamond(start.lerp(end,t),4,g.WHITE)

func _partner(g,n):
	return n.partner if n.state=="lit" else g.pair[1-g.hand]

var depth=PackedInt32Array()
var relays=PackedInt32Array()

func _links(g,f):
	# Measure hops only through living mushrooms. Keep separate clusters
	# unlit until the player actually points at a second starting cap.
	var size=f.caps.size()
	if depth.size()!=size: depth.resize(size)
	if relays.size()!=size: relays.resize(size)
	depth.fill(-1)
	for i in size:
		var n=f.caps[i]
		relays[i]=_partner(g,n)
		if n.state=="lit" or (n.state=="wild" and g.bloom.preview(g,n)): depth[i]=0
	for level in size:
		for i in size:
			if depth[i]!=level: continue
			for j in size:
				if depth[j]>=0 or f.caps[j].state!="wild": continue
				if f.caps[i].p.distance_to(f.caps[j].p)<=f.rules.link or f.bridge(f.caps[i],f.caps[j],relays[i]):
					depth[j]=level+1
					relays[j]=relays[i]
	for i in size:
		var a=f.caps[i]
		if a.state=="spent": continue
		for j in range(i+1,size):
			var b=f.caps[j]
			if b.state=="spent": continue
			if a.p.distance_to(b.p)>f.rules.link:
				var forward=depth[i]>=0 and (depth[j]<0 or depth[i]<depth[j])
				if f.bridge(a,b,relays[i] if forward else relays[j]):
					var spark=-1 if depth[i]==depth[j] else fmod(g.elapsed*1.7,1.0)
					if forward: _arc(g,a.p,b.p,spark)
					else: _arc(g,b.p,a.p,spark)
				continue
			if depth[i]==depth[j]:
				if a.state=="wild": _connect(g,a.p,b.p,DUSK,-1)
				continue
			var t=fmod(g.elapsed*1.7,1.0)
			if depth[i]<depth[j]: _connect(g,a.p,b.p,g.MINT,t)
			else: _connect(g,b.p,a.p,g.MINT,t)
	for n in f.caps:
		if n.state!="lit": continue
		var t=clampf(1.0-n.left/maxf(0.001,n.duration),0,1)
		var r=f.rules.blast
		g.draw_circle(n.p,r,Color(g.MINT,0.075))
		g.draw_arc(n.p,r,0,TAU,48,Color(g.MINT,0.68),2)
		if not g.subtle: g.draw_arc(n.p,27+(r-27)*t,0,TAU,40,g.MINT,2)
		for origin in f.caps:
			if origin.p==n.from:
				if f.bridge(origin,n,n.partner): _arc(g,n.from,n.p,t)
				else: _connect(g,n.from,n.p,g.MINT,t)
				break

func _paint_cap(g,f,n):
	if n.state=="spent":
		var c=Color("815367") if n.shot else Color("338b8c")
		for j in 5:
			var q=n.p+Vector2.from_angle(TAU*j/5)*16
			g.draw_rect(Rect2(q,Vector2(5,4)),c)
		g.draw_rect(Rect2(n.p-Vector2(7,4),Vector2(14,7)),c)
		return
	var lit=n.state=="lit"
	var lock=f.phase=="lock"
	var c=g.MINT if lit else (g.RED if lock else g.GOLD)
	var stage="lit" if lit else ("lock" if lock else "wild")
	var scale=3.0
	if not g.subtle:
		if not lit and f.phase=="grow": scale=2+minf(1,f.progress*6)
		if lit: scale+=0.5*(1-n.left/maxf(n.duration,0.001))
	g.draw_circle(n.p,f.rules.radius,Color(g.INK,0.83))
	g.sprite(_cap(stage),n.p-Vector2(0,3),scale)
	g.draw_arc(n.p,f.rules.radius+4,0.45,PI-0.45,18,c,3)
	if lit and n.partner>=0:
		g.diamond(n.p-Vector2(0,16),8,g.INK)
		g.diamond(n.p-Vector2(0,16),6,g.HUES[n.partner])

func world(g):
	var f=g.mist
	if f.phase=="idle": return
	_links(g,f)
	for i in f.caps.size():
		var n=f.caps[i]
		# The locked red direction always wins. Before lock leave the teal
		# propagation arrows clear of the opposing yellow track.
		if n.state=="wild" and (f.phase=="lock" or depth[i]<0): _shot(g,f,n)
	for n in f.caps: _paint_cap(g,f,n)

func overlay(g):
	var f=g.mist
	if f.phase not in ["grow","lock"]: return
	for n in f.caps:
		if n.state!="wild": continue
		var focus=g.bloom.preview(g,n)
		var color=g.MINT if focus else (g.RED if f.phase=="lock" else g.GOLD)
		for i in 4:
			var angle=i*PI/2+PI/4
			var q=n.p+Vector2.from_angle(angle)*(f.rules.radius+7)
			if q.distance_to(g.hero)<21: continue
			if focus: _arrow(g,q,-Vector2.from_angle(angle),color)
			else:
				g.diamond(q,5,g.INK)
				g.diamond(q,3,color)

func hud(g,show_hint=true):
	var f=g.mist
	var b=g.bloom
	var c=g.MINT
	var msg=""
	if f.phase in ["grow","lock"]:
		var lock=f.phase=="lock"
		c=g.RED if lock else g.GOLD
		var title="喷孢锁定" if lock else "雾菇生长"
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
		if not show_hint: return
		var count=b.skill_count(g)
		var sub=g.pair[1-g.hand]
		var bonus=g.MASKS[sub]+b.rules.verbs[sub]
		var aim="按住左键瞄菇"
		if lock: aim="避红线 · 左键打菇"
		elif f.lured: aim="假身诱孢 · 左键打菇"
		elif f.index==f.rules.bridge.event:
			aim="左键瞄菇 · 分簇引爆"
			for a in f.caps:
				if a.state=="spent": continue
				for other in f.caps:
					if other.state!="spent" and a.p!=other.p and f.bridge(a,other,_partner(g,a)):
						aim="左键瞄菇"
						bonus="鸣鹿跨簇跳电"
		if g.manual and not lock and not f.lured and depth.size()==f.caps.size() and 0 in depth:
			var total=0
			for value in depth:
				if value>=0: total+=1
			aim="手瞄连爆 %d 株"%total
			c=g.MINT
		msg=aim+(" / E 直击 %d 株"%count if count>0 else "")+" · "+bonus
	elif f.index==0: msg="手瞄打菇 · 沿连线引爆，断开的两簇分别打"
	elif f.phase=="chain": msg="连爆传递中"
	if not show_hint: return
	if b.notice_left>0:
		msg=b.notice+(" · 躲红线" if f.phase=="lock" else "")
		c=g.RED if f.phase=="lock" else g.MINT
	if not msg.is_empty(): g.draw_encounter_label(msg,c)
