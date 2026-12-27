extends RefCounted

func _landing(g,f):
	if f.start.distance_to(f.p)>10:
		g.draw_dashed_line(f.start,f.p,Color(g.GOLD,0.58),2,8)
	g.draw_arc(f.p,g.boss.r+8,0,TAU,36,g.GOLD,2)
	g.sprite(g.bell_art._glyph(g.TOMB),f.p,2)
	for i in 2:
		var p=f.p+Vector2.RIGHT*(2*i-1)*f.rules.spread
		var c=g.tomb_art.TONES[i]
		g.draw_arc(p,27,0,TAU,24,c,2)
		g.sprite(g.tomb_art._beast(i),p,2,Color(c,0.58))

func _fan(g,f):
	for v in f.rays:
		var d=v.normalized()
		var start=f.p+d*g.boss.r
		var end=f.p+v*f.rules.rest
		var near=Geometry2D.get_closest_point_to_segment(g.hero,f.p,end)
		if near.distance_to(g.hero)<=g.SHOT_HIT_RADIUS:
			g.draw_line(start,end,Color(g.RED,0.18),g.SHOT_HIT_RADIUS*2)
			g.draw_line(start,end,g.RED,3)
		else: g.draw_dashed_line(start,end,Color(g.RED,0.7),2,8)
		g.tomb_art._arrow(g,start+d*48,d,g.RED)

func _guide(g):
	var line=g.soul.preview(g)
	if line.size()<3: return
	var a=line[0]
	var b=line[1]
	var width=line[2]
	if a.distance_to(b)<2: return
	var aligned=g.soul.aligned(g)
	var c=g.MINT if aligned else g.GOLD
	var axis=a.direction_to(b)
	g.draw_line(a,b,Color(c,0.18 if aligned else 0.06),width*2)
	for side in [-1,1]:
		var edge=axis.orthogonal()*side*width
		var angle=axis.angle()-side*PI/2
		if aligned: g.draw_line(a+edge,b+edge,Color(c,0.74),2)
		else: g.draw_dashed_line(a+edge,b+edge,Color(c,0.6),2,9)
		g.draw_arc(a if side==-1 else b,width,angle,angle+PI,14,Color(c,0.6),2)
	if aligned:
		g.draw_line(a,b,Color(g.MINT,0.85),4)
		g.draw_dashed_line(a,b,g.WHITE,2,10)
	else:
		# The closest point also handles a sweep that falls short of the boss.
		var q=Geometry2D.get_closest_point_to_segment(g.boss.p,a,b)
		var d=q.direction_to(g.boss.p)
		var end=g.boss.p-d*(g.boss.r+6)
		g.draw_dashed_line(q,end,g.GOLD,2,6)
		g.tomb_art._arrow(g,end,d,g.GOLD)

func _reel_path(g):
	var e=g.tomb.members[1-g.tomb.down_slot]
	var goal=g.soul.reel_goal(g)
	if goal.distance_to(e.p)<32: return
	var c=g.MINT if g.soul.reel_aligned(g) else g.GOLD
	g.draw_line(e.p,goal,g.INK,5)
	g.draw_dashed_line(e.p,goal,c,3,6)
	g.tomb_art._arrow(g,goal,e.p.direction_to(goal),c)
	g.draw_arc(goal,16,0,TAU,16,c,2)

func world(g):
	var f=g.bell_tomb
	if g.boss==null or f.phase=="idle": return
	if f.phase=="step":
		_landing(g,f)
		return
	var s=g.soul
	var pair=g.tomb
	if s.flash>0: g.tomb_art._sweep(g,s.a,s.b,s.width,true)
	if f.phase!="guard": return
	if pair.phase in ["pair","down"]: _guide(g)
	if pair.phase=="down" and pair.down_slot>=0:
		g.tomb_art._ghost(g,pair)
		if g.next_card()==g.THROW and s.can_cast(g): _reel_path(g)
	if f.warning: _fan(g,f)

func _cast(g):
	for e in g.tomb.members:
		if e==null or e.hp<=0: continue
		for side in [-1,1]:
			var p=e.p+Vector2.RIGHT*side*39
			if not g.FIELD.has_point(p) or p.distance_to(g.hero)<33: continue
			if p.distance_to(g.boss.p)<g.boss.r+22: continue
			g.draw_circle(p,12,g.INK)
			g.mid("E",p.x,p.y+6,16,g.GOLD,true)
			break

func overlay(g):
	var f=g.bell_tomb
	if g.boss==null or f.phase!="guard": return
	var pair=g.tomb
	if f.protected_by_pair(g):
		for i in 2:
			var angle=PI*(0.5+i)
			g.draw_arc(f.p,g.boss.r+6,angle+0.14,angle+PI-0.14,18,g.INK,7)
			g.draw_arc(f.p,g.boss.r+6,angle+0.14,angle+PI-0.14,18,g.tomb_art.TONES[i],3)
	if pair.phase=="down": g.tomb_art.overlay(g)
	elif pair.phase=="pair" and g.soul.can_cast(g): _cast(g)
	if pair.phase not in ["pair","down"] or not g.soul.aligned(g): return
	var radius=g.boss.r+9
	for i in 4:
		var angle=(i+0.5)*PI/2
		if g.hero.distance_to(f.p+Vector2.from_angle(angle)*radius)<26: continue
		g.draw_arc(f.p,radius,angle-0.25,angle+0.25,8,g.INK,7)
		g.draw_arc(f.p,radius,angle-0.25,angle+0.25,8,g.MINT,3)

func _instruction(g,aligned,down):
	if aligned:
		if down: return "反扫已对准 · 复生前击倒另一只"
		return "青线穿过守钟者 · 接连击倒双兽破防"
	if g.soul.can_cast(g):
		if g.next_card()==g.WIND: return "E 聚风排成直线 · 青线亮时击破双兽"
		if g.next_card()==g.THROW and down:
			return "E 远投拉到青圈 · 击杀可破防" if g.soul.reel_aligned(g) else "远投仍偏离 · 先走位让落点变青"
	if down: return "引另一只移动 · 让残影连线穿过守钟者"
	return "走位引双兽 · 让金线穿过守钟者变青"

func hud(g):
	var f=g.bell_tomb
	if f.phase=="idle": return
	var first="双生落位"
	var second="%.1f 秒"%(ceilf(f.left*10)/10)
	var msg="限时击破双兽 · 反扫穿过守钟者可打断蓄力"
	var c=g.GOLD
	if f.phase=="guard":
		var down=g.tomb.phase=="down"
		var live=down or g.tomb.phase=="pair"
		var aligned=live and g.soul.aligned(g)
		first=("弹幕 " if f.warning else "蓄力 ")+second
		second="复生 %.1f 秒"%(ceilf(g.tomb.left*10)/10) if down else ("已对准" if aligned else "调整连线")
		msg=_instruction(g,aligned,down) if live else ""
		if aligned: c=g.MINT
		if f.protected_by_pair(g):
			second="减伤 %d%%"%roundi(100*(1.0-f.rules.guard_factor))
			if aligned: msg="双兽护钟 · 击倒一只解除减伤，沿青线双杀破防"
		if f.warning:
			c=g.RED
			if not live: second="环形齐射"
			if not live or f.left<0.65: msg="环形齐射 · 后撤躲开红线或冲刺穿弹"
			elif aligned: msg="即将齐射 · 趁青线亮起击倒另一只" if down else "即将齐射 · 趁青线亮起击倒双兽"
		elif not live:
			second="准备避弹"
			msg="守钟者仍在蓄力 · 后撤避弹"
	elif f.phase=="rest":
		if f.broken:
			first="反扫破防"
			c=g.MINT
			msg="反扫命中 · 守钟者易伤，趁机追击"
		elif f.fired:
			first="齐射"
			c=g.RED
			msg="从弹缝穿过，避开环形弹幕"
		else:
			first="收势"
			msg="双兽未现身 · 追击守钟者"
	g.mid(first,892,25,16,c,true)
	g.mid(second,892,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c)
