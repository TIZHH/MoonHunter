extends RefCounted

# During the leap the wall is only a footprint. It becomes solid as the
# keeper lands and starts tracking the hunter.
func _step(g,f):
	var tint=g.bell_art.TINT[g.ALLEY]
	var r=f.foe.r+8
	if f.foe.p.distance_to(f.source)>r:
		g.draw_dashed_line(f.foe.p,f.source,Color(tint,0.64),2,8)
	g.draw_arc(f.source,r,0,TAU,32,Color(tint,0.68),2)
	g.sprite(g.bell_art._glyph(g.ALLEY),f.source,2)
	for i in [-1,0,1]:
		var p=f.wall+Vector2.DOWN*i*f.rules.height
		var size=Vector2(f.rules.half*2,f.rules.height)
		var rect=Rect2(p-size*0.5,size).grow(-2)
		g.draw_rect(rect,Color(tint,0.14))
		g.draw_rect(rect,Color(tint,0.67),false,2)
		g.diamond(p,5,tint)

# Boss charges are not necessarily horizontal. Offset the two edges by
# the actual normal, retaining the same circular end caps as a sweep.
func _charge(g,f,c):
	if f.hits>0: return
	var a=f.foe.p if f.phase=="charge" else f.source
	var b=f.end_pos
	var distance=a.distance_to(b)
	if distance<2: return
	var d=(b-a)/distance
	var r=f.rules.width
	var track=f.phase=="track"
	g.draw_line(a,b,Color(c,0.08 if track else 0.16),2*r)
	for side in [-1,1]:
		var edge=d.orthogonal()*r*side
		if track: g.draw_dashed_line(a+edge,b+edge,c,2,10)
		else:
			g.draw_line(a+edge,b+edge,g.INK,6)
			g.draw_line(a+edge,b+edge,c,3)
		var angle=d.angle()-PI/2*side
		g.draw_arc(b if side==1 else a,r,angle,angle+PI,20,c,2)
	var n=ceili(distance/110)
	for i in n:
		var q=a.lerp(b,(i+0.67)/n)
		if q.distance_to(f.foe.p)>f.foe.r: g.alley_art._arrow(g,q,d,c)

func _shot(g,f,a,b):
	var t=g.rubble.first_stop(f,a,b,g.SHOT_RADIUS)
	var blocked=t<=1.0
	var q=a.lerp(b,t) if blocked else b
	if a.distance_to(q)<4: return
	var color=g.GOLD if blocked else g.RED
	g.draw_dashed_line(a,q,Color(color,0.65),2,8)
	if blocked:
		g.diamond(q,6,g.INK)
		g.diamond(q,3,g.GOLD)
	elif not g.subtle:
		g.draw_line(a,q,Color(color,0.08),2*g.SHOT_HIT_RADIUS)

func _incoming(g,f):
	for b in g.shots:
		if b.mask!=-1 or b.t<=0 or b.get("alley_event",-1)!=f.index: continue
		var end=b.p+b.v*minf(0.5,b.t)
		var t=g.rubble.first_stop(f,b.p,end,g.SHOT_RADIUS)
		if t<=1: end=b.p.lerp(end,t)
		if b.p.distance_to(end)<2: continue
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,b.p,end)
		if foot.distance_to(g.hero)<=g.SHOT_HIT_RADIUS: return true
	return false

func world(g):
	var f=g.alley
	if f.foe==null or f.phase=="idle": return
	if f.phase=="step":
		_step(g,f)
		return
	if f.phase in ["stun","miss"]:
		g.alley_art.world(g)
		return
	var c=g.GOLD if f.phase=="track" else g.RED
	if f.phase=="track":
		for end in g.bell_alley.rays: _shot(g,f,f.source,end)
	elif f.phase in ["lock","charge"]:
		for b in g.shots:
			if b.mask==-1 and b.t>0 and b.get("alley_event",-1)==f.index:
				_shot(g,f,b.p,b.p+b.v*minf(0.85,b.t))
	_charge(g,f,c)
	for i in f.pieces.size():
		g.alley_art._wall(g,f.pieces[i],i==f.slot,c)
	if f.slot>=0 and f.slot<f.pieces.size():
		var point=g.bell_alley.impact
		g.diamond(point,10,g.INK)
		g.diamond(point,7,c)
		g.diamond(point,3,g.WHITE)

func _charge_mark(g,at,c):
	g.diamond(at,8,g.INK)
	g.diamond(at,6,c)
	g.diamond(at,3,g.WHITE)

func counter(g,fx,t):
	var u=0.65 if g.subtle else minf(1.0,t*1.26)
	var p=fx.p.lerp(fx.to,u)+Vector2.DOWN*fx.r*20*sin(PI*u)
	var a=clampf((1-t)*4,0,1)
	g.draw_line(fx.p,p,Color(g.MINT,0.66*a),3)
	g.diamond(p,8,Color(g.INK,a))
	g.diamond(p,6,Color(fx.c,a))
	g.diamond(p,4,Color(g.WHITE,a))

func waking(g,f):
	if f.phase!="stun" or f.left>g.bell_alley.rules.wake_warning: return false
	return g.hero.distance_to(f.foe.p)<f.foe.r+g.PLAYER_RADIUS*2

func overlay(g):
	var f=g.alley
	var echo=g.wall_echo
	if f.phase in ["idle","step"] or f.foe==null: return
	if f.phase=="stun": g.alley_art.overlay(g)
	if waking(g,f):
		var radius=f.foe.r+g.PLAYER_RADIUS
		g.draw_arc(f.foe.p,radius,0,TAU,36,g.INK,6)
		g.draw_arc(f.foe.p,radius,0,TAU,36,g.RED,3)
	var open=f.phase=="stun" and not g.rubble.spent
	var c=g.MINT if open else g.GOLD
	for i in echo.points.size():
		var at=echo.stored_at(g,i) if open else echo.points[i]
		if at.distance_to(g.hero)>20: _charge_mark(g,at,c)
	if open and g.rubble.preview(g):
		var p=f.foe.p
		var angle=(f.gap-p).angle()+PI
		g.draw_arc(p,f.foe.r+8,angle-0.65,angle+0.65,12,g.INK,6)
		g.draw_arc(p,f.foe.r+8,angle-0.65,angle+0.65,12,g.MINT,3)

func _action(g):
	var echo=g.wall_echo
	var k=g.rubble
	if echo.notice_left>0: return echo.notice
	if k.spent:
		if k.notice_left>0: return k.notice
		return "后备已追击 · 趁眩晕进攻"
	var bonus="返还 %d 弹"%echo.count if echo.count>0 else "后备追击"
	var msg="进青框或穿缺口打中守钟者 · "+bonus
	if k.preview(g): msg="已瞄准 · 按住左键穿缺口 / "+bonus
	if k.can_pull(g) and not k.gust_used: msg+=" / E 聚风回卷"
	return msg

func hud(g):
	var f=g.alley
	var echo=g.wall_echo
	if f.phase=="idle" or g.bell_kind!=g.ALLEY:
		if echo.notice_left>0: g.draw_encounter_label(echo.notice,g.MINT)
		return
	var title="断垣落位"
	var msg="守钟者后跳 · 移到矮墙背后"
	var c=g.GOLD
	if f.phase=="track":
		title="引撞断垣"
		if f.lured: msg="假身引冲 · 藏在墙后挡弹"
		elif f.slot<0: msg="调整站位 · 让金色冲锋线对准墙段"
		else: msg="躲到墙后截弹 · 撞开后穿缺口反击"
	elif f.phase in ["lock","charge"]:
		title="截弹 × %d"%echo.count
		if g.alley_art._danger(g,f):
			msg="马上侧移出红道 · 躲到墙后"
			c=g.RED
		elif _incoming(g,f):
			c=g.RED
			msg="扇射将至 · 侧移避弹"
		elif f.slot<0: msg="冲锋偏离石墙 · 避开红道和飞弹"
		else: msg="墙后挡弹 · 待撞开后从青框反击"
	elif f.phase=="stun":
		c=g.MINT
		title="截弹 × %d"%echo.count if not g.rubble.spent else "后备追击"
		msg=_action(g)
		if waking(g,f):
			c=g.RED
			title="即将起身"
			msg="守钟者即将起身 · 退到红圈外"
	elif f.phase=="miss":
		title="撞空"
		msg="下次躲到墙后 · 引守钟者撞墙"
	g.mid(title,892,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),892,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c,f.source.y<168 and g.hero.y<512)
