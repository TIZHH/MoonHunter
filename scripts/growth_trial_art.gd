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
	if g.showcase: state="试武器" if g.enhanced else "原武器"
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
	if g.showcase:
		var form=g.offer[1]
		var mask=g.offer[0]
		g.label("试打  ·  "+g.MASKS[mask],436,26,18,g.HUES[mask],true)
		g.label("首轮命中  %d 靶"%g.opening_count(),661,26,18,g.GOLD,true)
		var hint=g.free_build_art.shape_move(g,mask,form) if g.enhanced else "正在试原武器，按 Tab 再看强化后"
		g.label(hint,436,55,17,g.WHITE)
		return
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
	var back="返回准备" if g.showcase else "返回选牌"
	g.mid(back+"   V / Esc",1157,39,18,g.WHITE,true)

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

# Miniature firing diagrams double as the buttons' silhouettes at small scales.
func _symbol(g,p,mask,i,c):
	var white=g.WHITE
	var right=Vector2.RIGHT
	var up=Vector2.UP
	if mask==g.FOX:
		if i==1:
			g.draw_line(p-right*21,p+right*19,c,5)
			g.diamond(p+right*16,5,white)
		else:
			g.draw_arc(p,15,-1.4,4.8 if i==0 else 1.4,16,c,4)
			if i==2: g.draw_arc(p,15,PI-1.4,PI+1.4,10,white,3)
			if i==3: g.draw_arc(p-right*9,15,-1.4,1.4,10,white,3)
			g.diamond(p,4,white)
	elif mask==g.STAG:
		if i==3: g.draw_arc(p,16,0,TAU,16,c,3)
		for j in (3 if i==0 else 1):
			var a=p+right*(j-1)*13 if i==0 else p
			if i==1: a-=right*13
			g.draw_line(a+up*11+right*3,a-right*3,c,4)
			g.draw_line(a-right*3,a+right*3,white,4)
			g.draw_line(a+right*3,a-up*11-right*3,c,4)
		if i in [1,2]:
			var turn=p+up*9 if i==2 else p
			g.draw_line(p-right*7,turn,c,2)
			g.draw_line(turn,p+right*17,c,2)
			g.diamond(turn,4,white)
			g.diamond(p+right*17,4,white)
	elif mask==g.WOLF and i==2:
		for j in 8:
			var d=right.rotated(TAU*j/8)
			g.draw_line(p+d*8,p+d*(17 if j%2==0 else 13),c,3)
		g.diamond(p,6,white)
	elif i==0 or (mask==g.WOLF and i==3):
		for j in [-1,0,1]:
			var end=p+Vector2(14-abs(j)*4,13*j)
			g.draw_line(p-right*16,end,c,3)
			g.diamond(end,3,white)
		if mask==g.WOLF and i==0:
			for j in [-1,1]: g.diamond(p+Vector2(19,j*7),3,c)
	elif i==1:
		g.draw_line(p-right*19,p+right*19,c,3)
		for j in [-1,0,1]: g.draw_line(p+right*10*j-up*6,p+right*10*j+up*6,white,2)
	elif i==2:
		g.draw_line(p+Vector2(-17,-7),p+Vector2(10,-7),c,3)
		g.draw_arc(p+right*10,7,-PI/2,PI/2,8,c,3)
		g.draw_line(p+Vector2(10,7),p+Vector2(-17,7),g.GOLD,3)
		g.diamond(p+Vector2(-17,7),4,white)
	else:
		var a=p+Vector2(-16,7)
		for j in 3:
			var b=p+Vector2(-5+11*j,-8 if j!=1 else 6)
			g.draw_line(a,b,c,3)
			g.diamond(b,4,white)
			a=b

func _showcase(g):
	var mask=g.offer[0]
	var c=g.HUES[mask]
	g.draw_rect(Rect2(0,616,1280,104),Color("080e20f7"))
	g.draw_rect(Rect2(0,616,1280,2),g.BLUE)
	g.label("← →  换武器     Q  换面具     R  重置",42,643,17,g.WHITE,true)
	g.label("WASD 移动    左键瞄准    E 技能    空格冲刺",443,643,16,g.PALE)
	g.label("试打不带入正式战斗",1085,643,16,g.MINT)
	for i in g.growth.SHAPES.size():
		var id=g.growth.SHAPES[i]
		var area=Rect2(41+303*i,654,289,54)
		var chosen=g.offer[1]==id
		var hot=g.click_area(area,"trial_shape",id)
		g.box(area,g.PANEL.lerp(c,0.19 if chosen else 0.08 if hot else 0.0),g.WHITE if hot else c if chosen else g.BLUE)
		if chosen: g.draw_rect(Rect2(area.position,Vector2(5,54)),c)
		_symbol(g,area.position+Vector2(46,27),mask,i,c)
		g.label(g.growth.card(mask,id).name,area.position.x+94,689,22,g.WHITE if chosen else g.PALE,true)
		if chosen: g.diamond(area.end-Vector2(25,27),5,g.GOLD)

func _hammer(g):
	var h=g.night.hammer
	var guard=g.trainer
	var title="借锤破盾"
	var tip="等盾甲虫靠近。红圈亮起，按住 W 或 S 走出去。"
	var hue=g.GOLD
	if h.landed>=0:
		if h.caught:
			title="被锤子砸中了"
			tip="按 R 重试。放塔后也要马上出圈。" if h.shock_at>=0 else "按 R 重试。红圈一亮就按住 W 或 S 走出去。"
			hue=g.RED
		elif g.night.creatures.shell_source=="hammer_shell":
			title="借锤破盾 · 推开追兵" if h.scattered else "借锤破盾成功"
			hue=g.MINT
			var left=g.drill_beetle.shell_until-g.elapsed
			if h.shock_shell!=null:
				title="雷塔借锤 · 两段反击"
				hue=g.HUES[g.STAG]
			if h.shock_shell!=null and g.elapsed-h.shock_at<g.night.thunder.rules.hammer.flash:
				tip="紫电打回重甲，青电追击破盾的甲虫。"
			elif g.hammer_follow>=0:
				title=("雷塔借锤" if h.shock_shell!=null else "借锤破盾")+" · "+g.MASKS[g.hammer_follow]+"追击成功"
				tip="普攻击中了破盾的甲虫。按 R 再试，Tab 练包夹。"
				hue=g.MINT
			elif g.drill_beetle.hp<=0:
				tip="盾甲虫已倒下。按 R 再试，Tab 练包夹。"
			elif left>0:
				var action="靠近盾甲虫挥刀" if g.current()==g.FOX else "按住左键瞄准盾甲虫"
				tip="追击还剩 %.1f 秒 · "%(ceilf(left*10)/10)+action
			else:
				tip="错过了追击。按 R 重试，趁青色计时条还在时出手。"
		elif h.shock_at>=0:
			title="雷塔反击了重甲"
			tip="按 R 重试。把盾甲虫也引进红圈，就能接上跳电。"
			hue=g.HUES[g.STAG]
		elif h.scattered:
			title="躲开了，重锤推开了追兵"
			tip="按 R 重试。让盾甲虫留在红圈里才能破盾。"
			hue=g.MINT
		else:
			title="躲开了，这一锤没能破盾"
			tip="按 R 重试。先别动，等红圈亮起再走。"
	elif guard.hp<=0 or guard.pattern>0:
		tip="重甲没能砸下这一锤。按 R 重试。"
	elif guard.windup>0:
		var tower=h.tower(g,guard)!=null
		if g.in_slam(guard.slam):
			title="快走出红圈！    %.1f 秒"%(ceilf(guard.windup*10)/10)
			tip="按住 W 或 S 出圈，让雷塔反击。" if tower else "按住 W 或 S 侧移，不用冲刺。"
			if not tower and g.dash<=0 and g.night.thunder.hammer_site(g,guard)!=null:
				var distance=g.night_art._vertical_escape(g,g.hero-guard.slam)
				var speed=g.hunter.walk_speed*g.free_build.speed()
				if guard.windup>=distance/speed+g.night.thunder.rules.hammer.react:
					tip="按 E 放塔，马上按住 W 或 S 出圈。"
			hue=g.RED
		else:
			title="已在圈外"
			tip="留在圈外，等雷塔反击。" if tower else "金箭头标出追兵会被推向哪边。"
			if g.night_art.hammer_shell_ready:
				tip="留在圈外，等雷塔跳电。" if tower else "金色裂盾亮起了，留在圈外等落锤。"
			hue=g.MINT
	elif g.night.thunder._near_tower(g,g.hero,g.SLAM_RADIUS)!=null:
		title="雷塔借锤"
		tip="在塔旁等红圈，亮起后按住 W 或 S 出圈。"
		hue=g.HUES[g.STAG]
	elif g.current()==g.STAG and g.card_cd<=0:
		title="雷塔借锤"
		tip="先按 E 放塔。红圈亮起后按住 W 或 S 出圈。"
		hue=g.HUES[g.STAG]
	elif g.pair[1-g.hand]==g.STAG and g.mask_cd<=0 and g.other_card_cd<=0:
		tip="按 Q 换鸣鹿，按 E 放塔。红圈亮起再躲开。"
	g.label(title,30,28,21,hue,true)
	g.label(tip,30,53,17,g.WHITE)

func _drill(g):
	var mask=g.current()
	var sub=g.pair[1-g.hand]
	var fx=g.night.reactions
	var title="换面练习    ·    "+g.MASKS[mask]+"上场"
	var tip=g.night.rules.weapons[mask].tip+"。按 Q 换"+g.MASKS[sub]+"，原来的靶子会留下。"
	var color=g.PALE
	if g.CROW in g.pair and g.WOLF in g.pair:
		if g.elapsed-fx.last_shatter<fx.rules.shatter.notice:
			title="碎冰成功    ·    波及 %d 只靶"%fx.splash_count
			tip="首轮命中减速目标，碎冰向外炸开。按 R 可再次练习。"
			color=g.GOLD
		elif mask==g.CROW:
			if g.swap_cue:
				tip="现在按 Q 换烬狼，第一枪打中冰蓝标记的目标就能炸开碎冰。"
				color=g.MINT
			else:
				tip="靠近一群靶子，用霜鸦的箭或 E 减速，等冰蓝标记亮起。"
		elif g.swap_cue:
			tip="让第一枪打中金色标记的目标，看看周围哪几只靶被击退。"
			color=g.GOLD
		elif g.mask_cd>0:
			tip="只有换上烬狼的第一枪能碎冰。按 R 重练，或等 Q 冷却后换回霜鸦。"
		else:
			tip="按 Q 换霜鸦，靠近靶群用箭或 E 减速，再换烬狼打第一枪。"
	g.label(title,30,28,21,g.HUES[mask],true)
	var size=17 if g.font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=490 else 15
	g.label(tip,30,53,size,color)

func _crossfire(g):
	var shot=g.night.crossfire
	var hammer=g.night.hammer
	var guard=g.trainer
	var title="借锤断箭"
	var tip="先站在原地。等红圈亮起，再按住 W 或 S 走出去。"
	var hue=g.GOLD
	if hammer.landed>=0:
		if hammer.caught:
			title="断了箭，你也被砸中了" if shot.last_return>=0 else "被重锤砸中了"
			tip="按 R 重练。看到红圈就侧移，别等重锤落地。"
			hue=g.RED
		elif shot.last_return>=0:
			title="断箭成功 · 灯灵也停手了" if shot.stopped_heal else "断箭成功 · 反击射手"
			tip="按 R 再试一次，或按 Tab 练破甲。"
			hue=g.MINT
		else:
			title="躲开了，重锤没能断箭"
			tip="按 R 重练。让红圈压住箭线，看到金箭头再走。"
	elif guard.windup>0:
		var linked=shot.crossing(g,shot.archer)!=null
		if g.in_slam(guard.slam):
			title="快走出红圈！    %.1f 秒"%(ceilf(guard.windup*10)/10)
			tip="按住 W 或 S。金箭头指向射手，落锤就能反击。" if linked else "按住 W 或 S，避开红圈和箭线。"
			hue=g.RED
		else:
			title="红圈压住箭线了" if linked else "红圈没有压住箭线"
			tip="留在圈外，等重锤反击射手。" if linked else "留在圈外，小心箭。按 R 重试。"
			hue=g.MINT if linked else g.GOLD
	elif guard.hp<=0 or guard.pattern>0 or not g.drill_archer.has("volley_guard"):
		title="这次没能借锤断箭"
		tip="按 R 重试。先别攻击，等重甲和射手出手。"
	elif guard.cd<=0:
		title="离重甲太远了"
		tip="按 R 回到原地。先等射手瞄准，红圈出现后再走。"
	elif shot.archer!=null:
		title="射手已瞄准 · 再等红圈"
		tip="让重锤落在箭线上，红圈亮起后再按住 W 或 S。"
	g.label(title,30,28,21,hue,true)
	g.label(tip,30,53,17,g.WHITE)

func _clash(g):
	var c=g.night.clash
	var title="引冲破甲"
	var tip="让金线对准重甲，看到红线再按住 W 或 S 侧移。"
	var hue=g.GOLD
	match c.phase:
		"track":
			if c.aligned:
				title="引冲破甲 · 已对准重甲"
				tip="先别动。红线出现就按住 W 或 S，让冲锋怪撞上重甲。"
			else:
				title="冲锋方向偏了"
				tip="回到两敌之间，让金线穿过重甲。"
		"lock","rush":
			if c.caught:
				title="被冲锋撞中了"
				tip="按 R 重试。红线一出现就侧移。"
				hue=g.RED
			elif c.in_path(g):
				title="快走出红线！"
				tip="按住 W 或 S，走出红线就停。"
				hue=g.RED
			else:
				title="已在红线外"
				tip="等它撞上重甲，再回身反击。" if c.aligned else "方向偏了，先避开冲锋。"
				hue=g.MINT if c.aligned else g.GOLD
		"break":
			title="破甲了，你也被撞中了" if c.caught else "破甲成功"
			hue=g.RED if c.caught else g.MINT
			if c.left>0 and not g.enemies.is_empty():
				title+="    易伤 %.1f 秒"%(ceilf(c.left*10)/10)
				tip="趁两敌停手，靠近用普攻或 E 反击。"
			else:
				tip="按 R 重试，红线一出现就侧移。" if c.caught else "按 R 再试一次，或按 Tab 练换面。"
		"miss":
			if c.miss_reason in ["kill","interrupt"]:
				title="提前击杀了敌人" if c.miss_reason=="kill" else "冲锋被打断了"
				tip="按 R 重练。先别攻击，等冲锋怪撞上重甲。"
			else:
				title="被冲锋撞中了" if c.caught else "冲锋没撞上重甲"
				tip="按 R 重练。先对准重甲，等红线出现再走。"
				if c.caught: hue=g.RED
	g.label(title,30,28,21,hue,true)
	g.label(tip,30,53,17,g.WHITE)

func _pincer(g):
	var r=g.range_rules.pincer_drill
	var exit=Rect2(g.FIELD.position.x,g.CENTER.y-r.exit_half_height,r.exit_x-g.FIELD.position.x,r.exit_half_height*2)
	var hue=g.MINT if g.pincer_ready() else g.BLUE
	g.draw_rect(exit,Color(hue,0.08))
	g.draw_rect(exit,Color(hue,0.75),false,2)
	for y in [exit.position.y,exit.end.y]:
		for dx in [-18,0,18]:
			g.night.forms.chevron(g,Vector2(exit.get_center().x+dx,y),Vector2.LEFT,6,hue)
	g.mid("出口" if g.pincer_ready() else "等第二队",exit.get_center().x,exit.position.y-14,18,g.MINT if g.pincer_ready() else g.PALE,true)
	var title="第五分钟 · 包夹    无伤走进左侧青框"
	var tip="两面都有聚风 · 看到青色箭头按 E，换面后再按 E。" if g.guide else "两面都有聚风 · 敌人靠近时按 E，换面后再按 E。"
	var color=g.GOLD
	if g.pincer_result<0:
		title="被追兵碰到了"
		tip="第二队出现后就按住 A 向左走。按 R 重试。"
		color=g.RED
		g.draw_arc(g.hero,31,0,TAU,24,color,3)
	elif g.pincer_result>0:
		title="无伤清场" if g.enemies.is_empty() else "无伤撤离"
		if g.night.reactions.splash_count>0: title+="    碎冰波及 %d 敌"%g.night.reactions.splash_count
		tip="按 R 再试一次，或按 Tab 练断箭。"
		color=g.MINT
	else:
		var cue=g.night_art.pincer_tip(g)
		if not cue.is_empty(): tip=cue
		elif g.pincer_ready(): tip="按住 A 向左走，不用冲刺也能脱身。"
	g.label(title,30,28,21,color,true)
	g.label(tip,30,53,17,g.WHITE)

func _king(g):
	var k=g.night.king
	g.label("首领练习",30,26,18,g.PALE,true)
	for i in int(k.rules.hearts):
		g.sprite(g.emblems[3],Vector2(40+i*30,45),3,g.RED if g.hp>i else Color("394362"))
	g.draw_rect(Rect2(191,11,2,43),g.BLUE)
	g.sprite(g.night_art.stamps[3],Vector2(229,20),3)
	g.label("月角王",253,28,22,g.WHITE,true)
	g.king_art.cue(g,k,560)
	var hp=ceili(maxf(0,k.foe.hp))
	g.mid("%d / %d"%[hp,k.foe.maxhp],808,27,18,g.PALE,true)
	g.king_art.health(g,k,Rect2(217,38,644,12))
	g.button(Rect2(896,9,142,46),"重试   R","trial_reset")
	g.button(Rect2(1051,9,209,46),"返回准备   V / Esc","trial_leave")
	g.draw_rect(Rect2(0,616,1280,104),Color("080e20f7"))
	g.free_build_art.hud(g)
	if k.finished():
		var won=k.phase=="won"
		var edge=g.GOLD if won else g.RED
		g.draw_rect(Rect2(0,65,1280,655),Color("050b208c"))
		g.box(Rect2(405,253,470,186),g.PANEL,edge)
		g.mid("击败月角王" if won else "挑战失败",640,314,34,edge,true)
		g.mid("用时  %s     ·     截停飞扑  %d 次"%[g.night_art._clock(g.elapsed),g.glade.traps],640,359,20,g.WHITE)
		g.mid("R 再战     Esc 返回准备",640,406,18,g.PALE,true)
	else:
		g.mid("WASD 移动     左键瞄准     Q 换面     E 技能     空格冲刺",640,637,16,g.PALE,true)

func _duet_foe(g,id,x,scored):
	var active=g.duet.phase==id
	var hue=g.MINT if scored else (g.GOLD if active else g.PALE)
	var icon=Vector2(x,32)
	g.creature_art.draw(g,id,icon,2,g.WHITE if active or scored else g.PALE,false,0)
	g.label(g.night.creatures.by_id[id].name,x+26,40,20,hue,true)
	if active: g.draw_rect(Rect2(x-17,58,116,4),hue)
	if scored: g.diamond(icon+Vector2(100,0),6,g.MINT)

func _duet_cue(g):
	var d=g.duet
	var cue="等红扇亮起，再侧移"
	var hue=g.WHITE
	if d.phase=="mantis" and d.foe!=null and d.foe.windup>0:
		var c=g.night.creatures
		var inside=c.sweep.contains(d.foe,g.hero,c.by_id.mantis)
		cue="快走出红扇" if inside else "等横扫推开追兵"
		hue=g.RED if inside else g.MINT
	elif d.phase=="break":
		cue="诱镰开路成功" if d.swept else "先拉开距离，再守环心"
		if g.night.creatures.sweep.trap.caught_at>=0: cue="横扫入草成功"
		hue=g.MINT if d.swept else g.GOLD
	elif d.phase=="oracle":
		var chime=g.night.creatures.chime
		var e=chime.caster
		cue="留在环心直到铃响"
		if d.answered:
			cue="守住环心成功"
			hue=g.MINT
		elif d.foe!=null and (d.foe.hp<=0 or d.foe.practice_cast):
			cue="已击败咒铃师" if d.foe.hp<=0 else "铃声已过"
		elif e!=null:
			var r=g.night.creatures.by_id.oracle
			var dist=g.hero.distance_to(e.lock)
			if dist>=r.inner and dist<=r.radius:
				cue="快离开红环"
				hue=g.RED
			elif chime.tower(g,e)!=null:
				cue="雷塔守环 · 避开红色"
				hue=g.MINT
			elif dist>r.radius:
				cue="环外安全"
				hue=g.MINT
	g.mid(cue,686,41,22,hue,true)

func _bestiary_frame(g,title,hearts):
	g.label(title,24,26,19,g.WHITE,true)
	for i in int(hearts):
		g.sprite(g.emblems[3],Vector2(37+i*31,45),3,g.RED if g.hp>i else Color("394362"))
	g.draw_rect(Rect2(130,11,2,43),g.BLUE)
	g.button(Rect2(896,9,142,46),"重试   R","trial_reset")
	g.button(Rect2(1051,9,209,46),"返回图鉴   Esc","trial_leave")
	g.draw_rect(Rect2(0,616,1280,104),Color("080e20f7"))
	g.free_build_art.hud(g)

func _duet(g):
	var d=g.duet
	var score=int(d.swept)+int(d.answered)
	_bestiary_frame(g,"镰铃连战",d.rules.hearts)
	_duet_foe(g,"mantis",168,d.swept)
	g.night.forms.chevron(g,Vector2(298,32),Vector2.RIGHT,7,g.BLUE)
	_duet_foe(g,"oracle",331,d.answered)
	g.draw_rect(Rect2(455,11,2,43),g.BLUE)
	g.mid("反击",508,25,16,g.PALE,true)
	g.mid("%d / 2"%score,508,51,21,g.MINT if score>0 else g.WHITE,true)
	if not g.practice_finished():
		_duet_cue(g)
		g.mid("WASD 移动     左键瞄准     Q 换面     E 技能     空格冲刺",640,637,16,g.PALE,true)
		return
	var won=d.phase=="win"
	var edge=g.GOLD if won else g.RED
	g.draw_rect(Rect2(0,65,1280,551),Color("050b208c"))
	g.box(Rect2(400,226,480,226),g.PANEL,edge)
	g.mid("连战通过" if won else "挑战失败",640,278,32,edge,true)
	g.mid("反击  %d / 2"%score,640,316,21,g.WHITE,true)
	for i in 2:
		var scored=d.swept if i==0 else d.answered
		var name="诱镰开路" if i==0 else "守住环心"
		var x=538+i*204
		var hue=g.MINT if scored else g.PALE
		g.diamond(Vector2(x-82,356),6,hue if scored else g.BLUE)
		g.mid(name+("  成功" if scored else "  未触发"),x+9,363,18,hue,true)
	g.mid("R 再战     Esc 返回图鉴",640,422,18,g.PALE,true)

func _reaver_cue(g,d):
	var reaver=g.night.creatures.reaver
	var b=reaver.blade
	var cue="等青箭亮起，再侧移"
	var hue=g.WHITE
	if d.phase=="break" or d.settling():
		cue="准备迎战第二轮" if d.phase=="break" else "第二轮结束"
		hue=g.GOLD
		if not d.reply.is_empty():
			cue=d.reply+(" · 准备第二轮" if d.phase=="break" else "")
			hue=g.MINT
	elif reaver.active():
		if b.spent:
			cue="飞刃已变灰 · 小心追兵"
		elif g.current()==g.FOX and g.card_cd<=0:
			cue="躲开红线 · 金圈亮时按 E 弹反"
			hue=g.GOLD
		elif b.stage=="out":
			cue="先躲开，再看回程红线"
			hue=g.GOLD
		else:
			var point=Geometry2D.get_closest_point_to_segment(g.hero,b.p,b.home)
			var danger=point.distance_to(g.hero)<=g.night.creatures.by_id.reaver.radius
			cue="快走出回程红线" if danger else "留在红线外 · 让飞刃打追兵"
			if not danger and b.cuts>0: cue="借刃开路 × %d · 留在红线外"%b.cuts
			hue=g.RED if danger else g.MINT
	elif d.foe!=null and d.foe.windup>0:
		cue="朝青箭方向侧移 · 引追兵入线"
		hue=g.MINT
	g.mid(cue,669,41,22,hue,true)

func _reaver(g):
	var d=g.reaver_room
	_bestiary_frame(g,"回刃对练",d.rules.hearts)
	g.creature_art.draw(g,"reaver",Vector2(169,32),2,g.WHITE,false,0)
	g.label("第 %d / 2 轮"%d.round_no,200,40,20,g.GOLD,true)
	g.mid("借刃",334,25,16,g.PALE,true)
	g.mid(str(d.cuts),334,51,21,g.MINT if d.cuts>0 else g.WHITE,true)
	g.mid("弹反",404,25,16,g.PALE,true)
	g.mid(str(d.parries),404,51,21,g.GOLD if d.parries>0 else g.WHITE,true)
	g.draw_rect(Rect2(450,11,2,43),g.BLUE)
	if not d.finished():
		_reaver_cue(g,d)
		var tip="青色双刃标出可能被击中的追兵"
		if g.pair[1-g.hand]==g.FOX: tip="换赤狐 · 金圈亮时按 E 弹反"
		g.mid("WASD 移动     Q 换面     E 技能     空格冲刺        "+tip,640,637,16,g.PALE,true)
		return
	var won=d.phase=="win"
	var edge=g.GOLD if won else g.RED
	g.draw_rect(Rect2(0,65,1280,551),Color("050b208c"))
	g.box(Rect2(400,244,480,190),g.PANEL,edge)
	g.mid("两轮通过" if won else "挑战失败",640,302,32,edge,true)
	var score="借刃击中 %d 人  ·  弹反 %d 次"%[d.cuts,d.parries]
	if d.blocks>0: score+="  ·  截弹 %d 次"%d.blocks
	g.mid(score,640,350,21,g.WHITE,true)
	g.mid("R 再战     Esc 返回图鉴",640,400,18,g.PALE,true)

func _web_steps(g,d):
	var first=d.phase=="first"
	var spider=g.night.snare.spider
	# The first move sets the landing. Wait for the second lock before
	# showing the retreat, otherwise following the path moves the web too.
	if first:
		if spider!=null or g.glade.patches[0].distance_to(g.hero)<=g.glade.patch_radius(g,0): return
	elif d.phase!="second" or spider==null or d.retreat_ready(g): return
	var goal=g.glade.patches[0] if first else spider.lock+Vector2.RIGHT*d.rules.retreat
	var axis=g.hero.direction_to(goal)
	var gap=g.hero.distance_to(goal)
	var pulse=0 if g.subtle else roundi(3*sin(g.elapsed*9))
	# Keep the centre of the warning clear and stop the trail before the hunter.
	for i in 3:
		var distance=22+i*24-pulse
		if distance+42>=gap: break
		g.night.forms.chevron(g,(goal-axis*distance).round(),axis,7,g.MINT)
	g.diamond(goal,14,g.INK)
	g.diamond(goal,11,g.MINT)
	g.diamond(goal,7,g.INK)
	g.diamond(goal,4,g.WHITE)

func _two_part_drill(g):
	var d=g.book_room
	var web=g.web_drill
	_bestiary_frame(g,"引蛛反猎" if web else "引箭连战",d.rules.hearts)
	var won=d.phase=="win"
	var waiting=d.phase=="break" or d.settling()
	var missed=web and d.settling() and not d.success
	for i in 2:
		var x=166+i*126
		var active=d.round_no==i+1
		var hue=g.PALE
		if active:
			hue=g.MINT if waiting or won else (g.RED if d.finished() else g.GOLD)
			if missed: hue=g.RED
			g.draw_rect(Rect2(x-18,58,108,4),hue)
		elif d.round_no>i+1: hue=g.MINT
		var icon=Vector2(x,32)
		if web:
			if i==0: g.sprite(g.glade_art._tex("grass"),icon,2)
			else: g.creature_art.draw(g,"spider",icon,2,g.WHITE,false,0)
			g.label("引蛛" if i==0 else "拦追",x+24,40,20,hue,true)
		else:
			if i==0: g.creature_art.draw(g,"lantern",icon,2,g.WHITE,false,0)
			else: g.sprite(g.glade_art._tex("lit"),icon,2)
			g.label("第一箭" if i==0 else "第二箭",x+24,40,20,hue,true)
	g.night.forms.chevron(g,Vector2(270,32),Vector2.RIGHT,6,g.BLUE)
	g.draw_rect(Rect2(394,11,2,43),g.BLUE)
	if not d.finished():
		if web and not waiting: _web_steps(g,d)
		var cue=d.reply if waiting and not d.reply.is_empty() else d.hint
		if web and not waiting: cue=d.prompt(g,g.night_art.web_contact)
		var size=22 if g.heavy.get_string_size(cue,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=466 else 18
		g.mid(cue,644,41,size,g.RED if missed else (g.MINT if waiting else g.GOLD),true)
		g.mid("WASD 移动     Q 换面     E 技能     空格冲刺     按住左键射击",640,637,16,g.PALE,true)
		return
	var edge=g.GOLD if won else g.RED
	g.draw_rect(Rect2(0,65,1280,551),Color("050b208c"))
	g.box(Rect2(370,226,540,226),g.PANEL,edge)
	g.mid("连战通过" if won else "挑战失败",640,281,32,edge,true)
	var two=not d.first_reply.is_empty()
	var first="第一扑" if web else "第一箭"
	var second="第二扑" if web else "第二箭"
	if two: g.mid(first+"  ·  "+d.first_reply,640,328,20,g.MINT,true)
	var result=d.reply if not d.reply.is_empty() else d.hint
	g.mid((second if two else first)+"  ·  "+result,640,368 if two else 348,20,g.MINT if won else g.WHITE,true)
	g.mid("R 再战     Esc 返回图鉴",640,422,18,g.PALE,true)

func _practice_controls(g):
	var sub=g.pair[1-g.hand]
	var next="躲锤"
	if g.hammer_drill: next="包夹"
	elif g.pincer_drill: next="断箭"
	elif g.crossfire_drill: next="破甲"
	elif g.clash_drill: next="换面"
	g.button(Rect2(533,9,155,46),"练"+next+"  Tab","trial_lesson")
	var wait="%.1f 秒"%(ceilf(g.mask_cd*10)/10) if g.mask_cd>0 else "Q"
	if g.pincer_result!=0:
		g.mid("击杀   %d"%g.kills,792,39,19,g.WHITE,true)
	else:
		g.button(Rect2(702,9,181,46),"换"+g.MASKS[sub]+"   "+wait,"trial_swap")
	g.button(Rect2(896,9,142,46),"重置   R","trial_reset")
	g.button(Rect2(1051,9,209,46),"返回准备   V / Esc","trial_leave")
	g.draw_rect(Rect2(0,616,1280,104),Color("080e20f7"))
	if g.pincer_result!=0:
		g.mid("R 重练     Tab 练断箭     Esc 返回准备",640,637,16,g.PALE,true)
	elif (g.hammer_drill or g.crossfire_drill) and g.trainer.hp>0 and g.trainer.pattern==0:
		g.mid("WASD 移动     空格冲刺     本次练习在落锤后自动开火，按住左键可提前射击",640,637,16,g.PALE,true)
	elif g.clash_drill and g.night.clash.active():
		g.mid("WASD 移动     空格冲刺     本次练习在冲锋后自动开火，按住左键可提前射击",640,637,16,g.PALE,true)
	else:
		g.mid("WASD 移动     左键瞄准     Q 换面     E 技能     空格冲刺     练习不影响正式开局",640,637,16,g.PALE,true)
	g.free_build_art.hud(g)

func hud(g):
	g.draw_rect(Rect2(0,0,1280,65),Color("080e20f7"))
	g.draw_rect(Rect2(0,63,1280,2),g.BLUE)
	if g.duet_drill:
		_duet(g)
		return
	if g.reaver_drill:
		_reaver(g)
		return
	if g.arrow_drill or g.web_drill:
		_two_part_drill(g)
		return
	if g.king_drill:
		_king(g)
		return
	if g.lesson!=g.Lesson.NONE:
		if g.hammer_drill: _hammer(g)
		elif g.pincer_drill: _pincer(g)
		elif g.crossfire_drill: _crossfire(g)
		elif g.clash_drill: _clash(g)
		else: _drill(g)
		_practice_controls(g)
		return
	g.draw_rect(Rect2(411,8,2,48),g.BLUE)
	_card(g)
	_partner(g)
	_buttons(g)
	if g.showcase:
		_showcase(g)
		return
	_opening(g)
	_controls(g)
	g.draw_rect(Rect2(0,646,1280,74),Color("080e20ec"))
	g.free_build_art.hud(g)
