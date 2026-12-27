extends RefCounted

const STARDUST=Color("c59aff")
const FLARE=Color("ffc89e")

# Clip the three inward paths to the actual capture circle. The two side
# shots keep their full range even after the red centre has discharged.
func _trail(g,f,a,b,tracking):
	var distance=a.distance_to(b)
	if distance<4: return
	var d=(b-a)/distance
	var foot=Geometry2D.get_closest_point_to_segment(f.p,a,b)
	var gap=f.p.distance_to(foot)
	var r=f.rules.radius
	var inward=gap<=r
	if inward:
		var into=a.distance_to(foot)-sqrt(maxf(0,r*r-gap*gap))
		if into<4: return
		b=a+d*into
		distance=into
	var c=g.GOLD if tracking else (FLARE if inward else g.RED)
	var alpha=0.55 if tracking else (0.74 if inward else 0.95)
	if not inward:
		g.draw_line(a,b,Color(c,0.13),g.SHOT_HIT_RADIUS*2)
	g.draw_dashed_line(a,b,Color(c,alpha),2,9)
	if distance>40:
		var t=0.6 if g.subtle else 0.26+0.55*fmod(g.elapsed*1.6,1.0)
		g.well_art._arrow(g,a.lerp(b,t),d,c)

func _salvo(g,f):
	if f.phase=="rain":
		for b in g.shots:
			if b.mask==-1 and b.t>0 and b.get("well_event",-1)==f.index:
				_trail(g,f,b.p,b.p+b.v*f.left,false)
	else:
		for point in f.rays:
			_trail(g,f,f.source,point,f.phase=="track")
		if f.foe==null or f.foe.p.distance_to(f.source)>48:
			g.draw_circle(f.source,17,g.INK)
			g.draw_arc(f.source,17,0,TAU,8,STARDUST,2)
			g.well_art._star(g,f.source,10,g.GOLD)

func _behind(g,f):
	return g.FIELD.grow(-g.PLAYER_RADIUS).has_point(f.p+f.dir*(f.rules.core+48))

func draw(g):
	var f=g.bell_well
	if f.phase in ["idle","resolve"]: return
	var live=f.phase=="open"
	var armed=f.phase in ["track","lock"]
	var r=f.rules.core if armed else f.rules.radius
	var hue=STARDUST
	if armed: hue=g.GOLD if f.phase=="track" else g.RED
	if live: hue=g.MINT
	if not live: _salvo(g,f)
	elif f.stored>0: g.well_art._launch_path(g,f)
	g.draw_circle(f.p,r,Color(hue,0.19))
	g.draw_arc(f.p,r,0,TAU,64,g.INK,7)
	g.draw_arc(f.p,r,0,TAU,64,hue,3)
	if f.progress<0.997:
		g.draw_arc(f.p,r+6,-PI/2,-PI/2+TAU*(1-f.progress),64,g.WHITE,2)
	for i in 4:
		var u=Vector2.from_angle(i*PI/2)
		if armed: g.well_art._arrow(g,f.p+u*(r+16),u,hue)
		else: g.well_art._arrow(g,f.p+u*(r-12),-u,hue)
	if not g.subtle:
		for i in 3:
			var a=g.elapsed*1.9+TAU*i/3
			var q=f.p+Vector2.from_angle(a)*14
			for j in range(1,13):
				var v=f.p+Vector2.from_angle(a+j*0.13)*(14+j*3.6)
				g.draw_line(q,v,Color(hue,0.34),3)
				q=v
	g.draw_circle(f.p,18,g.INK)
	g.sprite(g.bell_art._glyph(g.WELL),f.p,2)
	if f.phase=="lock" and _behind(g,f):
		var q=f.p+f.dir*(r+48)
		g.draw_arc(q,18,0,TAU,8,g.INK,5)
		g.draw_arc(q,18,0,TAU,8,g.MINT,2)
		g.well_art._arrow(g,q+f.dir*6,f.dir,g.MINT)

func _gather(g,f):
	return g.card_cd<=0 and g.next_card()==g.WIND and f.can_gather(g)

func overlay(g):
	var f=g.bell_well
	if f.phase not in ["rain","open"]: return
	if f.phase=="rain":
		var gather=_gather(g,f)
		for b in g.shots:
			if b.mask!=-1 or b.t<=0 or b.get("well_event",-1)!=f.index: continue
			var available=gather and b.get("well_flank",false) and b.p.distance_to(f.p)<=f.rules.gather
			var hue=g.MINT if available else STARDUST
			g.draw_arc(b.p,17,0,TAU,12,g.INK,4)
			g.draw_arc(b.p,17,0,TAU,12,hue,2)
			g.diamond(b.p-b.v.normalized()*17,4,hue)
	var live=f.phase=="open"
	var focused=live and f.stored>0 and g.return_stars.preview(g)
	for i in int(f.rules.capacity):
		var a=TAU*i/f.rules.capacity-PI/2
		if not g.subtle: a+=g.elapsed*0.65
		var q=f.p+Vector2.from_angle(a)*(f.rules.radius*0.57)
		if q.distance_to(g.hero)<22: continue
		if i<f.stored:
			g.draw_circle(q,12,g.INK)
			g.draw_arc(q,12,0,TAU,8,g.MINT if live else STARDUST,2)
			g.well_art._star(g,q,9,g.WHITE if focused else g.GOLD)
		else:
			g.draw_arc(q,6,0,TAU,8,Color(STARDUST,0.58),2)
	if focused:
		for i in 4:
			var d=Vector2.from_angle(i*PI/2+PI/4)
			g.well_art._star(g,f.p+d*f.rules.radius,6,g.WHITE)

func _open_tip(g,f):
	if f.stored<=0: return "星核已空 · 追击守钟者"
	var attack="单发"
	var form=g.imprint_form(g.current())
	if form==g.growth.WIDE and f.stored>=2: attack="双星"
	elif form==g.growth.FOCUSED: attack="贯穿"
	var msg=("已瞄准 · " if g.return_stars.preview(g) else "左键瞄青井 · ")+attack
	if g.card_cd<=0: msg+=" / E 齐射"
	elif g.mask_cd<=0 and g.other_card_cd<=0: msg+=" / Q 换面再 E 齐射"
	return msg

func hud(g,show_hint=true):
	var f=g.bell_well
	if f.phase in ["idle","resolve"]:
		if show_hint and f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT)
		return
	var c=g.GOLD
	var title="引星追踪"
	var msg="金圈跟随 · 变红后离开井心" if not f.lured else "假身引井 · 留意两侧来弹"
	if f.phase=="lock":
		title="井心锁定"
		c=g.RED
		if _behind(g,f):
			var near=f.p+f.dir*(f.rules.core+48)
			msg="已在井后 · 等紫井收弹" if g.hero.distance_to(near)<24 else "快出红心 · 躲到井后青标处"
		elif f.p.distance_to(g.hero)<=f.rules.core: msg="快离开红心 · 避开来弹方向"
		else: msg="保持在井外 · 躲开两侧红线"
	elif f.phase=="rain":
		title="收星 %d/%d"%[f.stored,f.rules.capacity]
		c=STARDUST
		msg="紫井吸弹 · 躲开两侧漏弹"
		if f.stored>=f.rules.capacity:
			msg="五颗已收齐 · 井口变青后反投"
			c=g.MINT
		elif _gather(g,f): msg="按 E 聚风收两侧亮弹"
		elif f.notice_left>0: msg=f.notice+" · 等青井反投"
		elif f.stored>0 and not g.shots.any(func(b):return b.t>0 and b.get("well_event",-1)==f.index):
			msg="等青井反投 · 命中三颗让守钟者易伤"
	elif f.phase=="open":
		title="星核 × %d"%f.stored
		c=g.MINT
		msg=_open_tip(g,f)
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if show_hint: g.draw_encounter_label(msg,c,f.p.y<182 and g.hero.y<510)
