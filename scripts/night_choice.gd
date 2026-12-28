extends RefCounted

const STAT_TIPS=[
	"提高攻击伤害",
	"缩短普攻间隔",
	"提高移动速度",
	"缩短两副面具的 E 冷却",
	"普攻命中累积，每满 100% 加一倍，余量保留",
	"扩大武器和雷塔的攻击范围",
	"从更远处吸取掉落物",
	"缩短空格冲刺的冷却"
]

func _stat(g,i,x,y):
	var f=g.free_build
	var rule=f.stat(i)
	var now=f.stats[i]*rule.step
	var after=now+rule.step
	var values="+%d%%  →  +%d%%"%[roundi(now*100),roundi(after*100)]
	if i in [3,7]:
		var base=g.hunter.cast_cooldowns[1] if i==3 else g.hunter.dash_cooldown
		values="%.2f 秒  →  %.2f 秒"%[base/(1+now),base/(1+after)]
	var col=g.free_build_art.PALETTE[i]
	var rect=Rect2(x,y,454,84)
	g.click_area(rect,"night_stat",i)
	var selected=g.night.focus==i
	g.box(rect,Color("203454") if selected else Color("101e38"),col if selected else g.BLUE)
	g.draw_rect(Rect2(x+21,y+25,34,34),col)
	g.mid(str(i+1),x+38,y+49,20,g.INK,true)
	g.label(rule.name,x+74,y+36,21,col,true)
	g.label("+%d%%"%roundi(rule.step*100),x+176,y+35,18,col,true)
	g.mid(values,x+351,y+35,18,g.WHITE,true)
	g.label(STAT_TIPS[i],x+74,y+64,16,g.PALE)

func _stats(g):
	var n=g.night
	g.box(Rect2(130,64,1020,592),Color("0c162cf8"),g.BLUE)
	g.sprite(g.night_art.stamps[0],Vector2(199,126),4)
	g.label("等级 %d    ·    选择属性"%(n.level-n.pending+1),240,139,31,g.night_art.ICE,true)
	g.label("双面具共享",985,135,18,g.PALE)
	g.draw_rect(Rect2(174,169,932,2),g.BLUE)
	# 1–4 in the left column, 5–8 in the right. Horizontal input keeps the row.
	for i in 8:
		_stat(g,i,174 if i<4 else 652,190+(i%4)*98)
	g.label("战斗已暂停",177,616,17,g.PALE)
	g.label("1–8 或点击选择    ·    方向键移动    ·    Enter 确认",674,616,18,g.PALE)

func draw(g):
	g.draw_rect(g.SCREEN,Color("03091bb0"))
	if g.mode=="night_stat":
		_stats(g)
		return
	var n=g.night
	var f=g.free_build
	var rows=n.choices(g)
	g.box(Rect2(233,71,814,578),Color("0c162cf8"),g.BLUE)
	g.sprite(g.night_art.stamps[1],Vector2(306,138),4)
	var rank=f.ranks[n.editing]
	var step=["选择主招","附加联动","进化主招","觉醒联动"][rank]
	g.label(g.MASKS[g.pair[n.editing]]+"    ·    "+step,354,151,32,g.GOLD,true)
	if f.ranks[1-n.editing]<4:
		g.free_build_art._button(g,Rect2(797,111,191,52),"换面具    Q","night_edit")
	g.draw_rect(Rect2(287,191,705,2),g.BLUE)
	var top=217+(4-rows.size())*43
	for i in rows.size():
		var item=rows[i]
		var y=top+i*86
		var rect=Rect2(287,y,705,71)
		g.click_area(rect,g.mode,i)
		var col=g.GOLD
		var selected=n.focus==i
		g.box(rect,Color("203454") if selected else Color("101e38"),col if selected else g.BLUE)
		g.draw_rect(Rect2(308,y+19,34,34),col)
		g.mid(str(i+1),325,y+43,20,g.INK,true)
		var icon=item[0] if rank<2 else (f.mains[n.editing] if rank==2 else f.links[n.editing])
		g.sprite(g.icons[icon],Vector2(391,y+35),3,g.PIGMENT[icon])
		g.label(item[1],432,y+44,22,col,true)
		g.label(item[2],589,y+43,18,g.WHITE)
	if not f.offers.is_empty():
		g.free_build_art._button(g,Rect2(287,572,242,48),"返回普攻强化    R","night_back")
	else: g.label("战斗已暂停",290,605,17,g.PALE)
	g.label("数字键直选    ·    方向键 + Enter",695,605,18,g.PALE)
