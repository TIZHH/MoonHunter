extends RefCounted

# Split a thorn wall at the same two points used by its collision code.
# Only the original tips are round. The two cut faces must stay flat.
const BARK=Color("6f1e40")
const ROSE=Color("ff8f86")
const LEAF=Color("188376")
const COAL=Color("ad4729")

func _post(g,p,hue):
	g.diamond(p,15,g.INK)
	g.diamond(p,12,hue)
	g.diamond(p,8,g.INK)
	g.diamond(p,5,hue)
	g.diamond(p,2,g.WHITE)

func _branch(g,p,d,n,live):
	# A hooked barb with a stepped, light-catching edge.
	var base=(p-d*6).round()
	var bend=(p+n*(10 if live else 6)).round()
	var tip=(bend+d*6+n*4).round()
	g.draw_line(base,bend,g.INK,9)
	g.draw_line(bend,tip,g.INK,6)
	g.draw_line(base,bend,g.RED,6)
	g.draw_line(bend,tip,ROSE,3)
	g.diamond(tip,2,g.GOLD)

func _thorns(g,a,b,live,remaining):
	var length=a.distance_to(b)
	if length<0.5: return
	var d=a.direction_to(b)
	var n=d.orthogonal()
	var width=g.Hunt.WIDTH
	g.draw_line(a,b,Color(g.RED,0.24 if live else 0.11),width*2)
	for side in [-1,1]:
		var edge=n*width*side
		var start=(a if side<0 else b)+edge
		var finish=(b if side<0 else a)+edge
		g.draw_line(start,finish,g.INK,5)
		if live: g.draw_line(start,finish,g.RED,3)
		else: g.draw_dashed_line(start,finish,g.RED,3,8)
		if remaining*length>4:
			g.draw_line(start,start.lerp(finish,remaining*0.5),g.WHITE,2)
	if length<15:
		g.draw_line(a,b,g.RED,5)
		return
	# The winding stem and rose buds fill in as the trap becomes solid.
	var count=maxi(1,floori(length/(25 if g.subtle else 19)))
	var prev=a
	for i in count:
		var side=1 if i%2==0 else -1
		var root=a.lerp(b,(i+0.5)/count)
		var joint=(root+n*side*3).round()
		g.draw_line(prev,joint,g.INK,8)
		g.draw_line(prev,joint,BARK if live else g.RED,5 if live else 2)
		if live: g.draw_line(prev+n,joint+n,ROSE,2)
		if live or i%2==0: _branch(g,root,d*side,n*side,live)
		if live and not g.subtle: _branch(g,root,-d*side,-n*side,true)
		g.diamond(joint,5,g.RED)
		g.diamond(joint,2,g.GOLD)
		prev=joint
	g.draw_line(prev,b,g.INK,7)
	g.draw_line(prev,b,g.RED,3)

func _chevron(g,tip,d,hue):
	if tip.distance_to(g.hero)<30 or not g.FIELD.has_point(tip): return
	for side in [-1,1]:
		var back=tip-d.rotated(side*0.72)*12
		g.draw_line(tip,back,g.INK,6)
		g.draw_line(tip,back,hue,3)

func _opening(g,b,live):
	var d=b.a.direction_to(b.b)
	if d==Vector2.ZERO: return
	var n=d.orthogonal()
	var span=g.Hunt.WIDTH
	g.draw_line(b.a,b.b,Color(g.MINT,0.13),2*span)
	for side in [-1,1]:
		var seam=b.a if side<0 else b.b
		var across=n*span*1.55
		g.draw_line(seam-across,seam+across,g.INK,8)
		g.draw_line(seam-across,seam+across,g.MINT,4)
		for tip in [seam-across,seam+across]:
			g.diamond(tip,5,LEAF)
			g.diamond(tip,3,g.WHITE)
		# Transparent center and open chevrons mark a traversable gap, even
		# while the adjacent thorns are still casting.
		var shift=0 if g.subtle else roundf(4*sin(g.elapsed*6))
		_chevron(g,b.center+n*side*(31+shift),n*side,g.MINT)
		var offset=n*side*span
		g.draw_dashed_line(b.a+offset,b.b+offset,Color(g.MINT,0.68),2,8)
	if live and not g.subtle and b.partner>=0:
		for i in 3:
			var t=fposmod(g.elapsed*0.91+i/3.0,1)
			var at=b.a.lerp(b.b,t)+n*roundf(6*sin(PI*t*4))
			if at.distance_to(g.hero)>30: g.diamond(at,3,g.HUES[b.partner])

func _flame(g,at,i,hot):
	var size=9 if hot else 5
	var lift=0 if g.subtle else roundf(sin(i+g.elapsed*16)*3)
	g.diamond(at,size+2,COAL)
	g.diamond(at+Vector2.UP*(size*0.5+lift),size,g.FLAME)
	g.diamond(at+Vector2.UP*2,size-2,g.GOLD)
	if hot:
		g.diamond(at+Vector2.UP*2,4,g.WHITE)
		if not g.subtle: g.diamond(at+Vector2(4,-20+lift),3,g.GOLD)

func _fire(g,h,b):
	var a=h.ends[0]
	var end=h.ends[1]
	var length=a.distance_to(end)
	var limit=b.burn_time*b.rules.burn_speed
	# The entire wall is passable immediately. Never leave a red warning
	# behind the advancing tips, even during the wind-up before time starts.
	g.draw_line(a,end,Color(g.FLAME,0.15),2*g.Hunt.WIDTH)
	g.draw_line(a,end,g.INK,8)
	g.draw_line(a,end,COAL,5)
	g.draw_line(a,end,g.GOLD,2)
	var count=maxi(1,ceili(length/(30 if g.subtle else 21)))
	for i in count:
		var at=a.lerp(end,(i+0.5)/count)
		if at.distance_to(g.hero)<26: continue
		var reached=at.distance_to(b.center)<=limit
		if reached: _flame(g,at.round(),i,false)
		else: g.diamond(at,4,g.FLAME)
	for point in [a,end]:
		var head=b.center.move_toward(point,limit)
		if limit>0 and head.distance_to(point)>1:
			g.draw_line(b.center,head,Color(g.FLAME,0.64),5)
			if head.distance_to(g.hero)>28: _flame(g,head.round(),0,true)
	if b.center.distance_to(g.hero)>28: _flame(g,b.center.round(),1,true)

func _portrait(g,b,d):
	var mask=g.WOLF if b.burning else b.partner
	if mask<0: return
	var n=d.orthogonal()
	for offset in [n*50+d*30,-n*50-d*30,n*50-d*30,-n*50+d*30]:
		var at=(b.center+offset).round()
		if not g.FIELD.grow(-13).has_point(at) or at.distance_to(g.hero)<52: continue
		if at.distance_to(g.hunt.foe.p)<49: continue
		if at.y<132 and absf(at.x-640)<242: continue
		g.diamond(at,22,g.INK)
		g.diamond(at,19,g.HUES[mask])
		g.diamond(at,16,g.INK)
		g.draw_texture_rect_region(g.players[mask],Rect2(at-Vector2(12,8),Vector2(24,15)),Rect2(0,0,16,10))
		return

func _preview(g,h,b,d):
	if not g.manual: return
	var at=g.briar_aim()
	if at==null: return
	var reach=b.rules.fox_half if g.current()==g.FOX else b.rules.half
	var full=g.WOLF in g.pair
	var hue=g.FLAME if full else g.GOLD
	var n=d.orthogonal()
	# Brackets indicate where a cut would land. Keep red visible until the
	# weapon actually connects, even if it will ignite the entire wall.
	for i in 2:
		var edge=h.ends[i] if full else at.move_toward(h.ends[i],reach)
		if edge.distance_to(g.hero)<29: continue
		for side in [-1,1]:
			var tip=edge+n*(g.Hunt.WIDTH+8)*side
			var back=tip+d*(12 if i==0 else -12)
			g.draw_line(tip,back,g.INK,7)
			g.draw_line(tip,back,hue,3)
			g.diamond(tip,4,g.WHITE)
	if at.distance_to(g.hero)<29: return
	for i in 4:
		var angle=PI*0.5*i
		g.draw_arc(at,13,angle+0.24,angle+1.33,6,g.INK,6)
		g.draw_arc(at,13,angle+0.24,angle+1.33,6,hue,3)
	g.diamond(at,5,g.WHITE)

func draw(g,live:bool):
	var h=g.hunt
	if not h.active() or h.ends.size()!=2: return
	var b=h.briar
	var a=h.ends[0]
	var end=h.ends[1]
	if a.is_equal_approx(end): return
	var d=a.direction_to(end)
	var remaining=clampf(h.snare/g.Hunt.THORNS if live else h.foe.windup/g.Hunt.CAST,0,1)
	if not live:
		var middle=a.lerp(end,0.5)
		var hue=g.FLAME if b.burning else (g.MINT if h.foe.lured else g.RED)
		if middle.distance_to(h.foe.p)>4:
			g.draw_dashed_line(h.foe.p,middle,Color(hue,0.66),2,8)
	if b.burning:
		_fire(g,h,b)
		_post(g,a,g.FLAME)
		_post(g,end,g.FLAME)
	elif b.opened:
		_thorns(g,a,b.a,live,remaining)
		_thorns(g,b.b,end,live,remaining)
		_opening(g,b,live)
		if a.distance_to(b.a)>12: _post(g,a,g.RED)
		if end.distance_to(b.b)>12: _post(g,end,g.RED)
	else:
		_thorns(g,a,end,live,remaining)
		_post(g,a,g.RED)
		_post(g,end,g.RED)
		_preview(g,h,b,d)
	if b.opened: _portrait(g,b,d)

func runner(g,e,p):
	var dir=p.direction_to(e.thorn_run)
	for side in [-1,1]:
		var root=p+Vector2(side*8,-9)
		var ear=root+Vector2(side*7,-11)
		g.draw_line(root,ear,g.INK,9)
		g.draw_line(root,ear,g.RED,6)
		g.diamond(ear,3,g.GOLD)
		if not g.subtle and dir!=Vector2.ZERO:
			var at=p-dir*14+dir.orthogonal()*side*6
			g.draw_line(at,at-dir*15,g.GOLD,2)

func hud(g):
	var h=g.hunt
	if not h.active() or h.route!=2: return
	var b=h.briar
	var msg=""
	var hue=g.GOLD
	var low=false
	if h.ends.size()==2 and (h.foe.windup>0 or h.snare>0):
		var foot=Geometry2D.get_closest_point_to_segment(g.hero,h.ends[0],h.ends[1])
		var risk=g.hero.distance_to(foot)<=g.Hunt.WIDTH+g.PLAYER_RADIUS
		low=minf(h.ends[0].y,h.ends[1].y)<166 and g.hero.y<525
		if b.burning:
			hue=g.GOLD
			msg="火藤全线可穿 · 烬狼已点燃 %d 敌"%b.hits if b.hits else "火藤全线可穿 · 烬狼将点燃沿线追兵"
		elif b.opened:
			var safe=b.safe(foot)
			hue=g.RED if risk and not safe else g.MINT
			msg="快离开红藤" if risk and not safe else "青色缺口可通行"
			if b.partner>=0:
				msg+=" · "+g.MASKS[b.partner]+"守口，"+b.rules.masks[b.partner].tip
				if b.hits>0: msg+=" · 命中 %d 敌"%b.hits
		else:
			if risk: hue=g.RED
			var guide=g.briar_aim() if g.manual else null
			if guide!=null:
				msg="已瞄准 · 命中金标可开路"
				if g.WOLF in g.pair: msg="已瞄准 · 命中后整条藤着火，可穿过"
			elif g.current()==g.WOLF and g.card_cd<=0: msg="左键瞄藤或让 E 火墙触藤 · 点燃全线"
			elif g.WOLF in g.pair: msg="按住左键打藤 · 烬狼点燃整条荆棘"
			elif g.current()==g.FOX: msg="靠近按住左键挥刀 · 赤狐可劈开宽口"
			else: msg="按住左键瞄准红藤 · 普攻开路，后备反击"
			if risk and h.foe.windup>0 and h.foe.windup<0.45:
				msg="荆棘即将生效 · 离开红藤或立刻打出缺口"
	elif h.foe.pattern==0:
		msg="追兵会沿藤突袭 · 按住左键瞄藤开路"
	if not msg.is_empty(): g.draw_encounter_label(msg,hue,low)
