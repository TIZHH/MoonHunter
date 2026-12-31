extends RefCounted

const HUES=[Color("91dcff"),Color("5ff4c8"),Color("ffab70")]
const FRAME=Color("09132bf7")

# Share the centre slot with the opening trials. During a long elite fight
# the group hint slides beside the elite instead of replacing its warning.
func draw(g,elite):
	var r=g.night.director.raids
	var live=r.act!=null
	if not r.preview and not live and g.elapsed>=r.until: return false
	var row=r.rows[r.cursor] if r.preview else r.row
	var hue=HUES[row.stage]
	var left=918 if elite else 382
	var width=344 if elite else 516
	var cx=left+width*0.5
	var detail=r.outcome
	var label=""
	var time=""
	var ratio=0.0
	if r.preview:
		var left_time=maxf(0,row.at-g.elapsed)
		time="%.1fs"%(ceilf(left_time*10)*0.1)
		detail=row.tip
		ratio=1.0-left_time/r.rules.preview
	elif live:
		detail=r.hint
		label="%d / %d"%[clampi(r.act.progress(g,r),0,r.goal),r.goal]
		time="%ds"%ceili(maxf(0,row.span-r.age))
		ratio=1.0-r.age/row.span
	else:
		hue=g.MINT if g.elapsed<r.calm else hue
		ratio=(r.until-g.elapsed)/r.rules.result
	g.ui.choice._plate(g,Rect2(left,630,width,75),hue.darkened(0.48))
	g.ui.choice._plate(g,Rect2(left+2,632,width-4,71),FRAME)
	g.diamond(Vector2(left+19,650),6,hue)
	g.label(r.rules.stages[row.stage].name,left+36,656,17,hue,true)
	g.label(row.title,left+91,657,19,g.WHITE,true)
	if label!="": g.mid(label,left+width-108,657,18,hue,true)
	if time!="": g.mid(time,left+width-39,657,18,g.GOLD,true)
	g.mid(detail,cx,687,17 if elite else 18,g.WHITE)
	g.draw_rect(Rect2(left+12,695,width-24,4),Color("314362"))
	g.draw_rect(Rect2(left+12,695,(width-24)*clampf(ratio,0,1),4),hue)
	return true
