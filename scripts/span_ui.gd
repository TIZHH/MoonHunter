extends RefCounted

# Draw only over the frozen arena. The live clock, counter prompt and skill
# HUD belong to the encounter, including their existing mouse targets.
func overlay(g):
	if not g.waiting and not g.finished: return
	g.buttons.clear()
	g.draw_rect(g.SCREEN,Color("030716c7"))
	g.draw_rect(Rect2(0,0,1280,66),g.INK)
	g.draw_rect(Rect2(0,620,1280,100),g.INK)
	g.box(Rect2(114,72,1052,564),Color("0b142b"),g.BLUE)
	g.label("栈道短战",156,129,31,g.WHITE,true)
	g.label("鸣雷栈道   /   "+("强敌 · 一心" if g.hard else "普通"),322,126,20,g.GOLD,true)
	g.mid("不写入狩猎记录",834,125,17,g.PALE)
	g.button(Rect2(953,92,172,49),"返回  Esc / T","leave")
	for y in [158,421,529]:
		g.draw_rect(Rect2(155,y,970,2),g.BLUE)
	_demo(g)
	if g.finished: _score(g)
	else: _objective(g)
	_choices(g)
	if g.finished:
		g.button(Rect2(156,550,208,60),"重新备战   R","reset")
		var note="保留首发、难度与起手牌"
		if g.best_time>0:
			note=("刷新本次最佳   " if g.new_best else "本次同配置最佳   ")+"%.2f 秒"%g.best_time
		g.mid(note,563,586,18,g.GOLD if g.new_best else g.PALE,g.new_best)
	else:
		g.label("WASD  移动      空格  冲刺      Q  换面      E  施法",161,574,20,g.WHITE,true)
		g.label("战斗中按 R 返回备战，按 Esc 或 T 回到讨伐册",161,604,17,g.PALE)
	g.button(Rect2(789,548,334,64),"再战一次   Enter" if g.finished else "开始短战   Enter","start",0,true)

func _demo(g):
	# Mirror the actual opening. The wire runs down to the right, so an
	# up-right dash crosses both rims without moving before the live window.
	var t=1.35 if g.subtle else fposmod(g.clock_time,3.6)
	var live=t>=1.0
	var friendly=t>=1.92
	var hue=g.MINT if friendly else (g.RED if live else g.GOLD)
	g.box(Rect2(155,179,372,222),Color("101b33"),Color("344d72"))
	for i in 17:
		var x=164+i*21
		g.draw_rect(Rect2(x,187,19,205),Color("232039" if i%2 else "1d1e35"))
		g.draw_rect(Rect2(x,187,1,205),Color("34314a"))
		for y in [193,383]:
			g.draw_rect(Rect2(x+8,y,3,3),Color("5e5264"))
	var a=Vector2(203,218)
	var b=Vector2(477,365)
	var normal=a.direction_to(b).orthogonal()
	g.draw_line(a,b,Color(hue,0.14),29)
	for s in [-1,1]:
		g.draw_line(a+normal*s*14,b+normal*s*14,Color(hue,0.64),2)
	if live:
		var path=PackedVector2Array([a])
		for i in range(1,20):
			path.append(a.lerp(b,i/20.0)+normal*roundf(5*sin(i*2.9+floorf(t*12))))
		path.append(b)
		g.draw_polyline(path,hue,7)
		g.draw_polyline(path,g.WHITE,2)
	else:
		g.draw_dashed_line(a,b,hue,4,9)
	g.sprite(g.wire_art._texture("wirer"),a,2)
	g.sprite(g.wire_art._texture("end"),b,2)
	g.sprite(g.coil_art._guard(friendly),a.lerp(b,0.75 if friendly else 0.59+0.09*t),3)
	var origin=Vector2(257,353)
	var landing=Vector2(399,211)
	var step=clampf((t-1.44)/0.42,0,1)
	if live:
		g.draw_line(origin,landing,g.INK,8)
		g.draw_dashed_line(origin,landing,g.MINT,4,8)
		for side in [Vector2.DOWN,Vector2.LEFT]:
			g.draw_line(landing,landing+side*22,g.MINT,5)
	g.sprite(g.players[g.roster[0]],origin.lerp(landing,step),3)
	var tag="甲卫倒戈" if friendly else ("右上冲刺" if live else "原地等候")
	g.draw_rect(Rect2(167,275,105,31),Color("080e20ec"))
	g.mid(tag,219,297,18,hue,true)
	g.draw_rect(Rect2(250,188,106,24),Color("080e20ec"))
	g.mid("穿索示意",303,206,15,g.PALE,true)

func _objective(g):
	var d=g.span
	g.label("%d 秒内清掉 %d 只金标小怪"%[int(d.duration),d.total],561,221,31,g.WHITE,true)
	g.draw_colored_polygon(PackedVector2Array([Vector2(566,242),Vector2(583,242),Vector2(575,253)]),g.GOLD)
	g.label("只需击败金标目标。架线者和蓄雷甲卫可以不杀。",596,255,18,g.PALE)
	if g.with_cards:
		g.label("开场按 E 牵丝，向右上走过金线。",563,302,22,g.GOLD,true)
		g.label("或先按 Q 换面，等重弹靠近时按 E 聚风引爆。",563,337,20,g.MINT,true)
	else:
		g.label("开场先站住，等电索变红",563,302,22,g.GOLD,true)
		g.label("初始朝向右上，直接按空格冲过电索。",563,337,20,g.MINT,true)
	g.label("一心挑战，受伤即败。留意左侧射手的瞄准线。" if g.hard else "借甲卫清掉右翼，回头追击左侧射手。",563,383,18,g.PALE)

func _score(g):
	var d=g.span
	var left=d.remaining()
	var title="清场成功" if g.won else ("生命耗尽" if g.hp<=0 else "时间到")
	var color=g.MINT if g.won else g.GOLD
	g.label(title,561,221,32,color,true)
	g.label("金标小怪已全部击败" if g.won else "还剩 %d 只金标小怪"%left,563,259,20,g.WHITE)
	var values=["%d / %d"%[d.total-left,d.total],"%.2f 秒"%minf(g.elapsed,d.duration),str(maxi(0,g.hp))]
	for i in 3:
		var x=640+i*188
		g.mid(["击败小怪","用时","剩余生命"][i],x,305,17,g.PALE)
		g.mid(values[i],x,345,28,color if i==0 else g.WHITE,true)
		if i<2: g.draw_rect(Rect2(x+94,287,2,62),g.BLUE)
	var note=("受击 · "+g.last_hit) if g.hp<=0 and not g.last_hit.is_empty() else d.result
	if note.is_empty(): note="开场原地等电索变红，按空格向右上穿到另一侧"
	g.label(note,563,389,19,g.GOLD,true)

func _choices(g):
	var first=g.roster[0]
	var reserve=g.roster[1]
	for i in 2:
		var mask=first if i==0 else reserve
		var x=182+i*365
		g.sprite(g.players[mask],Vector2(x,474),3)
		g.label(("首发  " if i==0 else "后备  ")+g.MASKS[mask],x+35,464,20,g.HUES[mask],true)
		var cycle=("牵丝 → 聚风" if i==0 else "聚风 → 牵丝") if g.with_cards else "无牌 · 基础技"
		g.label(cycle,x+35,497,18,g.PALE)
	g.button(Rect2(352,451,146,49),"换首发  Q","lead")
	g.button(Rect2(716,451,198,49),"卸下牌  Tab" if g.with_cards else "带牌  Tab","cards")
	g.button(Rect2(934,451,190,49),"切普通  F" if g.hard else "一心强敌  F","hard")
