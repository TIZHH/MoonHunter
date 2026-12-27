extends RefCounted

const COLORS={
	"#":"0b1024","b":"263060","v":"583988","p":"9061c6","i":"cebdf7",
	"w":"fff5cb","g":"f4ae46","r":"ff4662","d":"661e47"
}
# A painted hourglass on the abdomen, four eyes and a pair of ivory fangs.
const BODY=[
	"....###","..##ipi",".#ipppv","#ipgwgg",
	"#pvvggv","#pvvdgd","#vvgggg","#bvpppp",
	".#b#bbb","#vb####","#b#rr#w","#b#rw#w",
	".##dd##","..#i#..","...#w#.","....#.."
]
var shell

func _shell():
	var w=BODY[0].length()
	var img=Image.create(2*w-1,BODY.size(),false,Image.FORMAT_RGBA8)
	for y in BODY.size():
		for x in w:
			var key=BODY[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(COLORS[key]))
			img.set_pixel(img.get_width()-1-x,y,Color(COLORS[key]))
	return ImageTexture.create_from_image(img)

func monster(g,e,p,tint):
	if shell==null: shell=_shell()
	var f=g.spiders
	var marked=f.lit[e.spider_index]
	var hue=g.MINT if marked else g.GOLD
	var motion=not g.subtle and e.ice<=0
	for side in [-1,1]:
		for i in 4:
			var step=roundf(sin(g.elapsed*10+side*i*1.8)*3) if motion else 0
			var root=p+Vector2(side*8,i*5-7)
			var knee=p+Vector2(side*(18+int(i==1 or i==2)*5),i*10-18+step)
			var tip=p+Vector2(side*(23+int(i==1 or i==2)*6),i*12-14+step)
			if i==0: tip+=Vector2(side*-3,-11)
			g.draw_line(root,knee,g.INK,7)
			g.draw_line(knee,tip,g.INK,6)
			g.draw_line(root,knee,Color("b190df")*tint,3)
			g.draw_line(knee,tip,Color("8976d9")*tint,2)
			g.diamond(knee,3,hue)
	g.sprite(shell,p,3,tint)
	if marked:
		var at=p+Vector2.UP*9
		g.diamond(at,8,g.INK)
		g.diamond(at,6,g.MINT)
		g.diamond(at,3,g.WHITE)

func _chevron(g,p,d,color):
	if p.distance_to(g.hero)<32: return
	for side in [-1,1]:
		var tail=p-d.rotated(side*0.65)*14
		g.draw_line(tail,p,g.INK,6)
		g.draw_line(tail,p,color,3)

func _lane(g,f):
	if f.friendly or f.hit_player: return
	var charge=f.phase=="charge"
	var hue=g.GOLD if charge else g.RED
	var width=f.rules.width+g.PLAYER_RADIUS
	var extent=f.rules.half+width
	var span=absf(f.end.x-f.p.x)
	if span<2: return
	var left=minf(f.end.x,f.p.x)
	var wash=Color(hue,0.065 if charge else 0.12)
	g.draw_rect(Rect2(left,f.p.y-extent,span,extent*2),wash)
	# Match the swept capsule's rounded trailing edge. The far end is already
	# on the field wall, but the side behind the moving web can still hurt.
	var tail=-f.dir*width
	g.draw_rect(Rect2(minf(f.p.x,f.p.x+tail.x),f.a.y,width,f.b.y-f.a.y),wash)
	g.draw_line(f.a+tail,f.b+tail,Color(hue,0.80),2)
	for side in [-1,1]:
		var point=f.a if side<0 else f.b
		var angle=tail.angle()
		g.draw_arc(point,width,angle,angle+side*signf(tail.x)*PI/2,10,hue,2)
		var dy=Vector2(0,side*extent)
		var a=f.p+dy
		var b=f.end+dy
		g.draw_line(a,b,g.INK,5)
		if charge: g.draw_dashed_line(a,b,hue,2,11)
		else: g.draw_line(a,b,hue,3)
		var tip=Vector2(clampf(g.hero.x,left+minf(span/2,52),left+span-minf(span/2,52)),a.y+side*17)
		if span>100 and g.FIELD.grow(-5).has_point(tip) and f.danger(g.hero):
			_chevron(g,tip,Vector2(0,side),g.MINT)
	if span<100: return
	var steps=ceili(span/170)
	var shift=0.5 if g.subtle else fposmod(g.elapsed*1.35,1)
	for i in steps:
		var at=f.p.lerp(f.end,(i+0.27+shift*0.68)/steps)
		_chevron(g,at,f.dir,hue)

func _web(g,f,color):
	var v=f.b-f.a
	var back=-f.dir
	var tilt=0 if g.subtle else roundf(2*sin(g.elapsed*13))
	var depth=back*(16+tilt)
	var charging=f.phase=="charge"
	var knots=6 if g.subtle else 8
	var width=f.rules.width
	g.draw_line(f.a,f.b,Color(color,0.23),width*2)
	g.draw_line(f.a,f.b,g.INK,6)
	g.draw_line(f.a,f.b,color,3)
	for i in knots:
		var start=f.a+v*(i/float(knots))
		var end=start+v/knots
		var eye=(start+end)*0.5+depth
		g.draw_line(start,eye,g.INK,4)
		g.draw_line(eye,end,g.INK,4)
		g.draw_line(start,eye,color,2)
		g.draw_line(eye,end,color,2)
		if i+1<knots: g.draw_line(eye,eye+v/knots,color,2)
		if not charging: g.diamond(start,4,g.WHITE)
	if not charging:
		for point in [f.a,f.b]:
			g.diamond(point,11,g.INK)
			g.diamond(point,8,color)
			g.diamond(point,4,g.WHITE)

func _element(g,f):
	var hue=g.HUES[f.owner]
	var count=3 if g.subtle else 5
	var next=f.a
	for i in count:
		var u=(i+0.5)/count
		var p=f.a.lerp(f.b,u)
		var drift=0 if g.subtle else 8*sin(g.elapsed*17+i)
		match f.owner:
			g.CROW:
				var ice=p-f.dir*(26+drift)
				for j in 3:
					var axis=Vector2.from_angle(PI*j/3)*9
					g.draw_line(ice-axis,ice+axis,hue,2)
				g.diamond(ice,4,g.WHITE)
			g.FOX:
				var tip=p+f.dir*10
				g.draw_line(p-f.dir*(34+drift)+Vector2.UP*12,tip,hue,6)
				g.draw_line(p-f.dir*18+Vector2.UP*6,tip,g.WHITE,2)
			g.WOLF:
				g.diamond(p-f.dir*(25+drift),10,g.FLAME)
				g.diamond(p-f.dir*(20+drift),7,g.GOLD)
				g.diamond(p-f.dir*(17+drift),4,g.WHITE)
			g.STAG:
				var spark=p-f.dir*((36 if i%2==0 else 17)+drift)
				g.draw_line(next,spark,hue,7)
				g.draw_line(next,spark,g.WHITE,2)
				next=spark
	if f.owner==g.STAG:
		g.draw_line(next,f.b,hue,7)
		g.draw_line(next,f.b,g.WHITE,2)

func draw(g):
	var f=g.spiders
	if f.phase=="idle": return
	_lane(g,f)
	var color=g.GOLD if f.phase=="charge" else g.RED
	if f.friendly: color=g.MINT
	elif f.hit_player: color=g.PALE
	_web(g,f,color)
	if f.friendly: _element(g,f)

func _alive(f,i):
	return i<f.spiders.size() and f.spiders[i]!=null and f.spiders[i].hp>0

func _target(g,f,i):
	var p=f.a if i==0 else f.b
	var lit=f.lit[i]
	var alive=_alive(f,i)
	var color=g.MINT if lit else (g.GOLD if alive else g.RED)
	if alive and not lit:
		# Frame the body itself even when the hunter is too close to show
		# the side badge. Leave the health bar and status pips unobscured.
		for side in [-1,1]:
			var tip=p+Vector2(22*side,0)
			_chevron(g,tip,Vector2(-side,0),color)
	if not alive: g.diamond(p,7,color)
	var at=p-f.dir*47
	if at.distance_to(g.hero)<32: at=p+f.dir*47
	if at.distance_to(g.hero)<32: return
	g.diamond(at,16,g.INK)
	g.diamond(at,13,color)
	g.diamond(at,10,g.INK)
	if lit:
		g.draw_line(at+Vector2(-6,0),at+Vector2(-2,4),g.WHITE,3)
		g.draw_line(at+Vector2(-2,4),at+Vector2(6,-5),g.WHITE,3)
	elif alive:
		g.diamond(at,5,color)
	else:
		for signum in [-1,1]:
			var slash=Vector2(5,5*signum)
			g.draw_line(at-slash,at+slash,g.RED,3)

func overlay(g):
	var f=g.spiders
	if f.phase=="idle": return
	if f.phase=="charge":
		_target(g,f,0)
		_target(g,f,1)
	if f.p.distance_to(g.hero)<42: return
	if f.friendly:
		g.diamond(f.p,21,g.INK)
		g.diamond(f.p,18,g.HUES[f.owner])
		g.diamond(f.p,15,g.INK)
		g.draw_texture_rect_region(g.players[f.owner],Rect2(f.p.round()-Vector2(12,8),Vector2(24,15)),
			Rect2(0,0,16,10))
	elif f.phase=="charge":
		g.draw_circle(f.p,17,g.INK)
		if f.progress<0.999:
			g.draw_arc(f.p,14,-PI/2,-PI/2+TAU*(1-f.progress),28,g.GOLD if f.left>0.65 else g.RED,3)
		_chevron(g,f.p+f.dir*5,f.dir,g.WHITE)

func _broken(f):
	for i in 2:
		if not f.lit[i] and not _alive(f,i): return true
	return false

func visible(g):
	var f=g.spiders
	return f.phase!="idle" or f.notice_left>0 or (f.index<f.rules.events.size() and f.rules.events[f.index]-g.elapsed<=f.rules.preview)

func hud(g,show_clock=true):
	var f=g.spiders
	if f.phase=="idle":
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT if f.friendly else g.PALE)
		else:
			g.draw_encounter_label("牵网蛛将至 · 普攻打中双蛛，让"+g.MASKS[g.pair[1-g.hand]]+"扫网",g.GOLD)
		return
	var title="蛛网横扫"
	var msg=""
	var hue=g.RED
	if f.friendly:
		hue=g.MINT
		title=g.MASKS[f.owner]+"接管"
		msg=("一轮双中 · 宽网  " if f.expanded else "扫网  ")+g.MASKS[f.owner]+f.rules.masks[f.owner].tip+" · 已中 %d 敌"%f.hits
	elif f.phase=="charge":
		var danger=f.danger(g.hero)
		var count=int(f.lit[0])+int(f.lit[1])
		title="牵网蛛 %d/2"%count
		hue=g.GOLD
		if danger and f.left<0.7:
			hue=g.RED
			msg="蛛网将至 · 上下离开金带，或冲刺穿网"
		elif _broken(f):
			msg="蛛丝断裂 · 击杀另一只解网，或上下躲开"
		elif count==1:
			var next="下" if f.lit[0] else "上"
			msg="普攻再打"+next+"方蜘蛛 · "+g.MASKS[g.pair[1-g.hand]]+"接管扫网"
		else:
			var mask=g.current()
			var forms=g.growth.owned[mask]
			if g.growth.WIDE in forms:
				msg=["多重射击瞄准网心","贴近双蛛挥满月斩","七星铳瞄准网心","分岔雷同时打双蛛"][mask]
			elif g.growth.FOCUSED in forms:
				msg=["沿蛛网射穿云箭","沿蛛网使长锋刺","沿蛛网射贯火弹","沿蛛网放贯雷束"][mask]
			else: msg="普攻分别打中双蛛"
			msg+=" · 一轮双中变宽网，也可上下躲开"
	elif f.hit_player:
		hue=g.PALE
		msg="蛛网已扫过 · 这张网不会再次伤人"
	elif f.danger(g.hero):
		msg="上下离开红带，或按空格冲刺穿网" if g.dash_cd<=0 else "快上下离开红带"
	else:
		msg="已避开 · 等蛛网扫过"
		hue=g.MINT
	if show_clock:
		g.mid(title,896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,hue,f.a.y<156 and g.hero.y<530)
