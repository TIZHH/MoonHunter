extends RefCounted

var field=preload("res://scripts/solo_field.gd").new()
var choice=preload("res://scripts/solo_choice.gd").new()
const CYAN=Color("7bddff")
const AMBER=Color("ffb067")
const DARK=Color("0c1632e8")
const SHADE=Color("040a1dcc")

var status=preload("res://scripts/solo_status.gd").new()
var surge_art=preload("res://scripts/solo_surge_art.gd").new()
var raid_hud=preload("res://scripts/solo_raid_hud.gd").new()
var elite_hud=preload("res://scripts/solo_elite_hud.gd").new()

func _tabs(g,action,labels,value,y):
	var width=(456.0+8)/labels.size()-8
	for i in labels.size():
		var r=Rect2(497+i*(width+8),y,width,48)
		var hot=g.click_area(r,action,i)
		var on=value==i
		g.draw_rect(r,Color("1c4160") if on else Color("162641"))
		if hot: g.draw_rect(r,g.PALE,false,2)
		if on: g.draw_rect(Rect2(r.position.x,r.end.y-3,width,3),CYAN)
		g.mid(labels[i],r.get_center().x,y+31,19,CYAN if on else g.PALE,on)

func _settings(g):
	g.box(Rect2(252,77,776,566))
	g.mid("设置",640,145,33,g.WHITE,true)
	g.ornament(640,172,124)
	g.label("瞄准方式",326,235,21,g.WHITE,true)
	_tabs(g,"aim",["自动瞄准","鼠标瞄准"],int(g.aim_mouse),204)
	g.mid("朝鼠标方向持续开火" if g.aim_mouse else "按住左键可临时使用鼠标",725,282,16,g.PALE)
	g.label("游戏速度",326,344,21,g.WHITE,true)
	var labels=[]
	for rate in g.run_rules.speeds: labels.append(String.num(rate,2)+"×")
	_tabs(g,"speed",labels,g.speed_index,313)
	g.draw_line(Vector2(323,397),Vector2(955,397),g.BLUE,1)
	for i in 4:
		var on=[g.sound_on,g.shake_on,g.subtle,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN][i]
		var r=Rect2(324+i*161,430,149,50)
		var hot=g.click_area(r,["sound","shake","subtle","fullscreen"][i])
		g.draw_rect(r,Color("223452") if hot else Color("15233e"))
		g.label(["声音","震动","低特效","全屏"][i],r.position.x+16,r.position.y+32,18,g.WHITE)
		g.draw_rect(Rect2(r.position+Vector2(91,15),Vector2(41,20)),Color("276568") if on else g.BLUE)
		g.draw_rect(Rect2(r.position+Vector2(114 if on else 94,18),Vector2(15,14)),g.MINT if on else g.PALE)
	g.button(Rect2(484,536,312,56),"返回   Esc","back",0,true)

func _weapon_name(g):
	var forms=[]
	for id in g.build.path_rules().forms:
		if g.build.rank(id)>0: forms.append(g.build.catalog[id].name)
	if forms.is_empty(): return g.firearm.profile.name
	var title=" + ".join(forms)
	for key in g.build.ranks:
		if g.build.catalog[key].get("branch",false):
			return title+" · "+g.build.catalog[key].name
	return title

func _title(g):
	g.menu_back()
	var face=FontVariation.new()
	face.base_font=g.brush
	face.variation_embolden=0.8
	for i in 4:
		var pos=Vector2(164+i*92,112+[0,4,-2,2][i])
		var s="月影猎手"[i]
		g.draw_string_outline(face,pos+Vector2(2,4),s,0,-1,96,8,g.INK)
		g.draw_string(face,pos,s,0,-1,96,g.WHITE if i<2 else g.RED)
	g.mid("M  O  O  N      H  U  N  T  E  R",350,147,15,g.PALE,true)
	for i in 2:
		var x=198+304*i
		var active=g.solo_id==i
		var accent=CYAN if i==0 else AMBER
		var r=Rect2(x-144,183,288,315)
		var hot=g.click_area(r,"hero",i)
		g.box(r,Color("132546") if active else g.PANEL,accent if active else (g.WHITE if hot else g.BLUE))
		g.draw_rect(Rect2(x-136,191,272,205),Color("203a60") if i==0 else Color("392239"))
		for j in 14:
			var off=Vector2((j*73)%246-123,202+(j*31)%168)
			g.diamond(Vector2(x,0)+off,2,Color(accent,0.5))
		g.solo_art.draw_portrait(g,i,Vector2(x,292),4)
		if active:
			g.draw_rect(Rect2(x-144,183,288,4),accent)
			g.diamond(Vector2(x,183),9,accent)
		g.mid(g.run_rules.hunters[i],x,437,28,g.WHITE,true)
		g.mid("猎弩   /   远程连射" if not i else "双管猎枪   /   近身散射",x,474,18,accent,true)
	var saved=not g.checkpoint.is_empty()
	g.mid("E   速射     2 秒内射速翻倍" if g.solo_id==0 else "E   震荡轰击     装弹时也能击退近敌",350,541,18,g.WHITE)
	g.button(Rect2(54,570,192 if saved else 441,60),"新一局   N" if saved else "开始狩猎   Enter","start",0,not saved)
	if saved:
		var d=g.checkpoint
		g.button(Rect2(260,570,235,60),"继续  %s  %s"%[g.run_rules.hunters[d.id],g.night_art._clock(d.elapsed)],"restore",0,true)
	g.button(Rect2(509,570,137,60),"设置","settings")
	g.label("v"+str(ProjectSettings.get_setting("application/config/version")),1170,698,16,g.PALE)

func _hud(g):
	var n=g.night
	status.hud(g)
	status.strip(g)
	if g.save_failed: g.mid("保存失败",640,135,18,g.RED,true)
	var elite=elite_hud.draw(g)
	var raid=raid_hud.draw(g,elite) or surge_art.draw(g,n.director.surge,elite)
	if raid and elite: return
	var objective=elite or raid or n.director.opening.draw(g)
	if g.feedback.notice>0:
		if objective: g.feedback.draw_notice(g,1090,true)
		else: g.feedback.draw_notice(g)
	elif objective: return
	elif g.elapsed<9 and n.level==1:
		g.draw_rect(Rect2(384,651,512,42),DARK)
		var skill=status.SKILLS.get(status.skill_icon(g),g.firearm.profile.skill)
		g.mid("WASD  移动      E / 右键  "+skill+"      I  属性",640,679,17,g.WHITE)
	elif n.pending+n.gold>0: g.mid("稍后选择强化",640,681,18,g.GOLD,true)

func _recap(g):
	var gun=g.firearm.profile
	g.solo_art.draw_portrait(g,g.solo_id,Vector2(395,197),3)
	var name=_weapon_name(g) if g.solo_id==0 else gun.name
	g.mid(g.run_rules.hunters[g.solo_id]+"    "+name,395,319,24,g.WHITE,true)
	var rate="%.1f × %d    /    %.2f 秒"%[gun.damage,gun.count,gun.interval]
	if g.solo_id==1: rate+="    装弹 %.2f 秒"%gun.reload
	else:
		var bolts=gun.arrow_slots*(3 if gun.volley else 1)
		rate="主箭 %.1f    每轮 %d 支    间隔 %.2f 秒"%[gun.damage,bolts,gun.interval]
	g.mid(rate,395,351,18,CYAN,true)
	g.mid("等级 %d     击杀 %d     %s"%[g.night.level,g.kills,g.night_art._clock(g.elapsed)],395,381,17,g.PALE)
	var forms=[]
	var mods=[]
	var branch=null
	for k in g.build.ranks:
		var card=g.build.catalog[k]
		if card.get("branch",false):
			branch=card
			continue
		match g.build.tier(card):
			"form": forms.append(card)
			"mod": mods.append(card.name+(" ×%d"%g.build.rank(k) if g.build.rank(k)>1 else ""))
	_recap_band(g,"form",417)
	if forms.is_empty():
		var at=int(g.build.path_rules().evolve_at)
		var tip="第 %d 颗金星选择武器形态"%at if g.build.gold_turn()<at else "下一颗金星选择武器形态"
		g.mid(tip,395,455,17,g.PALE)
	else:
		for i in forms.size():
			var card=forms[i]
			var x=395+148*(i-(forms.size()-1)*0.5)
			var width=g.heavy.get_string_size(card.name,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
			g.sprite(choice._stamp(card.id),Vector2(x-width/2-7,450),2)
			g.mid(card.name,x+17,456,18,g.WHITE,true)
		if branch!=null:
			var tint=choice.COLORS[branch.id]
			var value=choice.ModValue.describe(g,branch,gun)
			choice.Feedback.badge(g,"branch",Vector2(219,478),tint)
			g.mid(branch.name+"    "+value,407,483,16,tint,true)
		elif g.solo_id==0: g.mid(forms[0].skill,395,483,16,choice.COLORS[forms[0].id])
		else: g.mid("下一颗金星选择专精",395,483,16,choice.BRANCH)
	_recap_band(g,"mod",510)
	if mods.is_empty(): g.mid("拾取金星改装武器",395,553,17,g.PALE)
	for row in ceili(mods.size()/3.0):
		g.mid("     ".join(mods.slice(row*3,row*3+3)),395,550+row*27,17,g.WHITE)

func _recap_band(g,tier,y):
	var hue=choice.Feedback.TIER_COLORS[tier]
	for side in [-1,1]:
		g.draw_line(Vector2(395+side*60,y),Vector2(395+side*199,y),Color(hue,0.4),2)
	choice.Feedback.badge(g,tier,Vector2(361,y),hue)
	g.mid(choice.Feedback.TIER_NAMES[tier],410,y+6,18,hue,true)

func _pause(g):
	g.box(Rect2(130,46,1020,628))
	_recap(g)
	g.mid("暂停",888,140,33,g.WHITE,true)
	g.ornament(888,172,125)
	g.button(Rect2(704,226,368,57),"继续   Esc","play",0,true)
	g.button(Rect2(704,307,368,57),"角色属性   I","stats")
	g.button(Rect2(704,388,368,57),"设置   Tab","settings")
	g.button(Rect2(704,469,368,57),"保存并返回","leave")
	g.mid("WASD  移动     E / 右键  技能",888,574,17,g.PALE)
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
	if g.mode=="solo_settings":
		if g.settings_from=="title": g.menu_back()
		else:
			field.draw(g)
			g.draw_rect(g.SCREEN,SHADE)
		_settings(g)
		return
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
		"solo_stats": status.stats(g)
		"improve": choice.draw(g)
		"free_result": _result(g)
