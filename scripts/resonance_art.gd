extends RefCounted

# Same motion and field sizes as the combat resolver. The preview stays below
# enemy telegraphs and does not query RNG or modify the current targets.
func preview(g,dir):
	var end=g.dash_end(dir)
	if g.hero.is_equal_approx(end): return
	var rule=g.bond.combo(g)
	var color=Color(g.GOLD,0.68)
	var kind=g.pair.min()*10+g.pair.max()
	var side=dir.orthogonal()
	# Two colored fletchings indicate a banked charge even on short dashes.
	for i in 2:
		var edge=side*(1 if i==0 else -1)
		var p=g.hero+dir*34+edge*10
		g.draw_line(p,p-dir*9+edge*6,g.INK,7)
		g.draw_line(p,p-dir*9+edge*6,g.HUES[g.pair[i]],4)
	g.draw_dashed_line(g.hero+dir*18,end,color,2,7)
	for signum in [-1,1]:
		g.draw_line(end,end-dir*12+side*signum*9,color,3)
	match kind:
		1,23:
			for signum in [-1,1]:
				var offset=side*rule.width*signum
				g.draw_dashed_line(g.hero+offset,end+offset,Color(color,0.45),2,8)
			if kind==23:
				for p in [g.hero,end]: g.draw_arc(p,rule.radius,0,TAU,24,Color(color,0.4),2)
		2,13:
			g.draw_arc(end,rule.radius,0,TAU,40,Color(color,0.45),2)
		3:
			var target=g.nearest(end,rule.radius)
			if target!=null:
				g.draw_dashed_line(end,target.p,Color(g.HUES[g.STAG],0.68),2,7)
				g.draw_arc(target.p,target.r+6,0,TAU,20,color,2)
		12:
			var half=deg_to_rad(rule.degrees)*0.5
			g.draw_arc(end,rule.radius,dir.angle()-half,dir.angle()+half,32,color,2)
			for signum in [-1,1]:
				g.draw_dashed_line(end,end+dir.rotated(half*signum)*rule.radius,Color(color,0.43),2,8)

func _sigil(g,p,a,b,name_text,alpha):
	var at=Vector2(clampf(p.x,88,1192),clampf(p.y-91 if p.y>188 else p.y+96,104,590)).round()
	g.draw_rect(Rect2(at-Vector2(77,15),Vector2(154,30)),Color(g.INK,alpha*0.93))
	g.draw_rect(Rect2(at-Vector2(73,17),Vector2(73,3)),Color(g.HUES[a],alpha))
	g.draw_rect(Rect2(at-Vector2(0,17),Vector2(73,3)),Color(g.HUES[b],alpha))
	for m in [a,b]:
		g.sprite(g.players[m],at+Vector2(-58 if m==a else 58,-1),2,Color(g.WHITE,alpha),m==b)
	g.mid(name_text,at.x,at.y+7,19,Color(g.GOLD,alpha),true)

func draw_fx(g,f):
	var t=clampf(1-f.t/f.life,0,1)
	var alpha=minf(1,(1-t)*4)
	var kind=int(f.r)
	var a=int(kind/10)
	var b=kind%10
	var p=f.to
	var forward=Vector2.from_angle(f.a)
	var side=forward.orthogonal()
	var rule=g.bond.combo(g)
	_sigil(g,p,a,b,f.text,alpha)
	if g.subtle: return
	var main=Color(g.HUES[a],1-t)
	var accent=Color(g.HUES[b],1-t)
	match kind:
		1:
			# Alternating shards break away from the path of the blade.
			for i in 12:
				var offset=side*(1 if i%2 else -1)
				var root=f.p.lerp(p,(i+0.5)/12.0)+offset*(8+34*t)
				g.draw_line(root,root+offset*(10+i%3*5)*(1-t)-forward*12,main,5)
				g.diamond(root,6,accent if i%3==0 else main)
		2:
			for i in 2:
				for j in 22:
					var phase=j/22.0
					var angle=PI*i+t*7+phase*3.7
					var r=rule.core*0.4+rule.radius*0.8*phase*(1-t)
					g.diamond((p+Vector2.from_angle(angle)*r).round(),4+phase*4,main if i==0 else accent)
		3:
			for i in 6:
				var axis=Vector2.from_angle(i*TAU/6)
				var tip=p+axis*(36+t*42)
				g.draw_line(p+axis*21,tip,main,3)
				for j in [-1,1]:
					g.draw_line(tip,tip-axis.rotated(0.76*j)*13,accent,3)
		12:
			var arc=deg_to_rad(rule.degrees)
			for i in 24:
				var axis=forward.rotated(arc*(i/23.0-0.5))
				var root=p+axis*rule.radius*(0.65+0.35*t)
				g.draw_line(root,root-axis*(8+6*(i%4)),accent,5)
				g.diamond(root,4,main)
		13:
			for i in 8:
				var axis=Vector2.from_angle(i*TAU/8+t*0.4)
				var root=p+axis*rule.radius
				g.draw_line(root,root-axis.rotated(0.53)*23,main,4)
				g.draw_line(root,root-axis.rotated(-0.53)*23,accent,4)
		23:
			for from in [f.p,p]:
				for i in 8:
					var axis=Vector2.from_angle(i*TAU/8)
					g.diamond(from+axis*rule.radius*(0.55+t*0.45),6,main)
			for i in 6:
				g.diamond(f.p.lerp(p,fposmod(t+i/6.0,1)),5,accent)
