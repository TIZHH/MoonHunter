extends RefCounted

# A lacquered shoulder guard on either side of a horned mask. The top edge is
# the gold rim of the mirror. The turquoise clasp sits on the back of the coat.
const PALETTE={
	"#":"070d21","n":"19213d","b":"394776","d":"584264","s":"7289bd",
	"l":"aacaf1","w":"fff6cf","y":"ffbe51","o":"ad5c33","v":"602544",
	"r":"bd3d57","f":"ff6953","t":"208488","m":"5af7cd","i":"dcffef"
}
const ARMOR=[
	"........####","......##wyyy","....##wyolll","...#wyolwwls",
	"..#yolwwwlsb",".#yolwwlssbb",".#oowllssbbn","#yobssbnnn##",
	"#ybnnb##yy#o","#on##y##owyy","###sl#b#noyo",".#lsb#bb#ff#",
	"#oyyyob##nnn","#obbsb#ndsys","#sllsb#bboyo",".#bbn#rr#dsb",
	".#sn##rv##tt","..###rv#ttmm","...#rvv#tmii","...#v##v#tmi",
	"..#v#.#v##tm","..##..#v#.##","......##...."
]
const FACINGS=32
var armor={}
var courtyard

func _sprite(dir):
	var index=posmod(roundi((dir.angle()+PI/2)*FACINGS/TAU),FACINGS)
	if not armor.has(index):
		var img=Image.create(33,33,false,Image.FORMAT_RGBA8)
		var turn=-index*TAU/FACINGS
		for y in 33:
			for x in 33:
				var at=Vector2(x-16,y-16).rotated(turn).round()
				if absf(at.x)>11 or absf(at.y)>11: continue
				var k=ARMOR[11+int(at.y)][11-absi(int(at.x))]
				if k!=".": img.set_pixel(x,y,Color(PALETTE[k]))
		armor[index]=ImageTexture.create_from_image(img)
	return armor[index]

func _block(img,x,y,w,h,hex):
	img.fill_rect(Rect2i(x,y,w,h),Color(hex))

func _blade(img,x,y):
	_block(img,x-2,y-30,5,31,"0c142e")
	_block(img,x-1,y-30,3,29,"455174")
	_block(img,x-1,y-30,1,23,"afb4cf")
	_block(img,x-7,y-31,15,3,"221a34")
	_block(img,x-6,y-31,13,1,"dc9152")
	_block(img,x-1,y-41,3,10,"833747")
	for j in 3: _block(img,x-1,y-41+3*j,3,1,"d9765b")
	_block(img,x-2,y-42,5,2,"f5bc70")
	_block(img,x-7,y-3,15,3,"3a436a")
	_block(img,x-10,y,21,2,"10152a")

func _court():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("101a35"))
	var rng=RandomNumberGenerator.new()
	rng.seed=6809
	# Still reflecting pool, iron rail and rows of swords planted in the paving.
	for x in 640:
		var ridge=51+roundi(8*sin(x*0.025)+4*sin(x*0.107))
		_block(img,x,32,1,ridge-32,"47577c")
		_block(img,x,ridge,1,74-ridge,"222b50")
	_block(img,0,71,640,242,"14304a")
	for i in 400:
		_block(img,rng.randi_range(0,635),rng.randi_range(72,312),rng.randi_range(3,13),1,"285072")
	for y in [63,310]:
		_block(img,0,y-7,640,10,"11162d")
		_block(img,0,y-7,640,2,"59638a")
		_block(img,0,y-2,640,1,"744754")
		for x in range(0,641,40):
			_block(img,x-3,y-13,7,19,"0c1228")
			_block(img,x-3,y-14,7,2,"7986aa")
			_block(img,x-1,y-9,3,5,"d88452")
	for i in 9:
		for j in [-1,0,1]: _blade(img,32+i*72+j*8,74+absi(j)*6)
	# Quiet slate floor. Fine sword cuts and a recessed mirror motif keep the
	# surface legible under a translucent cone in either facing.
	for row in 12:
		for col in 16:
			var x=24+col*37
			var y=75+row*19
			var shade=["192540","17233f","16223d","17223e"][rng.randi_range(0,3)]
			_block(img,x,y,36,18,shade)
			_block(img,x+1,y,34,1,"273352")
			for cut in rng.randi_range(0,3):
				var at=x+rng.randi_range(2,21)
				var top=y+rng.randi_range(2,14)
				for j in 4: _block(img,at+j*3,top+j,4,1,"202e4a")
	for r in [58,62,84,88]:
		var h=roundi(r*0.42)
		for j in range(-r,r+1):
			var inset=r-maxi(0,absi(j)-h)
			for signum in [-1,1]:
				_block(img,320+j,177+inset*signum,1,1,"34334a")
				_block(img,320+inset*signum,177+j,1,1,"34334a")
	for side in [-1,1]:
		_block(img,320+side*293-2,75,5,228,"303655")
		for j in 7:
			var at=320+side*306
			var top=92+j*32
			for k in range(-8,9):
				var width=9-absi(k)
				_block(img,at-width,top+k,width*2,1,"47738a")
				if width>2: _block(img,at-width+2,top+k,width*2-4,1,"142541")
			_block(img,at-2,top-2,4,4,"88bdd0")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if courtyard==null: courtyard=_court()
	g.draw_texture_rect(courtyard,g.SCREEN,false)
	if g.subtle: return
	for i in 12:
		var y=85+fposmod(i*53.0+g.elapsed*10,516)
		var x=28 if i%2 else 1252
		g.draw_rect(Rect2(x-7,roundf(y),15,2),Color("94cddfad"))

func enemy(g,e,p,tint):
	var s=g.guard
	g.sprite(_sprite(e.dir),p,3,tint)
	# The three sockets stay on the shield, away from the rear target.
	for i in int(s.rules.cap):
		var dir=e.dir.rotated((i-(s.rules.cap-1)*0.5)*0.51)
		var at=(e.p+dir*22).round()
		g.diamond(at,8,g.INK)
		g.diamond(at,6,g.GOLD if i<s.energy else Color("7f94b6"))
		g.diamond(at,3,g.WHITE if i<s.energy else g.INK)

func _fan(g,s,e):
	var locked=s.phase=="lock"
	var angle=e.dir.angle()
	var half=s.rules.half_angle
	var reach=s.rules.reach
	var hue=g.RED if locked else g.GOLD
	var points=PackedVector2Array([e.p])
	for i in 33:
		points.append(e.p+Vector2.from_angle(angle-half+2*half*i/32.0)*reach)
	g.draw_colored_polygon(points,Color(hue,0.15 if locked else 0.07))
	g.draw_arc(e.p,reach,angle-half,angle+half,32,g.INK,6)
	g.draw_arc(e.p,reach,angle-half,angle+half,32,hue,3)
	for signum in [-1,1]:
		var d=e.dir.rotated(half*signum)
		var start=e.p+d*22
		var end=e.p+d*reach
		g.draw_line(start,end,g.INK,6)
		if locked: g.draw_line(start,end,hue,3)
		else: g.draw_dashed_line(start,end,hue,2,10)
	# Two white ticks converge at the centre of the arc just before release.
	if locked:
		for side in [-1,1]:
			var d=e.dir.rotated(side*half*(1-s.progress))
			g.draw_line(e.p+d*(reach-13),e.p+d*reach,g.WHITE,4)
	for i in 3:
		var shift=0 if g.subtle else fposmod(s.progress*2.0,1.0)*21
		var tip=e.p+e.dir*(0.29*reach+i*0.23*reach+shift)
		if tip.distance_to(g.hero)<32: continue
		for side in [-1,1]:
			var back=tip-e.dir.rotated(side*0.70)*14
			g.draw_line(back,tip,g.INK,6)
			g.draw_line(back,tip,hue,3)

func _back(g,s,e):
	var back=-e.dir
	var r=e.r+18
	var half=acos(clampf(s.rules.back_depth/r,0,1))
	var lit=(g.hero-e.p).dot(back)>=s.rules.back_depth
	var hue=g.MINT if lit or s.phase=="lock" else Color("4fc1ae")
	for side in [-1,1]:
		var a=back.angle()+side*0.28
		var b=back.angle()+side*half
		g.draw_arc(e.p,r,a,b,10,g.INK,6)
		g.draw_arc(e.p,r,a,b,10,hue,3)
		var point=e.p+Vector2.from_angle(b)*r
		g.diamond(point,4,hue)
	var target=e.p+back*r
	if target.distance_to(g.hero)>25:
		g.diamond(target,12,g.INK)
		g.diamond(target,9,hue)
		g.diamond(target,5,g.WHITE if lit else g.INK)

func draw(g):
	var s=g.guard
	# A brief trailing edge rides the existing fan even when no foes are in it.
	if s.broken and s.spent>0 and s.notice_left>s.rules.notice-0.32:
		var t=clampf((s.rules.notice-s.notice_left)/0.32,0,1)
		var color=g.GOLD if s.spent==s.rules.cap else g.MINT
		var hue=Color(color,1-t*t)
		for i in range(-s.spent+1,s.spent):
			if g.subtle and i!=0: continue
			var d=s.dir.rotated(i*s.rules.half_angle/s.rules.cap)
			var tip=s.source+d*lerpf(46,s.rules.reach,1-pow(1-t,2))
			g.draw_line(tip-d*26,tip,hue,4)
			for side in [-1,1]: g.draw_line(tip,tip-d.rotated(side*0.65)*12,hue,3)
	if s.foe==null or s.phase=="idle" or s.foe.hp<=0: return
	_fan(g,s,s.foe)
	_back(g,s,s.foe)

# Show the current line, not a guaranteed hit. Other targets can spend the blade's hit budget.
func return_aligned(g) -> bool:
	var s=g.guard
	var b=g.blade
	if s.phase!="lock" or s.foe==null or b.phase=="idle" or b.hits>=b.rules.limit: return false
	if (b.origin-s.source).dot(s.dir)>-s.rules.back_depth: return false
	var available=s.left-(b.left if b.phase=="aim" else 0.0)
	if available<=0: return false
	var span=b.rules.duration if b.phase=="aim" else b.left
	var end=b.p.lerp(b.dest,minf(1.0,available/maxf(0.00001,span)))
	var point=b.p if end==b.p else Geometry2D.get_closest_point_to_segment(s.source,b.p,end)
	return point.distance_to(s.source)<=s.foe.r+b.rules.width

func hud(g):
	var s=g.guard
	if s.foe==null or s.phase=="idle":
		if s.notice_left>0: g.draw_encounter_label(s.notice,g.MINT if s.broken else g.PALE)
		elif s.index==0: g.draw_encounter_label("镜盾卫将至 · 正面打盾蓄能，锁定后绕背普攻",g.GOLD)
		return
	var e=s.foe
	var locked=s.phase=="lock"
	var title="镜盾锁定" if locked else ("假身诱盾" if s.lured else "镜盾追踪")
	g.mid(title,896,25,17,g.RED if locked else g.GOLD,true)
	g.mid("%.1f 秒"%(ceilf(s.left*10)/10),896,48,16,g.WHITE,true)
	var offset=g.hero-e.p
	var in_fan=s._inside(g.hero)
	var can_throw=g.next_card()==g.THROW and g.card_cd<=0
	var can_flank=g.free_build.links[g.hand]==g.SHADE and g.card_cd<=0 and g.dash_cd<=0
	var msg="镜盾 %d / %d   ·   "%[s.energy,int(s.rules.cap)]
	var hue=g.GOLD
	if return_aligned(g):
		msg+="回刃已对准盾背 · 保持路线"
		hue=g.MINT
	elif s.left>0.75 and g.fox_links.aligned(g):
		msg+="刀印已在盾后 · 保持连线，下刀回斩"
		hue=g.MINT
	elif offset.dot(e.dir)<=-s.rules.back_depth:
		msg+="从青色背面普攻，反扫前方" if s.energy else "从背后普攻，破盾使其易伤"
		hue=g.MINT
	elif not locked:
		msg+="正面打盾蓄能，等锁定后绕背" if s.energy<s.rules.cap else "已蓄满，等锁定后绕背普攻"
	elif in_fan:
		if s.left<=0.75: msg+="即将横扫 · 快离开红扇"
		elif can_throw: msg+="左键瞄盾后按 E，或离开红扇"
		elif can_flank: msg+="贴近按 E 留身，冲到盾后夹击"
		else: msg+="绕到青色背面普攻，或离开红扇"
		hue=g.RED
	elif can_throw:
		msg+="已离开红扇 · 按住左键瞄盾后按 E"
	else:
		msg+="已离开红扇 · 绕到青色背面普攻"
	g.draw_encounter_label(msg,hue,e.p.y<174 and g.hero.y<530)
