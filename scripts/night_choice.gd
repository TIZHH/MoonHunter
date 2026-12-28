extends RefCounted

func _stat(g,i):
	var f=g.free_build
	var rule=f.rules.stats[i]
	var amount=f.stats[i]
	var now=amount*rule.step
	var after=now+rule.step
	var values="+%d%%    →    +%d%%"%[roundi(now*100),roundi(after*100)]
	if i==3:
		var base=g.hunter.cast_cooldowns[1]
		values="%.2f 秒    →    %.2f 秒"%[base/(1+now),base/(1+after)]
	return [i,rule.name,values]

func draw(g):
	var n=g.night
	var f=g.free_build
	var is_skill=g.mode=="night_skill"
	var hue=g.GOLD if is_skill else g.night_art.ICE
	var rows=n.choices(g) if is_skill else []
	if not is_skill:
		for i in 4: rows.append(_stat(g,i))
	g.draw_rect(g.SCREEN,Color("03091bb0"))
	g.box(Rect2(233,71,814,578),Color("0c162cf8"),g.BLUE)
	g.sprite(g.night_art.stamps[1 if is_skill else 0],Vector2(306,138),4)
	var title="等级 %d    ·    选择属性"%(n.level-n.pending+1)
	if is_skill:
		var step=["选择主招","附加联动","进化主招","觉醒联动"][f.ranks[n.editing]]
		title=g.MASKS[g.pair[n.editing]]+"    ·    "+step
	g.label(title,354,151,32,hue,true)
	if is_skill and f.ranks[1-n.editing]<4:
		g.free_build_art._button(g,Rect2(797,111,191,52),"换面具    Q","night_edit")
	elif not is_skill:
		g.label("双面具共享",860,145,18,g.PALE)
	g.draw_rect(Rect2(287,191,705,2),g.BLUE)
	var top=217+(4-rows.size())*43
	for i in rows.size():
		var item=rows[i]
		var y=top+i*86
		var rect=Rect2(287,y,705,71)
		g.click_area(rect,g.mode,i)
		var col=hue if is_skill else g.free_build_art.PALETTE[i]
		var selected=n.focus==i
		g.box(rect,Color("203454") if selected else Color("101e38"),col if selected else g.BLUE)
		g.draw_rect(Rect2(308,y+19,34,34),col)
		g.mid(str(i+1),325,y+43,20,g.INK,true)
		if is_skill:
			var rank=f.ranks[n.editing]
			var icon=item[0] if rank<2 else (f.mains[n.editing] if rank==2 else f.links[n.editing])
			g.sprite(g.icons[icon],Vector2(391,y+35),3,g.PIGMENT[icon])
		else: g.diamond(Vector2(391,y+35),9,col)
		g.label(item[1],432,y+44,22,col,true)
		g.label(item[2],589,y+43,18 if is_skill else 21,g.WHITE)
	if is_skill and not f.offers.is_empty():
		g.free_build_art._button(g,Rect2(287,572,242,48),"返回普攻强化    R","night_back")
	else: g.label("战斗已暂停",290,605,17,g.PALE)
	g.label("数字键直选    ·    方向键 + Enter",695,605,18,g.PALE)
