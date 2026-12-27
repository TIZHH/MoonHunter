extends RefCounted

# draw_hud has already painted the battlefield and registered its Pause button.
# Own just the training controls without covering the boss bar or its telegraph.
func overlay(g):
	g.buttons.clear()
	if g.waiting or g.finished:
		_panel(g)
	else:
		_running(g)

func _accent(g):
	if g.queen: return Color("c19aff")
	return [g.MINT,g.GOLD,g.FLAME][g.lesson]

func _running(g):
	var d=g.drill
	var tint=_accent(g)
	var left=maxf(0,d.duration-g.elapsed)
	var notice=not d.notice.is_empty()
	# Reflow the original eight hearts to make room for a short live objective.
	g.draw_rect(Rect2(958,0,322,65),Color("080e20"))
	g.draw_rect(Rect2(0,0,435,65),Color("080e20"))
	for i in 8:
		g.sprite(g.emblems[3],Vector2(27+i*30,19),2,g.RED if g.hp>i else Color("394362"))
	g.mid("攻击 "+str(roundi(g.power*100))+"%",349,24,16,g.GOLD,true)
	g.label(d.notice if notice else d.tip,16,53,16,g.GOLD if notice else g.PALE,notice)
	g.mid("%s   %d / %d"%[d.title,d.successes,d.goal],349,53,17,g.MINT if d.successes>=d.goal else tint,true)
	g.draw_rect(Rect2(13,60,411,3),g.BLUE)
	g.draw_rect(Rect2(13,60,411*clampf(float(d.successes)/d.goal,0,1),3),tint)
	g.mid("%02d 秒"%ceili(left),998,41,22,g.RED if left<=5 else g.WHITE,true)
	g.button(Rect2(1043,11,100,43),"重置 R","reset")
	g.button(Rect2(1152,11,114,43),"退出 Esc","leave")

func _portrait(g,p,color):
	var t=0.0 if g.subtle else g.clock_time
	var phase=int(g.hard)
	g.draw_circle(p,105,Color(color,0.065))
	if g.queen:
		# Concentric silk strands, with a bright anchor on every other line.
		for i in 8:
			var d=Vector2.from_angle(i*PI/4)
			g.draw_line(p,p+d*113,Color(color,0.38),2)
			g.diamond(p+d*113,6 if i%2==0 else 3,color)
		for r in [68,89,107]: g.draw_arc(p,r,0,TAU,8,Color(color,0.47),2)
		g.sprite(g.queens[phase],p+Vector2(0,roundf(sin(t*2)*3)),6)
	else:
		# The keeper's broken dial and swinging clapper mirror the in-game boss.
		for i in 12:
			var a=i*TAU/12
			var axis=Vector2.from_angle(a)
			g.draw_arc(p,100,a+0.04,a+0.46,8,Color(color,0.53),3)
			g.draw_line(p+axis*95,p+axis*108,color,3)
			if i%3==0: g.diamond(p+axis*113,5,g.GOLD)
		g.sprite(g.keepers[phase],p,7)
		var bell=p+Vector2(roundf(7*sin(t*3)),25)
		g.draw_line(p,bell,g.INK,5)
		g.diamond(bell+Vector2(0,26),7,g.GOLD)
		g.sprite(g.bell,bell,5)

func _lesson_heading(g,color):
	if not g.queen:
		g.button(Rect2(483,195,64,48),"←","prev")
		g.button(Rect2(1024,195,64,48),"→","next")
		for i in 3:
			g.diamond(Vector2(786+(i-1)*21,256),5,color if i==g.lesson else g.BLUE)
	g.mid(g.drill.title,786,232,34,color,true)

func _loadout(g):
	var lead=g.current()
	var reserve=g.pair[1-g.hand]
	g.sprite(g.players[lead],Vector2(523,391),3)
	g.label("首发  "+g.MASKS[lead],559,399,20,g.HUES[lead],true)
	g.sprite(g.players[reserve],Vector2(711,391),3)
	g.label("后备  "+g.MASKS[reserve],746,399,20,g.HUES[reserve],true)
	g.label("Q  切换首发",940,398,18,g.PALE)

func _score(g,color):
	var d=g.drill
	var done=d.successes>=d.goal
	var status="目标达成" if done else "距目标还差 %d 次"%(d.goal-d.successes)
	if g.hp<=0: status+="  ·  生命耗尽"
	elif g.boss!=null and g.boss.hp<=0: status+="  ·  击败首领"
	g.mid(status,786,300,28,g.MINT if done else g.GOLD,true)
	var values=["%d / %d"%[d.successes,d.goal],"%.1f 秒"%minf(g.elapsed,d.duration),str(maxi(0,g.hp))]
	for i in 3:
		var x=586+i*200
		g.mid(["完成次数","坚持时间","剩余生命"][i],x,349,17,g.PALE)
		g.mid(values[i],x,391,28,color if i==0 else g.WHITE,true)
		if i<2: g.draw_line(Vector2(x+100,335),Vector2(x+100,396),g.BLUE,2)

func _retry_hint(g):
	if g.hp<=0:
		match g.last_hit:
			"冲锋": return "倒在冲锋下 · 红线锁定后向侧面冲刺"
			"触碰敌人": return "撞上了首领 · 用空格冲刺拉开距离"
			"敌方弹幕": return "倒在弹幕里 · 用空格迎着弹幕冲过去"
			"收网": return "被收网击中 · 走青色缺口或冲刺穿线"
			"月弩齐射": return "被月弩击中 · 抢先占圈，错过就横移"
			"涌潮回响","炉火回响": return g.last_hit+" · 锁定后离开所有亮区"
	return g.drill.tip

func _panel(g):
	var d=g.drill
	var color=_accent(g)
	var title="织夜女王" if g.queen else "守钟者"
	g.draw_texture_rect(g.COURT if g.queen else g.FOREST,g.SCREEN,false)
	g.draw_rect(g.SCREEN,Color("040a1780"))
	g.box(Rect2(153,97,974,510),Color("0b142b"),g.BLUE)
	g.draw_rect(Rect2(183,170,914,2),g.BLUE)
	g.label("首领练习    /    "+title,189,147,24,g.WHITE,true)
	g.mid("%d 秒    ·    不写入狩猎记录"%int(d.duration),702,145,17,g.PALE)
	g.button(Rect2(945,112,155,45),"退出  Esc","leave")
	_portrait(g,Vector2(309,301),g.RED if g.hard else color)
	_lesson_heading(g,color)
	if g.finished:
		_score(g,color)
	else:
		g.mid(d.tip,786,302,23,g.WHITE,true)
		var verb="击破丝锚" if g.queen else ("夺取弩台" if g.lesson==1 else "触发反噬")
		g.mid("目标     "+verb+" %d 次"%d.goal,786,338,19,g.GOLD,true)
		_loadout(g)
	g.button(Rect2(185,437,249,50),"首领半血   F" if g.hard else "首领满血   F","hard")
	var cards="蝉蜕 → 聚风" if g.with_cards else "无牌 · 基础技"
	g.button(Rect2(483,437,605,50),"起手    "+cards+"       /       Tab 切换","cards")
	g.draw_rect(Rect2(183,506,914,2),g.BLUE)
	if g.finished:
		g.mid(_retry_hint(g),460,557,19,g.PALE)
	else:
		g.mid("WASD  移动      E  施法      空格  冲刺",458,545,19,g.WHITE,true)
		g.mid("按 R 重新准备，保留本次配置",458,576,16,g.PALE)
	g.button(Rect2(778,524,310,62),"再练一次   Enter" if g.finished else "开始练习   Enter","start",0,true)
