extends RefCounted

# Selection order is independent of the equipped hand from the previous hunt.
func picker_role(g,mask,x):
	var reserve=not g.pair.is_empty() and g.pair[0]!=mask
	var role=g.bond.rules.reserve[mask] if reserve else g.traits.rules.primary[mask]
	var color=g.HUES[mask]
	g.draw_rect(Rect2(x-118,411,236,65),Color(color,0.075))
	g.mid(("后备援助   " if reserve else "主手被动   ")+role.name,x,436,18,color,true)
	g.mid(role.tip,x,462,16,g.WHITE)

func picker_combo(g):
	var combo=g.bond.combo(g)
	var step="普攻命中 %d 轮  →  "%int(g.bond.rules.interval)
	var aid=g.MASKS[g.pair[1]]+"援助"
	g.mid(step+aid+"  →  空格冲刺触发「"+combo.name+"」    "+combo.tip,640,180,17,g.MINT,true)

func pause(g,loan):
	var leader=g.current()
	var reserve=g.pair[1-g.hand]
	var passive=g.traits.rules.primary[leader]
	var assist=g.bond.rules.reserve[reserve]
	var combo=g.bond.combo(g)
	var meter="%d / %d"%[g.bond.count,int(g.bond.rules.interval)]
	g.box(Rect2(44,493,438,135))
	g.mid(g.MASKS[leader]+"   ·   "+passive.name+"      "+g.traits.hint(g),263,522,18,g.HUES[leader],true)
	g.mid(passive.tip,263,548,16,g.WHITE)
	g.mid(g.MASKS[reserve]+"   ·   "+assist.name+"      命中 "+meter+" 轮",263,579,18,g.HUES[reserve],true)
	g.mid(assist.tip,263,606,16,g.WHITE)
	g.box(Rect2(798,493,438,135))
	var status="已蓄满，下次冲刺释放" if g.bond.ready else "后备援助后，空格冲刺"
	g.mid("共鸣   ·   "+combo.name+"      "+status,1017,522,17,g.GOLD if g.bond.ready else g.MINT,true)
	g.mid(combo.tip,1017,548,16,g.WHITE)
	var link="共鸣只存一次，后备仍可继续援助"
	if g.FUSE in g.collection: link="共鸣冲过已蓄伤的引信可提前引爆"
	if g.elapsed<g.buff_end and g.buff in [g.FIRE,g.ICE]:
		link="共鸣路径附带"+("点燃" if g.buff==g.FIRE else "一层霜")
	g.mid(link,1017,578,15,g.PALE)
	g.mid(loan,1017,606,15,g.HUES[leader],true)

func hud(g):
	var leader=g.current()
	var reserve=g.pair[1-g.hand]
	var tint=g.HUES[leader]
	var ally=g.HUES[reserve]
	var progress=clampf(g.traits.progress(g),0,1)
	g.sprite(g.players[leader],Vector2(36,670),2)
	g.draw_rect(Rect2(12,691,48,4),g.BLUE)
	g.draw_rect(Rect2(12,691,48*progress,4),g.GOLD if progress>=1 else tint)
	g.mid(g.traits.rules.primary[leader].name,36,713,15,tint,true)
	g.label(g.MASKS[leader]+"  /  "+g.weapon(leader).name,73,667,17,tint,true)
	g.label(g.traits.hint(g),73,688,15,g.WHITE,true)
	if g.borrowed.left>0:
		var loan=g.MaskPass.rules.effects[g.borrowed.source].name
		g.label("借"+g.MASKS[g.borrowed.source]+loan+"×%d"%g.borrowed.left,185,688,14,g.HUES[g.borrowed.source],true)
	# The next assist charges even when a dash is already banked.
	var interval=int(g.bond.rules.interval)
	g.label("援助 "+g.bond.rules.reserve[reserve].name,290,713,14,ally,true)
	for i in interval:
		var p=Vector2(365+(i+0.5)*58/interval,707)
		g.diamond(p,6,ally if i<g.bond.count else g.BLUE)
		if i>=g.bond.count: g.diamond(p,4,g.INK)

func dash_label(g,stacked):
	# Leave room for the alternate decoy release prompt.
	var y=711 if stacked else 693
	var c=g.GOLD if g.bond.ready else g.PALE
	if g.bond.ready:
		g.draw_rect(Rect2(1134,y-17,137,23),Color(g.GOLD,0.16))
		g.diamond(Vector2(1145,y-6),5 if g.subtle else 5+sin(g.elapsed*8),c)
	g.mid("共鸣  "+g.bond.combo(g).name,1205,y,16,c,true)

func fox_guard(g):
	var r=g.traits.rules.primary[g.FOX].radius
	var phase=0.0 if g.subtle else g.elapsed*2
	for i in 3:
		var start=phase+i*TAU/3
		var stop=start+1.58
		g.draw_arc(g.hero,r,start,stop,14,g.INK,6)
		g.draw_arc(g.hero,r,start,stop,14,g.RED,4)
		g.draw_arc(g.hero,r-1,stop-0.6,stop,6,Color("ffb7ab"),2)
		g.diamond(g.hero+Vector2.from_angle(stop)*r,4,g.WHITE)
