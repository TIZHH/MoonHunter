extends RefCounted

# The two clocks run in sequence. The second stretch only slows after
# the near bell actually rings, never when the hunter merely turns it.
func _due(g,i):
	var f=g.dock
	var distance=f.p.distance_to(f.bells[i])-f.radius
	var wait=f.left if f.phase=="warn" else 0.0
	return wait+maxf(0.0,distance)/g.bell_dock.speed

func _landing(g,f):
	var a=g.bell_dock.start
	var b=f.p
	var c=g.bell_art.TINT[g.DOCK]
	if a.distance_to(b)>10:
		g.draw_dashed_line(a,b,Color(c,0.68),2,9)
		g.dock_art._arrow(g,a.lerp(b,0.74),a.direction_to(b),c)
	g.draw_arc(b,g.boss.r+10,0,TAU,32,c,2)
	g.sprite(g.bell_art._glyph(g.DOCK),b,2)
	for i in f.bells.size():
		var p=f.bells[i]
		g.draw_arc(p,29,0,TAU,24,Color(c,0.62),2)
		g.sprite(g.bell_art._glyph(g.DOCK),p,2)

func world(g):
	var f=g.dock
	if f.phase=="idle" or g.boss==null: return
	if f.phase=="step":
		_landing(g,f)
		return
	g.dock_art.world(g,g.boss.r+10)
	# A trail on the inside of the red rim denotes slow motion only.
	# Do not tint the rim itself, which still damages the hunter.
	if f.phase!="ring" or f.hit or not g.chimes.fired[0] or g.chimes.fired[1] or g.chimes.owner[0]<0: return
	var r=f.radius-f.rules.width-9
	if r<=0: return
	for i in 18:
		var angle=i*TAU/18
		g.draw_arc(f.p,r,angle,angle+0.16,8,Color("b6c4ffaf"),2)

func _tag(g,f,k,i):
	var turned=f.phase!="step" and k.owner[i]>=0
	var done=f.phase!="step" and k.fired[i]
	if done and k.flashes[i]<=0: return
	var p=f.bells[i]
	var sign_y=-1 if i==0 else 1
	var sign_x=signf(p.x-g.CENTER.x)
	var c=g.GOLD if i==0 or f.phase!="ring" else Color("ffe3a9")
	var text="1 近钟" if i==0 else "2 远钟"
	if turned:
		c=g.MINT
		if k.partner[i]>=0: text+=" · "+g.MASKS[k.partner[i]]+k.rules.tips[k.partner[i]]
		if k.encore and done and i==0: text="合奏 · "+g.MASKS[k.owner[i]]+"再击"
	elif i==1 and f.phase!="step" and not k.fired[0]:
		text+=" · 待锁定"
	elif f.phase=="ring":
		if k.fired[0] and i==1: text+=" · 已锁定"
		if _due(g,i)<=0.56: c=g.RED
	var w=ceilf(g.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+18
	for side in [1,-1]:
		# Stay off the skill badge, player, and approaching wave front.
		var at=p+Vector2(sign_x*side*(w*0.5+24),sign_y*48)
		var rect=Rect2(at-Vector2(w/2,13),Vector2(w,26))
		if rect.grow(26).has_point(g.hero): continue
		if f.phase=="ring" and not f.hit and absf(f.p.distance_to(at)-f.radius)<w*0.5+f.rules.width: continue
		g.draw_rect(rect,Color("070e24e8"))
		g.draw_rect(Rect2(rect.position,Vector2(3,26)),c)
		g.mid(text,at.x,at.y+5,15,c,true)
		break

func overlay(g):
	var f=g.dock
	if f.phase=="idle" or g.boss==null: return
	for i in f.bells.size(): _tag(g,f,g.chimes,i)
	g.dock_art.overlay(g)

func _danger(g,f,k):
	if f.phase!="ring": return ""
	var distance=f.p.distance_to(g.hero)
	var last=f.p.distance_to(f.bells[1]) if not (-1 in k.owner) else f.rules.radius
	var width=f.rules.width+g.PLAYER_RADIUS
	if not f.hit and distance<=last+width and distance-f.radius<=width+g.bell_dock.speed*0.37:
		return "空格冲穿主环 · 留意副钟红线" if g.dash_cd<=0 else "红环逼近 · 先向外撤"
	for i in 2:
		if (i==1 and not k.fired[0]) or not k.available(g,i) or _due(g,i)>0.55: continue
		var p=f.bells[i]
		var end=k.end_point(g,i)
		if g.sling.crosses(g.hero,g.PLAYER_RADIUS,p,end,k.width(i)):
			return "近钟将响 · 侧移离开红线" if i==0 else "远钟将响 · 侧移离开红线"
	return ""

func _turn(g,k,i):
	var tone="近钟" if i==0 else "远钟"
	var msg="按住左键瞄"+tone
	if k.skill_target(g)==i: msg+=" / E 转钟"
	var other=k.owner[1-i]
	if other>=0:
		if other!=g.current(): return msg+" · 转钟即可合奏"
		if g.mask_cd<=0 and _due(g,i)>0.85: return msg+" · Q 换面再转可合奏"
	if i==0: return msg+" · 近钟反击减慢主环"
	if k.fired[0] and k.owner[0]<0: return "远钟已锁定 · "+msg
	return "主环减速 · "+msg if k.fired[0] else msg+" · 双钟可破防"

func hud(g):
	var f=g.dock
	var k=g.chimes
	if f.phase=="idle" or g.bell_kind!=g.DOCK: return
	var c=g.GOLD
	var title="沉钟落位"
	var left=f.left
	var msg="守钟者后跳 · 先转近钟减速，再转远钟"
	if f.phase=="rest":
		title="双钟易伤" if k.duet else "收势"
		if k.duet: c=g.MINT
		msg=k.notice if k.notice_left>0 else "主环消散 · 追击守钟者"
	elif f.phase in ["warn","ring"]:
		var soon=1 if k.fired[0] else 0
		if not k.spent:
			left=_due(g,soon)
			title="1 近钟" if soon==0 else "2 远钟"
		else: title="余波"
		var alert=_danger(g,f,k)
		if not alert.is_empty():
			c=g.RED
			msg=alert
		elif k.spent:
			if not f.hit: c=g.RED
			msg="副钟已响 · 仍须躲主环" if not f.hit else "主环已过 · 趁机反攻"
		elif k.available(g,0): msg=_turn(g,k,0)
		elif k.available(g,1): msg=_turn(g,k,1)
		elif -1 in k.owner: msg="远钟反击 · 留意主环"
		else:
			c=g.MINT
			msg="双钟转向 · 远钟响后才消环"
			if k.owner[0]!=k.owner[1]: msg="合奏就绪 · 远钟响前仍要躲主环"
	g.mid(title,892,25,17,c,true)
	var time="%.1f 秒"%(ceilf(left*10)/10)
	if f.phase=="ring" and g.bell_dock.speed<g.bell_dock.rules.speed: time="减速 "+time
	g.mid(time,892,48,16,g.WHITE,true)
	g.draw_encounter_label(msg,c)
