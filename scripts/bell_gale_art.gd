extends RefCounted

func _until_second(g,f):
	return maxf(0.0,g.bell_gale.rules.second-(f.duration-f.left))

func _step(g,f):
	var c=g.bell_art.TINT[g.GALE]
	var a=g.bell_gale.start
	var b=f.source
	if a.distance_to(b)>12:
		g.draw_dashed_line(a,b,Color(c,0.65),2,8)
		g.gale_art._arrow(g,a.lerp(b,0.75),a.direction_to(b),c)
	g.draw_arc(b,g.boss.r+8,0,TAU,32,Color(c,0.76),2)
	g.sprite(g.bell_art._glyph(g.GALE),b,2)
	# Show where the wind will start without implying a live deflection.
	g.draw_rect(f.band,Color(c,0.08))
	for y in [-1,0,1]:
		var p=f.band.get_center()+f.wind*y*f.band.size.y*0.29
		g.gale_art._arrow(g,p,f.wind,c)

func world(g):
	var f=g.gale
	if f.phase=="idle" or g.boss==null: return
	if f.phase=="step":
		_step(g,f)
		return
	# Draw the second fan first. Live arrows always keep visual priority.
	if f.phase=="blow" and f.shots==1 and _until_second(g,f)<=0.8:
		for v in g.bell_gale.second_rays:
			g.gale_art._enemy_path(g,g.drift.path(g,f.source,v,1.5),true)
	g.gale_art.world(g,false)

func _returned(g,f):
	var k=g.gale_echo
	var p=g.boss.p
	var radius=g.boss.r+11
	var n=int(k.rules.late_threshold if f.shots>=2 else k.rules.threshold)
	var tint=g.GOLD if k.broken else g.MINT
	# Small notches around the real target count impacts, not launches.
	var start=PI/2 if p.y<183 else -PI/2
	for i in n:
		var a=start+(i-(n-1)*0.5)*0.26
		var at=p+Vector2.from_angle(a)*radius
		if at.distance_to(g.hero)<24: continue
		g.diamond(at,7,g.INK)
		g.diamond(at,5,tint if i<k.hits else g.BLUE)
		if i<k.hits: g.diamond(at,2,g.WHITE)
	if k.broken:
		for side in [-1,1]:
			var angle=PI if side<0 else 0
			g.draw_arc(p,radius,angle-0.36,angle+0.36,10,g.GOLD,3)

func overlay(g):
	var f=g.gale
	if f.phase=="idle" or g.boss==null: return
	if f.phase=="step": return
	g.gale_art.overlay(g,g.boss.r)
	if f.phase=="reverse": _returned(g,f)

func _action(g):
	if g.drift.preview(g): return "已对准 · 按住左键反风"
	if g.current()==g.FOX: return "靠近风带 · 左键挥刀切风"
	if g.current()==g.STAG: return "左键瞄守钟者或风带内雷柱"
	if g.drift.guide_point(g)!=null: return "左键瞄青环 · 借风击中守钟者"
	return "左键瞄准 · 让折线穿过守钟者"

func hud(g):
	var f=g.gale
	var k=g.gale_echo
	if f.phase=="idle" or g.bell_kind!=g.GALE: return
	var title="逆风落位"
	var c=g.bell_art.TINT[g.GALE]
	var msg="首轮反风可打断第二轮 · 等第二轮再反风可碎钟"
	var left=f.left
	if f.phase=="warn":
		c=g.GOLD
		title="首轮扇射"
		msg="风羽射出后反风 · 命中 %d 发易伤 / %d 发碎钟"%[k.rules.threshold,k.rules.late_threshold]
	elif f.phase=="blow":
		if f.shots==1:
			title="二轮将至"
			left=_until_second(g,f)
		else: title="二轮已发"
		msg=_action(g)
		if g.gale_art._incoming(g,f):
			c=g.RED
			msg="侧移避红线 / "+msg
		elif g.drift.preview(g): c=g.MINT
		if g.drift.can_cast(g):
			msg+=" / E "+g.CARDS[g.next_card()]+"反风"
	elif f.phase=="reverse":
		c=g.GOLD if k.broken else g.MINT
		title="命中 × %d"%k.hits
		if k.notice_left>0: msg=k.notice
		elif not k.broken:
			msg="返箭命中 %d / %d"%[k.hits,k.rules.threshold]
			if g.drift.arrows.is_empty(): msg+=" · 未能破防"
			else: msg+=" · "+g.MASKS[g.drift.partner]+g.drift.rules.tips[g.drift.partner]
		elif f.shots>=2 and k.hits<k.rules.late_threshold and not g.drift.arrows.is_empty():
			msg="守钟者易伤 · 再中 %d 发碎钟"%(k.rules.late_threshold-k.hits)
		else: msg="守钟者易伤 · 趁机追击"
	g.mid(title,892,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(left*10)/10),892,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c,f.source.y<178 and g.hero.y<512)
