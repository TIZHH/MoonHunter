extends RefCounted

const COLORS={"#":"080d21","d":"1c1e39","b":"3e4364","s":"747e9d","l":"a8bcd2",
	"h":"522f49","r":"b93048","f":"fa5843","o":"ab5535","y":"ffb65b","w":"fff2c9"}
const BEAST=[
	".........#.....#.......",".....#..#l#...#y#......",
	"....#l##bs#..#oyo#....w","...#ssbbssb##bywo#...ww",
	"..#sllsslsbbbsbyoo#.wwy","..#bsllbssbbbsbboywwwy#",
	".#sbbbsoybdbbd#oyyyyo#.","#sbddoyyoyobbsbsooo##..",
	"#bbdoyorr#yoossslssb#..",".#bbyohfryobddd#oyyb#..",
	"#odbbyorr#yobsb##wwf#..","#ybddoyyyobdbshh##f#o#.",
	".#obbbbbdddbdhbb#oooy#.","..#bbsbddbbdddbbsyyy#..",
	"..#dbbd###bbbd#d#bww#..",".#obdd#..#dbbb#..###...",
	".#yoo#...#oyyo#........",".#sll#...#slll#........",
	".#####...######........"
]
var ground
var ram

func _ram():
	if ram==null:
		var img=Image.create(BEAST[0].length(),BEAST.size(),false,Image.FORMAT_RGBA8)
		for y in BEAST.size():
			for x in BEAST[y].length():
				var k=BEAST[y][x]
				if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
		ram=ImageTexture.create_from_image(img)
	return ram

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _arch(img,x,y,rng):
	_block(img,x-23,y-25,46,25,"0a1027")
	for side in [-1,1]:
		var u=x+side*18
		for i in 4:
			var at=u+rng.randi_range(-1,1)
			_block(img,at-5,y-i*7-6,10,6,"364361")
			_block(img,at-5,y-i*7-6,10,1,"506081")
			_block(img,at+1,y-i*7-5,4,5,"242c51")
		var count=rng.randi_range(3,8)
		for i in count:
			var q=Vector2.from_angle(PI*0.5*i/7)
			var top=y-32-roundi(q.y*15)
			var pos=x+side*roundi(q.x*18)
			_block(img,pos-4,top,9,8,"222c50")
			_block(img,pos-3,top-1,7,5,"445674")
			_block(img,pos-3,top-1,7,1,"7b7892")
	for i in 14:
		_block(img,x+rng.randi_range(-21,21),y+rng.randi_range(-5,5),rng.randi_range(2,8),3,"303a56")

func _ruins():
	var rng=RandomNumberGenerator.new()
	rng.seed=10733
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("0c1127"))
	for y in range(32,79):
		var sky=Color("232345").lerp(Color("9c5263"),(y-32)/47.0)
		img.fill_rect(Rect2i(0,y,640,1),sky)
	for x in range(0,640,11):
		var h=rng.randi_range(13,30)
		_block(img,x,80-h,13,h,"292346")
		if x%4==0: _block(img,x+5,87-h,3,4,"ca7152")
	for row in 18:
		var y=76+row*14
		for i in 24:
			var x=i*29-14*(row%2)
			_block(img,x,y,28,13,"17213b" if rng.randf()<0.7 else "161d36")
			_block(img,x+1,y,26,1,"222b47")
			if rng.randf()<0.28:
				for k in 6: _block(img,x+8+k,y+k*2,2,2,"0d152d")
	for x in [28,115,200,484,573,629]: _arch(img,x,rng.randi_range(74,84),rng)
	for side in [-1,1]:
		for i in 16:
			var x=320+side*rng.randi_range(298,310)
			var y=85+i*15
			_block(img,x-15,y,32,14,"202541")
			_block(img,x-15,y,32,3,"3b4467")
			for j in 6:
				_block(img,x-side*rng.randi_range(11,26),y+j*2,5,3,"17404a")
			if i%4==1:
				_block(img,x-7,y-6,14,8,"0b1329")
				for j in 5:
					_block(img,x-5+j*2,y-12-rng.randi_range(0,6),2,14,"d45b4a")
				_block(img,x-2,y-12,5,7,"ffb35a")
	for j in 88:
		var x=rng.randi_range(0,629)
		var y=rng.randi_range(309,323)
		_block(img,x,y,14,7,"11162d")
		_block(img,x+1,y+1,12,2,"393751")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if ground==null: ground=_ruins()
	g.draw_texture_rect(ground,g.SCREEN,false)
	if g.subtle: return
	for i in 20:
		var t=fmod(g.elapsed*0.6+i*0.74,1)
		var p=Vector2(640+(600+sin(t*5+i)*11)*(1 if i%2 else -1),176+i%4*120-t*55)
		g.draw_rect(Rect2(p,Vector2(3,3)),Color(g.GOLD,0.68*sin(t*PI)))

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<24: return
	for side in [-1,1]:
		var q=p-d.rotated(side*0.61)*12
		g.draw_line(q,p,g.INK,6)
		g.draw_line(q,p,c,3)

func enemy(g,e,p,tint):
	var f=g.alley
	var rushing=f.phase=="charge"
	var dazed=f.phase=="stun"
	var bob=0 if g.subtle else roundi(2*sin(g.elapsed*(30 if rushing else 9)))
	var at=p+Vector2(0,7 if dazed else bob)
	if rushing and not g.subtle:
		for j in [-1,0,1]:
			var q=p+Vector2(0,j*13)-f.dir*21
			g.draw_line(q,q-f.dir*(32-absf(j)*10),Color("ff9f6763"),4)
	g.sprite(_ram(),at,3,tint,f.dir.x<0)
	if dazed:
		for i in 3:
			var a=TAU*i/3.0+(0.47 if g.subtle else g.elapsed*4)
			var q=p+Vector2(22*cos(a),-29+7*sin(a))
			g.diamond(q,6,g.INK)
			g.diamond(q,4,g.GOLD)
			g.draw_line(q+Vector2.UP*5,q+Vector2.DOWN*5,g.WHITE,2)

func _wall(g,rect,selected,c):
	var x=rect.position.x
	var y=rect.position.y
	var width=rect.size.x
	var step=rect.size.y/9.0
	g.draw_rect(rect.grow(1),g.INK)
	for i in 9:
		var row=y+step*i
		var col=Color("8a625f") if selected else Color("505d7d")
		if i%2==1: col=col.darkened(0.21)
		g.draw_rect(Rect2(x+2,row+1,width-4,step-2),col)
		g.draw_rect(Rect2(x+2,row+1,width-4,2),Color("f3bb78") if selected else Color("94a0b3"))
		g.draw_rect(Rect2(x+width-6,row+3,4,step-4),Color("272e50"))
		if i%2==1: g.draw_rect(Rect2(x+width*0.4,row+1,2,step-2),g.INK)
	for edge in [y,y+rect.size.y-5]:
		g.draw_rect(Rect2(x-3,edge,width+6,5),g.INK)
		g.draw_rect(Rect2(x-2,edge+1,width+4,2),c if selected else Color("867366"))
	var p=rect.get_center()
	g.diamond(p,15,g.INK)
	g.diamond(p,12,c if selected else Color("9299a8"))
	g.diamond(p,8,g.INK)
	if selected:
		g.diamond(p,5,g.WHITE)
		g.draw_rect(rect.grow(-1),c,false,2)
		for side in [-1,1]:
			var a=p+Vector2(3,15*side)
			var b=p+Vector2(-6,26*side)
			g.draw_line(a,b,g.INK,4)
			g.draw_line(b,b+Vector2(9,13*side),g.INK,4)
			g.draw_line(a,b,c,2)

func _opening(g,f,rect):
	var c=Color("79bdc1") if g.rubble.spent else g.MINT
	g.draw_rect(rect,Color(c,0.24))
	g.draw_rect(rect,g.INK,false,6)
	g.draw_rect(rect,c,false,3)
	for edge in [-1,1]:
		var cap=f.gap+Vector2.DOWN*edge*(rect.size.y*0.5-6)
		for j in [-1,0,1]:
			var p=cap+Vector2(j*10,edge*absf(j)*4)
			g.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),g.INK)
			g.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,5)),c)
	if not g.rubble.spent:
		var t=0 if g.subtle else roundi(sin(g.elapsed*9)*5)
		for side in [-1,1]:
			var tip=f.gap+Vector2(0,side*22)
			_arrow(g,tip,-f.dir,c)
		_arrow(g,f.gap+f.dir*(37+t),-f.dir,c)

func _path(g,f,c):
	var a=f.foe.p if f.phase=="charge" else f.source
	var b=f.end_pos
	var distance=a.distance_to(b)
	if distance<1 or f.hits>0: return
	var r=f.rules.width
	var track=f.phase=="track"
	g.draw_line(a,b,Color(c,0.09 if track else 0.17),2*r)
	for side in [-1,1]:
		var n=Vector2.DOWN*side*r
		if track: g.draw_dashed_line(a+n,b+n,c,2,10)
		else:
			g.draw_line(a+n,b+n,g.INK,6)
			g.draw_line(a+n,b+n,c,3)
		var angle=f.dir.angle()-PI/2*side
		g.draw_arc(b if side==1 else a,r,angle,angle+PI,20,c,2)
	var count=ceili(distance/110)
	for i in count:
		_arrow(g,a.lerp(b,(i+0.62)/count),f.dir,c)

func world(g):
	var f=g.alley
	if f.phase=="idle" or f.foe==null: return
	var c=g.GOLD if f.phase=="track" else g.RED
	var incoming=f.phase in ["track","lock","charge"]
	if incoming: _path(g,f,c)
	for i in f.pieces.size():
		var rect=f.pieces[i]
		if i==f.broken: _opening(g,f,rect)
		else: _wall(g,rect,incoming and i==f.slot,c)
	if incoming and f.slot>=0 and f.slot<f.pieces.size():
		# Mark the actual impact height even when hitting a corner.
		var hit=Vector2(f.wall.x,f.end_pos.y)
		g.diamond(hit,10,g.INK)
		g.diamond(hit,7,c)
		g.diamond(hit,3,g.WHITE)

func overlay(g):
	var f=g.alley
	if f.foe==null or f.phase!="stun" or f.broken<0 or f.broken>=f.pieces.size(): return
	if g.rubble.spent: return
	var aligned=g.rubble.preview(g)
	var rect=f.pieces[f.broken]
	for i in [-1,1]:
		for j in [-1,1]:
			var p=f.gap+rect.size*Vector2(i,j)*0.5
			if p.distance_to(g.hero)<24: continue
			g.diamond(p,7,g.INK)
			g.diamond(p,5,g.WHITE if aligned else g.MINT)
	if aligned:
		for side in [-1,1]:
			var tip=f.foe.p+Vector2.DOWN*side*(f.foe.r+4)
			_arrow(g,tip,Vector2.UP*side,g.MINT)

func _danger(g,f):
	if f.hits>0: return false
	var a=f.foe.p if f.phase=="charge" else f.source
	var b=f.end_pos
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(g.hero,a,b)
	return foot.distance_to(g.hero)<=f.rules.width

func hud(g,show_hint=true):
	var f=g.alley
	var k=g.rubble
	var msg=""
	var c=g.GOLD
	var title="引兽撞墙"
	if f.phase=="idle":
		if k.notice_left>0: msg=k.notice
		elif f.notice_left>0: msg=f.notice
		elif f.index==0: msg="引兽撞墙 · 从青色缺口反击"
	elif f.phase=="track":
		if f.lured: msg="假身诱撞 · 等待缺口" if f.slot>=0 else "假身引偏 · 锁定后避开红道"
		elif f.slot<0: msg="向下对齐石墙" if f.source.y<f.wall.y else "向上对齐石墙"
		elif _danger(g,f): msg="正对石墙 · 锁定后上下移出红道"
		else: msg="石墙会拦下冲锋 · 等待缺口"
	elif f.phase in ["lock","charge"]:
		title="冲锋锁定" if f.phase=="lock" else "破城冲锋"
		if _danger(g,f):
			c=g.RED
			msg="马上上下移动 · 躲开红道"
		elif f.slot<0: msg="冲锋偏离石墙 · 保持在红道外"
		else:
			c=g.MINT
			msg="撞墙后走进青框 · 触发后备追击"
	elif f.phase=="stun":
		title="破墙眩晕"
		c=g.MINT
		if k.spent: msg=k.notice if k.notice_left>0 else "后备已追击 · 趁眩晕进攻"
		elif k.preview(g): msg="已瞄准 · 按住左键穿缺口打兽"
		else: msg="走进青框或普攻穿缺口打兽 · 后备追击"
		if k.can_pull(g): msg+=" / E 聚风吸怪"
	elif f.phase=="miss":
		title="撞空"
		msg="下次与石墙同高 · 引兽破墙"
	if f.phase!="idle":
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint and not msg.is_empty(): g.draw_encounter_label(msg,c,f.wall.y<180 and g.hero.y<525)
