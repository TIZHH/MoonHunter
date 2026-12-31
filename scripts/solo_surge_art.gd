extends RefCounted

const GOLD=Color("ffbe58")
const FIRE=Color("ff7645")
const FRAME=Color("09132bf7")

func _next(g,s):
	if s.sent>=s.row.waves.size(): return []
	return s.sides(g,s.row.waves[s.sent][1])

# Draw under actors, shots and attack warnings. The marks sit outside the
# walkable rectangle, so the centre of a formation stays readable.
func edges(g,s):
	if not s.busy(): return
	for side in _next(g,s):
		var x=g.FIELD.end.x+12 if side>0 else g.FIELD.position.x-12
		var slide=0 if g.subtle else int(fposmod(g.elapsed*5,1.0)*4)*2
		for line in [-2,-1,0,1,2]:
			var y=g.FIELD.get_center().y+line*91
			var center=Vector2(x+side*(12-slide),y)
			for step in 5:
				for dy in [-1,1]:
					var p=center+Vector2(side*step*3,dy*step*4)
					g.draw_rect(Rect2(p-Vector2(1,1),Vector2(11,6)),Color("311b2c"))
					g.draw_rect(Rect2(p,Vector2(9,4)),GOLD if step<3 else FIRE)

func draw(g,s,elite):
	if s.row==null: return false
	var left=918 if elite else 382
	var width=344 if elite else 516
	var center=left+width*0.5
	var live=s.busy()
	var hue=GOLD if live else g.MINT
	var wings=_next(g,s)
	var title="兽潮退去"
	var hint="追兵暂停出现    趁机收蓝晶"
	var score="本场击杀 %d"%s.kills
	var remaining=s.row.span+s.rules.breath-s.age
	if live:
		title="兽潮将至" if s.age<0 else "兽潮来袭"
		remaining=-s.age if s.age<0 else s.row.span-s.age
		if s.sent==0:
			score="第 %d / %d 场"%[s.index+1,s.rules.events.size()]
			if wings.size()==2: hint="左右夹击    向上或向下突围"
			elif wings[0]<0: hint="左侧来敌    向右拉开距离"
			else: hint="右侧来敌    向左拉开距离"
		elif wings.is_empty(): hint="最后一批    集中火力开路"
		elif wings.size()==2: hint="下一批左右夹击    向上或向下突围"
		elif wings[0]<0: hint="下一批从左侧来    留出退路"
		else: hint="下一批从右侧来    留出退路"
	g.ui.choice._plate(g,Rect2(left,630,width,75),hue.darkened(0.45))
	g.ui.choice._plate(g,Rect2(left+2,632,width-4,71),FRAME)
	g.diamond(Vector2(left+20,651),6,hue)
	g.label(title,left+36,658,20,hue,true)
	g.mid(score,center+15,657,17,g.WHITE,true)
	g.mid("%.1fs"%(ceilf(maxf(0.0,remaining)*10)*0.1),left+width-43,657,18,hue,true)
	g.mid(hint,center,686,17 if elite else 18,g.WHITE)
	var count=s.row.waves.size()
	var step=(width-24.0)/count
	for i in count:
		var color=hue if i<s.sent else Color("435271")
		g.draw_rect(Rect2(left+12+i*step,695,step-3,4),color)
	return true
