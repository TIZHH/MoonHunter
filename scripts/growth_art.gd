extends RefCounted

# Miniatures use the same directions, counts and colours as the actual attacks.
func _bolt(g,a,b,hue):
	var d=(b-a).orthogonal().normalized()*5
	var points=PackedVector2Array([a,a.lerp(b,0.45)+d,a.lerp(b,0.55)-d,b])
	g.draw_polyline(points,hue,5)
	g.draw_polyline(points,g.WHITE,2)

func _blade_mark(g,at,start,t):
	var finish=start+Vector2(0,19)
	g.draw_dashed_line(at,finish,Color(g.MINT,0.66),2,6)
	g.diamond(at,8,g.INK)
	g.diamond(at,6,g.GOLD)
	g.diamond(at,3,g.WHITE)
	if t>0.65 or g.subtle:
		var k=0.48 if g.subtle else clampf((t-0.65)/0.35,0,1)
		var edge=at.lerp(finish,k)
		g.draw_line(at,edge,g.MINT,3)
		g.draw_line(edge-Vector2(3,7),edge+Vector2(3,7),g.WHITE,3)

func _scatter(g,start,rule,t):
	var center=(rule.count-1)*0.5
	var travel=32+49*minf(1.0,t*1.8)
	var target=start+Vector2.RIGHT*74
	g.sprite(g.mobs[0],target,2,Color("ffe5c1") if travel>=67 else Color("abafd2"))
	var threshold=int(g.wolf_links.rules.threshold)
	for j in int(rule.count):
		var axis=Vector2.RIGHT.rotated((j-center)*rule.spread)
		var close=absf(j-center)<threshold*0.5
		var tip=start+axis*(minf(67,travel) if close else travel)
		var hue=g.GOLD if close else g.HUES[g.WOLF]
		g.draw_line(start+axis*24,tip,Color(hue,0.45),2)
		g.draw_line(tip-axis*11,tip,hue,3)
		g.diamond(tip,4,g.WHITE if close else hue)
	if travel>=67:
		g.draw_arc(target,21,0,TAU,20,g.GOLD,2)
		g.mid("×%d"%threshold,target.x+41,target.y+6,18,g.GOLD,true)

func _backfire(g,origin,count,t):
	# Flight is left to right. The return pulses travel the other way.
	var sub=g.pair[1-g.pair.find(g.WOLF)]
	var hue=g.HUES[sub]
	var pulse=clampi(int((t-0.55)*count/0.45),0,count-1)
	for j in count:
		var at=origin+Vector2.RIGHT*(218-140*j/float(count-1))
		if j>0:
			var tip=at+Vector2(25,20)
			g.draw_line(tip,tip+Vector2(20,0),hue,3)
			for side in [-1,1]: g.draw_line(tip,tip+Vector2(7,side*6),hue,3)
		if pulse==j or g.subtle:
			g.draw_arc(at,18,0,TAU,16,hue,3)
			g.diamond(at+Vector2(0,20),5,g.WHITE)

func _triangle(g,start,t):
	var sub=g.pair[1-g.pair.find(g.STAG)]
	var hue=g.HUES[sub]
	var points=[start+Vector2(77,-24),start+Vector2(178,0),start+Vector2(77,24)]
	var direct=clampf(t*4,0.05,1)
	var join=1.0 if g.subtle else clampf((t-0.25)*3.0,0,1)
	for j in points.size():
		var a=points[j]
		var b=points[(j+1)%points.size()]
		var launch=start+Vector2.RIGHT*20
		_bolt(g,launch,launch.lerp(a,direct),g.HUES[g.STAG])
		if join>0:
			g.draw_line(a,a.lerp(b,join),hue,4)
			g.diamond(a.lerp(b,join*0.6),4,g.WHITE)
	for at in points:
		g.sprite(g.mobs[0],at,1)
		if join>0: g.draw_arc(at,10,0,TAU,12,hue,2)

func _refraction(g,source,t):
	var hue=g.HUES[g.pair[1-g.pair.find(g.STAG)]]
	var side=source+Vector2(-68,28)
	var amount=1.0 if g.subtle else clampf((t-0.55)*3.8,0,1)
	g.sprite(g.mobs[0],side,1)
	if amount<=0: return
	var tip=source.lerp(side,amount)
	_bolt(g,source,tip,hue)
	g.diamond(source,7,hue)
	g.diamond(source,4,g.WHITE)
	if amount>=1: g.draw_arc(side,10,0,TAU,12,hue,2)

func _pierce(g,m,p,t):
	var rule=g.growth.card(m,g.growth.FOCUSED).profile
	var hue=g.HUES[m]
	var origin=p+Vector2.LEFT*116
	var travel=0.92 if g.subtle else minf(1.0,t*1.55)
	var tip=origin+Vector2.RIGHT*(32+218*travel)
	var count=3 if m==g.FOX else int(rule.count if m==g.STAG else rule.pierce)
	for j in count:
		var at=origin+Vector2.RIGHT*(78+140*j/float(maxi(1,count-1)))
		var hit=tip.x>=at.x
		g.sprite(g.mobs[0],at,2,Color("ffe5c1") if hit else Color("abafd2"))
		if not hit: continue
		if m==g.WOLF:
			var h=12+roundi(4*sin(t*23+j*4))
			g.draw_rect(Rect2(at.x-6,at.y-h-9,12,h),g.FLAME)
			g.draw_rect(Rect2(at.x-3,at.y-h-15,6,h+4),g.GOLD)
			if j==count-1:
				var radius=clampf((t-0.54)*90,10,30)
				g.draw_arc(at,radius,0,TAU,20,g.GOLD,3)
		else:
			g.draw_line(at+Vector2(-6,16),at+Vector2(6,-16),hue,4)
			g.diamond(at,5,g.WHITE)
	var launch=origin+Vector2.RIGHT*19
	match m:
		g.CROW:
			g.draw_line(launch,tip,Color(hue,0.65),3)
			g.draw_line(tip-Vector2(27,0),tip,g.WHITE,3)
			for side in [-1,1]:
				g.draw_line(tip,tip+Vector2(-12,side*7),hue,4)
		g.WOLF:
			g.draw_line(launch,tip,Color(g.FLAME,0.6),5)
			g.draw_line(tip-Vector2(23,0),tip,g.GOLD,7)
			g.diamond(tip,6,g.WHITE)
			if travel>=0.86 and count>1: _backfire(g,origin,count,t)
		g.FOX:
			for side in [-1,1]:
				var wing=tip+Vector2(-24,side*22)
				g.draw_line(launch,wing,Color(hue,0.64),2)
				g.draw_line(wing,tip,hue,5)
			g.draw_line(launch,tip,g.WHITE,4)
			if travel>=0.90: _blade_mark(g,origin+Vector2.RIGHT*242,origin,t)
		g.STAG:
			g.draw_line(launch,tip,Color(hue,0.42),15)
			g.draw_line(launch,tip,hue,7)
			g.draw_line(launch,tip,g.WHITE,3)
			g.diamond(tip,7,g.WHITE)
			_refraction(g,origin+Vector2.RIGHT*218,t)
	g.sprite(g.players[m],origin,3)

func _preview(g,m,id,p):
	var hue=g.HUES[m]
	var t=0.6 if g.subtle else fposmod(g.clock_time*0.83,1.0)
	if id==g.growth.FOCUSED:
		_pierce(g,m,p,t)
		return
	if id==g.growth.WIDE and m==g.FOX: p.x+=70
	var start=p+Vector2.LEFT*70
	g.sprite(g.players[m],start,3)
	p.x+=24
	if id==g.growth.WIDE:
		match m:
			g.WOLF:
				_scatter(g,start,g.growth.card(m,id),t)
			g.CROW:
				var rule=g.growth.card(m,id)
				for j in int(rule.count):
					var axis=Vector2.RIGHT.rotated((j-(rule.count-1)*0.5)*rule.spread)
					var at=start+axis*117
					var tip=start+axis*(65+76*minf(1.0,t*1.34))
					g.sprite(g.mobs[0],at,1,Color("ffe5c1") if tip.distance_to(start)>=117 else Color("abafd2"))
					g.draw_line(start+axis*24,tip,Color(hue,0.38),3)
					g.draw_line(tip-axis*16,tip,hue,4)
					g.diamond(tip,5,g.WHITE)
			g.FOX:
				for i in 3:
					g.draw_arc(start,33-i*4,t*TAU,t*TAU+5.1,28,g.WHITE if i==0 else Color(hue,0.7),3)
				for side in [-1,1]:
					var at=start+Vector2.RIGHT*56*side
					g.sprite(g.mobs[0],at,2)
					if t>0.24: _blade_mark(g,at+Vector2(0,-23),start,t)
			g.STAG:
				_triangle(g,start,t)
	elif m==g.FOX:
		var tip=start+Vector2(30+127*(t if id==1 else sin(t*PI)),0)
		var facing=-1 if id>1 and t>0.5 else 1
		g.draw_line(start+Vector2.RIGHT*25,tip,Color(hue,0.5),3)
		for side in [-1,1]:
			g.draw_line(tip,tip+Vector2(-15*facing,29*side),hue,7)
			g.draw_line(tip,tip+Vector2(-15*facing,29*side),g.WHITE,2)
		if id==3:
			g.diamond(tip+Vector2(6,-9),7,g.GOLD)
			g.diamond(tip+Vector2(6,9),7,g.GOLD)
	elif m==g.STAG:
		var end=p+Vector2(39,12)
		_bolt(g,end+Vector2(0,-53),end,hue)
		if id>1:
			var a=p+Vector2(-48,12)
			_bolt(g,a+Vector2(0,-53),a,hue)
			_bolt(g,a,end,hue)
			if id==3:
				g.diamond(a,9,g.HUES[g.CROW])
				g.diamond(end,9,g.FLAME)
		g.draw_arc(end,8+t*21,0,TAU,16,hue,2)
	else:
		if m==g.WOLF: hue=g.FLAME
		g.diamond(p,12,hue)
		g.diamond(p,6,g.WHITE)
		g.draw_arc(p,13+t*25,0,TAU,16,Color(hue,1-t*0.6),3)
		if id>1:
			var count=int(g.growth.card(m,2).count)
			for j in count:
				var axis=Vector2.RIGHT.rotated(j*TAU/count+PI/4)
				var tip=p+axis*(24+t*20)
				g.draw_line(p,tip,hue,3)
				g.diamond(tip,6,g.WHITE)
				if id==3:
					if m==g.WOLF: g.draw_arc(tip,10,0,TAU,12,g.GOLD,3)
					else: _bolt(g,tip,tip+axis.orthogonal()*19,hue)

func _card(g,index,x,y):
	var f=g.free_build
	var offer=f.offers[index]
	var mask=offer[0]
	var id=offer[1]
	var card=g.growth.card(mask,id)
	var hue=g.HUES[mask]
	var focused=index==f.focus
	var rect=Rect2(x-179,y,358,206)
	# Keep the hit area still when switching between keyboard and mouse.
	g.click_area(rect,"growth_take",index)
	var edge=g.GOLD if focused else hue.darkened(0.34)
	g.box(rect,Color("1a304d") if focused else g.PANEL,edge)
	g.draw_rect(Rect2(x-174,y+5,348,43),Color(hue,0.12))
	g.draw_rect(Rect2(x-162,y+12,28,29),g.GOLD if focused else g.INK)
	g.mid(str(index+1),x-148,y+34,20,g.INK if focused else g.GOLD,true)
	g.label(card.name,x-119,y+35,23,g.WHITE,true)
	var shape=id in [g.growth.WIDE,g.growth.FOCUSED]
	var tag="连锁  %d / 3"%id
	if id==g.growth.WIDE: tag="形态 · 范围"
	if id==g.growth.FOCUSED: tag="形态 · 前刺" if mask==g.FOX else "形态 · 直线"
	g.mid(tag,x+108,y+33,17,hue if shape else g.MINT,true)
	var links=g.free_build_art.attack_links(g,mask)
	if links!=null and shape:
		var sub=g.pair[1-g.pair.find(mask)]
		var link=links.rule(sub,id)
		_preview(g,mask,id,Vector2(x,y+86))
		g.mid(card.tip,x,y+143,17,g.WHITE if focused else g.PALE)
		g.draw_rect(Rect2(x-172,y+151,344,48),Color(g.HUES[sub],0.09))
		var trigger=g.free_build_art.link_trigger(g,mask,id)
		g.mid(trigger+"  →  "+g.MASKS[sub]+" · "+link.name,x,y+170,16,g.HUES[sub],true)
		g.mid(("下刀 · " if mask==g.FOX else "")+link.tip,x,y+192,16,g.WHITE)
	else:
		_preview(g,mask,id,Vector2(x,y+105))
		g.mid(card.tip,x,y+186,18,g.WHITE if focused else g.PALE)
	if focused:
		g.diamond(Vector2(x,y+203),7,g.GOLD)
		g.diamond(Vector2(x,y+203),3,g.INK)

func _row(g,start,count,y):
	var f=g.free_build
	var mask=f.offers[start][0]
	var hue=g.HUES[mask]
	var x=640-(count-1)*196
	var left=x-179
	var names=PackedStringArray()
	for id in g.growth.owned[mask]:
		names.append(g.growth.card(mask,id).name)
	var line="尚未强化" if names.is_empty() else "已选    "+"  /  ".join(names)
	# A short row can have three previous upgrades. Centre the cards
	# independently of the heading so the full list always fits.
	var header=minf(300,left)
	g.label(g.MASKS[mask]+("  ·  上场" if g.current()==mask else "  ·  后备"),header,y-14,20,hue,true)
	g.label(line,header+158,y-14,17,g.PALE)
	for j in count: _card(g,start+j,x+j*392,y)
	if count>1 and f.offers[start][1]==g.growth.WIDE and f.offers[start+1][1]==g.growth.FOCUSED:
		var middle=Vector2(x+196,y+103)
		g.diamond(middle,19,g.INK)
		g.mid("或",middle.x,middle.y+6,17,g.GOLD,true)

func _choice(g,last):
	var f=g.free_build
	var choice=f.offers[f.focus]
	var mask=choice[0]
	var id=choice[1]
	var text=g.MASKS[mask]+" · "+g.growth.card(mask,id).name
	if last:
		text+="    /    本局最后一次强化，选好后将带入首领战"
	elif id in [g.growth.WIDE,g.growth.FOCUSED]:
		var other=g.growth.FOCUSED if id==g.growth.WIDE else g.growth.WIDE
		var excluded=g.growth.card(mask,other).name
		text+="    /    本局放弃「"+excluded+"」，仍可搭配连锁强化"
	else:
		if id==3: text+="    /    完成这条连锁"
		else: text+="    /    下次可选「"+g.growth.card(mask,id+1).name+"」"
		if g.growth.WIDE not in g.growth.owned[mask] and g.growth.FOCUSED not in g.growth.owned[mask]:
			text+="，仍可选择形态"
	if mask==g.FOX and id in [g.growth.WIDE,g.growth.FOCUSED]:
		text+="    ·    留印后走位，下一刀收回刀印"
	if mask==g.WOLF:
		if g.ferry.active:
			if id==g.growth.WIDE: text+="    ·    近身集火，点灯后扇形扫敌"
			if id==g.growth.FOCUSED: text+="    ·    纵列回燃，点灯后沿直线重击"
		else:
			if id==g.growth.WIDE: text+="    ·    贴近敌人，让多弹命中同一目标"
			if id==g.growth.FOCUSED: text+="    ·    瞄准纵列，从第三敌向第一敌回燃"
	if mask==g.STAG:
		if g.grass_wire.active:
			if id==g.growth.WIDE: text+="    ·    萤草雷网可向两侧跳雷"
			if id==g.growth.FOCUSED: text+="    ·    借草也能折射，雷网向两端延长"
		elif id==g.growth.FOCUSED:
			text+="    ·    借柱或假身直击 %d 敌也能折向旁敌"%int(g.stag_links.rules.relay_count)
	g.mid(text,640,641,19,g.GOLD,true)

func draw(g):
	var f=g.free_build
	if f.offers.is_empty(): return
	g.draw_rect(g.SCREEN,Color("030919b8"))
	g.label("普 攻 强 化",68,59,33,g.WHITE,true)
	g.mid("每次选一张    ·    每副面具的两种形态二选一，连锁可另选",640,55,19,g.PALE)
	var total=0
	for m in g.pair: total+=g.growth.owned[m].size()
	var limit=0
	for events in f.rules.rewards: limit+=events.size()
	g.label("第 %d / %d 次"%[total+1,limit],1084,56,21,g.GOLD,true)
	g.draw_rect(Rect2(68,77,1144,2),g.BLUE)
	var split=1
	while split<f.offers.size() and f.offers[split][0]==f.offers[0][0]: split+=1
	var two=split<f.offers.size()
	_row(g,0,split,125 if two else 248)
	if two:
		_row(g,split,f.offers.size()-split,388)
	else:
		var done=g.pair[1] if g.pair[0]==f.offers[0][0] else g.pair[0]
		var names=PackedStringArray()
		for id in g.growth.owned[done]: names.append(g.growth.card(done,id).name)
		g.mid(g.MASKS[done]+" 已满    ·    "+"  /  ".join(names),640,526,18,g.HUES[done],true)
	_choice(g,total+1>=limit)
	var keys="1 – %d"%f.offers.size() if f.offers.size()>1 else "1"
	var move="← → 选牌     ↑ ↓ 换面具" if two else "← → 选牌"
	g.draw_rect(Rect2(69,655,1142,2),g.BLUE)
	g.label("战斗已暂停",72,691,17,g.PALE)
	g.mid("左键或 "+keys+" 选取     ·     "+move+"     ·     Enter 确认",563,691,18,g.WHITE,true)
	g.diamond(Vector2(964,684),6,g.MINT)
	g.label("V 或右键试打",987,692,21,g.MINT,true)
