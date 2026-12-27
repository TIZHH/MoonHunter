extends RefCounted

const TIDE=Color("5ce7ec")
const PEACH=Color("ffab69")

# Work in boat-relative space. End each incoming ray at its first point
# of contact, leaving the unprotected flank shots visible past the boat.
func _path_end(f,a,b):
	return a.lerp(b,minf(1.0,f.contact(a,b,f.end_pos)))

func _trail(g,f,a,b):
	var end=_path_end(f,a,b)
	var length=a.distance_to(end)
	if length<3: return
	var d=(end-a)/length
	var catchable=end!=b
	var tracking=f.phase=="track"
	var c=g.GOLD if tracking else (PEACH if catchable else g.RED)
	var at=Geometry2D.get_closest_point_to_segment(g.hero,a,end)
	var risk=not tracking and at.distance_to(g.hero)<=g.SHOT_HIT_RADIUS
	if not catchable or risk:
		g.draw_line(a,end,Color(c,0.06 if tracking else 0.13),g.SHOT_HIT_RADIUS*2)
	if risk:
		g.draw_line(a,end,g.INK,5)
		g.draw_line(a,end,g.RED,3)
	else: g.draw_dashed_line(a,end,Color(c,0.64 if tracking else 0.94),2,10)
	if length>34:
		var t=0.68 if g.subtle else 0.2+0.67*fmod(g.elapsed*1.6,1.0)
		var q=a.lerp(end,t)
		if q.distance_to(g.hero)>24: g.river_art._arrow(g,q,d,c)
	if catchable:
		g.diamond(end,6,g.INK)
		g.diamond(end,4,TIDE)

func _channel(g,f):
	var a=f.start
	var b=f.end_pos
	if a.distance_to(b)<2: return
	var d=a.direction_to(b)
	var n=d.orthogonal()
	g.draw_line(a,b,Color("24629b5e"),f.rules.radius*2)
	for side in [-1,1]:
		var offset=n*side*f.rules.radius
		g.draw_dashed_line(a+offset,b+offset,Color(TIDE,0.54),2,8)
	g.draw_arc(b,11,0,TAU,8,TIDE,2)
	g.river_art._arrow(g,b+d*4,d,TIDE)
	if f.phase!="rain" or g.subtle: return
	for i in 5:
		var t=fmod(g.elapsed*1.8+0.2*i,1)
		var q=f.boat-d*(12+50*t)
		var edge=n*(9+t*16)
		g.draw_line(q-edge,q+edge,Color(TIDE,0.55*(1-t)),3)

func _gap(g,f):
	# The opening is a route through this volley, not a permanent shield.
	# Keep it narrower than the distance to the next live side shot.
	var middle=f.start.lerp(f.end_pos,0.5)
	var a=middle+f.dir*82
	var b=middle-f.dir*62
	var d=-f.dir
	var n=d.orthogonal()
	g.draw_line(a,b,Color(g.MINT,0.17),42)
	for side in [-1,1]:
		g.draw_line(a+n*20*side,b+n*20*side,Color(g.MINT,0.63),2)
	for i in 3:
		var t=0.5 if g.subtle else fmod(g.elapsed*2,1)
		var at=a.lerp(b,(i+t)/3)
		if at.distance_to(g.hero)>24: g.river_art._arrow(g,at,d,g.MINT)

func world(g):
	var f=g.bell_river
	if f.phase=="idle": return
	if f.phase in ["track","lock","rain"]:
		_channel(g,f)
		if f.phase!="rain":
			for end in f.rays: _trail(g,f,f.source,end)
		if f.foe==null or f.source.distance_to(f.foe.p)>52:
			g.draw_circle(f.source,22,g.INK)
			g.draw_arc(f.source,20,0,TAU,8,TIDE,2)
			g.sprite(g.bell_art._glyph(g.RIVER),f.source,2)
	if f.phase=="rain":
		if f.captured>=g.lantern.rules.capacity: _gap(g,f)
		for shot in g.shots:
			if shot.mask==-1 and shot.t>0 and shot.get("river_event",-1)==f.index:
				_trail(g,f,shot.p,shot.p+shot.v*f.left)
	var p=f.boat
	var r=f.rules.radius
	g.draw_circle(p,r+6,Color("082335db"))
	g.draw_arc(p,r,0,TAU,32,TIDE,3)
	g.sprite(g.river_art._sprite("raft"),p,2,g.WHITE)
	if not g.subtle:
		for i in 3:
			var q=p+Vector2.from_angle(g.elapsed*1.8+i*TAU/3)*(r+2)
			g.diamond(q,4,g.WHITE)

func overlay(g):
	var f=g.bell_river
	if f.phase=="idle": return
	var l=g.lantern
	var pos=f.boat+Vector2(0,10)
	if g.hero.distance_to(pos)<38: pos+=Vector2(0,-44)
	for i in int(l.rules.capacity):
		var q=pos+Vector2((i-(l.rules.capacity-1)*0.5)*14,0)
		g.diamond(q,8,g.INK)
		g.diamond(q,6,g.GOLD if i<l.stock else Color("527088"))
		if i<l.stock: g.diamond(q,3,g.WHITE)
	if l.stock<=0: return
	var aimed=l.aimed(g)
	var c=g.MINT if aimed else g.GOLD
	for i in 4:
		var a=i*PI/2+PI/4
		var q=f.boat+Vector2.from_angle(a)*l.rules.radius
		if q.distance_to(g.hero)<22: continue
		g.draw_arc(f.boat,l.rules.radius,a-0.29,a+0.29,8,g.INK,5)
		g.draw_arc(f.boat,l.rules.radius,a-0.29,a+0.29,8,c,2)
		if aimed: g.diamond(q,4,g.WHITE)

func _incoming(g,f):
	for b in g.shots:
		if b.mask!=-1 or b.t<=0 or b.get("river_event",-1)!=f.index: continue
		var end=_path_end(f,b.p,b.p+b.v*f.left)
		end=b.p.move_toward(end,b.v.length()*0.48)
		if b.p.distance_to(end)<1: continue
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,b.p,end)
		if foot.distance_to(g.hero)<=g.SHOT_HIT_RADIUS: return true
	return false

func _shoot(g,l):
	var action="左键瞄船反射"
	if not l.in_range(g): action="靠近后左键瞄船"
	elif l.aimed(g):
		action="已瞄船 · 按住左键"
		var form=g.imprint_form(g.current())
		if form==g.growth.WIDE and g.bell_river.phase=="rain": action="左键反射并消弹"
		elif form==g.growth.FOCUSED: action="左键提前破甲"
	if g.card_cd<=0: action+=" / E 后备助攻"
	elif g.mask_cd<=0 and g.other_card_cd<=0: action+=" / Q 换面再 E"
	return action

func hud(g):
	var f=g.bell_river
	var l=g.lantern
	if f.phase=="idle":
		if l.notice_left>0: g.draw_encounter_label(l.notice,g.MINT)
		elif f.notice_left>0: g.draw_encounter_label(f.notice,TIDE)
		return
	var c=g.GOLD
	var title="浮灯追踪"
	var msg="灯船将横穿扇面 · 留意两侧漏弹"
	if f.lured: msg="假身引弹 · 被假身截走的弹不会进船"
	if f.phase=="lock":
		title="扇射锁定"
		c=g.RED
		msg="躲开红线 · 等灯船收弹后再突入"
	elif f.phase in ["rain","open"]:
		c=TIDE
		title="存弹 %d / %d"%[l.stock,l.rules.capacity]
		if f.phase=="rain" and _incoming(g,f):
			c=g.RED
			msg="来弹贴近 · 立刻侧移或冲刺" if g.dash_cd<=0 else "来弹贴近 · 立刻侧移"
		elif f.phase=="rain" and g.river_echo.broken:
			msg=l.notice+" · 沿青色缺口突入"
		elif l.notice_left>0: msg=l.notice
		elif l.stock>0:
			msg=_shoot(g,l)
			if f.phase=="rain" and f.incoming(g)+l.stock>=l.rules.capacity:
				msg="攒满易伤 / "+msg
			elif f.incoming(g)==0:
				msg="余弹可用 / "+msg
		elif f.phase=="rain" and f.captured>=l.rules.capacity:
			msg="从青色缺口突入 · 避开两侧飞弹"
		elif f.phase=="rain":
			msg="避开两侧 · 等灯船接满三枚自动反击" if f.incoming(g)>=l.rules.capacity else "留意两侧飞弹 · 有存弹就能提前反射"
		elif f.notice_left>0: msg=f.notice
		else: msg="扇射已停 · 追击守钟者"
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c,f.boat.y<175 and g.hero.y<518)
