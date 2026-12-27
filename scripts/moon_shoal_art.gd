extends RefCounted

const INK={"#":"080e26","d":"182653","v":"493e85","p":"9873c4","b":"3174a2",
	"c":"4fd6d1","s":"a4f4ee","w":"fffad5","r":"fa5a48","o":"e58c3c","g":"ffdb72"}
const PIXELS={
	"fin":[
		"..####.........","...#sc###......","....#ccbb##....",
		"....#cbbdbs#...","....#bbddbcs#..","...#cbdvdbbc#..",
		"...#bvdvvdbbs#.","..#cbdvpvddbc#.","..#bdvppvdddb#.",
		".#bddvvdvvdddb#","sccbbbbccccssww","..ssw....ww...."
	],
	"beast":[
		".....###........","......#sc##.....","......#cbbs#....",
		"##...##bbdbs##..","#s###ccbbbccss#.","#cb#bbbdvvddbb##",
		".#bdvdvdd##rg#b#","..#dvppvdd#ww#d#",".#cbvvdbbssdddd#",
		"#sb#ddcbssw#ww#.","#c##.##cswss##..","##....#cg###....",
		".....#go#.......",".....###........"
	],
	"shell":[
		"...pppp...","..pwswsp..",".pwpspswp.","pppspspppp",
		".vpspsppv.","..vpsppv..","...vppv...","....vv...."
	]
}
var atlas={}
var water

func _sprite(id):
	if not atlas.has(id):
		var rows=PIXELS[id]
		var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var k=rows[y][x]
				if k!=".": img.set_pixel(x,y,Color(INK[k]))
		atlas[id]=ImageTexture.create_from_image(img)
	return atlas[id]

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _reef(img,x,y,rng):
	for i in 6:
		var w=rng.randi_range(5,14)
		var h=rng.randi_range(3,12)
		var at=x+rng.randi_range(-12,12)
		_box(img,at-w-2,y,w*2+4,2,"367088")
		for j in h:
			var r=w-floori(w*0.6*pow(float(j)/h,2))
			_box(img,at-r,y-j,2*r,1,"10172f")
			_box(img,at-r,y-j,r,1,"263254")
			if j==h-1: _box(img,at-r,y-j,r+3,1,"627399")
		y+=2
	for n in 6:
		var base=x+rng.randi_range(-12,12)
		var h=rng.randi_range(8,23)
		for j in h:
			var stem=base+roundi(2*sin(j*0.31+n))
			_box(img,stem,y-j,2,1,"2b6977")
			if j%6==2: _box(img,stem-3,y-j-2,4,3,"3e9292")
			if j%6==5: _box(img,stem+1,y-j-2,4,3,"2f7780")
		_box(img,base,y-h,2,2,"ccb9dc")

func _moon_pool():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=100021
	for y in 360:
		var tint=Color("08112a").lerp(Color("0d3049"),clampf(float(y)/185,0,1))
		img.fill_rect(Rect2i(0,y,640,1),tint)
		for side in [0,1]:
			var edge=29+roundi(18*sin(y*0.038+3*side)+10*cos(y*0.071))
			for j in 3:
				var w=edge+14*(2-j)+rng.randi_range(0,6)
				_box(img,0 if side==0 else 640-w,y,w,1,["18415b","205068","263f5a"][j])
	for i in 1060:
		var x=rng.randi_range(2,637)
		var y=rng.randi_range(32,325)
		_box(img,x,y,rng.randi_range(3,25),1,"183855" if i%3 else "0b1d38")
		if i%13==0:
			_box(img,x-1,y,3,1,"608eaf")
			_box(img,x,y-1,1,3,"5484a0")
	# A crescent reflected in strips of water with a widening train of light.
	for y in range(-36,37):
		var x=177+rng.randi_range(-2,2)
		var r=roundi(sqrt(36*36-y*y))
		var cut=roundi(sqrt(maxi(0,32*32-(y+9)*(y+9))))
		var w=mini(r*2,r+13-cut)
		if w>0 and y%7: _box(img,x-r,87+y,w,1,"5886ac" if y%3 else "405c89")
	for i in 280:
		var y=rng.randi_range(118,306)
		var spread=roundi((y-65)*0.48)
		var x=177+rng.randi_range(-spread,spread)
		_box(img,x,y,rng.randi_range(2,16),1,"27516e" if i%3 else "1b3e5c")
	for side in [0,1]:
		for i in 7:
			var x=rng.randi_range(10,32)
			_reef(img,x if side==0 else 640-x,54+i*43+rng.randi_range(-7,7),rng)
	for i in 10: _reef(img,32+i*64,320+rng.randi_range(-6,7),rng)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if water==null: water=_moon_pool()
	g.draw_texture_rect(water,g.SCREEN,false)
	for p in [Vector2(119,204),Vector2(1155,366),Vector2(121,536),Vector2(1180,585)]:
		g.sprite(_sprite("shell"),p,2,Color("a0b9cc"))
	if g.subtle: return
	for i in 16:
		var x=335+sin(i*19.2)*77+sin(g.elapsed+i)*9
		var y=205+i*17
		var t=0.5+0.5*sin(g.elapsed*2+i*4)
		g.draw_rect(Rect2(x,y,8+15*t,2),Color("8bd3df",0.36*t))

func enemy(g,e,p,tint):
	var bob=0 if g.subtle else roundi(2*sin(g.elapsed*13+p.x*0.03))
	g.sprite(_sprite("beast"),p+Vector2(0,bob),2,tint,e.dir.x<0)

func _path(g,f,fish):
	var a=fish.p if f.phase=="leap" else fish.from
	var b=fish.to
	var distance=a.distance_to(b)
	if distance<2: return
	var tracking=f.phase=="stalk"
	var color=g.GOLD if tracking else g.RED
	var d=(b-a)/distance
	var r=f.rules.width
	if tracking:
		g.draw_dashed_line(a,b,Color(color,0.75),2,9)
	else:
		g.draw_line(a,b,Color(color,0.16),r*2)
		for side in [-1,1]:
			var offset=d.orthogonal()*r*side
			g.draw_line(a+offset,b+offset,g.INK,5)
			g.draw_line(a+offset,b+offset,color,3)
			var angle=d.angle()-side*PI/2
			g.draw_arc(b if side>0 else a,r,angle,angle+PI,16,color,2)
	for i in ceili(distance/104):
		var tip=a+d*(62+i*104)
		if (tip-a).length()>distance or tip.distance_to(g.hero)<26: continue
		for side in [-1,1]:
			var tail=tip-d.rotated(side*0.59)*12
			g.draw_line(tip,tail,g.INK,5)
			g.draw_line(tip,tail,color,3)

func _wake(g,fish,leap):
	var p=fish.p
	var d=fish.dir
	var n=d.orthogonal()
	for side in [-1,1]:
		for j in (1 if g.subtle else 3):
			var dist=15+8*j
			var q=p-d*(8+5*j)+n*side*dist
			g.draw_line(q,q-d*17+n*side*6,Color("97e5fa",0.74-j*0.19),2)
	if leap: return
	for i in (1 if g.subtle else 2):
		var t=0.5 if g.subtle else fmod(g.elapsed*1.7+i*0.5,1.0)
		var r=18+14*t
		g.draw_arc(p,r,d.angle()-1.15,d.angle()+1.15,13,Color("acefff",1-t*0.78),3)

func draw(g):
	var f=g.shoal
	if f.phase=="idle": return
	var leap=f.phase=="leap"
	if f.hits==0:
		for fish in f.fish:
			if fish.hidden: _path(g,f,fish)
	for fish in f.fish:
		if not fish.hidden: continue
		var p=fish.p
		_wake(g,fish,leap)
		if leap:
			var lift=(7 if g.subtle else 19)*sin(PI*f.progress)
			var hue=g.RED if f.hits==0 else g.PALE
			g.draw_circle(p,17,Color(g.INK,0.75))
			g.draw_arc(p,17,0,TAU,20,hue,2)
			g.sprite(_sprite("beast"),p+Vector2.UP*lift,3,g.WHITE,fish.dir.x<0)
		else:
			g.draw_circle(p,f.rules.radius-3,Color("07152ac9"))
			g.sprite(_sprite("fin"),p-Vector2(0,6),3,g.WHITE,fish.dir.x<0)
			g.draw_line(p+Vector2(-24,10),p+Vector2(24,10),Color("abebff"),2)

func overlay(g):
	var f=g.shoal
	if f.phase not in ["stalk","lock"]: return
	for fish in f.fish:
		if not fish.hidden: continue
		var aim=g.ripple.preview(g,fish)
		var c=g.MINT if aim else (g.RED if f.phase=="lock" else g.GOLD)
		var r=f.rules.radius
		for j in 4:
			var angle=j*PI/2+PI/4
			var at=fish.p+Vector2.from_angle(angle)*r
			if at.distance_to(g.hero)<18: continue
			g.draw_arc(fish.p,r,angle-0.4,angle+0.4,8,g.INK,6)
			g.draw_arc(fish.p,r,angle-0.4,angle+0.4,8,c,3)
			if aim: g.diamond(at,4,g.WHITE)

func hud(g,show_hint=true):
	var f=g.shoal
	var m=g.ripple
	var c=g.GOLD
	var msg=""
	var title="水纹追踪"
	if f.phase=="idle":
		if f.notice_left>0: msg=f.notice
		elif f.index==0: msg="出现水纹时 · 按住左键瞄鱼鳍，把鱼逼出水面"
	elif f.phase=="leap":
		c=g.RED if f.hits==0 else g.PALE
		title="跃扑"
		msg="侧移躲开跃扑" if f.hits==0 else "跃扑已命中 · 本轮不再受扑击伤害"
	else:
		var locked=f.phase=="lock"
		if locked:
			c=g.RED
			title="跃扑锁定"
		var aimed=0
		for fish in f.fish:
			if m.preview(g,fish): aimed+=1
		var skill="左键瞄水纹" if aimed==0 else "瞄准 %d 条"%aimed
		var n=m.skill_count(g)
		if n>0: skill+=(" / E 聚风捞 %d 条" if g.next_card()==g.WIND else " / E 远投捞 %d 条")%n
		var sub=g.pair[1-g.hand]
		msg=skill+" · "+g.MASKS[sub]+m.rules.verbs[sub]
		if locked: msg="侧移出红道 / "+skill
		elif f.lured: msg="假身诱扑 · "+skill
		elif aimed>0: c=g.MINT
	if f.phase!="idle":
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if not show_hint: return
	if m.notice_left>0 and f.phase!="leap":
		msg=m.notice+(" · 侧移出红道" if f.phase=="lock" else "")
		c=g.RED if f.phase=="lock" else g.MINT
	if not msg.is_empty(): g.draw_encounter_label(msg,c)
