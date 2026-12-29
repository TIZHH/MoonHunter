extends RefCounted

func _card(g):
	var mask=g.offer[0]
	var card=g.growth.card(mask,g.offer[1])
	var accent=g.HUES[mask]
	var state="强化前"
	var hue=g.PALE
	var night=not g.free_build.ranks.is_empty()
	var id=g.offer[1]
	if g.enhanced:
		state="试用中" if g.current()==mask else "Q 切回"
		hue=g.MINT if g.current()==mask else g.GOLD
		if night and id in [5,11] and g.current()!=mask:
			state="后备中"
			hue=g.MINT
		elif night and id==11:
			state="Q 换面"
			hue=g.GOLD
	g.draw_rect(Rect2(20,6,86,27),Color(hue,0.14))
	g.mid(state,63,26,17,hue,true)
	g.label(g.MASKS[mask]+"  ·  "+card.name,121,28,22,accent,true)
	if night and not g.growth.is_shape(id):
		g.mid(card.type,364,27,17,g.MINT,true)
	# Keep the offered card visible on both sides of the comparison. Its
	# benefits apply only to the offered hunter in the enhanced loadout.
	var prefix="" if g.enhanced else "未启用  ·  "
	var tip=prefix+card.tip
	var size=17 if g.font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<383 else 15
	g.label(tip,21,55,size,g.WHITE if g.enhanced else g.PALE)

func _partner(g):
	var main=g.current()
	var sub=g.pair[1-g.hand]
	var rule=g.partner_attack.rule(main,sub) if g.free_build.ranks.is_empty() else g.free_build_art.night_weapon(g,main)
	g.label(g.MASKS[main]+"上场",436,26,18,g.HUES[main],true)
	g.label("+",526,26,18,g.PALE,true)
	g.label(g.MASKS[sub]+"后备",557,26,18,g.HUES[sub],true)
	g.label("普攻 · "+rule.name,668,26,18,g.GOLD,true)
	g.label(rule.tip,436,55,17,g.WHITE)

func _buttons(g):
	var toggle=Rect2(832,8,210,48)
	var leave=Rect2(1055,8,205,48)
	var comparing=g.click_area(toggle,"trial_toggle")
	var leaving=g.click_area(leave,"trial_leave")
	g.box(toggle,Color("234458") if comparing else Color("132e41"),g.WHITE if comparing else g.MINT)
	g.mid(("看强化前" if g.enhanced else "看强化后")+"   Tab",937,39,19,g.WHITE,true)
	g.box(leave,Color("2d3a5a") if leaving else g.PANEL,g.WHITE if leaving else g.BLUE)
	g.mid("返回选牌   V / Esc",1157,39,18,g.WHITE,true)

func _controls(g):
	# The field ends at y=615. Keep room for the hunter's feet and scarf
	# if the player hugs the lower edge of the firing range.
	var x=640
	if g.hero.y>566: x=960 if g.hero.x<640 else 320
	g.draw_rect(Rect2(x-309,616,618,30),Color("080e20e6"))
	g.mid("WASD 移动   左键瞄准   Q 换面   E 技能   空格冲刺   R 重置   Tab 对比   试打免费",x,637,16,g.PALE,true)

func _support(g,mask,id):
	var x=1100 if g.hero.x<890 or g.hero.y>250 else 180
	var rule=g.growth.card(mask,id)
	var reserve=g.current()!=mask
	var sub=g.pair[1-g.pair.find(mask)]
	var action=""
	if id==11:
		action="按 Q 换成"+g.MASKS[sub]+"，让"+g.MASKS[mask]+"后备"
		if reserve:
			match mask:
				g.CROW: action="距离超过 %d 再命中"%rule.distance
				g.FOX: action="冲刺后在 %d 内命中"%rule.distance
				_: action=g.MASKS[sub]+"普攻命中 %d 轮"%rule.rounds
	elif reserve:
		action="按 E 后普攻命中" if id==5 else "按 Q 切回"+g.MASKS[mask]
	elif id==5:
		match mask:
			g.CROW: action="按 E 后连续射击"
			g.FOX: action="按空格冲过靶群"
			g.WOLF: action="按 E 后朝远靶开枪"
			g.STAG: action="按 E 立塔，观察射击间隔"
	elif id in [6,10]:
		var lead=["原地射击","先冲刺","持续射击","先按 E 立塔"][mask]
		if id==10 and mask!=g.STAG: lead="瞄准靶群"
		var follow="普攻命中 %d 轮"%int(g.bond.rules.interval)
		if 5 in g.growth.owned[sub]: follow="普攻命中" if mask==g.STAG else "按 E 后普攻命中"
		action=lead+"，"+follow
	elif id==7:
		action=["移动蓄力，射中靶子","按 E 后冲刺穿过靶群","对着火的目标连续射击","E 放塔，移开后再按 E 放第二座"][mask]
	elif id==8:
		match mask:
			g.CROW: action="拉开至 %d 以外再射击"%rule.distance
			g.FOX: action="连续两刀斩中同一靶"
			g.WOLF: action="贴近到 %d 以内开枪"%rule.distance
			g.STAG: action="瞄准落单的靶子"
	elif id==9:
		action=["按 E 后射穿一列靶子","按 E 再攻击远靶","按 E 后射击密集靶群","在靶群附近按 E 立塔"][mask]
	g.draw_rect(Rect2(x-160,78,320,64),Color("080e20eb"))
	g.mid(action,x,102,17,g.GOLD,true)
	var hint=g.MASKS[mask]+"首轮直击  %d 靶"%g.opening_count()
	if g.burning_trial(): hint="起手右侧首靶已燃 · 穿过可传火"
	if id==5:
		var verb=g.bond.rules.night_reserve[mask].verb
		hint="首击追加"+verb if reserve else "按 Q 让"+g.MASKS[mask]+"帮你"+verb
	elif id in [6,10]: hint=g.MASKS[sub]+"出手时触发「"+rule.name+"」"
	elif id==11: hint="仅"+g.MASKS[mask]+"作为后备时生效"
	if not g.enhanced: hint="当前为强化前 · 按 Tab 试用"
	g.mid(hint,x,130,16,g.MINT if g.enhanced else g.PALE)

func _night_shape(g,mask,id):
	var x=1100 if g.hero.x<890 or g.hero.y>250 else 180
	var ui=g.free_build_art
	g.draw_rect(Rect2(x-160,78,320,116),Color("080e20eb"))
	var first="首轮直击  %d 靶"%g.opening_count()
	var side="强化后" if g.enhanced else "强化前"
	g.mid(side+"  ·  "+first,x,102,17,g.HUES[mask],true)
	g.mid("右侧首靶预先点燃    R 重置",x,129,16,g.FLAME,true)
	if not g.enhanced:
		g.mid("按 Tab 对照同一组靶子",x,165,17,g.PALE)
	elif g.current()!=mask:
		g.mid("按 Q 切回"+g.MASKS[mask]+"试用",x,165,17,g.GOLD,true)
	else:
		g.mid(ui.shape_move(g,mask,id),x,156,16,g.WHITE)
		g.mid(ui.shape_reaction(g,mask,id),x,181,16,g.MINT,true)

func _opening(g):
	var mask=g.offer[0]
	if not g.free_build.ranks.is_empty() and g.offer[1] in [12,13]:
		_night_shape(g,mask,g.offer[1])
		return
	if not g.free_build.ranks.is_empty() and g.offer[1]>g.growth.FOCUSED:
		_support(g,mask,g.offer[1])
		return
	var links=g.free_build_art.attack_links(g,mask)
	var form=links.form_for(g) if links!=null else -1
	if form in [12,13]: form=-1
	var preview=links!=null and form<0 and g.offer[1] in [g.growth.WIDE,g.growth.FOCUSED]
	var panel=form>=0 or preview
	if not panel and g.opening_hits.is_empty(): return
	# Keep measuring the opening mask after Q. The moving partner display
	# above and the live combo count below belong to the current hunter.
	var half=160 if panel else 116
	var x=1260-half if g.hero.x<890 or g.hero.y>250 else 20+half
	var height=108 if panel else 34
	if panel and mask in [g.FOX,g.WOLF,g.STAG]: height+=26
	if panel and g.burning_trial(): height+=26
	g.draw_rect(Rect2(x-half,78,half*2,height),Color("080e20eb"))
	var first="%s首轮普攻直击  %d 靶"%[g.MASKS[mask],g.opening_count()]
	if mask==g.WOLF and panel:
		if form==g.growth.FOCUSED:
			first="首弹贯穿  %d 靶"%g.opening_count()
		else:
			first="首轮直击 %d 靶   ·   同靶最多 %d 弹"%[g.opening_count(),g.opening_peak()]
	g.mid(first,x,102,17,g.HUES[mask],true)
	if not panel: return
	if preview: form=g.offer[1]
	var sub=g.pair[1-g.pair.find(mask)]
	var link=links.rule(sub,form)
	var trigger=g.free_build_art.link_trigger(g,mask,form)
	var state="首刀未留印" if mask==g.FOX else "首轮未触发"
	var hue=g.PALE
	if preview:
		state="原构筑无此连招"
	elif g.opening_linked():
		state="首刀已留印" if mask==g.FOX else "首轮已触发"
		if mask==g.STAG: state="首轮已结阵" if form==g.growth.WIDE else "首轮已折射"
		hue=g.MINT
	g.mid(g.MASKS[sub]+" · "+link.name+"    "+state,x,129,17,hue,true)
	g.mid(trigger,x,153,16,g.GOLD if not preview else g.PALE)
	g.mid(g.free_build_art.link_tip(g,link),x,176,16,g.WHITE if not preview else g.PALE)
	if g.burning_trial(): g.mid("右侧首靶已燃 · 穿过可传火",x,78+height-10,16,g.FLAME,true)
	if mask==g.STAG:
		var note="三边扫过沿途目标"
		if preview:
			note="按 Tab 试用强化，对比雷路"
		elif form==g.growth.FOCUSED:
			note="借柱或假身直击 %d 敌"%int(links.rules.relay_count)
			if links.counters>0:
				note+=(" · 最近借势 +%d 靶" if links.last_relay else " · 最近折射 +%d 靶")%links.last_hits
			else: note+="即可折射"
		elif links.counters>0:
			note="阵边命中 %d 靶"%links.last_hits
			if sub==g.FOX: note+=" · 累计截 %d 弹"%links.total_blocks
		g.mid(note,x,201,16,g.MINT if links.counters>0 else g.PALE,true)
	if mask==g.WOLF:
		var note="贴近目标，让散弹集中命中" if form==g.growth.WIDE else "回燃顺序    第 3 靶 → 第 2 靶 → 第 1 靶"
		if preview: note="按 Tab 试用强化，对比命中表现"
		g.mid(note,x,201,16,g.PALE if preview else g.MINT,true)
	if mask==g.FOX:
		var note="按 Tab 试用强化后练习回斩" if preview else "走位调线 · 赤狐下刀回斩"
		var color=g.PALE
		if links.counters>0:
			note="最近回斩  %d 靶   ·   累计 %d 次"%[links.last_hits,links.counters]
			color=g.MINT if links.last_hits>0 else g.GOLD
		elif links.armed: color=g.MINT
		elif links.charges>0: note="刀印已消失 · 尚未回斩"
		g.mid(note,x,201,16,color,true)

func hud(g):
	g.draw_rect(Rect2(0,0,1280,65),Color("080e20f7"))
	g.draw_rect(Rect2(0,63,1280,2),g.BLUE)
	g.draw_rect(Rect2(411,8,2,48),g.BLUE)
	_card(g)
	_partner(g)
	_buttons(g)
	_opening(g)
	_controls(g)
	g.draw_rect(Rect2(0,646,1280,74),Color("080e20ec"))
	g.free_build_art.hud(g)
