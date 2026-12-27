extends RefCounted

# The retaining wall stops the shell only. Keep gaps wide enough to make
# the hunter's escape route through the posts apparent.
func _posts(g):
	var wall=g.roller.arena(g).grow(g.roller.rules.radius)
	var a=wall.position
	var b=wall.end
	g.roller_art._posts(g,a,Vector2(b.x,a.y))
	g.roller_art._posts(g,Vector2(b.x,a.y),b)
	g.roller_art._posts(g,b,Vector2(a.x,b.y))
	g.roller_art._posts(g,Vector2(a.x,b.y),a)

func _chain(g,point,r,c):
	if g.boss==null: return
	var origin=g.boss.p
	var length=origin.distance_to(point)-g.boss.r-r
	if length<=6: return
	var d=origin.direction_to(point)
	var a=origin+d*g.boss.r
	var b=point-d*r
	g.draw_line(a,b,Color(g.INK,0.84),4)
	g.draw_line(a,b,Color(c,0.72),1)
	var n=ceili(length/20)
	for i in n:
		var q=a.lerp(b,(i+0.5)/n)
		g.diamond(q,4,g.INK)
		g.diamond(q,2,c)

func _suggest(g,r):
	# The mint line belongs to the real cursor path. Show only the second
	# leg of the recommended shot in gold until any bank becomes viable.
	var d=r.guide.direction_to(r.core)
	var a=r.guide+d*(r.rules.snap+3)
	var b=r.core-d*(r.rules.radius+4)
	if (b-a).dot(d)<12: return
	g.draw_dashed_line(a,b,Color(g.GOLD,0.75),2,6)
	var t=0.6 if g.subtle else fposmod(g.elapsed*1.3,1)
	g.roller_art._chevron(g,a.lerp(b,t),d,g.GOLD)

func world(g):
	var f=g.roller
	var r=g.bell_roller
	if f.phase=="idle": return
	_posts(g)
	if f.phase=="track":
		_chain(g,f.p,f.rules.radius,g.GOLD)
	elif r.armed:
		var viable=r.preview(g)
		_chain(g,r.core,r.rules.radius,g.MINT if viable else g.GOLD)
		if f.phase=="stun" and not viable: _suggest(g,r)
	g.roller_art.world(g)

func _target(g,p,radius,ready):
	var c=g.MINT if ready else g.GOLD
	var focus=g.cursor.distance_to(p)<=radius
	var clear=p.distance_to(g.hero)>27 and (g.boss==null or p.distance_to(g.boss.p)>g.boss.r+15)
	if clear:
		g.draw_circle(p,18,Color(g.INK,0.93))
		g.draw_arc(p,14,0,TAU,28,c,3)
		g.draw_circle(p,6,c)
		g.draw_circle(p,3,g.WHITE)
	var pulse=0 if g.subtle or focus else roundi(2*sin(g.elapsed*7))
	for i in 4:
		var angle=i*PI/2
		var d=Vector2.from_angle(angle)
		var tip=p+d*21
		var end=p+d*(radius+pulse+3)
		g.draw_line(tip,end,g.INK,7)
		g.draw_line(tip,end,g.WHITE if focus else c,3)
		g.draw_arc(p,radius,angle+0.32,angle+PI/2-0.32,10,g.INK,5)
		g.draw_arc(p,radius,angle+0.32,angle+PI/2-0.32,10,c,2)
	# Label the wall, not the core. Position it away from the hunter and
	# leave room for the action line at either edge of the arena.
	for offset in [Vector2(0,-48),Vector2(0,48),Vector2(-64,0),Vector2(64,0)]:
		var at=p+offset
		if at.y<142 or at.y>565 or at.distance_to(g.hero)<51: continue
		if at.distance_to(g.bell_roller.core)<61 or at.distance_to(g.roller.p)<58: continue
		if g.boss!=null and at.distance_to(g.boss.p)<g.boss.r+30: continue
		g.draw_rect(Rect2(at-Vector2(24,12),Vector2(48,24)),Color(g.INK,0.94))
		g.mid("对准" if ready else "墙靶",at.x,at.y+6,16,c,true)
		break

func _core(g,r,viable):
	var p=r.core
	var radius=r.rules.radius
	var c=g.MINT if viable else g.GOLD
	g.draw_arc(p,radius,0,TAU,8,g.INK,6)
	g.draw_arc(p,radius,0,TAU,8,c,3)
	for i in 4:
		var q=p+Vector2.from_angle(i*PI/2)*(radius+3)
		g.diamond(q,6,g.INK)
		g.diamond(q,4,c)
	if p.distance_to(g.hero)<28 or p.distance_to(g.roller.p)<33: return
	g.diamond(p,26,g.INK)
	g.diamond(p,22,Color("c57736"))
	g.diamond(p+Vector2(0,-3),18,g.GOLD)
	g.diamond(p,12,Color("af572e"))
	g.diamond(p,8,g.WHITE)
	g.draw_line(p+Vector2(-12,-6),p+Vector2(-6,-12),g.WHITE,3)

func _break_flash(g,r):
	if g.boss==null: return
	var p=g.boss.p
	var c=g.HUES[r.owner] if r.owner>=0 else g.MINT
	var size=g.boss.r+15
	for side in [-1,1]:
		var a=0 if side==1 else PI
		g.draw_arc(p,size,a-0.55,a+0.55,12,c,3)
		g.roller_art._chevron(g,p+Vector2(side*(size+4),0),Vector2(-side,0),g.MINT)
	if g.subtle: return
	var t=(r.rules.notice-r.notice_left)/0.38
	if t<0 or t>=1: return
	for i in 10:
		var d=Vector2.from_angle(TAU*i/10+0.2)
		var q=r.core+d*(19+(i%3+2)*18*t)+Vector2(0,t*t*35)
		if q.distance_to(g.hero)<23: continue
		g.diamond(q,7-5*t,g.GOLD if i%2 else c)

func overlay(g):
	var f=g.roller
	var r=g.bell_roller
	if r.broken and r.notice_left>0:
		_break_flash(g,r)
		return
	if not r.armed: return
	var viable=r.preview(g)
	_core(g,r,viable)
	if f.phase=="stun":
		var target=r.guide
		if viable and g.cursor.distance_to(target)>r.rules.snap:
			# A custom angle can succeed without snapping to the suggested
			# point. Mark the actual first bounce instead of a false target.
			var path=g.bank.preview(g)
			if path.size()>2: target=path[1]
		_target(g,target,r.rules.snap,viable)

func _controls(g):
	if g.bank.near(g):
		return "按住左键 / E 反滚" if g.card_cd<=0 else "按住左键反滚"
	if g.card_cd<=0: return "按 E 远程反滚"
	if g.mask_cd<=0 and g.other_card_cd<=0: return "Q 换面再 E / 靠近按住左键"
	return "靠近滚石按住左键"

func hud(g):
	var f=g.roller
	var r=g.bell_roller
	if f.phase=="idle" or g.bell_kind!=g.ROLLER:
		if r.notice_left>0: g.draw_encounter_label(r.notice,g.MINT if r.broken else g.GOLD)
		return
	var msg="滚石追踪 · 锁定后侧移，再瞄墙靶" if not f.lured else "假身引滚石 · 撞墙后瞄墙靶"
	var title="回岩追踪"
	var c=g.GOLD
	if f.phase in ["lock","charge"]:
		title="锁定" if f.phase=="lock" else "直冲"
		c=g.RED
		msg="侧移出红道 · 等撞墙后瞄墙靶"
		if f.hits>0:
			msg="撞墙后反滚 · 弹墙撞金色岩心"
			c=g.PALE
	elif f.phase=="stun":
		title="反滚破甲"
		msg="鼠标瞄墙靶 · 等靶心变青再反滚"
		var hits=r.breaking_bounce(g)
		if hits>0:
			c=g.MINT
			msg="已对准 · 弹墙 %d 次破甲 · "%hits+_controls(g)
	elif f.phase=="return":
		title="弹墙 %d 次"%g.bank.bounces
		c=g.MINT
		msg="反滚中 · 弹墙后撞岩心才能破甲"
		if r.broken:
			msg=r.notice if r.notice_left>0 else "金色岩心已碎 · 追击守钟者"
		elif r.armed and r.preview(g): msg="弹道已对准 · 准备追击守钟者"
		else: c=g.GOLD
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c,f.p.y<170 and g.hero.y<510)
