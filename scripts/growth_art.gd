extends RefCounted

# Miniatures use the same directions, counts and colours as the actual attacks.
func _bolt(g,a,b,hue):
	var d=(b-a).orthogonal().normalized()*5
	var points=PackedVector2Array([a,a.lerp(b,0.45)+d,a.lerp(b,0.55)-d,b])
	g.draw_polyline(points,hue,5)
	g.draw_polyline(points,g.WHITE,2)

func _preview(g,m,id,p):
	var hue=g.HUES[m]
	var t=0.6 if g.subtle else fposmod(g.clock_time*0.83,1.0)
	var start=p+Vector2.LEFT*70
	g.sprite(g.players[m],start,3)
	p.x+=24
	if id==0:
		match m:
			g.CROW,g.WOLF:
				var rule=g.growth.card(m,id)
				for j in int(rule.count):
					var axis=Vector2.RIGHT.rotated((j-(rule.count-1)*0.5)*rule.spread)
					var tip=start+axis*(65+68*t)
					g.draw_line(start+axis*24,tip,Color(hue,0.38),3)
					g.draw_line(tip-axis*16,tip,hue,4)
					g.diamond(tip,5,g.WHITE)
			g.FOX:
				for i in 3:
					g.draw_arc(start,44-i*4,t*TAU,t*TAU+5.1,28,g.WHITE if i==0 else Color(hue,0.7),3)
			g.STAG:
				for j in [-1,0,1]:
					var target=p+Vector2(40-abs(j)*22,j*34)
					_bolt(g,start+Vector2.RIGHT*18,target,hue)
					g.diamond(target,5,g.WHITE)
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

func draw(g):
	var f=g.free_build
	g.draw_rect(g.SCREEN,Color("030919b8"))
	g.mid("普 攻 强 化",640,79,38,g.WHITE,true)
	g.ornament(640,106,162)
	var total=0
	for m in g.pair: total+=g.growth.owned[m].size()
	g.mid("第 %d / 6 次    ·    任选一张，本局仅强化对应面具    ·    战斗已暂停"%(total+1),640,146,19,g.PALE)
	for i in f.offers.size():
		var offer=f.offers[i]
		var m=offer[0]
		var id=offer[1]
		var card=g.growth.card(m,id)
		var center=640+(i-(f.offers.size()-1)*0.5)*302
		var active=i==f.focus
		var y=177 if active else 187
		var rect=Rect2(center-143,y,286,330)
		g.click_area(rect,"growth_take",i)
		var hue=g.HUES[m]
		g.box(rect,Color("1b304c") if active else g.PANEL,g.GOLD if active else hue)
		g.draw_rect(Rect2(center-137,y+6,274,45),Color(hue,0.11))
		g.label(str(i+1),center-118,y+35,22,g.GOLD,true)
		g.mid(g.MASKS[m]+(" · 上场" if g.current()==m else " · 后备"),center,y+35,19,hue,true)
		_preview(g,m,id,Vector2(center,y+106))
		g.mid(card.name,center,y+184,28,g.WHITE,true)
		var lines=card.tip.split("，",false,1)
		for j in lines.size():
			g.mid(lines[j],center,y+223+j*29,18,g.PALE)
		var hint="独立改造" if id==0 else ("路线终点" if id==3 else "解锁  ·  "+g.growth.card(m,id+1).name)
		g.draw_rect(Rect2(center-115,y+274,230,2),g.BLUE)
		g.mid(hint,center,y+308,17,g.GOLD if active else hue,true)
	for j in 2:
		var m=g.pair[j]
		var names=[]
		for id in g.growth.owned[m]: names.append(g.growth.card(m,id).name)
		g.mid(g.MASKS[m]+"     "+("尚未强化" if names.is_empty() else "   /   ".join(names)),640,562+j*34,18,g.HUES[m],true)
	g.mid("点击卡片或按对应数字选择     ·     ←  →  切换     Enter 确认",640,663,19,g.WHITE,true)
