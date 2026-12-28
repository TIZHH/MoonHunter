extends RefCounted

const STEPS=["双面具","主招","联动","进化","首领"]
const PALETTE=[Color("ff8091"),Color("ffc775"),Color("78efcf"),Color("99c7ff")]
const WINDS=["聚风","风盾","游龙"]
const BLADES=["远投","回刃"]

func _form(g,i):
	var f=g.free_build
	if f.stage>=3:
		if f.mains[i]==g.THROW: return int(f.returns[i])
		if f.mains[i]==g.WIND: return int(f.wind[i])
	return 0

func _main_name(g,i):
	var form=_form(g,i)
	var id=g.free_build.mains[i]
	if id<0: return g.Book.technique(g.pair[i],-1).name
	if form: return BLADES[form] if id==g.THROW else WINDS[form]
	return g.CARDS[id]

func _partner(g,i):
	return g.partner_attack.rule(g.pair[i],g.pair[1-i])

# The offer, range and pause screens look up a mask, not the currently
# equipped hand. They can be showing the other hunter after a swap.
func attack_links(g,mask):
	if mask==g.CROW: return g.crow_links
	if mask==g.FOX: return g.fox_links
	if mask==g.WOLF: return g.wolf_links
	if mask==g.STAG: return g.stag_links
	return null

func link_trigger(g,mask,form,brief=false):
	var wide=form==g.growth.WIDE
	if mask==g.FOX:
		if brief: return "前后留印" if wide else "尖端留印"
		return "同刀前后各中一敌" if wide else "长刺刀尖命中"
	if mask==g.WOLF:
		var n=int(g.wolf_links.rules.threshold)
		if brief: return "同一敌人中 %d 弹"%n if wide else "穿三敌后倒序回燃"
		return "同轮 %d 弹打中同一敌人"%n if wide else "一弹穿三敌，倒序回燃"
	if mask==g.STAG:
		var r=g.stag_links.rules
		if wide: return ("直击 %d 敌结阵" if brief else "直击 %d 敌连成三角阵")%int(r.wide_count)
		if brief: return "穿 %d 敌折向旁敌"%int(r.focused_count)
		return "穿 %d 敌，从最远处折向旁敌"%int(r.focused_count)
	if brief: return "两箭分击" if wide else "一箭穿二"
	return "两箭分别命中不同敌人" if wide else "同一箭穿过两名敌人"

func _awakened(g,id,link):
	return (link and id>=0 and g.free_build.stage>=4) or (not link and g.free_build.stage>=3 and id>=0 and id not in [g.WIND,g.THROW])

func _tip(g,id,link):
	var f=g.free_build
	var form=_form(g,f.edit)
	if id<0:
		return "暂不附加联动" if link else g.Book.techniques.base_tips[g.pair[f.edit]]
	if _awakened(g,id,link):
		if id==g.ECHO: return "游龙抵达终点，再放两次面具技" if form==2 else "在同一位置追加两次面具技"
		return g.Book.UP[id]
	if f.mains[f.edit]==g.THROW and form:
		if not link: return "落点停留 %.2f 秒，走位调整回刃路线"%g.blade.rules.aim
		if id==g.FIRE: return "走位留火，回刃穿过火路后附火"
		return f.tip(id)
	if not link and form==1:
		var shield=g.wind_evo.rules.shield
		return "随身 %.1f 秒，额外拦截反击 %d 颗敌弹"%[shield.duration,int(shield.limit)]
	if form==2:
		if not link:
			if g.free_road_name()=="落星荒原": return "沿途卷怪，靠近落星红圈时原地聚怪"
			return "朝瞄准方向移动，沿途卷怪 %d 次"%int(g.wind_evo.rules.dragon.pulses)
		if id==g.ECHO: return "游龙抵达终点时再放一次面具技"
		if id==g.FIRE: return "游龙沿路点火，走位和普攻也附火"
	return f.tip(id)

func _percent(mult):
	var n=roundi((mult-1.0)*100)
	return ("+" if n>0 else "")+str(n)+"%"

func _values(f):
	return [f.power(),f.haste(),f.speed(),f.cooldown()]

func _heading(g):
	var f=g.free_build
	g.label("狩猎准备",54,58,34,g.WHITE,true)
	var subtitle="前四幕各 30 秒   ·   第五幕迎战首领"
	if f.stage==4:
		var order=PackedStringArray()
		for id in g.bell_itinerary(): order.append(g.BELL_NAMES[id])
		if g.queen: subtitle="织夜女王 · 留意蛛网和丝结"
		elif order.is_empty(): subtitle="守钟者 · 冲锋、齐射、环形弹幕"
		else: subtitle="守钟者回响    "+" → ".join(order)
	g.label(subtitle,56,91,16,g.GOLD,true)
	for i in STEPS.size():
		var x=410+i*135
		var color=g.GOLD if i==f.stage else (g.MINT if i<f.stage else g.PALE)
		if i<STEPS.size()-1:
			g.draw_rect(Rect2(x+16,43,103,3),g.MINT if i<f.stage else g.BLUE)
		g.diamond(Vector2(x,45),19,color)
		g.diamond(Vector2(x,45),16,g.INK)
		g.mid(str(i+1),x,51,17,color,true)
		g.mid(STEPS[i],x,87,18,color,i==f.stage)

func _amount_button(g,x,y,amount,enabled):
	var r=Rect2(x,y,46,43)
	var text="+" if amount>0 else "−"
	if enabled: g.button(r,text,"free_stat",amount)
	else:
		g.box(r,Color("101a31"),Color("273752"))
		g.mid(text,x+23,y+29,20,g.BLUE,true)

func _stat_editor(g):
	var f=g.free_build
	var values=_values(f)
	var left=f.remaining()
	g.box(Rect2(49,111,403,467),Color("0d172f"),g.BLUE)
	g.label("分配属性",77,156,25,g.WHITE,true)
	g.mid("剩余 %d 点"%left,365,156,22,g.GOLD if left else g.MINT,true)
	g.draw_rect(Rect2(77,177,344,2),g.BLUE)
	for i in 4:
		var rule=f.rules.stats[i]
		var y=193+80*i
		var n=int(f.stats[i])
		var cap=int(rule.cap)
		var hue=PALETTE[i]
		g.mid(str(i+1),86,y+24,17,g.PALE,true)
		g.label(rule.name,110,y+25,20,g.WHITE,true)
		g.mid(_percent(values[i]),257,y+25,21,hue,true)
		_amount_button(g,313,y+5,-i-1,n>0)
		_amount_button(g,372,y+5,i+1,n<cap and left>0)
		for j in cap:
			var step=134.0/cap
			g.draw_rect(Rect2(77+j*step,y+43,step-4,8),hue if j<n else Color("314361"))
		g.label(_percent(1+rule.step)+" / 点",219,y+53,15,g.PALE)
	g.draw_rect(Rect2(77,511,344,2),g.BLUE)
	g.mid("1 – 4 加点     Shift + 数字减点",250,550,18,g.PALE)

func _loadout(g,i,x,y):
	var f=g.free_build
	var mask=g.pair[i]
	var primary=f.mains[i]
	var link=f.links[i]
	if primary>=0:
		g.sprite(g.icons[primary],Vector2(x+12,y-6),3,g.PIGMENT[primary])
	else:
		g.diamond(Vector2(x+12,y-6),10,g.HUES[mask])
		g.diamond(Vector2(x+12,y-6),5,g.INK)
	var improved=_form(g,i)!=0 or _awakened(g,primary,false)
	g.label(_main_name(g,i),x+32,y,18,g.MINT if improved else g.WHITE,true)
	if link>=0:
		g.label("+",x+96,y,18,g.PALE)
		g.sprite(g.icons[link],Vector2(x+130,y-6),3,g.PIGMENT[link])
		g.label(g.CARDS[link],x+151,y,18,g.MINT if _awakened(g,link,true) else g.WHITE,true)
	elif primary>=0:
		g.label("·  "+g.Book.technique(mask,primary).name,x+96,y,17,g.PALE)
	else:
		g.label("·  基础技",x+96,y,17,g.PALE)

func _pair_card(g,i,x,y,selected):
	var f=g.free_build
	var mask=g.pair[i]
	var color=g.HUES[mask]
	g.box(Rect2(x,y,346,111),Color("192943") if selected else g.PANEL,color if selected else g.BLUE)
	g.draw_circle(Vector2(x+50,y+55),37,Color(color,0.09))
	g.sprite(g.players[mask],Vector2(x+50,y+54),4)
	g.label(g.MASKS[mask],x+99,y+44,24,color,true)
	var tag="首发" if f.stage==0 else "首发 · 编辑中"
	g.label(tag if selected else "后备",x+183,y+43,17,g.GOLD if selected else g.PALE,true)
	if f.stage==0:
		g.label("E  "+_main_name(g,i),x+99,y+74,18,g.WHITE,true)
		g.label(g.Book.techniques.base_tips[mask],x+99,y+96,15,g.PALE)
	else:
		_loadout(g,i,x+99,y+85)

func _selector(g,y,link):
	var f=g.free_build
	var id=f.links[f.edit] if link else f.mains[f.edit]
	var mask=g.pair[f.edit]
	var color=g.PIGMENT[id] if id>=0 else g.HUES[mask]
	var action="free_link" if link else "free_main"
	var options=f.rules.links if link else f.rules.mains
	g.label("联动" if link else "主招",502,y+41,19,g.PALE,true)
	g.button(Rect2(563,y+7,75,52),"W ←" if link else "A ←",action,-1)
	g.button(Rect2(1127,y+7,75,52),"→ S" if link else "→ D",action,1)
	if id>=0: g.sprite(g.icons[id],Vector2(680,y+34),5,color)
	else: g.sprite(g.players[mask],Vector2(680,y+34),3)
	var title=("无" if id<0 else g.CARDS[id]) if link else _main_name(g,f.edit)
	g.label(title,722,y+26,22,color,true)
	if _awakened(g,id,link):
		g.label("联动强化" if link else "已觉醒",813,y+25,18,g.GOLD,true)
	elif not link:
		g.label("基础技" if id<0 else "×  "+g.Book.technique(mask,id).name,813,y+25,18,g.HUES[mask],true)
	g.label(_tip(g,id,link),722,y+55,18,g.WHITE)
	for j in options.size():
		var active=int(options[j])==id
		g.diamond(Vector2(1015+j*21,y+18),6 if active else 4,color if active else g.BLUE)

func _evolution(g):
	var f=g.free_build
	var id=f.mains[f.edit]
	if id!=g.WIND and id!=g.THROW:
		g.label("基础技" if id<0 else "主招已觉醒",502,546,20,g.GOLD,true)
		g.label("A / D 切到聚风或远投，按 F 切换形态",666,546,19,g.MINT)
		return
	var forms=BLADES if id==g.THROW else WINDS
	var action="free_blade" if id==g.THROW else "free_wind"
	var form=_form(g,f.edit)
	g.label(forms[0]+"进化",502,545,20,g.GOLD,true)
	for i in forms.size():
		var x=680+i*103+(51 if id==g.THROW else 0)
		g.mid(forms[i],x,545,20,g.MINT if form==i else g.PALE,form==i)
		if i+1<forms.size(): g.mid("→",x+51,545,19,g.BLUE)
		if form==i: g.draw_rect(Rect2(x-20,554,40,3),g.MINT)
	g.button(Rect2(976,514,226,50),"切换为"+forms[(form+1)%forms.size()]+"   F",action,1)

func _attack(g,i,y):
	var move=_partner(g,i)
	var mask=g.pair[i]
	var accent=g.HUES[mask]
	g.label(g.MASKS[mask]+"普攻",505,y,19,accent,true)
	g.label(move.name,619,y,20,g.GOLD,true)
	g.label(move.tip,747,y,18,g.WHITE)

func _skills(g):
	var f=g.free_build
	g.box(Rect2(472,111,758,467),Color("0d172f"),g.BLUE)
	g.label("选择搭档" if f.stage==0 else "面具招式",502,156,25,g.WHITE,true)
	if f.stage==0:
		g.button(Rect2(777,127,197,44),"换搭档    Tab","free_pair")
	else:
		g.mid("两面 E 独立冷却",875,155,17,g.PALE)
	g.button(Rect2(988,127,214,44),"换首发    Q","free_edit",1-f.edit)
	for i in 2: _pair_card(g,i,497+i*360,190,f.edit==i)
	if f.stage==0:
		g.label("搭档改变普攻  ·  换面后使用另一种攻击",505,341,18,g.MINT,true)
		_attack(g,f.edit,399)
		_attack(g,1-f.edit,458)
	else:
		_selector(g,323,false)
		if f.stage>=2: _selector(g,411,true)
		else:
			_attack(g,f.edit,448)
			var hint="第二幕结束后，可为两副面具各选一张联动牌。"
			if g.cave_selected:
				hint="柱边按 E · "+g.MASKS[g.pair[1-f.edit]]+"从柱脚施放"+g.Book.technique(g.pair[1-f.edit],-1).name
				if g.STAG in g.pair: hint+="    /    鸣鹿可借亮柱导雷"
			if g.puppet_selected:
				hint="击倒牵偶师，或让同一发弹丸穿过纸兵再击中牵偶师。"
				if g.CROW in g.pair: hint="冻结牵偶师，或击杀冻住的纸兵。寒冰爆破能波及邻兵。"
				if f.mains[f.edit]==g.WIND: hint+=" 聚风也能断线。"
			if g.gale_selected:
				var sub=g.pair[1-f.edit]
				hint="借风反射    ·    后备"+g.MASKS[sub]+g.drift.rules.tips[sub]
			if g.marsh_selected:
				var sub=g.pair[1-f.edit]
				hint="击飞雷鳗    ·    后备"+g.MASKS[sub]+g.marsh_surge.rules.tips[sub]+"，覆盖水洼和飞行沿途"
			if g.silent_selected:
				hint="脚步条满更新声源 · E 盖过脚步，诱犬撞墙让"+g.MASKS[g.pair[1-f.edit]]+"追击。"
			if g.market_selected:
				var sub=g.pair[1-f.edit]
				hint="返灯沿途"+g.MASKS[sub]+g.lamplight.rules.tips[sub]+" · 灯飞回前站进另一盏光圈，双灯连线。"
			if g.river_selected:
				var sub=g.pair[1-f.edit]
				hint="E 或攒满三箭    ·    后备"+g.MASKS[sub]+g.lantern.rules.tips[sub]
			if g.shoal_selected:
				var sub=g.pair[1-f.edit]
				hint="逼出潜鳍兽 · 后备"+g.MASKS[sub]+g.ripple.rules.tips[sub]
			if g.honey_selected:
				hint="手瞄一轮打中多名敌人，蜂群追第一个，最多再刺两名。"
			if g.twin_selected:
				hint="外环亮起后，回中心按 E 让后备"+g.MASKS[g.pair[1-f.edit]]+"反扫环内敌人。"
				if g.FOX in g.pair: hint+=" 赤狐刀印回斩能提前断外环。"
			if g.sail_selected:
				var partner=g.pair[1-f.edit]
				hint="帆后按 E    ·    后备"+g.MASKS[partner]+"反击    "+g.sail.rules.masks[partner].tip
			g.label(hint,505,482,17,g.PALE)
	g.draw_rect(Rect2(500,499,702,2),g.BLUE)
	if f.stage>=3: _evolution(g)
	elif f.stage==2: _attack(g,f.edit,545)
	else:
		var lead=g.pair[f.edit]
		var reserve=g.pair[1-f.edit]
		var passive=g.traits.rules.primary[lead]
		var aid=g.bond.rules.reserve[reserve]
		g.label(g.MASKS[lead]+"主手 · "+passive.name,505,530,18,g.HUES[lead],true)
		g.label(passive.tip,711,530,18,g.WHITE)
		g.label(g.MASKS[reserve]+"后备 · "+aid.name,505,560,18,g.HUES[reserve],true)
		g.label("普攻命中 %d 轮后，"%int(g.bond.rules.interval)+aid.tip,711,560,18,g.WHITE)

func menu(g):
	g.buttons.clear()
	_heading(g)
	g.button(Rect2(1030,29,198,49),"返回标题  Esc","free_leave")
	_stat_editor(g)
	_skills(g)
	var f=g.free_build
	if f.stage==0:
		var combo=g.bond.combo(g)
		if g.forest_route():
			var sub=g.pair[1-f.edit]
			g.label("牵网蛛    普攻打中两只蛛，让"+g.MASKS[sub]+"接管蛛网扫敌。来不及时上下躲。",56,616,19,g.GOLD,true)
		elif g.tomb_selected:
			var sub=g.pair[1-f.edit]
			var tip="双生冢    E 聚拢双兽。首只倒下后 %.1f 秒内击倒另一只，"%g.tomb.rules.window
			g.label(tip+g.MASKS[sub]+g.soul.rules.tips[sub]+"。",56,616,19,g.GOLD,true)
		elif g.resin_selected:
			var sub=g.pair[1-f.edit]
			var tip="松脂坡    左键瞄准甲虫或松脂，后备"+g.MASKS[sub]+g.sap.rules.verbs[sub]+"。铺得越长，反击越远。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.mist_selected:
			var sub=g.pair[1-f.edit]
			var tip="雾菇林    按住左键瞄准一株，连爆整串。E "+g.Book.technique(g.pair[f.edit],-1).name+"也能引爆。"+g.MASKS[sub]+g.bloom.rules.verbs[sub]+"。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.drum_selected:
			var sub=g.pair[1-f.edit]
			var tip="左键瞄准鼓手，"+g.MASKS[sub]+g.drum_beat.rules.masks[sub].tip+"。按 E 提前落槌。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.eclipse_selected:
			var sub=g.pair[1-f.edit]
			var tip="月蚀庭    躲进石像青影，等光扫过，"+g.MASKS[sub]+"自动反击。也可绕侧面打断照月使。"
			if g.pair[f.edit]==g.CROW: tip="月蚀庭    站进青影等"+g.MASKS[sub]+"反击，或按 E 影袭。冻碎追兵留下冰晶掩体。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.plumes_selected:
			var sub=g.pair[1-f.edit]
			var main=g.pair[f.edit]
			var tip="左键瞄羽，E 多截一枚。鸢掠过时"+g.MASKS[main]+g.pluck.rules.actions[main]+"，"+g.MASKS[sub]+g.pluck.rules.support[sub]+"。"
			if main==g.WOLF and sub==g.STAG: tip="左键瞄羽，E 多截一枚。烬狼沿羽道铺火，鸣鹿电击两侧。"
			if main==g.STAG and sub==g.WOLF: tip="左键瞄羽，E 多截一枚。鸣鹿连电，烬狼点燃电弧击中的敌人。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.bamboo_selected:
			g.label("听风竹林    手瞄打摇晃的竹丛，或进青影躲音波。狸现身后在青影按 E 传招。",56,616,19,g.GOLD,true)
		elif g.mill_selected:
			var sub=g.pair[1-f.edit]
			var tip="踏进亮圈让"+g.MASKS[sub]+g.mill.rules.masks[sub].tip+"。风到对岸后，在暗圈按 E 再吹一次。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.ferry_enabled and g.WOLF in g.pair:
			var tip="按住左键射灯芯，漂灯会反击掌灯人。灯飞起来后，用 E 火墙拦截。"
			if g.pair[f.edit]==g.CROW: tip="按住左键用冰箭射灯芯，后备烬狼会点灯反击。也可换烬狼用 E 火墙拦灯。"
			elif g.pair[f.edit]!=g.WOLF: tip="Q 换烬狼，按住左键射灯芯反击。也可以等灯飞过来，用 E 火墙拦截。"
			g.label(tip,56,616,19,g.GOLD,true)
		elif g.glade_selected and g.STAG in g.pair:
			var tip="按住左键瞄准萤草借雷，或用 E 把雷柱放在草上，架网截住影豹。"
			if g.pair[f.edit]==g.FOX: tip="赤狐普攻扫过萤草，后备鸣鹿就能架网拦住影豹。"
			elif g.pair[f.edit]!=g.STAG: tip="Q 换鸣鹿，按住左键瞄准萤草。雷网能拦住飞扑的影豹。"
			g.label(tip,56,616,19,g.GOLD,true)
		else:
			g.label("援助后按空格冲刺   ·   "+combo.name+"    "+combo.tip,56,616,20,g.MINT,true)
		g.label("无牌开局    Q 只换面    E 释放基础技    两副面具独立冷却",56,652,18,g.WHITE,true)
		g.label("初始 %d 点，每幕再得 %d 点。战斗中另选 6 次面具专属强化。"%[f.budget(),int(f.rules.points_per_stage)],56,686,17,g.PALE)
	else:
		var tip="解锁主招    A / D 选择，也能保留基础技。"
		if f.stage==1 and g.road_id()==g.stage.BRIDGE: tip="雾潮栈桥    左键打金结，移动拖敌入水。进青框或离开潮道，让"+g.MASKS[g.pair[1-f.edit]]+"反击。"
		if f.stage==1 and g.reed_selected:
			match f.mains[f.edit]:
				g.WIND: tip="镜苇滩    红线锁定后，靠近水镜折点按 E 聚风，让返箭穿过怪群。"
				g.THROW: tip="镜苇滩    红线锁定后，按住左键瞄准镜对岸，按 E 引箭穿过落点。"
				_: tip="镜苇滩    空格冲刺穿过水镜夺箭，镜影显形后普攻触发夹击。"
		if f.stage==1 and g.cave_selected: tip="引声撞柱储存回声    ·    Q 选择搭档，靠近亮柱按 E 一起出招。"
		if f.stage==1 and g.puppet_selected: tip="暗影突袭    金线保住纸兵，先断线再清兵。留意金旗和侧翼突袭。"
		if f.stage==1 and g.gale_selected:
			tip="逆风峡    吹风时手瞄打中风隼，让敌弹飞回去。"
			if g.pair[f.edit]==g.FOX: tip="逆风峡    吹风时挥刀切风带，反击敌弹。"
			if f.mains[f.edit]==g.WIND: tip+="靠近风带按 E 聚风。"
			elif g.pair[f.edit]==g.STAG: tip+="雷柱落进风带可以导风。"
			elif f.mains[f.edit]==g.THROW: tip+="瞄准风隼按 E 远投。"
		if f.stage==1 and g.marsh_selected:
			tip="雷雨泽    按住左键打飞雷鳗，电晕追兵。"
			if f.mains[f.edit]==g.WIND: tip+="靠近按 E 聚风，拉向自己。"
			elif f.mains[f.edit]==g.THROW: tip+="瞄准鳗按 E 远投，把它推远。"
			elif g.CROW in g.pair: tip+="霜鸦冻住鳗可推迟放电。"
			else: tip+="来不及时，冲出红圈。"
		if f.stage==1 and g.river_selected:
			tip="浮灯河    跟船站进青带挡箭。手瞄船放箭，或攒满三箭和后备一起反击。"
		if f.stage==1 and g.market_selected:
			tip="风灯集    站亮灯圈避扑，或等狸偷灯后左键打它夺灯。"
			match f.mains[f.edit]:
				g.WIND: tip+="靠近狸按 E 聚风夺灯。"
				g.THROW: tip+="E 远投瞄狸也能夺灯。"
				g.BAIT: tip+="可先在金线上放蝉蜕。"
		if f.stage==1 and g.silent_selected:
			tip="静音回廊    等红线锁定后侧移。"
			match f.mains[f.edit]:
				g.WIND: tip+="按 E 聚拢追兵，猎犬会扑向风心撞伤它们。"
				g.THROW: tip+="瞄准墙边按 E 远投，引猎犬撞墙。"
				g.BAIT: tip+="按 E 留下假身，猎犬撞到假身会眩晕。"
				g.FUSE: tip+="按 E 标记敌人，诱猎犬撞上它引爆引信。"
				_: tip+="E 在脚下发声，走开诱犬扑空。"
		if f.stage==1 and g.shoal_selected:
			tip="月下浅滩    左键打水纹，红线锁定后侧移。"
			if f.mains[f.edit]==g.WIND: tip+="E 聚风能捞起近处的鱼。"
			elif f.mains[f.edit]==g.THROW: tip+="瞄准水纹用 E 远投。"
			elif f.mains[f.edit]==g.BAIT: tip+="E 留假身诱扑。"
		if f.stage==1 and g.honey_selected:
			tip="夜蜜花谷    按住左键打敌人转移花粉，或让追兵挡蜂。红线锁定后侧移。"
			if f.mains[f.edit]==g.WIND: tip="夜蜜花谷    左键打敌人引蜂。蜂群靠近时按 E 聚风，吹回引蜂者。"
			if f.mains[f.edit]==g.BAIT: tip="夜蜜花谷    按 E 留假身引蜂，走开后等它收蜂，再按空格引爆。"
		if f.stage==1 and g.twin_selected: tip="双镰庭    先走出红圈，再回到中心。击倒任一镰傀能解除合击。"
		if f.stage==1 and g.sail_selected: tip="潮帆港    红带锁定后进青道避开三连射，按 E 撑帆反击。终幕留下潮帆回响。"
		if f.stage==2: tip="解锁联动    W / S 选择，按 E 随主招或基础技一起释放。"
		if f.stage==2 and g.road_id()==g.Outpost.FLAG:
			var link=f.links[f.edit]
			var partner=g.pair[1-f.edit]
			if link==g.SHADE:
				tip="金圈内按 E 让"+g.MASKS[partner]+"驻弩，替你占领，第 2、4 箭射出"+g.post_shot.rules[partner].name+"。"
			elif link==g.ECHO:
				tip="贼现身后按 E 回响，夺回后连射两箭。按 W 改配留身可提前守弩。"
			else:
				tip="踩金圈夺弩，撞贼追回第二箭。按 S 改配留身可让搭档驻弩。"
		if f.stage==2 and g.hunt.route==1:
			tip="提灯祭司    同轮普攻打中两名金线护卫。夺灯挡弹，或按 E 让"+g.MASKS[g.pair[1-f.edit]]+"反击。"
		if f.stage==2 and g.hunt.route==2:
			tip="缚地猎手    按住左键瞄准荆棘开路，把追兵引进青色缺口。"
			if g.WOLF in g.pair: tip="缚地猎手    带烬狼手瞄击中荆棘或用火墙触藤，整排烧成友方火路。"
			elif g.pair[f.edit]==g.FOX: tip="缚地猎手    按住左键挥刀切宽口，"+g.MASKS[g.pair[1-f.edit]]+"伏击穿过缺口的追兵。"
		if f.stage==2 and g.star_selected:
			var link=f.links[f.edit]
			if link==g.ECHO: tip="W / S 换联动    落星后，在碎星上触发回响，聚拢并冻结附近敌人。"
			elif link==g.FIRE: tip="W / S 换联动    落星后，按 E 走过碎星，召出环绕拦弹的火星。"
			elif link==g.SHADE: tip="W / S 换联动    落星后，按 E 拉开距离，让夹击线穿星延长。"
		if f.stage==2 and g.alley_selected:
			tip="断垣巷    诱兽撞墙。走进缺口或隔着缺口手瞄打兽，"+g.MASKS[g.pair[1-f.edit]]+"就会追击。"
		if f.stage==2 and g.roller_selected:
			var reserve=g.pair[1-f.edit]
			tip="回岩峡    侧移躲滚石兽，撞墙后指向怪群，近处按住左键或用 E。"+g.MASKS[reserve]+g.bank.rules.verbs[reserve]+"。"
		if f.stage==2 and g.imprint_selected:
			tip="照影台    按住左键瞄准照影师，变红后走出影子，让"+g.MASKS[g.pair[1-f.edit]]+"反击。"
		if f.stage==2 and g.cart_selected:
			tip="烽火驿    普攻命中三次、聚风或站进车前金框，夺车交给"+g.MASKS[g.pair[1-f.edit]]+"反冲。"
		if f.stage==2 and g.powder_selected:
			var sub=g.pair[1-f.edit]
			tip="火药库    引线燃起后，左键瞄火头或亮桶反炸。"
			var trigger="E 远投" if f.mains[f.edit]==g.THROW else "靠近按 E"
			match f.links[f.edit]:
				g.ECHO: tip+=trigger+"，回响半秒后再炸。"
				g.FIRE: tip+=trigger+"，余火烧整条引线。"
				g.SHADE: tip+=trigger+"，留身先聚怪再炸。"
				_: tip+="后备"+g.MASKS[sub]+g.kegs.rules.tips[sub]+"。"
		if f.stage==2 and g.lance_selected: tip="断锋隘    打齐三骑、冻结或聚风破阵。守钟者会召回铁骑。"
		if f.stage==3: tip="解锁进化    F 切换聚风或远投形态，蝉蜕与引信自动觉醒。"
		if f.stage==3 and g.road_id()==g.stage.FORGE:
			var reserve=g.pair[1-f.edit]
			tip="左键打铜闸，"+g.MASKS[reserve]+g.kiln.rules.masks[reserve].tip+"。站进青道按 E 再攻对侧。"
		if f.stage==3 and g.dock_selected:
			tip="沉钟渡    左键瞄两口副钟，借声浪反击。先避开主环。"
			if g.pair[f.edit]==g.FOX: tip="沉钟渡    贴近副钟挥刀转向，冲刺穿过主环。"
			elif g.pair[f.edit]==g.STAG: tip="沉钟渡    引雷打副钟或钟旁雷柱，冲刺穿环。"
			if g.pair[f.edit]==g.FOX and g.imprint_form(g.FOX)==g.growth.WIDE:
				tip="沉钟渡    双钟之间左键满月斩，一刀转两钟。退到钟后。"
			if f.mains[f.edit]==g.WIND: tip+="聚风转近钟。"
			elif f.mains[f.edit]==g.THROW: tip+="远投转落点的钟。"
		if f.stage==3 and g.maw_selected:
			var sub=g.pair[1-f.edit]
			tip="吞月兽巢    击杀、冻住或用聚风抢走追兵。空腹时"+g.MASKS[sub]+"会追击，吞火会反噬。"
		if f.stage==3 and g.well_selected:
			tip="引星井    走出红心，手瞄青井把追兵打回引星师。按 E 齐射。"
		if f.stage==3 and g.lake_selected:
			tip="薄冰湖    引敌上冰，走出裂圈，按住左键瞄准破冰兽，提前碎冰。"
			if g.pair[f.edit]==g.CROW: tip="薄冰湖    冻住破冰兽拖延塌陷并聚怪，出圈后按住左键射它碎冰。"
			elif g.pair[f.edit]==g.WOLF: tip="薄冰湖    走出裂圈，用 E 铺火墙碰冰，提前融裂冰面。"
		if f.stage==3 and g.quarry_selected:
			tip="碎月矿场    红道锁定后侧移。巨石挡弹，冻结推石巨像可让石头滚回去。"
			if f.mains[f.edit]==g.WIND: tip="碎月矿场    侧移避开红道，靠近石头按 E 聚风，反推巨石碾敌。"
			elif f.mains[f.edit]==g.THROW: tip="碎月矿场    按住左键瞄准石头，按 E 远投，让巨石滚回去。"
		if f.stage==3 and g.guard_selected: tip="藏锋庭    正面打盾蓄能，绕后或远投到盾后，借力扫敌。"
		if f.stage==3 and g.span_selected:
			tip="左键打金结，"+g.MASKS[g.pair[f.edit]]+g.rigging.rules.actions[g.pair[f.edit]]+"保桥。"
			if g.WIND in f.mains and g.THROW in f.mains: tip+="或聚风困敌，出框后换面远投砸桥。"
			elif f.mains[f.edit]==g.WIND: tip+="或 E 聚风困住追兵，自己离开红框。"
			elif f.mains[f.edit]==g.THROW: tip+="或离开红框，E 远投砸桥让追兵落水。"
			else: tip+="也可离开红框，让追兵随断桥落水。"
		if f.stage==3 and g.saw_selected:
			var sub=g.pair[1-f.edit]
			var form=_form(g,f.edit)
			tip="左键打嵌墙刀盘，"+g.MASKS[sub]+g.saw_counter.rules.tips[sub]+"。"
			if f.mains[f.edit]==g.WIND:
				tip+=["靠近按 E 聚风夺刃。","风盾能截住飞来的刀盘。","游龙碰盘，带至终点再折返。"][form]
			elif f.mains[f.edit]==g.THROW:
				tip+="回刃穿过刀盘能提前夺刃。" if form else "E 远投瞄准嵌墙刀盘。"
			elif f.mains[f.edit]==g.BAIT: tip+="假身拦飞盘可夺刃。"
			elif f.mains[f.edit]==g.FUSE: tip+="反斩投刃手可引爆引信。"
			else: tip+="留意斜向回程。"
			tip+="反斩守钟者破防。"
		if f.stage==3 and g.pendulum_selected: tip="悬灯锁定后，冲刺穿过金芯反击。远投、回刃、剑气或雷索也能截灯。"
		if f.stage==4: tip="联动强化    回响追加两次，余火传火，留身随行。"
		if f.stage==4 and not g.queen and g.TOMB in g.bell_itinerary():
			tip="双生回响    走位让双兽连线穿过守钟者，限时双杀破防。"
			if f.mains[f.edit]==g.WIND: tip="双生回响    E 聚风让双兽对准守钟者，趁连线变亮接连击倒。"
			elif f.mains[f.edit]==g.THROW: tip="双生回响    先击倒一只，E 远投拉回另一只，反扫首领破防。"
		elif f.stage==4 and not g.queen and g.gale_selected:
			tip="逆风回响    左键瞄青环反风。"
			if g.pair[f.edit]==g.FOX: tip="逆风回响    挥刀切风带。"
			if g.pair[f.edit]==g.STAG: tip="逆风回响    引雷打首领或带内雷柱。"
			tip+="首轮反风可打断，等第二轮可碎钟。"
		elif f.stage==4 and not g.queen and g.river_selected:
			tip="浮灯回响    避开两翼，从船后穿过。左键瞄船提前反射，或攒满三弹让守钟者易伤。"
		elif f.stage==4 and not g.queen and g.ROLLER in g.bell_itinerary():
			tip="回岩回响    躲开红道，撞墙后瞄准墙靶。按住左键或按 E，让滚石弹回金色岩心。"
		elif f.stage==4 and not g.queen and g.POWDER in g.bell_itinerary():
			tip="火药回响    躲两侧火星，点火后左键瞄桶反击。"
			if g.CROW in g.pair: tip+="霜鸦先冻，换面踢桶可碎冰。"
			elif f.mains[f.edit]==g.THROW: tip+="E 远投瞄桶也能踢回。"
			elif f.mains[f.edit]==g.WIND: tip+="靠近桶按 E 聚风踢回。"
			elif f.mains[f.edit]==g.FUSE: tip+="有引信可直接按 E。"
			else: tip+="来不及就离开红圈。"
		elif f.stage==4 and not g.queen and g.SAW in g.bell_itinerary():
			tip="旋刃回响    左键打嵌墙刀盘，反斩打断环弹并破防。"
			if f.mains[f.edit]==g.BAIT: tip+="假身也能拦飞盘夺刃。"
			elif f.mains[f.edit]==g.FUSE: tip+="反斩可引爆首领的引信。"
			else: tip+="漏接时躲进弹隙。"
		elif f.stage==4 and g.dock_selected and not g.queen:
			tip="沉钟回响    先转近钟减速，再转远钟破防。两面各转一钟可合奏。"
			if g.pair[f.edit]==g.FOX and g.imprint_form(g.FOX)==g.growth.WIDE:
				tip="沉钟回响    居中满月斩能转双钟。双钟响前记得冲刺穿环。"
		elif f.stage==4 and g.well_selected and not g.queen:
			tip="引星回响    离开红心，躲两侧弹。左键瞄青井或 E 齐射，三发命中后追击。"
		elif f.stage==4 and not g.queen and g.IMPRINT in g.bell_itinerary():
			tip="照影回响    守钟者停下后按住左键瞄准它，走出红影让"+g.MASKS[g.pair[1-f.edit]]+"反击，趁易伤追打。"
		elif f.stage==4 and not g.queen and g.stage.FORGE in g.bell_itinerary():
			var sub=g.pair[1-f.edit]
			tip="炉火回响    左键打铜闸，青道按 E。钟响时"+g.MASKS[sub]+"反击，追加"+g.post_shot.rules[sub].name+"。"
		elif f.stage==4 and g.quarry_selected and not g.queen:
			tip="矿场回响    侧移躲石，再进石后青带，让"+g.MASKS[g.pair[1-f.edit]]+"反击。聚风或远投可提前打断。"
		elif f.stage==4 and g.sail_selected and not g.queen:
			tip="潮帆回响    首发前进青带按 E 钉帆，连反两次让守钟者易伤。"
		elif f.stage==4 and g.lance_selected and not g.queen:
			tip="铁骑回响    破阵反伤守钟者，空格追击。红道锁定后上下躲。"
		g.label(tip,56,616,19,g.GOLD,true)
		g.label("剩余生命 %d / 8    ·    Q 切换首发，分别编辑两副面具的招式"%g.hp,56,652,18,g.WHITE,true)
		_growth(g,g.pair[f.edit],56,686)
	g.button(Rect2(780,608,158,73),"换路线  G","free_road",1)
	g.button(Rect2(955,608,274,73),g.free_road_name()+"   Enter","free_start",0,true)

func _growth(g,mask,x,y):
	var names=PackedStringArray()
	for id in g.growth.owned[mask]: names.append(g.growth.card(mask,id).name)
	var line=" · ".join(names) if not names.is_empty() else "尚未获得"
	g.label("普攻强化    "+line,x,y,16,g.PALE)

func _bar(g,x,y,width,progress,color):
	g.draw_rect(Rect2(x,y,width,4),Color("344767"))
	if progress>0: g.draw_rect(Rect2(x,y,width*minf(progress,1),4),color)

func _effect_hint(g,mask,link):
	match link:
		g.ECHO:
			for cast in g.delayed:
				if cast[1]==mask: return "回响  %.1f 秒后再出招"%(ceilf((cast[0]-g.elapsed)*10)/10)
		g.FIRE:
			if g.elements_tool.fire_owner==mask and g.elements_tool.fire_time>0:
				return "余火  %.1f 秒  ·  走位留火"%(ceilf(g.elements_tool.fire_time*10)/10)
		g.SHADE:
			for z in g.zones:
				if z.k=="shade" and z.armed and z.partner==mask:
					return "留身  %.1f 秒  ·  出圈夹击"%(ceilf(z.t*10)/10)
	return ""

func _hand(g,i,x):
	var f=g.free_build
	var mask=g.pair[i]
	var tint=g.HUES[mask]
	var active=g.hand==i
	var b=f.links[i]
	if active:
		g.draw_rect(Rect2(x,651,419,64),Color(tint,0.10))
		g.draw_rect(Rect2(x,651,419,64),tint,false,2)
	g.sprite(g.players[mask],Vector2(x+34,683),3,Color.WHITE if active else Color("abbccd"))
	g.label(g.MASKS[mask],x+69,677,20,tint,true)
	var status="当前" if active else ("Q 换面" if g.mask_cd<=0 else "Q %.1f"%g.mask_cd)
	g.label(status,x+69,701,16,g.WHITE if active else g.PALE,true)
	_loadout(g,i,x+133,678)
	var cd=g.card_cd if active else g.other_card_cd
	var state="就绪" if cd<=0 else "%.1f 秒"%(ceilf(cd*10)/10)
	if active and g.queued_card: state="预备"
	g.mid("E "+state,x+370,678,17,g.MINT if cd<=0 else g.PALE,true)
	var note=g.traits.hint(g) if active else "切换后按 E 施放"
	if not active and g.bond.enabled:
		note="再命中 %d 轮  ·  "%(int(g.bond.rules.interval)-g.bond.count)+g.bond.rules.reserve[mask].name+"援助"
	var cue=_effect_hint(g,mask,b)
	var bait=g.live_decoy()
	if bait!=null and bait.mask==mask:
		cue=("冲刺引爆" if g.dash_cd<=0 else "假身挡弹")+("   ·   "+cue if cue!="" else "")
	if mask==g.FOX and g.fox_links.armed:
		var seconds=ceilf(g.fox_links.left*10)/10
		cue="刀印 %.1f 秒  ·  "%seconds+("走位调线，下刀回斩" if active else "Q 切回赤狐，下刀回斩")
	if mask==g.WOLF and g.wolf_links.pending>0:
		cue="回燃  3 → 2 → 1   ·   进行中 ×%d"%g.wolf_links.pending
	g.label(cue if cue!="" else note,x+135,703,15,g.GOLD if cue!="" else g.PALE)
	if active and g.bond.enabled: _bar(g,x+68,707,72,g.traits.progress(g),tint)

func hud(g):
	# Slots stay fixed. E timers swap with the active hand in combat.gd.
	_hand(g,0,10)
	_hand(g,1,851)
	var mask=g.current()
	var form="普攻"
	for id in g.growth.owned[mask]:
		if id==g.growth.WIDE or id==g.growth.FOCUSED: form=g.growth.card(mask,id).name
	var primary=_partner(g,g.hand).name
	var links=attack_links(g,mask)
	var shape=links.form_for(g) if links!=null else -1
	var title=primary
	if shape>=0: title=links.rule(g.pair[1-g.hand],shape).name
	g.mid(form+" · "+title,518,674,17,g.HUES[mask],true)
	var w=g.wind_evo
	if g.blade.phase=="aim":
		g.mid("走位调线  %.1f 秒"%(ceilf(g.blade.left*10)/10),518,698,15,g.GOLD,true)
	elif g.blade.phase=="return" or g.blade.notice_until>g.elapsed:
		var cue="夺镜" if g.blade.claimed else "回刃"
		if g.blade.heated: cue+="附火"
		g.mid(cue+"  ·  命中 %d"%g.blade.hits,518,698,15,g.MINT,true)
	elif w.kind==w.SHIELD:
		g.mid("风盾 ×%d  ·  %.1f 秒"%[w.remaining,ceilf(w.left*10)/10],518,698,15,g.MINT,true)
	elif shape>=0:
		var count="回斩" if mask==g.FOX else "连招"
		if mask==g.WOLF: count="集火" if shape==g.growth.WIDE else "回燃"
		if mask==g.STAG: count="结阵" if shape==g.growth.WIDE else "折射"
		g.mid("首击 "+primary+"  ·  "+count+" ×%d"%links.counters,518,698,15,g.MINT,true)
	else:
		g.mid("Q 换面   E 施法",518,698,15,g.PALE)
	g.draw_rect(Rect2(602,658,2,49),g.BLUE)
	var dash="就绪" if g.dash_cd<=0 else "%.1f 秒"%(ceilf(g.dash_cd*10)/10)
	g.mid("空格  冲刺  "+dash,721,674,18,g.MINT if g.dash_cd<=0 else g.PALE,true)
	var note="共鸣  "+g.bond.combo(g).name if g.bond.enabled else "WASD  移动"
	if g.bond.enabled and g.bond.ready: note+="  ·  已蓄满"
	g.mid(note,721,698,16,g.GOLD if g.bond.ready else g.PALE,true)
	_bar(g,622,706,198,1-g.dash_cd/g.hunter.dash_cooldown,g.MINT)

func _summary_mask(g,i,x):
	var mask=g.pair[i]
	var lead=i==g.hand
	var role=g.traits.rules.primary[mask] if lead else g.bond.rules.reserve[mask]
	var move=_partner(g,i)
	g.box(Rect2(x,144,489,245),g.PANEL,g.HUES[mask] if lead else g.BLUE)
	g.sprite(g.players[mask],Vector2(x+56,205),5)
	g.label(g.MASKS[mask],x+116,192,24,g.HUES[mask],true)
	g.label(("主手 · " if lead else "后备 · ")+role.name,x+227,191,18,g.GOLD,true)
	g.label("E",x+117,231,18,g.PALE,true)
	_loadout(g,i,x+155,231)
	var links=attack_links(g,mask)
	var form=links.form_for(g) if links!=null else -1
	var y=263 if form>=0 else 273
	g.label(role.name,x+29,y,18,g.GOLD,true)
	g.label(role.tip,x+127,y,17,g.WHITE)
	y+=27 if form>=0 else 34
	g.label(move.name,x+29,y,18,g.HUES[mask],true)
	g.label(move.tip,x+127,y,17,g.WHITE)
	if form>=0:
		var link=links.rule(g.pair[1-i],form)
		g.label(link.name+" ×%d"%links.counters,x+29,317,16,g.MINT,true)
		g.label(link_trigger(g,mask,form,true)+" · "+link.tip,x+127,317,15,g.WHITE)
	g.draw_rect(Rect2(x+28,332 if form>=0 else 326,433,2),g.BLUE)
	_growth(g,mask,x+29,363)

func _summary(g,finished):
	var f=g.free_build
	var values=_values(f)
	g.box(Rect2(111,47,1058,626),Color("0b142b"),g.BLUE)
	g.label("第 %d 幕   %s"%[f.stage+1,g.free_road_name()],150,107,21,g.PALE,true)
	g.label("击杀  %d    ·    生存  %.1f 秒"%[g.kills,g.survived],865,107,18,g.GOLD,true)
	var heading="五幕通关" if g.win else "狩猎结束"
	g.mid(heading if finished else "战斗暂停",640,112,35,g.MINT if finished and g.win else g.WHITE,true)
	for i in 2: _summary_mask(g,i,142+i*507)
	for i in 4:
		var x=266+i*249
		g.mid(f.rules.stats[i].name+"  ·  %d 点"%f.stats[i],x,428,18,g.PALE)
		g.mid(_percent(values[i]),x,463,25,PALETTE[i],true)
		if i<3: g.draw_rect(Rect2(x+124,411,2,56),g.BLUE)
	g.draw_rect(Rect2(142,485,996,2),g.BLUE)
	var combo=g.bond.combo(g)
	var aid="搭档共鸣" if finished else "普攻再命中 %d 轮援助"%(int(g.bond.rules.interval)-g.bond.count)
	g.label(aid,178,526,18,g.WHITE,true)
	g.label("空格冲刺 · "+combo.name+("（已满）" if g.bond.ready and not finished else ""),444,526,18,g.GOLD if g.bond.ready else g.MINT,true)
	g.label(combo.tip,716,526,18,g.PALE)
	if not finished: g.mid("返回标题后可从本幕起点继续狩猎。",640,562,16,g.PALE)

func pause(g):
	g.buttons.clear()
	g.draw_rect(g.SCREEN,Color("030916af"))
	_summary(g,false)
	g.button(Rect2(204,585,390,59),"返回标题   T","free_leave")
	g.button(Rect2(620,585,456,59),"继续战斗   Esc","resume",0,true)

func result(g):
	g.buttons.clear()
	_summary(g,true)
	g.button(Rect2(204,578,390,59),"返回标题   Esc / T","free_leave")
	g.button(Rect2(620,578,456,59),"再开一局   R","free_retry",0,true)
