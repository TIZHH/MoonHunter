extends RefCounted

const GOLD=Color("ffbe58")
const FIRE=Color("ff7645")
const FRAME=Color("09132bf7")
const HORN=Color("66eaff")

# Repeat the horn silhouette at the incoming edge, on the target and in the
# HUD. A bright notched pointer stays legible against gold manes and crits.
func _crest(g,center,up=false):
	var y=-1 if up else 1
	for outline in [true,false]:
		var half=Vector2(4,5) if outline else Vector2(2,3)
		for side in [-1,1]:
			for i in 4:
				var p=center+Vector2(side*(10-3*i),y*(3*i-3))
				g.draw_rect(Rect2(p-half,half*2),g.INK if outline else HORN)
	g.diamond(center-Vector2(0,4*y),6,g.INK)
	g.diamond(center-Vector2(0,4*y),4,g.WHITE)

func mark(g,e):
	var below=e.p.y<108
	var lift=0 if g.subtle else roundf(sin(g.elapsed*10))
	_crest(g,e.p.round()+Vector2(0,32 if below else -26-lift),below)

# Unlike the gold inward warnings, these mint arrows point outwards along
# the actual opening. Keep them on the floor so hostile shots remain clear.
func _breach(g,s):
	var side=s.gap_side
	var left=clampf((s.gap_until-g.elapsed)/s.rules.scatter.time,0,1)
	var slide=0 if g.subtle else floorf(fposmod((1-left)*3,1)*10)*4
	var opacity=1.0 if g.subtle else minf(1,left*4)
	for i in 4:
		var x=roundf(g.hero.x)+side*(56+42*i+slide)
		if x<g.FIELD.position.x+12 or x>g.FIELD.end.x-12: break
		var center=Vector2(x,roundf(s.gap_y))
		for outline in [true,false]:
			var half=Vector2(5,4) if outline else Vector2(3,2)
			var color=Color(g.INK if outline else g.MINT,opacity)
			for step in 4:
				for dy in [-1,1]:
					var p=center+Vector2(side*(5-3*step),dy*3*step)
					g.draw_rect(Rect2(p-half,half*2),color)

func edges(g,s):
	if s.gap_until>g.elapsed: _breach(g,s)
	if not s.busy(): return
	var marked=s.leader_side(g)
	var lane=s.lane()
	for side in s.preview(g):
		var x=g.FIELD.end.x+12 if side>0 else g.FIELD.position.x-12
		var slide=0 if g.subtle else int(fposmod(g.elapsed*5,1.0)*4)*2
		if side==marked: _crest(g,Vector2(x+side*12,g.FIELD.get_center().y+(45 if lane>0 else -45)))
		for line in [-2,-1,0,1,2]:
			if line*lane<0: continue
			var y=g.FIELD.get_center().y+line*91
			var center=Vector2(x+side*(12-slide),y)
			for step in 5:
				for dy in [-1,1]:
					var p=center+Vector2(side*step*3,dy*step*4)
					g.draw_rect(Rect2(p-Vector2(1,1),Vector2(11,6)),Color("311b2c"))
					g.draw_rect(Rect2(p,Vector2(9,4)),GOLD if step<3 else FIRE)

func draw(g,s,elite):
	var d=g.night.director
	if s.row==null or d.early_returns: return false
	var left=918 if elite else 382
	var width=344 if elite else 516
	var center=left+width*0.5
	var live=s.busy()
	var hue=GOLD if live else g.MINT
	var wings=s.preview(g)
	var marked=s.leader_side(g)
	var target=false
	for e in g.enemies:
		if e.hp>0 and e.get("leader",false):
			target=true
			break
	var title="兽潮退去"
	var incoming="追兵暂停出现"
	var cue="趁机收蓝晶"
	var score="本场击杀 %d"%s.kills
	var remaining=s.row.span+s.rules.breath-s.age
	if live:
		title="兽潮将至" if s.age<0 else "兽潮来袭"
		remaining=-s.age if s.age<0 else s.row.span-s.age
		if s.sent==0: score="第 %d / %d 场"%[s.index+1,s.rules.events.size()]
		incoming="下一批" if s.sent else ""
		var lane=s.lane()
		if wings.is_empty(): incoming="最后一批"
		elif lane!=0:
			var half="上" if lane<0 else "下"
			if wings.size()==2: incoming+=half+"方夹击"
			else: incoming+=("左" if wings[0]<0 else "右")+half+"来敌"
		elif wings.size()==2: incoming+="左右夹击"
		else: incoming+="左侧来敌" if wings[0]<0 else "右侧来敌"
		cue="留出退路"
		if wings.is_empty(): cue="集中火力开路"
		elif lane!=0:
			if s.sent>0 and not g.enemies.is_empty():
				cue="留意下方退路" if lane<0 else "留意上方退路"
			else: cue="向下突围" if lane<0 else "向上突围"
		elif wings.size()==2: cue="向上或向下突围"
		elif s.sent==0: cue="向右拉开距离" if wings[0]<0 else "向左拉开距离"
	elif s.age-s.row.span<d.pressure.rules.return_after and d.pressure.can_return(g):
		remaining=s.row.span+d.pressure.rules.return_after-s.age
		incoming="收回蓝晶"
		cue="留意追兵"
	if marked!=0 and wings.size()==2: cue="击杀%s侧蓝角兽开路"%("左" if marked<0 else "右")
	elif marked!=0 or target: cue="击杀蓝角兽开路"
	if s.gap_until>g.elapsed:
		hue=g.MINT
		cue=incoming if live and not wings.is_empty() else "趁机突围"
		incoming="左侧已散开" if s.gap_side<0 else "右侧已散开"
	g.ui.choice._plate(g,Rect2(left,630,width,75),hue.darkened(0.45))
	g.ui.choice._plate(g,Rect2(left+2,632,width-4,71),FRAME)
	if target or marked!=0: _crest(g,Vector2(left+20,651))
	else: g.diamond(Vector2(left+20,651),6,hue)
	g.label(title,left+36,658,20,hue,true)
	g.mid(score,center+15,657,17,g.WHITE,true)
	g.mid("%.1fs"%(ceilf(maxf(0.0,remaining)*10)*0.1),left+width-43,657,18,hue,true)
	g.mid(incoming+"    "+cue,center,686,17 if elite else 18,g.WHITE)
	var count=s.row.waves.size()
	var step=(width-24.0)/count
	for i in count:
		var color=hue if i<s.sent else Color("435271")
		g.draw_rect(Rect2(left+12+i*step,695,step-3,4),color)
	return true
