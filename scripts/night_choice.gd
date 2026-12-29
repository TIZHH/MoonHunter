extends RefCounted

const STAT_TIPS=[
	"提高攻击伤害",
	"缩短普攻间隔",
	"提高移动速度",
	"缩短两副面具的 E 冷却",
	"每次普攻命中都积攒暴击进度",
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
	if i==4: g.mid("每满 100% 暴击一次，余量保留",x,480,17,g.PALE)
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

func _skill_hint(g,rank,id):
	var i=g.night.editing
	var mask=g.pair[i]
	var f=g.free_build
	var main=id if rank==0 else f.mains[i]
	var skill=g.night.skill_name(g,mask,main)
	if rank==0:
		match id:
			g.WIND: return "被包围时按 E，聚拢敌人并施放"+skill
			g.THROW: return "按住左键瞄准，再按 E 把"+skill+"放到目标位置"
			g.BAIT: return "按 E 施放%s，%d 秒内按空格冲刺可引爆假身"%[skill,g.decoy.lifetime]
			g.FUSE: return "按 E 施放%s，炸弹 %d 秒后爆炸，普攻击中该敌人 %d 轮可提前引爆"%[skill,g.fuse.duration,g.Book.actions.fuse_hits]
	elif rank==1:
		match id:
			g.ECHO: return "按一次 E，%.1f 秒后再放一次%s"%[f.rules.echo_delay,skill]
			g.FIRE: return "按 E 后持续 %d 秒，边走边烧伤追兵"%g.ElementTools.rules.duration
			g.SHADE: return "按 E 后拉开距离，让"+g.MASKS[g.pair[1-i]]+"从另一侧出手"
	elif rank==2:
		match main:
			g.WIND: return "冲进敌群时用风保护自己" if id==1 else "对准一排敌人按 E，风会沿瞄准方向前进"
			g.THROW: return "按 E 后移动，让敌人站在你和飞刃之间"
	return "按一次 E 自动触发，保留已有的其他效果"

func draw(g):
	g.draw_rect(g.SCREEN,Color("03091bb0"))
	if g.mode=="night_stat":
		_stats(g)
		return
	var n=g.night
	var f=g.free_build
	var rows=n.choices(g)
	var slot=n.editing
	var rank=f.ranks[slot]
	var mask=g.pair[slot]
	var step=["选择施放方式","加一个额外效果","强化施放方式","强化额外效果"][rank]
	var top=50+(4-rows.size())*47
	var bottom=720-top
	g.box(Rect2(158,top,964,bottom-top),Color("0c162cf8"),g.BLUE)
	g.sprite(g.night_art.stamps[1],Vector2(220,top+54),4)
	g.label("升级 E 技能",261,top+65,30,g.GOLD,true)
	g.label(g.MASKS[mask]+("  ·  上场" if slot==g.hand else "  ·  后备"),477,top+63,22,g.HUES[mask],true)
	if f.ranks[1-slot]<4:
		g.free_build_art._button(g,Rect2(850,top+30,228,48),"Q    查看"+g.MASKS[g.pair[1-slot]]+"的 E","night_edit")
	g.label("第 %d 步   ·   "%[rank+1]+step,203,top+113,19,g.WHITE,true)
	g.label("当前 E    "+g.free_build_art._loadout(g,slot),645,top+113,18,g.PALE)
	for i in rows.size():
		var item=rows[i]
		var y=top+137+i*94
		var rect=Rect2(202,y,876,83)
		g.click_area(rect,g.mode,i)
		var selected=n.focus==i
		var col=g.GOLD if selected else g.PALE
		g.box(rect,Color("203454") if selected else Color("101e38"),g.GOLD if selected else g.BLUE)
		g.draw_rect(Rect2(222,y+24,34,34),col)
		g.mid(str(i+1),239,y+49,20,g.INK,true)
		var icon=item[0] if rank<2 else (f.mains[slot] if rank==2 else f.links[slot])
		g.sprite(g.icons[icon],Vector2(301,y+41),3,g.PIGMENT[icon])
		g.label(item[1],344,y+49,22,g.GOLD,true)
		g.label(item[2],462,y+34,20,g.WHITE,true)
		g.label(_skill_hint(g,rank,item[0]),462,y+63,17,g.PALE)
	if not f.offers.is_empty():
		g.free_build_art._button(g,Rect2(202,bottom-80,252,48),"R / Esc    返回面具强化","night_back")
	else: g.label("面具强化已学满",204,bottom-49,17,g.PALE)
	g.label("按数字键或点击选定    ·    花费 1 颗金星，本局保留",593,bottom-49,18,g.WHITE,true)
