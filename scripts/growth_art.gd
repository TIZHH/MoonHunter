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
			if j==count-1 and g.growth.night_level==0:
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

func _night_preview(g,m,id,start,p,t):
	var hue=g.HUES[m]
	var rule=g.growth.card(m,id)
	var at=p+Vector2(14,0)
	var flash=t>=0.5 or g.subtle
	if m==g.STAG:
		var r=36 if id==1 else 24
		g.draw_circle(at,r,Color(hue,0.13))
		g.draw_arc(at,r,0,TAU,32,hue,2)
		g.sprite(g.mobs[0],at,2)
		_bolt(g,at+Vector2(-7,-43),at,hue)
		if id==1: g.draw_arc(at,24,0,TAU,24,Color(g.WHITE,0.45),1)
		if id==2 and flash:
			_bolt(g,at+Vector2(25,-43),at,g.WHITE)
			g.mid("×2",at.x+58,at.y+7,18,g.WHITE,true)
		if id==3:
			var tower=at+Vector2(-58,10)
			g.draw_rect(Rect2(tower.x-6,tower.y-16,12,32),hue)
			g.diamond(tower+Vector2.UP*16,9,g.WHITE)
			if flash: _bolt(g,tower+Vector2.UP*16,at,g.GOLD)
		return
	var tip=(start+Vector2.RIGHT*22).lerp(at,minf(1,t*2))
	g.sprite(g.mobs[0],at,2,Color("ffe5c1") if flash else g.WHITE)
	if m==g.CROW:
		g.draw_line(tip-Vector2(25,0),tip,hue,4)
		g.diamond(tip,5,g.WHITE)
		for j in 3:
			var side=at+Vector2(19+j*7,-8+j*7)
			g.draw_line(side,side+Vector2(14,0),g.MINT,3)
		if id==3:
			g.draw_rect(Rect2(at.x-19,at.y-28,38,5),g.INK)
			g.draw_rect(Rect2(at.x-19,at.y-28,38*rule.threshold,5),g.RED)
	else:
		for j in 3:
			var lane=tip+Vector2(-10*abs(j-1),8*(j-1))
			g.draw_line(lane-Vector2(15,0),lane,g.GOLD,3)
		for j in 3:
			var h=19+5*sin(t*TAU+j*4)
			g.draw_rect(Rect2(at.x-9+6*j,at.y-h,6,h),g.FLAME)
			g.draw_rect(Rect2(at.x-8+6*j,at.y-h,4,h*0.5),g.GOLD)
	if flash:
		var tag=""
		if id==1: tag="+%.1f 秒"%rule.seconds
		elif rule.has("bonus"): tag="+%d%%"%roundi(rule.bonus*100)
		else: tag="+%d"%rule.damage
		g.mid(tag,at.x+67,at.y+6,17,g.MINT if id==1 else g.GOLD,true)

# Show the partner stepping in for upgrades triggered by an assist.
func _support(g,m,id,p,t):
	var hue=g.HUES[m]
	var start=p+Vector2(-80,0)
	var at=p+Vector2(64,0)
	var k=0.82 if g.subtle else minf(1,t*1.5)
	var tip=start.lerp(at,k)
	if id==6:
		var ally=g.pair[1-g.pair.find(m)]
		g.sprite(g.players[ally],start+Vector2(-28,-18),2,Color(g.HUES[ally],0.75))
		g.diamond(start+Vector2(-28,7),6,g.GOLD)
	if m==g.FOX:
		g.sprite(g.mobs[0],p,2)
		for j in 3:
			g.sprite(g.players[m],start.lerp(tip,j/3.0),2,Color(hue,0.28))
		g.sprite(g.players[m],tip,3)
		g.draw_line(start,tip,hue,3)
		g.draw_line(tip+Vector2(-13,20),tip+Vector2(13,-20),g.WHITE,4)
		if id==7: g.draw_line(tip+Vector2(-13,-20),tip+Vector2(13,20),g.GOLD,4)
		if id==6: g.mid("冷却 ↓",at.x+32,p.y+6,16,g.MINT,true)
		return
	g.sprite(g.players[m],start,3)
	g.sprite(g.mobs[0],at,2)
	if m==g.STAG:
		var tower=p+Vector2(-24,10)
		for j in (2 if id>5 else 1):
			var stem=tower+Vector2.RIGHT*j*132
			g.draw_rect(Rect2(stem.x-5,stem.y-17,10,28),hue)
			g.diamond(stem+Vector2.UP*17,10,g.GOLD)
			g.diamond(stem+Vector2.UP*17,5,g.WHITE)
			if id!=7: _bolt(g,stem+Vector2.UP*17,at,hue)
		if id==7: _bolt(g,tower+Vector2.UP*17,tower+Vector2(132,-17),hue)
		if id==5:
			var boost=roundi(100*(g.growth.card(m,id).haste-1))
			g.mid("+%d%%"%boost,at.x,p.y-20,16,g.MINT,true)
	elif m==g.CROW:
		for j in (3 if id==5 else (2 if id==7 else 1)):
			var end=tip+Vector2(-21*j,5*j)
			g.draw_line(end-Vector2(16,0),end,hue,4)
			g.diamond(end,5,g.WHITE)
		if id>=6: g.draw_arc(start,25,-1.4,1.4,16,g.GOLD,3)
	else:
		for j in range(-2,3):
			var bullet=tip+Vector2(-5*absi(j),j*5)
			g.draw_line(bullet-Vector2(12,0),bullet,g.GOLD,3)
		if id==7:
			g.draw_arc(at,23,0,TAU,20,g.FLAME,3)
			g.diamond(at+Vector2.UP*19,9,g.GOLD)

# On a reserve-only card the other hunter is the one in front.
func _special(g,m,id,p,t):
	var rule=g.growth.card(m,id)
	var ally=g.pair[1-g.pair.find(m)]
	var hue=g.HUES[m]
	var start=p+Vector2.LEFT*87
	var target=p+Vector2.RIGHT*51
	var k=1.0 if g.subtle else minf(1.0,t*1.7)
	if id>=10:
		var sub=m if id==11 else ally
		g.sprite(g.players[sub],start+Vector2(-32,-20),2,Color.WHITE)
		g.diamond(start+Vector2(-32,6),5,g.HUES[sub])
	g.sprite(g.players[ally if id==11 else m],start,3)
	if m==g.FOX and id!=9: target.x-=47
	if m==g.WOLF and id==8: target.x-=49-32*maxf(0,k-0.5)
	var tip=start.lerp(target,k)
	if m!=g.STAG or id!=9: g.sprite(g.mobs[0],target,2,g.WHITE if k>=0.9 else Color("b2afc5"))
	if id==11:
		g.draw_dashed_line(start+Vector2.RIGHT*22,tip,Color(g.HUES[ally],0.6),2,6)
		if k<0.9: return
		match m:
			g.CROW:
				for j in 3:
					var at=target+Vector2(19+j*6,-6+7*j)
					g.draw_line(at,at+Vector2(17,0),hue,4)
			g.FOX: g.mid("−%.1f 秒"%rule.seconds,target.x+68,target.y+6,18,g.MINT,true)
			g.WOLF: _flame(g,target)
			g.STAG:
				var side=target+Vector2(63,-23)
				g.sprite(g.mobs[0],side,2)
				_bolt(g,target,side,hue)
		return
	match m:
		g.CROW:
			var end=target
			if id==9:
				end.x+=73
				for j in 2: g.sprite(g.mobs[0],target+Vector2.RIGHT*(j+1)*36,2)
			if id==10:
				start=target
				end+=Vector2(65,-22)
				g.sprite(g.mobs[0],end,2)
			tip=start.lerp(end,k)
			g.draw_line(start,tip,Color(hue,0.5),2)
			g.draw_line(tip-Vector2.RIGHT*23,tip,hue,4)
			g.diamond(tip,5,g.WHITE)
			if id==8: g.mid("+%d%%"%roundi(100*rule.bonus),target.x+46,target.y+6,17,g.GOLD,true)
		g.FOX:
			if id==9:
				g.draw_line(start,start+Vector2.RIGHT*86,g.PALE,3)
				g.draw_line(start+Vector2.RIGHT*86,target,hue,5)
			if id==10: tip=start.lerp(p+Vector2.RIGHT*99,k)
			g.draw_arc(tip-Vector2(22,0),29,-1.05,1.05,15,hue,7)
			if id==8 and k>0.65:
				g.draw_line(target+Vector2(-16,-20),target+Vector2(16,20),g.GOLD,5)
				g.mid("+%d"%rule.damage,target.x+57,target.y+7,18,g.WHITE,true)
		g.WOLF:
			if id==10:
				for side in [-1,1]:
					var at=target+Vector2(58,side*24)
					g.sprite(g.mobs[0],at,2)
					g.draw_line(target,target.lerp(at,k),g.FLAME,3)
					if k>0.8: _flame(g,at)
			else:
				for j in range(-2,3):
					var bullet=tip+Vector2(-6*absi(j),j*6)
					g.draw_line(bullet-Vector2(11,0),bullet,g.GOLD,3)
				if id==9 and k>=0.8:
					g.draw_arc(target,10+130*(k-0.8),0,TAU,20,g.FLAME,4)
					_flame(g,target)
		g.STAG:
			if id==8:
				g.draw_arc(target,40,0,TAU,24,Color(hue,0.7),2)
				_bolt(g,target+Vector2(-8,-43),target,hue)
				g.mid("+%d%%"%roundi(100*rule.bonus),target.x+69,target.y+5,16,g.GOLD,true)
			else:
				var tower=p+Vector2.RIGHT*7
				g.draw_rect(Rect2(tower.x-5,tower.y-14,10,34),hue)
				g.diamond(tower+Vector2.UP*14,10,g.GOLD)
				if id==9:
					for side in [-1,1]:
						var at=tower+Vector2(side*(71-38*k),side*20)
						g.sprite(g.mobs[0],at,2)
				else:
					g.draw_arc(tower,27,0,TAU*k,20,g.MINT,3)
					g.mid("+%.1f 秒"%rule.seconds,target.x+43,p.y-20,16,g.MINT,true)
					if k>0.85: _bolt(g,tower+Vector2.UP*14,target,hue)

func _flame(g,p):
	g.draw_rect(Rect2(p.x-6,p.y-25,12,18),g.FLAME)
	g.draw_rect(Rect2(p.x-3,p.y-17,6,12),g.GOLD)

func _dart(g,tip,axis,hue):
	var side=axis.orthogonal()
	g.draw_line(tip-axis*29,tip,hue,5)
	g.draw_line(tip-axis*19,tip,g.WHITE,2)
	for s in [-1,1]:
		g.draw_line(tip,tip-axis*9+side*s*5,g.WHITE,3)
		g.draw_line(tip-axis*21,tip-axis*31+side*s*4,hue,3)

func _embers(g,at,hue,k):
	for i in 8:
		var axis=Vector2.from_angle(PI*0.25*i)
		var point=(at+axis*(13+k*(19+6*(i%2)))).round()
		g.draw_rect(Rect2(point-Vector2(2,2),Vector2(4,4)),g.WHITE if i%2 else hue)

# The bolt and bending arrow share a route through the three targets.
# Advance segment by segment so the preview never implies a simultaneous fan.
func _hops(g,p,t,lightning):
	var hue=g.HUES[g.STAG if lightning else g.CROW]
	var prev=p+Vector2(-92,0)
	for i in 3:
		var hit=p+Vector2(-29+i*71,-19 if i%2==0 else 21)
		var k=clampf(t*4-i,0.0,1.0)
		g.draw_dashed_line(prev,hit,Color(hue,0.3),2,6)
		g.sprite(g.mobs[0],hit,2,g.WHITE if k>=1 else Color("adaec9"))
		if i==0 or (i==1 and k>=1): _flame(g,hit)
		var tip=prev.lerp(hit,k)
		if k>0:
			if lightning: _bolt(g,prev,tip,hue)
			else:
				g.draw_line(prev,tip,Color(hue,0.7),3)
				if k<1 or i==2: _dart(g,tip,prev.direction_to(hit),hue)
		if k>=1: g.diamond(hit,4,g.GOLD)
		prev=hit

func _crescent(g,p,side,hue,k):
	var a=PI if side<0 else 0.0
	var r=42+18*k
	g.draw_arc(p,r-6,a-0.79,a+0.79,12,Color(hue,0.35),9)
	g.draw_arc(p,r,a-0.78,a+0.78,12,hue,6)
	g.draw_arc(p,r+2,a-0.56,a+0.56,10,g.WHITE,2)
	g.diamond(p+Vector2.RIGHT*side*r,5,g.WHITE)

func _night_form(g,m,id,p,t):
	var hue=g.HUES[m]
	var hero=p+Vector2.LEFT*113
	var at=p+Vector2.RIGHT*48
	var travel=minf(1,t*1.8)
	if (m==g.CROW and id==13) or (m==g.STAG and id==12):
		_hops(g,p,t,m==g.STAG)
	elif m==g.CROW:
		var end=p+Vector2(125,0)
		var flying_back=t>=0.5
		var k=1-absf(2*t-1)
		for j in 2:
			var mob=p+Vector2(-14+j*79,0)
			g.sprite(g.mobs[0],mob,2)
			if j==0 or t>=0.37: _flame(g,mob)
		for side in [-1,1]:
			var line=Vector2(0,side*10)
			var color=g.GOLD if side>0 else hue
			g.draw_line(hero+line,end+line,Color(color,0.38),2)
			if (side>0)==flying_back:
				_dart(g,hero.lerp(end,k)+line,Vector2.LEFT if flying_back else Vector2.RIGHT,color)
		g.draw_arc(end,10,-PI/2,PI/2,10,g.WHITE,3)
	elif m==g.FOX:
		hero=p if id==12 else p+Vector2.LEFT*51
		var old=hero
		if id==13 and t>0.35:
			hero.x-=minf((t-0.35)*200,60)
			g.sprite(g.players[m],old,3,Color(hue,0.46))
		for side in [-1,1]:
			if side<0 and id==13: continue
			var mob=old+Vector2.RIGHT*side*65
			g.sprite(g.mobs[0],mob,2)
			if side>0: _flame(g,mob)
			if id==12 or t<0.5: _crescent(g,old,side,hue,travel)
			elif t>=0.56: _crescent(g,old,side,g.GOLD,(t-0.56)*2)
			else: g.diamond(old,7,g.GOLD)
	elif m==g.WOLF and id==12:
		for j in 3:
			var mob=at+Vector2(25*absi(j-1),25*(j-1))
			g.sprite(g.mobs[0],mob,2)
			if travel>=1: _flame(g,mob)
		if travel<1:
			var tip=hero.lerp(at,travel)
			g.draw_line(tip-Vector2.RIGHT*33,tip,g.FLAME,8)
			g.diamond(tip,11,g.GOLD)
			g.diamond(tip,6,g.WHITE)
		else:
			g.draw_circle(at,39,Color(g.FLAME,0.23))
			g.draw_arc(at,39,0,TAU,20,g.GOLD,3)
			_embers(g,at,g.FLAME,(t-0.55)*2)
	elif m==g.WOLF:
		var w=g.growth.card(m,id).profile
		for side in [-1,0,1]:
			var axis=Vector2.RIGHT.rotated(side*w.spread)
			for distance in [132,205]:
				var mob=hero+axis*distance
				g.sprite(g.mobs[0],mob,1)
				if travel*240>=distance: g.diamond(mob,5,g.GOLD)
			var tip=hero+axis*(34+206*travel)
			g.draw_line(hero,tip,Color(g.FLAME,0.5),3)
			_dart(g,tip,axis,g.FLAME)
	else:
		var r=29+10*fposmod(t*3,1)
		g.draw_circle(at,41,Color(hue,0.14))
		g.draw_arc(at,r,0,TAU,22,hue,2)
		for side in 4: g.diamond(at+Vector2.from_angle(side*PI/2)*41,4,hue)
		for j in 3:
			var mob=at+Vector2.from_angle(j*TAU/3)*24
			g.sprite(g.mobs[0],mob,1)
			_bolt(g,at,mob,hue)
		if t<0.35 or g.subtle: _bolt(g,at-Vector2(12,47),at,g.GOLD)
		g.diamond(at,7,g.WHITE)
	g.sprite(g.players[m],hero,3)

func _preview(g,m,id,p):
	var hue=g.HUES[m]
	var t=0.6 if g.subtle else fposmod(g.clock_time*0.83,1.0)
	if id in [12,13] and g.growth.night_level>0:
		_night_form(g,m,id,p,0.83 if g.subtle else t)
		return
	if id>=8 and g.growth.night_level>0:
		_special(g,m,id,p,t)
		return
	if id>g.growth.FOCUSED and g.growth.night_level>0:
		_support(g,m,id,p,t)
		return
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
	elif g.growth.night_level>0 and m!=g.FOX:
		_night_preview(g,m,id,start,p,t)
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

func _caption(g,text,x,y,width,size,hue,bold=false):
	var font=g.heavy if bold else g.font
	while size>14 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	g.mid(text,x,y,size,hue,bold)

func _card(g,index,x,y,half):
	var f=g.free_build
	var offer=f.offers[index]
	var mask=offer[0]
	var id=offer[1]
	var card=g.growth.card(mask,id)
	var hue=g.HUES[mask]
	var focused=index==f.focus
	var rect=Rect2(x-half,y,half*2,206)
	# Keep the hit area still when switching between keyboard and mouse.
	g.click_area(rect,"growth_take",index)
	var edge=g.GOLD if focused else hue.darkened(0.34)
	g.box(rect,Color("1a304d") if focused else g.PANEL,edge)
	g.draw_rect(Rect2(x-half+5,y+5,half*2-10,43),Color(hue,0.12))
	g.draw_rect(Rect2(x-half+15,y+12,28,29),g.GOLD if focused else g.INK)
	g.mid(str(index+1),x-half+29,y+34,20,g.INK if focused else g.GOLD,true)
	g.label(card.name,x-half+53,y+35,23,g.WHITE,true)
	var shape=g.growth.is_shape(id)
	var tag="连锁  %d / 3"%id
	if id==g.growth.WIDE: tag="形态 · 范围"
	if id==g.growth.FOCUSED: tag="形态 · 前刺" if mask==g.FOX else "形态 · 直线"
	g.mid(tag,x+half-65,y+33,17,hue if shape else g.MINT,true)
	var links=g.free_build_art.attack_links(g,mask)
	_preview(g,mask,id,Vector2(x,y+(87 if shape else 105)))
	var line_width=half*2-20
	var color=g.WHITE if focused else g.PALE
	if links!=null and shape:
		var sub=g.pair[1-g.pair.find(mask)]
		var link=links.rule(sub,id)
		_caption(g,card.tip,x,y+143,line_width,17,color)
		g.draw_rect(Rect2(x-half+7,y+151,half*2-14,48),Color(g.HUES[sub],0.09))
		var trigger=g.free_build_art.link_trigger(g,mask,id,true)
		_caption(g,trigger+"  →  "+g.MASKS[sub]+" · "+link.name,x,y+170,line_width,16,g.HUES[sub],true)
		if focused: _caption(g,g.free_build_art.link_tip(g,link),x,y+192,line_width,16,g.WHITE)
	else:
		_caption(g,card.tip,x,y+186,line_width,18,color)
	if focused:
		g.diamond(Vector2(x,y+203),7,g.GOLD)
		g.diamond(Vector2(x,y+203),3,g.INK)

func _row(g,start,count,y):
	var f=g.free_build
	var mask=f.offers[start][0]
	var hue=g.HUES[mask]
	var stride=392
	var half=179
	var x=640-(count-1)*stride*0.5
	var left=x-half
	var names=PackedStringArray()
	for id in g.growth.owned[mask]:
		names.append(g.growth.card(mask,id).name)
	var line="  ·  ".join(names)
	# A short row can have three previous upgrades. Centre the cards
	# independently of the heading so the full list always fits.
	var header=minf(300,left)
	g.label(g.MASKS[mask]+("  ·  上场" if g.current()==mask else "  ·  后备"),header,y-14,20,hue,true)
	g.label(line,header+158,y-14,17,g.PALE)
	for j in count: _card(g,start+j,x+j*stride,y,half)
	if count>1 and f.offers[start][1]==g.growth.WIDE and f.offers[start+1][1]==g.growth.FOCUSED:
		var middle=Vector2(x+stride*0.5,y+103)
		g.diamond(middle,19,g.INK)
		g.mid("或",middle.x,middle.y+6,16,g.GOLD,true)

func _choice(g):
	var f=g.free_build
	var choice=f.offers[f.focus]
	var mask=choice[0]
	var id=choice[1]
	var text=""
	if id in [g.growth.WIDE,g.growth.FOCUSED]:
		var other=g.growth.FOCUSED if id==g.growth.WIDE else g.growth.WIDE
		text="与「"+g.growth.card(mask,other).name+"」互斥"
	elif id==3: text="完成"+g.MASKS[mask]+"连锁"
	else: text="下次可选「"+g.growth.card(mask,id+1).name+"」"
	g.mid(text,640,641,19,g.GOLD,true)

func _night_card(g,i,x):
	var f=g.free_build
	var mask=f.offers[i][0]
	var id=f.offers[i][1]
	var card=g.growth.card(mask,id)
	var hue=g.HUES[mask]
	var focus=f.focus==i
	var shape=g.growth.is_shape(id)
	var role="上场" if mask==g.current() else "后备"
	var rect=Rect2(x-179,150,358,376)
	g.click_area(rect,"growth_take",i)
	g.box(rect,Color("172c49") if focus else g.PANEL,g.GOLD if focus else hue.darkened(0.36))
	g.draw_rect(Rect2(x-174,155,348,54),Color(hue,0.12))
	g.draw_rect(Rect2(x-160,166,32,32),g.GOLD if focus else g.INK)
	g.mid(str(i+1),x-144,190,22,g.INK if focus else g.GOLD,true)
	g.sprite(g.players[mask],Vector2(x-93,182),2)
	g.label(g.MASKS[mask],x-69,190,22,hue,true)
	g.label(role,x-10,189,17,g.PALE)
	g.mid(card.type,x+118,189,18,g.GOLD if shape else g.MINT,true)
	g.mid(card.name,x,256,30,g.WHITE,true)
	g.draw_rect(Rect2(x-156,273,312,104),Color(g.INK,0.47))
	_preview(g,mask,id,Vector2(x,326))
	_caption(g,card.tip,x,414,326,19,g.WHITE,true)
	g.draw_rect(Rect2(x-153,436,306,1),Color(hue,0.36))
	if id in [12,13]:
		var ui=g.free_build_art
		_caption(g,ui.shape_move(g,mask,id),x,468,324,17,g.PALE)
		_caption(g,ui.shape_reaction(g,mask,id),x,499,324,17,g.MINT,true)
	elif shape:
		var sub=g.pair[1-g.pair.find(mask)]
		var link=g.free_build_art.attack_links(g,mask).rule(sub,id)
		var trigger=g.free_build_art.link_trigger(g,mask,id,true)
		_caption(g,trigger+"  →  "+g.MASKS[sub]+" · "+link.name,x,468,324,17,g.HUES[sub],true)
		_caption(g,g.free_build_art.link_tip(g,link),x,499,324,17,g.PALE)
	else:
		var used=g.growth.learned(mask)
		var limit=int(g.growth.night_rules.path_limit)
		var other=g.MASKS[g.pair[1-g.pair.find(mask)]]
		var who=g.MASKS[mask]
		var hint=""
		if id==5:
			var verb=g.bond.rules.night_reserve[mask].verb
			hint="后备时，搭档放 E 后首次命中追加"+verb
		elif id in [6,10]:
			hint="%s普攻命中 %d 轮，%s就出手"%[who,g.bond.rules.interval,other]
		elif id==11:
			hint="让"+other+"上场，"+who+"留在后备"
		elif mask!=g.current(): hint="按 Q 换"+who+"上场后生效"
		var y=472 if hint.is_empty() else 491
		if not hint.is_empty(): _caption(g,hint,x,464,326,17,g.MINT,true)
		g.label("被动  %d → %d / %d"%[used,used+1,limit],x-135,y+7,17,g.PALE,true)
		for j in limit:
			var at=Vector2(x+31+j*24,y)
			g.diamond(at,8,hue if j<used else (g.GOLD if j==used else g.BLUE))
			if j>=used: g.diamond(at,4,g.INK)
	if focus:
		g.diamond(Vector2(x,524),9,g.GOLD)
		g.diamond(Vector2(x,524),4,g.INK)

func _night(g):
	var f=g.free_build
	var n=f.offers.size()
	var rules=g.growth.night_rules
	g.draw_rect(g.SCREEN,Color("03091969"))
	g.sprite(g.night_art.stamps[1],Vector2(87,78),3)
	g.label("面具强化",120,90,33,g.WHITE,true)
	var can_upgrade=g.night.skills_left(g)
	var info="1 颗金星选一项强化"+("，也可以用来升级 E 技能" if can_upgrade else "，两副面具的 E 已升满")
	g.mid(info,591,86,19,g.PALE)
	if can_upgrade: g.button(Rect2(932,52,282,49),"按 R 查看技能升级","night_e")
	g.draw_rect(Rect2(68,117,1144,2),g.BLUE)
	for i in n:
		_night_card(g,i,640+(2*i-n+1)*196)
	var mask=f.offers[f.focus][0]
	var id=f.offers[f.focus][1]
	var names=PackedStringArray()
	for learned in g.growth.owned[mask]: names.append(g.growth.card(mask,learned).name)
	var text=g.MASKS[mask]+"  ·  "+("尚未强化" if names.is_empty() else "已学   "+"  /  ".join(names))
	if g.growth.is_shape(id):
		text+="     ·     每副面具 %d 种形态，只能选一种"%g.growth.SHAPES.size()
	elif g.growth.learned(mask)+1>=rules.path_limit: text+="     ·     最后一个被动名额"
	g.mid(text,640,573,19,g.HUES[mask],true)
	if g.growth.is_shape(id):
		var cue="换"+g.MASKS[mask]+"上场即可使用" if mask!=g.current() else "选定后，下一轮普攻就会改变"
		if id in [g.growth.WIDE,g.growth.FOCUSED]: cue=g.free_build_art.shape_move(g,mask,id)
		g.mid(cue+"    ·    按 V 免费试打，Tab 对比",640,605,17,g.MINT,true)
	elif g.growth.shape_locked(mask):
		g.mid("当前 %d 级    ·    达到 %d 级且%s学会 %d 个被动后，可选武器形态"%[g.growth.night_level,rules.shape_level,g.MASKS[mask],rules.shape_upgrades],640,605,16,g.PALE)
	elif g.growth.shape_id(mask)>=0:
		g.mid("武器形态已选定，本局保留",640,605,16,g.PALE)
	else: g.mid("武器形态会改变普攻方式，不占被动名额",640,605,16,g.PALE)
	g.draw_rect(Rect2(68,625,1144,2),g.BLUE)
	g.label("已暂停",72,674,17,g.PALE)
	var keys="1 – %d 选取      ·      ← → 选牌      ·      Enter 确认"%n if n>1 else "1 或 Enter 确认"
	g.mid(keys,580,674,19,g.WHITE,true)
	g.label("V 或右键试打",989,675,21,g.MINT,true)

func draw(g):
	var f=g.free_build
	if f.offers.is_empty(): return
	g.draw_rect(g.SCREEN,Color("030919b8"))
	if g.growth.night_level>0:
		_night(g)
		return
	g.label("普 攻 强 化",68,59,33,g.WHITE,true)
	g.mid("选一张立即生效",640,55,20,g.PALE)
	g.button(Rect2(943,18,271,49),"换 %d 点，下波用    R"%f.rules.trade_points,"growth_trade")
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
	_choice(g)
	var keys="1 – %d"%f.offers.size() if f.offers.size()>1 else "1"
	var move="← → 选牌     ↑ ↓ 换面具" if two else "← → 选牌"
	g.draw_rect(Rect2(69,655,1142,2),g.BLUE)
	g.label("已暂停",72,691,17,g.PALE)
	g.mid(keys+" 选取     ·     "+move+"     ·     Enter 确认",563,691,18,g.WHITE,true)
	g.diamond(Vector2(964,684),6,g.MINT)
	g.label("V 或右键试打",987,692,21,g.MINT,true)
