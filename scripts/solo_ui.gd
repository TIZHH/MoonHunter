extends RefCounted

var field=preload("res://scripts/solo_field.gd").new()
const CYAN=Color("7bddff")
const AMBER=Color("ffb067")
const DARK=Color("0c1632e8")
const SHADE=Color("040a1dcc")

func _bar(g,r,ratio,color):
	g.draw_rect(r,g.INK)
	var fill=r.grow(-2)
	g.draw_rect(fill,Color("24365a"))
	fill.size.x=roundf(fill.size.x*clampf(ratio,0,1))
	if fill.size.x>0:
		g.draw_rect(fill,color)
		g.draw_rect(Rect2(fill.position,Vector2(fill.size.x,2)),color.lightened(0.3))

func _aim(g,x,y,width):
	for i in 2:
		var r=Rect2(x+i*(width+10),y,width,46)
		var hot=g.click_area(r,"aim",i)
		var on=int(g.aim_mouse)==i
		g.box(r,Color("213d62") if on else g.PANEL,g.WHITE if hot else (CYAN if on else g.BLUE))
		g.mid("自动瞄准" if i==0 else "鼠标瞄准",r.get_center().x,y+30,19,CYAN if on else g.PALE,on)
		if on: g.diamond(r.position+Vector2(25,23),5,CYAN)

func _title(g):
	g.menu_back()
	var face=FontVariation.new()
	face.base_font=g.brush
	face.variation_embolden=0.8
	for i in 4:
		var pos=Vector2(164+i*92,105+[0,4,-2,2][i])
		var s="月影猎手"[i]
		g.draw_string_outline(face,pos+Vector2(2,4),s,0,-1,96,8,g.INK)
		g.draw_string(face,pos,s,0,-1,96,g.WHITE if i<2 else g.RED)
	g.mid("M  O  O  N      H  U  N  T  E  R",350,140,15,g.PALE,true)
	for i in 2:
		var x=198+304*i
		var active=g.solo_id==i
		var accent=CYAN if i==0 else AMBER
		var r=Rect2(x-144,166,288,302)
		var hot=g.click_area(r,"hero",i)
		g.box(r,Color("132546") if active else g.PANEL,accent if active else (g.WHITE if hot else g.BLUE))
		g.draw_rect(Rect2(x-136,174,272,148),Color("203a60") if i==0 else Color("392239"))
		for j in 14:
			var off=Vector2((j*73)%246-123,184+(j*31)%114)
			g.diamond(Vector2(x,0)+off,2,Color(accent,0.5))
		g.solo_art.draw_portrait(g,i,Vector2(x,246),3)
		if active:
			g.draw_rect(Rect2(x-144,166,288,4),accent)
			g.diamond(Vector2(x,166),9,accent)
		g.mid(g.run_rules.hunters[i],x,357,28,g.WHITE,true)
		g.mid("猎弩   /   远程连射" if not i else "双管猎枪   /   近身散射",x,389,18,accent,true)
		g.mid("E  速射" if not i else "E  震荡轰击",x,426,19,g.WHITE,true)
		g.mid("2 秒内射速翻倍" if not i else "击退近敌，装弹时也能用",x,451,16,g.PALE)
	_aim(g,54,485,291)
	var auto_tip="自动瞄准最近的敌人，按住左键可改用鼠标"
	if g.solo_id==1: auto_tip="敌人靠近再开火，按住左键可提前射击"
	g.mid(auto_tip if not g.aim_mouse else "朝鼠标方向自动射击，无需按住左键",350,559,17,g.WHITE)
	var saved=not g.checkpoint.is_empty()
	g.button(Rect2(54,578,288 if saved else 592,60),"开始狩猎   Enter","start",0,true)
	if saved:
		var d=g.checkpoint
		g.button(Rect2(358,578,288,60),"继续  %s  %s"%[g.run_rules.hunters[d.id],g.night_art._clock(d.elapsed)],"restore")
	g.mid("WASD  移动      E / 右键  技能      Esc  暂停",350,675,18,g.PALE)
	g.label("v"+str(ProjectSettings.get_setting("application/config/version")),1170,698,16,g.PALE)

func _hud(g):
	var n=g.night
	var gun=g.firearm
	var w=gun.profile
	var t=n.rules.duration-g.elapsed
	g.draw_rect(Rect2(0,0,1280,63),Color("070e21ec"))
	g.label(g.run_rules.hunters[g.solo_id],22,28,18,g.WHITE,true)
	g.label("%d / %d"%[g.hp,g.max_life],122,28,18,g.WHITE,true)
	_bar(g,Rect2(20,36,218,15),float(g.hp)/g.max_life,g.RED)
	g.label("等级  %d"%n.level,268,28,18,CYAN,true)
	g.label("%d / %d"%[n.xp,n.need()],370,28,18,g.PALE)
	_bar(g,Rect2(266,36,206,15),float(n.xp)/n.need(),CYAN)
	g.mid(g.night_art._clock(t),640,43,32,g.GOLD if t<=60 else g.WHITE,true)
	g.label("击杀  %d"%g.kills,766,40,19,g.WHITE,true)
	g.label("E   "+w.skill,942,28,18,g.WHITE,true)
	var ready=g.card_cd<=0
	g.label("就绪" if ready else "%.1fs"%g.card_cd,1090,28,18,g.MINT if ready else g.PALE,true)
	_bar(g,Rect2(940,36,205,15),1.0-g.card_cd/w.cooldown,g.MINT)
	g.button(Rect2(1177,10,82,43),"II","pause")
	if n.king.active and n.king.foe!=null:
		_bar(g,Rect2(490,661,300,14),n.king.foe.hp/n.king.foe.maxhp,g.GOLD)
		g.mid("月角王",640,652,16,g.WHITE,true)
	if g.save_failed: g.mid("保存失败",640,135,18,g.RED,true)
	if g.elapsed<9 and n.level==1:
		g.draw_rect(Rect2(362,659,556,40),DARK)
		g.mid("WASD  移动      E / 右键  "+w.skill+"      蓝晶升级   金星改装",640,686,17,g.WHITE)
	elif n.pending+n.gold>0: g.mid("稍后选择强化",640,692,18,g.GOLD,true)

func _pick(g):
	var gold=g.night.gold>0
	var accent=g.GOLD if gold else CYAN
	g.mid(("改装  "+g.firearm.profile.name) if gold else "等级提升",640,156,38,accent,true)
	g.ornament(640,185,152)
	for i in g.options.size():
		var card=g.options[i]
		var x=260+380*i
		var r=Rect2(x-174,230,348,275)
		var hot=g.click_area(r,"pick",i)
		var lit=g.night.focus==i or hot
		var color=AMBER if card.kind=="进化" else (CYAN if card.kind=="属性" else g.GOLD)
		g.box(r,Color("1a3051") if lit else g.PANEL,color if lit else g.BLUE)
		g.diamond(Vector2(x,268),22,color)
		g.mid(str(i+1),x,275,19,g.INK,true)
		g.mid(card.kind,x,318,17,color,true)
		g.mid(card.name,x,364,30,g.WHITE,true)
		var tip=card.tip
		var split=tip.find("，")
		if split<0: g.mid(tip,x,419,18,g.WHITE)
		else:
			g.mid(tip.left(split),x,403,18,g.WHITE)
			g.mid(tip.substr(split+1),x,431,18,g.WHITE)
		var rank=g.build.rank(card.id)
		if rank: g.mid("等级 %d  →  %d"%[rank,rank+1],x,477,16,color)
	g.mid("按 1 / 2 / 3 或点击选择",640,567,19,g.PALE)

func _recap(g):
	var gun=g.firearm.profile
	g.solo_art.draw_portrait(g,g.solo_id,Vector2(395,280),4)
	g.mid(g.run_rules.hunters[g.solo_id]+"    "+gun.name,395,432,24,g.WHITE,true)
	var rate="%.1f × %d    /    %.2f 秒"%[gun.damage,gun.count,gun.interval]
	if g.solo_id==1: rate+="    装弹 %.2f 秒"%gun.reload
	g.mid(rate,395,472,18,CYAN,true)
	g.mid("等级 %d     击杀 %d     %s"%[g.night.level,g.kills,g.night_art._clock(g.elapsed)],395,515,18,g.PALE)
	var mods=[]
	for k in g.build.ranks:
		var c=g.build.catalog[k]
		if not c.has("step"): mods.append(c.name+(" ×%d"%g.build.rank(k) if g.build.rank(k)>1 else ""))
	if mods.is_empty(): mods.append("拾取金星改装武器")
	for row in ceili(mods.size()/3.0):
		g.mid("   ".join(mods.slice(row*3,row*3+3)),395,556+row*24,16,g.GOLD)

func _pause(g):
	g.box(Rect2(130,46,1020,628))
	_recap(g)
	g.mid("暂停",888,140,33,g.WHITE,true)
	_aim(g,704,183,179)
	g.mid("鼠标方向自动射击" if g.aim_mouse else "按住左键可临时用鼠标瞄准",888,266,17,g.PALE)
	for i in 3:
		var on=[g.sound_on,g.shake_on,g.subtle][i]
		g.button(Rect2(704+i*126,302,116,47),["声音","震动","低特效"][i]+(" 开" if on else " 关"),["sound","shake","subtle"][i])
	g.button(Rect2(704,375,368,50),"切换全屏    F11","fullscreen")
	g.button(Rect2(704,455,368,57),"继续    Esc","play",0,true)
	g.button(Rect2(704,533,368,53),"保存并返回","leave")
	if g.save_failed: g.mid("保存失败",888,623,18,g.RED,true)

func _result(g):
	g.box(Rect2(130,46,1020,628))
	_recap(g)
	g.mid("天亮了" if g.win else "狩猎结束",891,238,38,g.GOLD if g.win else g.WHITE,true)
	g.ornament(891,276,135)
	if not g.win: g.mid(g.last_hit,891,320,20,g.PALE)
	g.button(Rect2(727,378,328,62),"再战一次   Enter","again",0,true)
	g.button(Rect2(727,461,328,58),"选择猎手   Esc","home")

func draw(g):
	if g.mode in ["title","replace"]:
		_title(g)
		if g.mode=="replace":
			g.buttons.clear()
			g.draw_rect(g.SCREEN,SHADE)
			g.box(Rect2(369,239,542,242))
			g.mid("开始新一局会覆盖这次狩猎",640,321,25,g.WHITE,true)
			g.button(Rect2(403,366,222,57),"返回   Esc","home")
			g.button(Rect2(655,366,222,57),"开始   Enter","new",0,true)
		return
	field.draw(g)
	if g.mode=="fight":
		_hud(g)
		return
	g.draw_rect(g.SCREEN,SHADE)
	match g.mode:
		"pause": _pause(g)
		"improve": _pick(g)
		"free_result": _result(g)
