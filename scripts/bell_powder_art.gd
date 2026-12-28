extends RefCounted

const ICE=Color("82dfff")

func _arrow(g,p,d,c):
	if p.distance_to(g.hero)<25: return
	for side in [-1,1]:
		var tip=p-d.rotated(side*0.61)*13
		g.draw_line(tip,p,g.INK,6)
		g.draw_line(tip,p,c,3)

func _fan(g,f):
	var warn=f.phase=="warn"
	var radius=f.rules.spark_radius+g.PLAYER_RADIUS
	for i in f.rays.size():
		var a=f.start if warn else f.sparks[i]
		var b=f.rays[i]
		if a.distance_to(b)<2: continue
		var d=a.direction_to(b)
		if i==1:
			# The amber spark only lights the fuse. Only the side lanes hurt.
			g.draw_dashed_line(a,b,g.GOLD,3,7)
			_arrow(g,a.lerp(b,0.6),d,g.GOLD)
		elif f.hit: g.draw_dashed_line(a,b,Color(g.PALE,0.42),2,9)
		else:
			g.draw_line(a,b,Color(g.RED,0.14),2*radius)
			for signum in [-1,1]:
				var offset=d.orthogonal()*radius*signum
				if warn: g.draw_dashed_line(a+offset,b+offset,g.RED,2,8)
				else: g.draw_line(a+offset,b+offset,g.RED,2)
			_arrow(g,a.lerp(b,0.58),d,g.RED)

func _fuse(g,f):
	var cold=f.phase=="frozen"
	var t=clampf(f.burn_left/f.rules.burn,0,1)
	var hue=ICE if cold else g.RED
	g.powder_art._circle(g,f.barrel,f.rules.radius,hue,0)
	var start=-PI/2
	var end=start+TAU*t
	var p=f.barrel
	var radius=39
	g.draw_arc(p,radius,0,TAU,44,g.INK,8)
	if t>0.001: g.draw_arc(p,radius,start,end,44,ICE if cold else g.GOLD,4)
	var tip=p+Vector2.from_angle(end)*radius
	if cold:
		for i in 3:
			var d=Vector2.from_angle(i*PI/3)
			g.draw_line(tip-d*10,tip+d*10,g.WHITE,3)
		for i in 8:
			var at=p+Vector2.from_angle(i*PI/4)*26
			g.diamond(at,5,ICE)
	else:
		g.diamond(tip,11,g.FLAME)
		g.diamond(tip,6,g.WHITE)
		if not g.subtle:
			for i in 5:
				var part=fmod(g.elapsed*3+i*0.2,1)
				g.diamond(tip+Vector2(sin(i*3.8)*9,-20*part),3-2*part,Color(g.GOLD,1-part))

func world(g):
	var f=g.bell_powder
	if f.phase in ["idle","rest"]: return
	if f.phase=="step":
		if f.origin.distance_to(f.start)>6:
			g.draw_dashed_line(f.origin,f.start,g.GOLD,2,9)
			_arrow(g,f.origin.lerp(f.start,0.72),f.origin.direction_to(f.start),g.GOLD)
		g.sprite(g.bell_art._glyph(g.POWDER),f.start,2)
		return
	var art=g.powder_art
	if art.keg==null: art.keg=art._stamp(art.KEG)
	var c=Color.WHITE
	var p=f.barrel
	match f.phase:
		"warn","fan":
			c=Color("beadbf")
			_fan(g,f)
		"burn","frozen":
			_fuse(g,f)
			if f.phase=="frozen": c=ICE
		"roll":
			p=f.p
			var target=g.kick.rules.gather if g.kick.card_id==g.WIND else g.kick.radius
			g.draw_arc(f.start,target,0,TAU,64,Color(g.MINT,0.65),2)
			if p.distance_to(f.start)>2:
				art._wire(g,p,f.start,g.MINT,true)
			if f.barrel.distance_to(p)>1: g.draw_line(f.barrel,p,Color(g.MINT,0.24),19)
			g.draw_arc(p,27,0,TAU,32,g.MINT,3)
			if not g.subtle:
				for i in 4:
					var at=p+Vector2.from_angle(f.progress*TAU+i*PI/2)*27
					g.diamond(at,4,g.WHITE)
	g.sprite(art.keg,p,2,c)

func overlay(g):
	var f=g.bell_powder
	if f.phase=="fan":
		for i in f.sparks.size():
			var p=f.sparks[i]
			var c=g.GOLD if i==1 else (g.PALE if f.hit else g.RED)
			var d=f.start.direction_to(f.rays[i])
			if not g.subtle: g.draw_line(p-d*25,p,Color(c,0.55),7)
			g.diamond(p,f.rules.spark_radius+2,g.INK)
			g.diamond(p,f.rules.spark_radius,c)
			g.diamond(p,6,g.WHITE)
		return
	if f.phase not in ["burn","frozen"]: return
	var p=f.barrel
	var aimed=g.kick.preview(g)
	var cast=g.kick.can_cast(g)
	var color=g.MINT if aimed else g.GOLD
	for i in 4:
		var angle=PI/4+i*PI/2
		if (p+Vector2.from_angle(angle)*29).distance_to(g.hero)<18: continue
		g.draw_arc(p,29,angle-0.29,angle+0.29,8,g.INK,6)
		g.draw_arc(p,29,angle-0.29,angle+0.29,8,color,3)
	if p.distance_to(g.hero)<43 or cast:
		var side=1 if p.x<640 else -1
		var at=p+Vector2(side*57,42 if p.y<350 else -42)
		if at.distance_to(g.hero)<33: at.x-=side*114
		g.draw_line(at,at.lerp(p,0.36),g.INK,6)
		g.draw_line(at,at.lerp(p,0.36),color,2)
		g.draw_circle(at,16,g.INK)
		g.draw_arc(at,16,0,TAU,20,color,2)
		g.sprite(g.powder_art.keg,at,1)
		if cast:
			g.draw_circle(at+Vector2(side*26,0),12,g.INK)
			g.mid("E",at.x+side*26,at.y+6,17,g.MINT,true)

func _action(g,f):
	var k=g.kick
	var danger=f.phase=="burn" and f.barrel.distance_to(g.hero)<=f.rules.radius
	var cast=k.can_cast(g)
	if danger and f.burn_left<=0.75:
		return "快按 E 踢回 · 或冲出红圈" if cast else "引线即将烧尽 · 快离开红圈"
	var msg="左键瞄桶踢回"
	if g.current()==g.CROW:
		if not f.used_ice: msg="左键瞄桶 · 首箭冻结，再射踢回"
		elif f.phase=="frozen" and g.mask_cd<=0: msg="Q 换面打桶碎冰 · 或按住左键踢回"
		else: msg="左键瞄桶 · 再射一箭踢回"
	elif f.phase=="frozen": msg="左键打桶 · 碎冰反击"
	elif k.preview(g): msg="已瞄准 · 按住左键踢回"
	if cast:
		match g.next_card():
			g.WIND: msg+=" / E 聚怪反炸"
			g.THROW: msg+=" / E 远投踢回"
			g.FUSE: msg+=" / E 引信反炸"
	elif danger and f.burn_left<=1.45: msg+=" / 或出圈"
	return msg

func hud(g):
	var f=g.bell_powder
	if f.phase=="idle": return
	var title="火药回响"
	var msg=f.hint
	var c=g.GOLD
	match f.phase:
		"warn","fan":
			title="点火扇射"
			msg="避开两侧红弹 · 中路金星只点火"
			if f.hit: msg="两翼已过 · 等桶点燃再踢回"
		"burn","frozen":
			if f.phase=="frozen":
				title="引线已冻"
				c=ICE
			else:
				title="爆炸倒计时"
				c=g.RED if f.barrel.distance_to(g.hero)<=f.rules.radius else g.GOLD
			msg=_action(g,f)
		"roll":
			title="踢回"
			c=g.MINT
			if not g.kick.notice.is_empty(): msg=g.kick.notice
		"rest":
			title="反炸破甲" if f.broken else "引线烧尽"
			if f.broken:
				c=g.MINT
				if not g.kick.notice.is_empty(): msg=g.kick.notice+" · 趁易伤追击"
	g.mid(title,896,25,17,c,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if msg.is_empty(): return
	# On corner shots one of the two red stars sweeps the normal caption row.
	var y=105 if g.hero.y>162 else 593
	var x=640
	if absf(f.barrel.y-y)<f.rules.wing+44:
		x=338 if f.barrel.x>=640 else 942
	var width=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	g.draw_rect(Rect2(x-width/2,y-25,width,37),Color("080e20ed"))
	g.mid(msg,x,y,18,c,true)
