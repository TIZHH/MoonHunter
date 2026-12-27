extends RefCounted

const ROADS=["萤火林","镜苇滩","落星荒原"]
const PALETTE=[Color("ff8091"),Color("ffc775"),Color("78efcf"),Color("99c7ff")]
const WINDS=["聚风","风盾","游龙"]
const BLADES=["远投","回刃"]

func _form(g,i):
	var f=g.free_build
	if f.stage>0:
		if f.mains[i]==g.THROW: return int(f.returns[i])
		if f.mains[i]==g.WIND: return int(f.wind[i])
	return 0

func _main_name(g,i):
	var form=_form(g,i)
	var id=g.free_build.mains[i]
	if form: return BLADES[form] if id==g.THROW else WINDS[form]
	return g.CARDS[id]

func _tip(g,id,link):
	var f=g.free_build
	var form=_form(g,f.edit)
	if f.mains[f.edit]==g.THROW and form:
		if not link: return "落点停留 %.2f 秒，走位调整回刃路线"%g.blade.rules.aim
		if id==g.FIRE: return "走位留火，回刃穿过火路后附火"
		return f.tip(id)
	if not link and form==1:
		var shield=g.wind_evo.rules.shield
		return "随身 %.1f 秒，额外拦截反击 %d 颗敌弹"%[shield.duration,int(shield.limit)]
	if form==2:
		if not link:
			if f.stage==2: return "沿途卷怪，靠近落星红圈时原地聚怪"
			return "朝瞄准方向移动，沿途卷怪 %d 次"%int(g.wind_evo.rules.dragon.pulses)
		if id==g.ECHO: return "游龙抵达终点时再放一次面具技"
		if id==g.FIRE: return "游龙沿路点火，走位和普攻也附火"
	return f.tip(id)

func _percent(mult):
	var n=roundi((mult-1.0)*100)
	return ("+" if n>0 else "")+str(n)+"%"

func _values(f):
	return [f.power(),f.haste(),f.speed(),f.cooldown()]

func _heading(g,title):
	var f=g.free_build
	g.label(title,54,65,36,g.WHITE,true)
	for i in 3:
		var x=437+i*200
		var color=g.GOLD if i==f.stage else (g.MINT if i<f.stage else g.PALE)
		if i<2:
			g.draw_rect(Rect2(x+16,43,168,3),g.MINT if i<f.stage else g.BLUE)
		g.diamond(Vector2(x,45),19,color)
		g.diamond(Vector2(x,45),16,g.INK)
		g.mid(str(i+1),x,51,17,color,true)
		g.mid(ROADS[i],x,87,18,color,i==f.stage)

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

func _pair_card(g,i,x,y,selected):
	var f=g.free_build
	var mask=g.pair[i]
	var color=g.HUES[mask]
	var primary=f.mains[i]
	var link=f.links[i]
	g.box(Rect2(x,y,346,111),Color("192943") if selected else g.PANEL,color if selected else g.BLUE)
	g.draw_circle(Vector2(x+50,y+55),37,Color(color,0.09))
	g.sprite(g.players[mask],Vector2(x+50,y+54),4)
	g.label(g.MASKS[mask],x+99,y+44,24,color,true)
	g.label("首发 · 编辑中" if selected else "后备",x+183,y+43,17,g.GOLD if selected else g.PALE,true)
	g.sprite(g.icons[primary],Vector2(x+112,y+79),3,g.PIGMENT[primary])
	g.label(_main_name(g,i),x+136,y+85,18,g.MINT if _form(g,i) else g.WHITE,true)
	g.label("+",x+193,y+85,19,g.PALE)
	g.sprite(g.icons[link],Vector2(x+235,y+79),3,g.PIGMENT[link])
	g.label(g.CARDS[link],x+259,y+85,18,g.WHITE,true)

func _selector(g,y,link):
	var f=g.free_build
	var id=f.links[f.edit] if link else f.mains[f.edit]
	var color=g.PIGMENT[id]
	var action="free_link" if link else "free_main"
	var options=f.rules.links if link else f.rules.mains
	g.label("联动" if link else "主招",502,y+41,19,g.PALE,true)
	g.button(Rect2(563,y+7,75,52),"W ←" if link else "A ←",action,-1)
	g.button(Rect2(1127,y+7,75,52),"→ S" if link else "→ D",action,1)
	g.sprite(g.icons[id],Vector2(680,y+34),5,color)
	g.label(g.CARDS[id] if link else _main_name(g,f.edit),722,y+26,22,color,true)
	if not link:
		var mask=g.pair[f.edit]
		g.label("×  "+g.Book.technique(mask,id).name,786,y+25,18,g.HUES[mask],true)
	g.label(_tip(g,id,link),722,y+55,18,g.WHITE)
	for j in options.size():
		var active=int(options[j])==id
		g.diamond(Vector2(1015+j*21,y+18),6 if active else 4,color if active else g.BLUE)

func _evolution(g):
	var f=g.free_build
	var id=f.mains[f.edit]
	if id!=g.WIND and id!=g.THROW:
		g.label("主招进化",502,546,20,g.GOLD,true)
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

func _skills(g):
	var f=g.free_build
	g.box(Rect2(472,111,758,467),Color("0d172f"),g.BLUE)
	g.label("面具招式",502,156,25,g.WHITE,true)
	if f.stage==0:
		g.button(Rect2(777,127,197,44),"换搭档    Tab","free_pair")
	else:
		g.mid("搭档已锁定",875,155,17,g.PALE)
	g.button(Rect2(988,127,214,44),"换首发    Q","free_edit",1-f.edit)
	for i in 2: _pair_card(g,i,497+i*360,190,f.edit==i)
	_selector(g,323,false)
	_selector(g,411,true)
	g.draw_rect(Rect2(500,499,702,2),g.BLUE)
	if f.stage>0: _evolution(g)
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
	_heading(g,"自由构筑")
	g.label("存活三幕   ·   每幕 30 秒",56,94,17,g.GOLD,true)
	g.button(Rect2(1030,29,198,49),"返回标题  Esc","free_leave")
	_stat_editor(g)
	_skills(g)
	var f=g.free_build
	if f.stage==0:
		var combo=g.bond.combo(g)
		g.label("援助后按空格冲刺   ·   "+combo.name+"    "+combo.tip,56,616,20,g.MINT,true)
		g.label("Q 换面    E 同时释放主招和联动    共享冷却 %.2f 秒"%g.cooldown(),56,652,18,g.WHITE,true)
		g.label("每幕获得 %d 点，两副面具共享属性，余点可留到下一幕。"%int(f.rules.points_per_stage),56,686,17,g.PALE)
	else:
		var tip="聚风与远投解锁进化！风盾能反弹镜箭，回刃能穿镜夺箭。"
		if f.stage==ROADS.size()-1:
			tip="最后一幕，两副面具可分别选择主招和进化形态。"
			if _form(g,f.edit)==2: tip="落星红圈锁定后，按 E 让游龙卷怪入圈，自己迅速撤离。"
		if f.mains[f.edit]==g.THROW:
			tip="让回刃穿过水镜，在敌箭到达镜面前夺箭。" if f.stage==1 else "回刃搭配余火，投出后绕到敌人背后，沿火路收刃。"
			if not _form(g,f.edit): tip="按 F 启用回刃，投出后移动，让回程路线穿过敌群。"
		g.label(tip,56,629,21,g.GOLD,true)
		g.label("剩余生命 %d / 8    ·    E 共享冷却 %.2f 秒    ·    Q 切换首发并编辑招式"%[g.hp,g.cooldown()],56,669,18,g.PALE)
	g.button(Rect2(830,608,399,73),"进入"+ROADS[g.free_build.stage]+"    Enter","free_start",0,true)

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
	var a=f.mains[i]
	var b=f.links[i]
	if active:
		g.draw_rect(Rect2(x,651,419,64),Color(tint,0.10))
		g.draw_rect(Rect2(x,651,419,64),tint,false,2)
	g.sprite(g.players[mask],Vector2(x+34,683),3,Color.WHITE if active else Color("abbccd"))
	g.label(g.MASKS[mask],x+69,677,20,tint,true)
	var status="当前" if active else ("Q 换面" if g.mask_cd<=0 else "Q %.1f 秒"%g.mask_cd)
	g.label(status,x+69,701,16,g.WHITE if active else g.PALE,true)
	g.sprite(g.icons[a],Vector2(x+177,673),3,g.PIGMENT[a])
	g.label(_main_name(g,i),x+197,680,19,g.MINT if _form(g,i) else g.WHITE,true)
	g.label("+",x+250,680,19,g.GOLD,true)
	g.sprite(g.icons[b],Vector2(x+293,673),3,g.PIGMENT[b])
	g.label(g.CARDS[b],x+315,680,19,g.WHITE,true)
	var note=g.traits.hint(g) if active else "切换后按 E 施放"
	if not active and g.bond.enabled:
		note="再命中 %d 轮  ·  "%(int(g.bond.rules.interval)-g.bond.count)+g.bond.rules.reserve[mask].name+"援助"
	var cue=_effect_hint(g,mask,b)
	var bait=g.live_decoy()
	if bait!=null and bait.mask==mask:
		cue=("冲刺引爆" if g.dash_cd<=0 else "假身挡弹")+("   ·   "+cue if cue!="" else "")
	g.label(cue if cue!="" else note,x+149,703,15,g.GOLD if cue!="" else g.PALE)
	if active and g.bond.enabled: _bar(g,x+68,707,72,g.traits.progress(g),tint)

func hud(g):
	# Keep both slots stationary when switching. E is shared, so there is one
	# cooldown and a separate border around the currently equipped pair.
	_hand(g,0,10)
	_hand(g,1,851)
	var state="就绪" if g.card_cd<=0 else "%.1f 秒"%(ceilf(g.card_cd*10)/10)
	if g.queued_card: state="已预备"
	if g.free_card: state="连出 ×2"
	g.mid("E  "+state,518,674,20,g.MINT if g.card_cd<=0 else g.WHITE,true)
	var w=g.wind_evo
	if g.blade.phase=="aim":
		g.mid("走位调线  %.1f 秒"%(ceilf(g.blade.left*10)/10),518,698,15,g.GOLD,true)
	elif g.blade.phase=="return" or g.blade.notice_until>g.elapsed:
		var cue="夺镜" if g.blade.claimed else "回刃"
		if g.blade.heated: cue+="附火"
		g.mid(cue+"  ·  命中 %d"%g.blade.hits,518,698,15,g.MINT,true)
	elif w.kind==w.SHIELD:
		g.mid("风盾 ×%d  ·  %.1f 秒"%[w.remaining,ceilf(w.left*10)/10],518,698,15,g.MINT,true)
	else:
		g.mid("共享冷却",518,698,15,g.PALE)
	_bar(g,452,706,132,1-g.card_cd/maxf(0.01,g.cooldown()),g.HUES[g.current()])
	g.draw_rect(Rect2(602,658,2,49),g.BLUE)
	var dash="就绪" if g.dash_cd<=0 else "%.1f 秒"%(ceilf(g.dash_cd*10)/10)
	g.mid("空格  冲刺  "+dash,721,674,18,g.MINT if g.dash_cd<=0 else g.PALE,true)
	var note="共鸣  "+g.bond.combo(g).name if g.bond.enabled else "WASD  移动"
	if g.bond.enabled and g.bond.ready: note+="  ·  已蓄满"
	g.mid(note,721,698,16,g.GOLD if g.bond.ready else g.PALE,true)
	_bar(g,622,706,198,1-g.dash_cd/g.hunter.dash_cooldown,g.MINT)

func _summary(g,finished):
	var f=g.free_build
	var values=_values(f)
	var width=840
	g.box(Rect2(181,82,918,552),Color("0b142b"),g.BLUE)
	g.label("自由构筑    /    第 %d 幕   %s"%[f.stage+1,ROADS[f.stage]],223,134,21,g.PALE,true)
	g.label("击杀  %d    ·    生存  %.1f 秒"%[g.kills,g.survived],795,134,18,g.GOLD,true)
	g.draw_rect(Rect2(221,156,width,2),g.BLUE)
	var heading="三幕通关" if g.win else "狩猎结束"
	g.mid(heading if finished else "战斗暂停",640,216,35,g.MINT if finished and g.win else g.WHITE,true)
	for i in 2:
		var mask=g.pair[i]
		var a=f.mains[i]
		var b=f.links[i]
		var x=221+i*425
		var dy=0 if finished else -17
		g.box(Rect2(x,248+dy,413,118 if finished else 142),g.PANEL,g.HUES[mask] if i==g.hand else g.BLUE)
		g.sprite(g.players[mask],Vector2(x+56,307+dy),5)
		g.label(g.MASKS[mask],x+116,292+dy,24,g.HUES[mask],true)
		if finished:
			g.label("首发" if i==f.edit else "搭档",x+203,290,17,g.PALE)
		else:
			var lead=i==g.hand
			var role=g.traits.rules.primary[mask] if lead else g.bond.rules.reserve[mask]
			g.label(("主手 · " if lead else "后备 · ")+role.name,x+203,290+dy,18,g.GOLD,true)
			g.mid(role.tip,x+206,356,18,g.PALE)
		g.sprite(g.icons[a],Vector2(x+133,331+dy),4,g.PIGMENT[a])
		g.label(_main_name(g,i)+"    +",x+162,338+dy,20,g.MINT if _form(g,i) else g.WHITE,true)
		g.sprite(g.icons[b],Vector2(x+269,331+dy),4,g.PIGMENT[b])
		g.label(g.CARDS[b],x+298,338+dy,20,g.WHITE,true)
	for i in 4:
		var x=326+i*209
		g.mid(f.rules.stats[i].name+"  ·  %d 点"%f.stats[i],x,402,18,g.PALE)
		g.mid(_percent(values[i]),x,442,26,PALETTE[i],true)
		if i<3: g.draw_rect(Rect2(x+105,386,2,59),g.BLUE)
	g.draw_rect(Rect2(221,466,width,2),g.BLUE)
	if finished:
		g.mid("本次试玩不影响正式狩猎进度",640,508,18,g.PALE)
	else:
		var combo=g.bond.combo(g)
		g.label("普攻再命中 %d 轮援助"%(int(g.bond.rules.interval)-g.bond.count),225,507,18,g.WHITE,true)
		g.label("空格冲刺 · "+combo.name+("（已满）" if g.bond.ready else ""),485,507,18,g.GOLD if g.bond.ready else g.MINT,true)
		g.label(combo.tip,727,507,18,g.PALE)

func pause(g):
	g.buttons.clear()
	g.draw_rect(g.SCREEN,Color("030916af"))
	_summary(g,false)
	g.button(Rect2(222,539,348,60),"返回标题   T","free_leave")
	g.button(Rect2(600,539,458,60),"继续战斗   Esc","resume",0,true)

func result(g):
	g.buttons.clear()
	_summary(g,true)
	g.button(Rect2(222,539,348,60),"返回标题   Esc","free_leave")
	g.button(Rect2(600,539,458,60),"重新构筑   R","free_retry",0,true)
