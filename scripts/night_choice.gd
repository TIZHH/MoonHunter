extends RefCounted

const STAT_TIPS=[
	"提高攻击伤害",
	"缩短普攻间隔",
	"提高移动速度",
	"缩短两副面具的 E 冷却",
	"普攻命中累积，保留余量",
	"扩大武器和雷塔的攻击范围",
	"从更远处吸取掉落物",
	"缩短空格冲刺的冷却",
	"箭弹更大，狐刀更宽",
	"霜鸦和烬狼的箭弹飞得更快"
]

const SIGNS=[
	[".......aw","......awa",".....awa.","a...awa..",".a.awa...","..aaa....","..aa.a...",".aa...a..","w........"],
	["....aaw..","...aaw...","..aaw....",".aaw.....","waaaaaaaw",".....aw..","....aw...","...aw....","..aw....."],
	["...awaaa.","...waaa..","aa.aaaa..","...aaa...","ww.aaaa..","...aaaaa.","..awwwaaa",".aaaaaaaw","........."],
	["..awwwa..",".a.....a.","a...w...a","a...w...a","a...www.a","a.......a","a.......a",".a.....a.","..aaaaa.."],
	["....a....",".a..w..a.","..aawaa..","..awwwa..","awwwwwwwa","..awwwa..","..aawaa..",".a..w..a.","....a...."],
	["....w....","..aawaa..",".a..a..a.",".a.....a.","wwa.w.aww",".a.....a.",".a..a..a.","..aawaa..","....w...."],
	["ww.....ww","ww.....ww","aa..a..aa","aa.awa.aa","aa..a..aa","aa.....aa","aaa...aaa",".aaaaaaa.","..aaaaa.."],
	[".........","wa..wa...",".wa..wa..","..wa..wa.","...wa..wa","..wa..wa.",".wa..wa..","wa..wa...","........."],
	["aaa...aaa","aa.....aa","a..awa..a","..awwaa..","..wwaaa..","..aaaaa..","a..aaa..a","aa.....aa","aaa...aaa"],
	[".........","......a..","..aa..aa.","....wwwa.","aaaawwwwa","....aaaa.","..aa..aa.","......a..","........."]
]
var _icons={}

func _stat(g,slot):
	var i=g.night.stat_offers[slot]
	var f=g.free_build
	var rule=f.stat(i)
	var now=f.stats[i]*rule.step
	var after=now+rule.step
	var values="+%d%%  →  +%d%%"%[roundi(now*100),roundi(after*100)]
	if i in [3,7]:
		var base=g.hunter.cast_cooldowns[1] if i==3 else g.hunter.dash_cooldown
		values="%.2f 秒  →  %.2f 秒"%[base/(1+now),base/(1+after)]
	var colors=g.free_build_art.PALETTE
	var col=colors[i]
	var x=640+(slot-1)*352
	var rect=Rect2(x-164,219,328,294)
	g.click_area(rect,"night_stat",slot)
	var selected=g.night.focus==slot
	g.box(rect,Color("192f50") if selected else Color("101e38"),col if selected else g.BLUE)
	g.draw_rect(Rect2(x-160,223,320,94),Color(col,0.085 if selected else 0.04))
	g.draw_rect(Rect2(x-144,239,32,32),col if selected else g.INK)
	g.mid(str(slot+1),x-128,262,19,g.INK if selected else col,true)
	if not _icons.has(i): _icons[i]=g.Pixels.texture(SIGNS[i],col)
	g.sprite(_icons[i],Vector2(x,270),6)
	g.mid(rule.name+"   +%d%%"%roundi(rule.step*100),x,360,26,col,true)
	g.mid(values,x,398,19,g.WHITE,true)
	g.draw_rect(Rect2(x-120,420,240,1),g.BLUE)
	g.mid(STAT_TIPS[i],x,455 if i in [4,8,9] else 467,17,g.PALE)
	if i==4: g.mid("每满 100% 增加一倍伤害",x,480,17,g.PALE)
	elif i==8: g.mid("落雷波及范围扩大",x,480,17,g.PALE)
	elif i==9: g.mid("赤狐和鸣鹿改为攻速 +%d%%"%roundi(rule.instant_step*100),x,480,17,g.PALE)
	if selected: g.diamond(Vector2(x,509),7,col)

func _stats(g):
	var n=g.night
	g.box(Rect2(86,111,1108,498),Color("0c162cf8"),g.BLUE)
	g.sprite(g.night_art.stamps[0],Vector2(146,166),4)
	g.label("等级 %d    ·    选择一项属性"%(n.level-n.pending+1),185,178,30,g.night_art.ICE,true)
	g.label("双面具共享",1048,175,18,g.PALE)
	for slot in n.stat_offers.size(): _stat(g,slot)
	g.label("已暂停",124,570,17,g.PALE)
	g.mid("1–3 或点击直选    ·    ← → 切换    ·    Enter 确认",640,570,18,g.WHITE,true)
	if n.pending>1: g.label("剩余 %d 次"%n.pending,1048,570,17,g.GOLD)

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
		g.free_build_art._button(g,Rect2(287,572,242,48),"返回面具强化    R","night_back")
	else: g.label("战斗已暂停",290,605,17,g.PALE)
	g.label("数字键直选    ·    方向键 + Enter",695,605,18,g.PALE)
