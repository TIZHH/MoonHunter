extends RefCounted

const PALETTE=[
	Color("ff8091"),Color("ffc775"),Color("78efcf"),Color("99c7ff"),
	Color("ffaca2"),Color("f2dc82"),Color("7bdeff"),Color("ceafff"),
	Color("ffcb9c"),Color("a0ebff")
]
const WINDS=["聚风","风盾","游龙"]
const BLADES=["远投","回刃"]

func _form(g,i):
	var f=g.free_build
	if f.tier(i)>=3:
		if f.mains[i]==g.THROW: return int(f.returns[i])
		if f.mains[i]==g.WIND: return int(f.wind[i])
	return 0

func _main_name(g,i):
	var form=_form(g,i)
	var id=g.free_build.mains[i]
	if id<0 and not g.free_build.ranks.is_empty(): return g.night.rules.weapons[g.pair[i]].skill
	if id<0: return g.Book.technique(g.pair[i],-1).name
	if form: return BLADES[form] if id==g.THROW else WINDS[form]
	if not g.free_build.ranks.is_empty():
		return g.CARDS[id]+g.night.skill_name(g,g.pair[i],id)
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

# The practice range inherits the two skill ranks, but does not run the night clock.
func link_tip(g,link):
	return link.tip if g.free_build.ranks.is_empty() else link.get("night_tip",link.tip)

func night_weapon(g,mask):
	var form=g.growth.shape_id(mask)
	return g.growth.card(mask,form) if form>=0 else g.night.rules.weapons[mask]

# Only the original two forms use a dedicated partner combo. Other forms
# get a positioning cue and a reminder of their elemental interaction.
func shape_move(g,mask,id):
	if id==g.growth.WIDE:
		return ["让三支箭分别射向左、中、右三路", "站到两敌之间，一刀扫到前后", "贴近目标，让更多散弹打中它", "瞄准三只相邻的敌人，连成雷阵"][mask]
	if id==g.growth.FOCUSED:
		return ["把追兵引成一列，一箭穿到底", "拉开一点距离，用刀尖刺中目标", "瞄准一列敌人，点燃后排", "瞄准一列敌人，让落雷穿过整排"][mask]
	match mask:
		g.CROW: return "对准一列敌人，让回箭再穿一次" if id==12 else "先射前排，箭会转向附近两敌"
		g.FOX: return "站到两敌之间，朝任一侧挥刀" if id==12 else "出刀后移开，原位再斩"
		g.WOLF: return "瞄准密集敌群的前排" if id==12 else "靠近敌群，让三支焰矛穿入后排"
		g.STAG: return "先点燃前排，再让雷跳向旁敌" if id==12 else "把敌人引回落雷处"
	return ""

func shape_reaction(g,mask,id):
	if mask==g.CROW or (mask==g.WOLF and id==13):
		return "弹道穿过燃敌，点燃下一敌"
	if mask==g.STAG:
		return "跳电经过燃敌，点燃下一敌" if id==12 else "落雷暴击，向附近补跳一次"
	return "普攻暴击燃敌，引发爆炸"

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
	return (link and id>=0 and g.free_build.tier()>=4) or (not link and g.free_build.tier()>=3 and id>=0 and id not in [g.WIND,g.THROW])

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
			return "朝瞄准方向移动，沿途卷怪 %d 次"%int(g.wind_evo.rules.dragon.pulses)
		if id==g.ECHO: return "游龙抵达终点时再放一次面具技"
		if id==g.FIRE: return "游龙沿路点火，走位和普攻也附火"
	return f.tip(id)

func _bonus(f,i):
	return "+%d%%"%roundi(f.stats[i]*f.stat(i).step*100)

func night_stats(g):
	var f=g.free_build
	var columns=ceili(f.rules.night_stats.size()*0.5)
	var stride=1006.0/columns
	for i in f.rules.night_stats.size():
		var x=137+stride*(i%columns+0.5)
		var text=f.stat(i).name+"    "+_bonus(f,i)
		g.mid(text,x,440 if i<columns else 474,18,PALETTE[i],true)

# Secondary controls share one quiet treatment. Enter stays the only red action.
func _button(g,r,text,action,value=0,enabled=true):
	var hot=enabled and g.click_area(r,action,value)
	g.draw_rect(r,Color("2c4568") if hot else Color("152542" if enabled else "101a2c"))
	g.draw_rect(r,g.WHITE if hot else (g.BLUE if enabled else Color("253452")),false,2)
	var center=r.get_center()
	g.mid(text,center.x,center.y+7,18,g.WHITE if enabled else g.BLUE,true)

func _loadout(g,i):
	var link=g.free_build.links[i]
	var text=_main_name(g,i)
	if link>=0: text+=" + "+g.CARDS[link]
	return text

func _wave(g):
	var f=g.free_build
	return "%d 周目    ·    第 %d / %d 波"%[f.cycle+1,f.round_index()+1,f.rules.rounds]

func _stats(g):
	var f=g.free_build
	var left=f.remaining()
	g.label("属性",817,168,25,g.WHITE,true)
	g.label("余 %d 点"%left,892,167,20,g.GOLD if left else g.PALE,true)
	_button(g,Rect2(1082,136,125,44),"退点   R","free_refund",0,left<f.budget())
	for i in 4:
		var rule=f.rules.stats[i]
		var y=230+i*86
		var amount=int(f.stats[i])
		g.label(str(i+1),817,y+7,17,g.PALE)
		g.label(rule.name,851,y+7,20,g.WHITE,true)
		var bonus=_bonus(f,i) if amount else "每点 +%d%%"%roundi(rule.step*100)
		g.mid(bonus,1000,y+7,21 if amount else 16,PALETTE[i],true)
		_button(g,Rect2(1067,y-22,44,44),"−","free_stat",-i-1,amount>0)
		g.mid(str(amount),1137,y+7,19,g.WHITE,true)
		_button(g,Rect2(1163,y-22,44,44),"+","free_stat",i+1,left>0)
		if i<3: g.draw_rect(Rect2(818,y+42,389,1),Color("283955"))
	g.label("E 冷却  %.2f 秒"%g.cooldown(),851,527,16,g.PALE)
	g.label("1–4 加点    ·    右键 ± 整项加减",817,567,16,g.PALE)

func _portrait(g,i,x):
	var f=g.free_build
	var mask=g.pair[i]
	var selected=f.edit==i
	var hue=g.HUES[mask]
	var panel=Rect2(x,208,331,151)
	var hot=not selected and g.click_area(panel,"free_edit",i)
	g.draw_rect(panel,Color("0d1933"))
	g.draw_rect(panel,Color(hue,0.095 if selected else 0.025))
	g.draw_rect(panel,g.WHITE if hot else (hue if selected else Color("344564")),false,2)
	if selected: g.draw_rect(Rect2(x,208,6,151),hue)
	var at=Vector2(x+70,284)
	g.draw_circle(at,48,Color(hue,0.08))
	for side in [-1,1]:
		var angle=PI/2*side
		g.draw_arc(at,48,angle-0.73,angle+0.73,20,Color(hue,0.46),2)
	g.sprite(g.players[mask],at,5)
	g.label(g.MASKS[mask],x+140,269,29,hue,true)
	g.label("首发" if selected else "后备",x+245,267,17,g.GOLD if selected else g.PALE,true)
	g.label("E   "+_loadout(g,i),x+140,311,18,g.WHITE,true)

func _row(g,y,kind,title,tip,hue):
	g.label(kind,76,y,18,g.PALE)
	g.label(title,178,y,21,hue,true)
	g.label(tip,325,y,18,g.WHITE)

func _selector(g,y,link):
	var f=g.free_build
	var id=f.links[f.edit] if link else f.mains[f.edit]
	var hue=g.HUES[g.pair[f.edit]] if id<0 else g.PIGMENT[id]
	var action="free_link" if link else "free_main"
	var title=("无" if id<0 else g.CARDS[id]) if link else _main_name(g,f.edit)
	if _awakened(g,id,link): title+=" +"
	g.label("联动" if link else "主招",76,y+7,19,g.PALE)
	_button(g,Rect2(151,y-22,62,44),"W ←" if link else "A ←",action,-1)
	if id>=0: g.sprite(g.icons[id],Vector2(249,y),3,hue)
	else: g.diamond(Vector2(249,y),8,hue)
	g.label(title,277,y+7,20,hue,true)
	g.label(_tip(g,id,link),366,y+6,17,g.WHITE)
	_button(g,Rect2(692,y-22,62,44),"→ S" if link else "→ D",action,1)

func _skills(g):
	var f=g.free_build
	var tier=f.tier()
	var lead=g.pair[f.edit]
	var reserve=g.pair[1-f.edit]
	g.label("双面具",74,168,25,g.WHITE,true)
	if f.stage==0 and f.round_index()==0 and f.cycle==0:
		_button(g,Rect2(406,136,171,44),"换搭档   Tab","free_pair")
	_button(g,Rect2(594,136,160,44),"换首发   Q","free_edit",1-f.edit)
	_portrait(g,0,74)
	_portrait(g,1,423)
	var move=_partner(g,f.edit)
	if tier==0:
		var aid=g.bond.rules.reserve[reserve]
		_row(g,418,"普攻",move.name,move.tip,g.HUES[lead])
		_row(g,484,"E 技能",_main_name(g,f.edit),_tip(g,-1,false),g.HUES[lead])
		_row(g,550,"援助",aid.name,"命中 %d 轮后，"%int(g.bond.rules.interval)+aid.tip,g.HUES[reserve])
		return
	_selector(g,415,false)
	if tier>=2: _selector(g,488,true)
	else: _row(g,494,"普攻",move.name,move.tip,g.HUES[lead])
	if tier<3: return
	var id=f.mains[f.edit]
	if id in [g.WIND,g.THROW]:
		var forms=WINDS if id==g.WIND else BLADES
		var form=_form(g,f.edit)
		g.label("进化",76,565,19,g.PALE)
		for j in forms.size():
			g.mid(forms[j],199+j*109,565,19,g.MINT if form==j else g.PALE,form==j)
			if form==j: g.draw_rect(Rect2(171+j*109,576,56,3),g.MINT)
		_button(g,Rect2(549,535,205,44),"切换形态   F","free_wind" if id==g.WIND else "free_blade",1)
	elif id>=0: g.label("已觉醒    "+g.CARDS[id],76,563,18,g.MINT,true)
	else: g.label("聚风、远投可按 F 切换形态",76,563,18,g.PALE)

func menu(g):
	g.buttons.clear()
	g.draw_rect(Rect2(799,122,427,467),Color("091327bc"))
	var f=g.free_build
	g.label(g.free_road_name(),74,72,36,g.WHITE,true)
	g.label(_wave(g),315,66,21,g.PALE)
	var next="首领战" if f.stage==4 else g.waves.title(g)+"   ·   30 秒"
	g.label(next,586,66,20,g.GOLD,true)
	g.label("生命   %d / 8"%g.hp,894,66,19,g.WHITE,true)
	_button(g,Rect2(1049,36,158,46),"返回   Esc","free_leave")
	for y in [105,606]: g.draw_rect(Rect2(74,y,1133,2),Color("304361"))
	g.draw_rect(Rect2(785,139,2,438),Color("304361"))
	_skills(g)
	_stats(g)
	var note="两副面具的 E 独立冷却"
	match f.tier():
		0: note="第 4 波解锁主招"
		1: note="第 7 波解锁联动"
		2: note="第 10 波解锁进化"
		3: note="第 13 波迎战首领"
	g.label(note,74,665,19,g.PALE)
	_button(g,Rect2(675,631,190,60),"换路线   G","free_road",1)
	g.button(Rect2(885,629,322,64),"出战    Enter","free_start",0,true)

func _growth(g,mask,x,y):
	if not g.free_build.ranks.is_empty():
		var used=g.growth.learned(mask)
		var limit=int(g.growth.night_rules.path_limit)
		g.label("被动 %d/%d"%[used,limit],x,y,17,g.MINT if used<limit else g.GOLD,true)
		# Show the five passive slots in acquisition order. The form has its own row.
		var slot=0
		for id in g.growth.owned[mask]:
			if g.growth.is_shape(id): continue
			var rule=g.growth.card(mask,id)
			var center=x+123+slot*71
			g.mid(rule.type,center,y-12,14,g.HUES[mask])
			g.mid(rule.name,center,y+11,16,g.WHITE,true)
			slot+=1
		for empty in range(slot,limit): g.diamond(Vector2(x+123+empty*71,y-5),5,g.BLUE)
		return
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

func _night_hand(g,mask,x):
	var weapon=night_weapon(g,mask)
	var base=g.night.rules.weapons[mask]
	var tip=base.tip
	var form=g.growth.shape_id(mask)
	if form==12: tip=["往返穿透","前后双斩","爆炸点火","跳电三敌"][mask]
	if form==13: tip=["追击两敌","原地再斩","三矛穿透","落雷留电场"][mask]
	var hue=g.PALE
	if mask in [g.CROW,g.WOLF]:
		var charge=g.traits.progress(g)
		var action="移动" if mask==g.CROW else "站稳"
		var bonus=roundi((base.charged-1)*100)
		tip="%s蓄力 +%d%%"%[action,bonus]
		if charge>=1.0:
			tip="已蓄满，下轮 +%d%%"%bonus
			hue=g.GOLD
		_bar(g,x,709,238,charge,g.GOLD if charge>=1.0 else g.HUES[mask])
	g.label(weapon.name+"   ·   "+tip,x,702,15,hue)

func _hand(g,i,x):
	var f=g.free_build
	var mask=g.pair[i]
	var active=g.hand==i
	var tint=g.HUES[mask]
	var cd=g.card_cd if active else g.other_card_cd
	var state="就绪" if cd<=0 else "%.1f 秒"%(ceilf(cd*10)/10)
	if active and g.queued_card: state="预备"
	if active:
		g.draw_rect(Rect2(x,647,434,73),Color(tint,0.085))
		g.draw_rect(Rect2(x,647,434,3),tint)
	g.sprite(g.players[mask],Vector2(x+40,682),3)
	g.label(g.MASKS[mask],x+79,676,20,tint,true)
	g.label("E   "+_loadout(g,i),x+160,676,18,g.WHITE,true)
	var color=g.MINT if cd<=0 else g.PALE
	if g.night.active:
		var cut=g.night.creatures.heal_cut
		var age=(g.elapsed-cut.cut_at)/g.night.creatures.by_id.lantern.notice
		if mask==cut.refunded_mask and age<1.0:
			var cell=Rect2(x+335,655,92,29)
			g.draw_rect(cell,Color(g.MINT,0.19*(1-age)))
			g.draw_rect(cell,Color(g.MINT,1-age),false,2)
			color=g.MINT
	g.mid(state,x+381,676,17,color,true)
	var action="上场" if active else ("Q 换面" if g.mask_cd<=0 else "Q %.1f"%(ceilf(g.mask_cd*10)/10))
	var chance=g.swap_cue and mask==g.WOLF
	if chance: action="首枪" if active else "Q 碎冰"
	g.label(action,x+79,702,16,g.GOLD if chance else g.PALE,chance)
	var msg=_effect_hint(g,mask,f.links[i])
	var bait=g.live_decoy()
	if bait!=null and bait.mask==mask: msg="空格引爆假身" if g.dash_cd<=0 else "假身挡弹"
	if mask==g.FOX and g.fox_links.armed:
		msg="刀印 %.1f 秒 · 下刀回斩"%(ceilf(g.fox_links.left*10)/10)
	elif mask==g.WOLF and g.wolf_links.pending>0: msg="倒序回燃 ×%d"%g.wolf_links.pending
	elif active and g.blade.phase=="aim": msg="走位调线  %.1f 秒"%(ceilf(g.blade.left*10)/10)
	elif active and g.wind_evo.kind==g.wind_evo.SHIELD: msg="风盾 ×%d"%g.wind_evo.remaining
	if msg=="" and chance:
		if g.night.reactions.grass_cue:
			msg="首枪穿过冰草，炸开追兵" if active else "换烬狼，首枪穿草碎冰"
		else:
			msg="首轮近射命中冰标，炸开追兵" if active else "换烬狼，近射冰标炸开追兵"
	if msg=="" and active and not f.ranks.is_empty(): msg=g.night.paths.hint(g,mask)
	if msg!="":
		g.label(msg,x+160,702,16,g.GOLD)
	elif active and not f.ranks.is_empty():
		_night_hand(g,mask,x+160)
	elif active:
		var links=attack_links(g,mask)
		var shape=links.form_for(g)
		var current=_partner(g,i).name if shape<0 else links.rule(g.pair[1-i],shape).name
		g.label(current+"   ·   "+g.traits.hint(g),x+160,702,15,g.PALE)
	elif g.bond.enabled:
		var remaining=int(g.bond.rules.interval)-g.bond.count
		var aid=g.bond.rules.reserve[mask].name if f.ranks.is_empty() else g.bond.rules.night_reserve[mask].verb
		var text="再命中 %d 轮，帮你%s"%[remaining,aid]
		if not f.ranks.is_empty():
			var known=g.growth.owned[mask]
			if 5 in known: text="再中 %d 轮或 E 后首击%s"%[remaining,aid]
			if 11 in known:
				var trigger="%d 轮或 E 后首击"%remaining if 5 in known else "%d 轮后"%remaining
				text=g.night.paths.reserve_hint(g,mask)+" · "+trigger+aid
		g.label(text,x+160,702,15,g.PALE)

func hud(g):
	_hand(g,0,6)
	_hand(g,1,840)
	var dash="就绪" if g.dash_cd<=0 else "%.1f 秒"%(ceilf(g.dash_cd*10)/10)
	g.mid("空格   冲刺    "+dash,640,676,19,g.MINT if g.dash_cd<=0 else g.PALE,true)
	if g.bond.enabled:
		var ready=g.bond.ready
		var name=g.bond.combo(g).name
		var effect="下次冲刺放"+name if ready else "再中 %d 轮强化冲刺"%(g.bond.rules.interval-g.bond.count)
		g.mid(effect,640,702,16,g.GOLD if ready else g.PALE,true)
	var full=g.hunter.dash_cooldown
	if not g.free_build.ranks.is_empty(): full/=g.free_build.dash_haste()
	_bar(g,556,709,168,1-g.dash_cd/full,g.MINT)

func _summary_mask(g,i,x):
	var mask=g.pair[i]
	var lead=i==g.hand
	var role=g.traits.rules.primary[mask] if lead else g.bond.rules.reserve[mask]
	if not g.free_build.ranks.is_empty(): role=night_weapon(g,mask)
	var hue=g.HUES[mask]
	g.draw_rect(Rect2(x,180,490,232),Color(hue,0.045))
	g.draw_rect(Rect2(x,180,490,3),hue)
	g.sprite(g.players[mask],Vector2(x+53,235),4)
	g.label(g.MASKS[mask],x+107,226,24,hue,true)
	g.label("上场" if lead else "后备",x+193,225,17,g.PALE)
	g.label("E   "+_loadout(g,i),x+107,259,19,g.WHITE)
	g.label(role.name,x+26,304,18,g.GOLD,true)
	g.label(role.tip,x+118,304,17,g.PALE)
	var links=attack_links(g,mask)
	var form=g.growth.shape_id(mask) if not g.free_build.ranks.is_empty() else links.form_for(g)
	if form in [12,13]:
		g.label("联动",x+26,339,18,hue,true)
		g.label(shape_reaction(g,mask,form),x+118,339,17,g.WHITE)
	elif form>=0:
		var link=links.rule(g.pair[1-i],form)
		g.label(link.name,x+26,339,18,hue,true)
		g.label(link_trigger(g,mask,form,true)+" · "+link_tip(g,link),x+118,339,15,g.WHITE)
	elif not g.free_build.ranks.is_empty():
		var rules=g.growth.night_rules
		var total=int(rules.shape_upgrades)
		var progress="等级 %d / %d    ·    本面具被动 %d / %d"%[mini(g.night.level,int(rules.shape_level)),int(rules.shape_level),mini(g.growth.learned(mask),total),total]
		if not g.growth.shape_locked(mask): progress="已解锁，拾取金星可选"
		g.label("武器形态",x+26,339,18,hue,true)
		g.label(progress,x+118,339,17,g.PALE)
	else:
		var move=_partner(g,i)
		g.label(move.name,x+26,339,18,hue,true)
		g.label(move.tip,x+118,339,17,g.WHITE)
	_growth(g,mask,x+26,386)

func _summary(g,finished):
	var f=g.free_build
	g.box(Rect2(95,48,1090,623),Color("0b142b"),g.BLUE)
	g.label(("本轮通关" if g.win else "狩猎结束") if finished else "战斗暂停",137,123,32,g.MINT if finished and g.win else g.WHITE,true)
	g.label(_wave(g)+"    "+g.free_road_name(),380,119,19,g.PALE)
	g.label("击杀 %d    ·    %.1f 秒"%[g.kills,g.survived],881,119,18,g.GOLD,true)
	for i in 2: _summary_mask(g,i,137+i*516)
	for i in 4:
		var x=260+i*255
		g.mid(f.rules.stats[i].name+"    "+_bonus(f,i),x,468,20,PALETTE[i],true)
	g.draw_rect(Rect2(137,496,1006,2),g.BLUE)
	if not finished:
		var combo=g.bond.combo(g)
		g.mid("空格共鸣    "+combo.name+"    ·    "+combo.tip,640,539,18,g.GOLD if g.bond.ready else g.PALE,true)
	elif g.win:
		g.mid("第 %d 周目   ·   保留构筑，回满生命"%(f.cycle+2),640,539,19,g.GOLD,true)

func pause(g):
	g.buttons.clear()
	g.draw_rect(g.SCREEN,Color("030916af"))
	_summary(g,false)
	_button(g,Rect2(222,575,378,60),"返回标题   T","free_leave")
	g.button(Rect2(629,575,427,60),"继续战斗   Esc","resume",0,true)

func result(g):
	g.buttons.clear()
	_summary(g,true)
	_button(g,Rect2(137,575,286,60),"返回标题   Esc / T","free_leave")
	if g.win:
		_button(g,Rect2(451,575,261,60),"重新开始   R","free_retry")
		g.button(Rect2(742,575,401,60),"继续下一轮    Enter","free_continue",0,true)
	else:
		g.button(Rect2(742,575,401,60),"重新开始   R","free_retry",0,true)
