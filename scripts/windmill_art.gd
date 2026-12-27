extends RefCounted

const COLORS={
	"#":"0a1028","d":"31294d","s":"845495","r":"c92d51","f":"ff7048",
	"w":"fff4cf","y":"ffbd51","o":"af5c39","b":"607db1","c":"97eee0"
}
const KITE=[
	"...........#...........","..........#y#..........",
	".........#ywy#.........",".......##yrrry##.......",
	".....##ryyfffyyr##.....","..###rfyy#ddd#yyfr###..",
	"##orryy#ddyyydd#yyrro##",
	".#ywwy#r#d###d#r#ywwy#.",
	"..#ry#rr#wwyww#rr#yr#..","...##ydd#yrrry#ddy##...",
	"....#yss#d###d#ssy#....","....#rdsy#fff#ysdr#....",
	".....#rysyyoyyysr#.....","......##rdyyydr##......",
	"........#oryro#........",".........#oyo#.........",
	"..........#y#..........","...........#..........."
]
const FRAMES=28
var sky
var kite
var sails={}

func _kite():
	if kite==null:
		var img=Image.create(23,KITE.size(),false,Image.FORMAT_RGBA8)
		for y in KITE.size():
			for x in KITE[y].length():
				var k=KITE[y][x]
				if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
		kite=ImageTexture.create_from_image(img)
	return kite

func _block(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _tower(img,x,y):
	for j in 47:
		var w=10+floori(j*0.19)
		_block(img,x-w,y+j,w*2,1,"11182e")
		_block(img,x-w+2,y+j,w*2-4,1,"394564")
		_block(img,x-w+2,y+j,w-2,1,"5f6891")
		_block(img,x-w+2,y+j,2,1,"818ba3")
		if j%6==0: _block(img,x-w+3,y+j,w*2-7,1,"273456")
	for j in 18:
		var w=j+1
		_block(img,x-w,y-15+j,2*w+1,1,"181a38")
		_block(img,x-w+1,y-15+j,w,1,"963852")
		_block(img,x,y-15+j,w,1,"5f2e4b")
		_block(img,x-w,y-15+j,2,1,"e77a68")
	_block(img,x-19,y+3,39,3,"191831")
	_block(img,x-18,y+3,37,1,"b58060")
	for j in [-1,1]:
		_block(img,x+j*6-3,y+12,6,9,"101528")
		_block(img,x+j*6-2,y+13,4,6,"da8354")
		_block(img,x+j*6-2,y+13,2,4,"ffe3a6")
	_block(img,x-19,y+24,39,4,"111832")
	_block(img,x-18,y+25,37,1,"ae7664")
	_block(img,x-6,y+33,12,14,"121a31")
	_block(img,x-4,y+35,8,12,"583044")
	_block(img,x-1,y+35,1,12,"251d37")

func _hill(g):
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=76031
	for y in 360:
		var color=Color("101338").lerp(Color("5c679d"),clampf((y-28)/69.0,0,1))
		img.fill_rect(Rect2i(0,y,640,1),color)
	for i in 186:
		_block(img,rng.randi_range(0,639),rng.randi_range(34,85),1,1,"a8c7df")
	for j in range(-22,23):
		var r=roundi(sqrt(529-j*j))
		_block(img,108-r,61+j,r*2,1,"fff0c8")
	for i in 35:
		var w=rng.randi_range(13,67)
		_block(img,rng.randi_range(0,640-w),rng.randi_range(62,86),w,2,"6578a0")
	for x in 640:
		var ridge=85+roundi(5*cos(x*0.066)+7*sin(x*0.017)+3*sin(x*0.136))
		_block(img,x,ridge,1,360-ridge,"273963")
		var edge=111+roundi(11*cos(x*0.024)+3*sin(x*0.08))
		_block(img,x,edge,1,360-edge,"103444")
		_block(img,x,edge+9,1,351-edge,"11273c")
		_block(img,x,edge+25,1,335-edge,"10203a")
	for i in 2400:
		var x=rng.randi_range(0,639)
		var y=rng.randi_range(111,327)
		var bright=y>280 or x<37 or x>603
		var h=rng.randi_range(3,9) if bright else rng.randi_range(1,3)
		var color="26605e" if bright and i%4 else ("193149" if i%2 else "172944")
		for j in h: _block(img,x+floori(j*0.6),y-j,2,1,color)
		if bright and i%11==0: _block(img,x+floori(h*0.6),y-h,2,2,"e5ad70")
	for m in g.mill.mills: _tower(img,roundi(m.x/2),roundi(m.y/2)-82)
	return ImageTexture.create_from_image(img)

# Cache one quarter turn. A four-sail rotor repeats at ninety degrees.
func _rotor(frame):
	if sails.has(frame): return sails[frame]
	var img=Image.create(75,75,false,Image.FORMAT_RGBA8)
	for i in 4:
		var d=Vector2.from_angle((i+float(frame)/FRAMES)*PI/2)
		var n=d.orthogonal()
		for j in 34:
			var w=2 if j<10 else 9
			for k in range(-1,w+1):
				var at=Vector2(37,37)+(d*j+n*k).round()
				var c="211e36" if k in [-1,w] else "b58860"
				if k>=2 and k<w:
					c="ead9ae" if (j-10)%7 else "937054"
					if j>28: c="c95055" if j<32 else "f3bc76"
				_block(img,at.x,at.y,2,2,c)
	sails[frame]=ImageTexture.create_from_image(img)
	return sails[frame]

func floor_art(g):
	if sky==null: sky=_hill(g)
	g.draw_texture_rect(sky,g.SCREEN,false)
	var s=g.mill
	for i in s.mills.size():
		var hub=s.mills[i]+Vector2.UP*164
		var frame=5+i*9
		if not g.subtle: frame=(frame+int(g.elapsed*14))%FRAMES
		var tint=Color.WHITE if s.lit[i] else Color("7086a4")
		if g.hero.distance_to(hub)<91: tint.a=0.46
		g.sprite(_rotor(frame),hub,2,tint)
		g.diamond(hub,12,g.INK)
		g.diamond(hub,8,g.GOLD if s.lit[i] else g.BLUE)

func _ring(g,s,i):
	var p=s.mills[i]
	var r=s.rules.radius
	var lit=s.lit[i]
	var hue=g.GOLD if lit else Color("6885a7")
	var ready=not lit and s.inside==i and s.phase=="idle" and g.card_cd<=0
	if ready: hue=g.MINT
	g.draw_circle(p,r,Color(hue,0.14 if lit or ready else 0.06))
	g.draw_arc(p,r,0,TAU,48,g.INK,7)
	for j in 12:
		var a=TAU*j/12
		g.draw_arc(p,r,a,a+(0.51 if lit else 0.30),5,hue,4 if lit else 2)
		if j%3==0: g.diamond(p+Vector2.from_angle(a)*r,7 if lit else 4,hue)
	if p.distance_to(g.hero)<37: return
	# The floor rune echoes the windmill, with no additional key for entry.
	if lit:
		for j in 4:
			var d=Vector2.from_angle(j*PI/2+0.42)
			g.draw_line(p,p+d*20,hue,3)
			g.draw_line(p+d*10+d.orthogonal()*3,p+d*20+d.orthogonal()*3,hue,6)
		g.diamond(p,6,g.WHITE)
	elif s.phase=="idle":
		g.mid("E",p.x,p.y+7,21,hue,true)

func _crest(g,s):
	var hue=g.HUES[s.owner]
	var d=s.dir
	var n=d.orthogonal()
	var r=s.width()
	var travel=s.start.distance_to(s.p)
	var wake=minf(travel,63)
	var points=PackedVector2Array()
	for i in range(-8,9):
		var f=i/8.0
		var v=s.p+n*r*f
		var dist=wake*0.38*f*f
		if s.owner==g.STAG: dist=wake*(0.34 if i%3==0 else 0.12 if i%2==0 else 0)
		if s.owner==g.CROW: dist=wake*(0.2 if i%2==0 else 0)
		var at=v-d*dist
		points.append(at)
		if i%2==0:
			var tail=at-d*(wake-dist)
			if wake>1: g.draw_line(tail,at,Color(hue,0.50),4)
			if s.owner==g.CROW:
				g.diamond(at,6,g.WHITE)
				for side in [-1,1]:
					g.draw_line(at,at-d*17+n*side*5,Color("b9faff"),3)
			elif s.owner==g.WOLF:
				var fire=tail+Vector2.UP*(9+6*sin(17*s.progress+i))
				g.draw_line(tail,fire,g.FLAME,7)
				g.draw_line(tail,tail.lerp(fire,0.6),g.GOLD,3)
			elif s.owner==g.STAG: g.diamond(at,5,g.WHITE)
			if not g.subtle and wake>8:
				var t=fposmod(s.progress*3+i*0.28,1)
				g.diamond(at.lerp(tail,t),3,hue)
	g.draw_polyline(points,Color(hue,0.55),13)
	g.draw_polyline(points,hue,7)
	g.draw_polyline(points,g.WHITE,2)
	if s.owner==g.FOX and wake>6:
		g.draw_polyline(_shifted(points,d*6),Color(g.GOLD,0.85),3)

func _shifted(points,offset):
	var shifted=PackedVector2Array()
	for pt in points: shifted.append(pt-offset)
	return shifted

func draw(g):
	var s=g.mill
	var moving=s.phase=="wave"
	var sub=s.owner if moving else g.pair[1-g.hand]
	var radius=s.rules.masks[sub].get("width",s.rules.width)
	var hue=g.HUES[sub]
	var a=s.mills[0]
	var b=s.mills[1]
	for side in [-1,1]:
		var offset=Vector2.DOWN*radius*side
		g.draw_dashed_line(a+offset,b+offset,Color(hue,0.5 if moving else 0.22),2,9)
	for i in s.mills.size():
		_ring(g,s,i)
		if moving and s.start!=s.mills[i]: continue
		if not moving and not s.lit[i]: continue
		var d=s.mills[i].direction_to(s.mills[1-i])
		for k in 3:
			var phase=0.0 if g.subtle else fposmod(g.elapsed*1.7,1)
			var tip=s.mills[i]+d*(s.rules.radius+26+k*49+phase*15)
			if tip.distance_to(g.hero)<33: continue
			for signum in [-1,1]:
				g.draw_line(tip,tip-d.rotated(signum*0.72)*11,hue if moving else Color(g.GOLD,0.68),3)
	if moving: _crest(g,s)

func _rays(g,s,e):
	var locked=s.kite_phase=="lock"
	var hue=g.RED if locked else g.GOLD
	for angle in s.rules.angles:
		var d=s.aim.rotated(angle)
		var reach=s.rules.shot_speed*s.rules.shot_life
		for i in 2:
			if d[i]>0.001: reach=minf(reach,(g.FIELD.end[i]-e.p[i])/d[i])
			elif d[i]<-0.001: reach=minf(reach,(g.FIELD.position[i]-e.p[i])/d[i])
		if reach<=28: continue
		var a=e.p+d*26
		var b=e.p+d*reach
		if locked:
			g.draw_line(a,b,Color(g.INK,0.64),4)
			g.draw_line(a,b,Color(hue,0.84),2)
		else: g.draw_dashed_line(a,b,Color(hue,0.65),2,10)
		var tip=a.lerp(b,0.20+0.54*s.kite_progress)
		if tip.distance_to(g.hero)>26: g.diamond(tip,5,hue)

func enemy(g,e,p,tint):
	var s=g.mill
	if s.kite_phase in ["track","lock"]: _rays(g,s,e)
	var down=s.kite_phase=="down"
	var phase=0.0 if g.subtle else g.elapsed*8
	var at=p+Vector2.DOWN*(7 if down else 0)
	for side in [-1,1]:
		var tail=at+Vector2(13*side,9)
		for j in 4:
			var end=tail+Vector2(roundf(4*sin(phase+j)+3*side),7)
			g.draw_line(tail,end,g.INK,5)
			g.draw_line(tail,end,g.RED,3)
			if j%2==1: g.diamond(end,4,g.GOLD)
			tail=end
	g.sprite(_kite(),at,2 if down else 3,tint)
	if down and e.weak>0:
		for i in 3:
			var d=Vector2.from_angle(phase*0.5+i*TAU/3)
			g.diamond(p+Vector2(19*d.x,-23+5*d.y),4,g.MINT)

func overlay(g):
	var s=g.mill
	if s.phase!="idle" or s.inside<0 or s.lit[s.inside]: return
	var at=s.mills[s.inside]+Vector2.DOWN*(s.rules.radius+18)
	if at.distance_to(g.hero)<39: return
	var ready=g.card_cd<=0
	g.draw_rect(Rect2(at-Vector2(45,13),Vector2(90,26)),Color("08102aec"))
	g.mid("E 再送风" if ready else "E  %.1f 秒"%(ceilf(g.card_cd*10)/10),at.x,at.y+6,16,g.MINT if ready else g.PALE,true)

func hud(g,show_clock=true):
	var s=g.mill
	var aiming=s.kite_phase in ["track","lock"]
	var moving=s.phase=="wave"
	var sub=s.owner if moving else g.pair[1-g.hand]
	var msg=g.MASKS[sub]+"送风 · "+s.rules.masks[sub].tip
	var hue=g.MINT
	if show_clock and aiming:
		var title="假身引鸢" if s.lured else "纸鸢瞄准"
		var locked=s.kite_phase=="lock"
		g.mid("纸鸢冻结" if s.foe.ice>0 else ("纸鸢散射" if locked else title),896,25,17,g.MINT if s.foe.ice>0 else (g.RED if locked else g.GOLD),true)
		g.mid("%.1f 秒"%(ceilf(s.kite_left*10)/10),896,48,16,g.WHITE,true)
	if aiming and s.kite_phase=="lock":
		msg="侧移避开红线 · 风浪击中纸鸢可打断" if not moving else msg+" · 留意散射红线"
		hue=g.RED
	elif s.notice_left>0 and not moving:
		msg=s.notice
	elif moving:
		msg+=" · 命中 %d 敌"%s.hits
	elif s.inside>=0 and s.lit[s.inside]:
		msg="离开再进亮圈 · "+msg
	elif s.inside>=0:
		if g.card_cd<=0: msg="按 E 施法再送风 · "+g.MASKS[sub]+s.rules.masks[sub].tip
		elif g.mask_cd<=0 and g.other_card_cd<=0: msg="Q 换面再按 E 送风，或跑向对面亮圈"
		else: msg="跑进对面亮圈，借风扫敌"
	elif aiming:
		msg="走进亮圈送风，打落纸鸢妖"
		hue=g.GOLD
	else:
		msg="走进亮圈 · "+msg
		hue=g.GOLD
	g.draw_encounter_label(msg,hue)
