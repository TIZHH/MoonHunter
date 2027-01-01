extends RefCounted

# The strip and the expanded sheet use the same icons and the same weapon
# readout as the upgrade cards. Neither UI owns a copy of the build.
const CORE=["damage","haste","crit","move"]
const CYAN=Color("7cdcff")
const INK=Color("080f22")
const STEEL=Color("304668")
const GROUP_COLORS=[Color("ff967f"),CYAN,Color("76f0c5")]
const STRIP=Rect2(16,640,344,64)
const GRID=Vector2(228,166)
const STEP=Vector2(150,98)
const TILE=Vector2(138,86)
const SKULL=[
	"....####....",
	"..##wwww##..",
	".#wwwwwwcc#.",
	"#wwwwwwwwcc#",
	"#wwwwwwwwcc#",
	"#cc##ww##cc#",
	"#c###cc###a#",
	".#ccaaaaaa#.",
	"..#aa##aa#..",
	"...#aaaa#...",
	"...#a#a##...",
	"....####...."
]

var _skull
var _focus=Vector2i.ZERO
var _pointer=Vector2.INF

func reset():
	_focus=Vector2i.ZERO
	_pointer=Vector2.INF

func _meter(g,x,tint,ratio):
	var width=184
	g.draw_rect(Rect2(x-2,36,width+4,18),STEEL)
	g.draw_rect(Rect2(x,38,width,14),INK)
	var fill=roundi((width-4)*clampf(ratio,0,1))
	if fill>0:
		g.draw_rect(Rect2(x+2,40,fill,10),tint.darkened(0.27))
		g.draw_rect(Rect2(x+2,40,fill,7),tint)
		g.draw_rect(Rect2(x+2,40,fill,2),tint.lightened(0.43))
	for i in range(1,5):
		g.draw_rect(Rect2(x+roundf(i*width/5.0),40,2,10),Color(INK,0.43))

const SKILLS={"pin":"重击连射","relay":"逐猎连射","crescent":"月刃召回","lance":"远月召回",
	"breach":"破门轰击","focus":"压枪轰击","crossfire":"交叉轰击",
	"volley":"连续射击","star":"星跃速射","moon":"召回速射"}

func skill_icon(g):
	for id in SKILLS:
		if g.firearm.profile[id]: return id
	return "shock" if g.solo_id==1 else "rush"

func _skill(g):
	var weapon=g.firearm.profile
	var icon=skill_icon(g)
	var title=SKILLS.get(icon,weapon.skill)
	var at=Vector2(958,34)
	var ready=g.card_cd<=0
	var hue=g.MINT if ready else CYAN
	var progress=clampf(1.0-g.card_cd/weapon.cooldown,0,1)
	g.draw_circle(at,32,INK)
	if ready and not g.subtle:
		g.draw_circle(at,31,Color(hue,0.16+0.05*sin(g.elapsed*4)))
	g.draw_circle(at,23,Color("10233a"))
	g.sprite(g.ui.choice._stamp(icon),at,2,Color.WHITE if ready else Color("97aacc"))
	# Leave narrow ticks between quarters, keeping the readout visible
	# even when the timer is almost full and the icon is still dimmed.
	for i in 4:
		var start=(i-1)*PI/2+0.045
		var span=PI/2-0.09
		g.draw_arc(at,27,start,start+span,12,STEEL,4)
		var part=clampf(progress*4-i,0,1)
		if part>0: g.draw_arc(at,27,start,start+span*part,12,hue,4)
	if not ready:
		g.diamond(at+Vector2.UP.rotated(progress*TAU)*27,4,g.WHITE)
	g.ui.choice._plate(g,Rect2(1008,18,34,34),hue if ready else STEEL)
	g.mid("E",1025,42,20,INK if ready else g.PALE,true)
	g.label(title,1056,29,17,g.WHITE,true)
	var state="就绪" if ready else "%.1fs"%(ceilf(g.card_cd*10)/10.0)
	if ready and weapon.lance and g.firearm.bullets.any(func(b): return b.charged and not b.returning):
		state="蓄满"
		hue=g.GOLD
	elif ready and g.firearm.casing!=null:
		state="引爆弹壳"
		hue=g.feedback.TINT.crossfire
	g.label(state,1056,55,19,hue,true)

func hud(g):
	var n=g.night
	var remaining=n.rules.duration-g.elapsed
	g.draw_rect(Rect2(0,0,1280,68),Color("070e20f4"))
	g.draw_rect(Rect2(0,66,1280,2),Color("253653"))
	g.sprite(g.ui.choice._stamp("max_hp"),Vector2(34,34),2)
	g.label(g.run_rules.hunters[g.solo_id],63,29,17,g.PALE,true)
	g.draw_string(g.heavy,Vector2(123,29),"%d / %d"%[g.hp,g.max_life],HORIZONTAL_ALIGNMENT_RIGHT,126,18,g.WHITE)
	_meter(g,64,g.RED,float(g.hp)/g.max_life)
	g.sprite(g.night_art.stamps[0],Vector2(287,34),4)
	g.label("Lv. %d"%n.level,315,29,18,CYAN,true)
	g.draw_string(g.heavy,Vector2(379,29),"%d / %d"%[n.xp,n.need()],HORIZONTAL_ALIGNMENT_RIGHT,121,18,g.WHITE)
	_meter(g,316,CYAN,float(n.xp)/n.need())
	var tint=g.GOLD if remaining<=60 else CYAN
	for side in [-1,1]:
		g.diamond(Vector2(640+side*75,34),4,tint)
		g.draw_line(Vector2(640+side*84,34),Vector2(640+side*109,34),STEEL,2)
	g.mid(g.night_art._clock(remaining),640,46,34,g.GOLD if remaining<=60 else g.WHITE,true)
	if _skull==null: _skull=g.night_art._stamp(SKULL,Color("a795a7"),Color("e0c7b2"),INK)
	g.sprite(_skull,Vector2(796,34),3)
	g.label(g.kills,823,43,23,g.WHITE,true)
	g.draw_rect(Rect2(899,15,2,38),STEEL)
	_skill(g)
	var pause=Rect2(1177,10,82,43)
	var hot=g.click_area(pause,"pause")
	g.ui.choice._plate(g,pause,CYAN if hot else STEEL)
	g.ui.choice._plate(g,pause.grow(-2),Color("1d3350") if hot else Color("101c37"))
	for x in [1208,1222]: g.draw_rect(Rect2(x,22,6,19),g.WHITE if hot else g.PALE)

func _select(g,key):
	var row=0
	for group in g.build.rules.groups.values():
		if key in group:
			_focus=Vector2i(group.find(key),row)
			_pointer=g.hover
			return
		row+=1

func select_strip(g):
	for i in CORE.size():
		if absf(g.hover.x-(58+74*i))<37:
			_select(g,CORE[i])
			break

func strip(g):
	var hot=g.click_area(STRIP,"stats")
	g.ui.choice._plate(g,STRIP,CYAN if hot else STEEL)
	g.ui.choice._plate(g,STRIP.grow(-2),Color("0a1429f5"))
	for i in CORE.size():
		var key=CORE[i]
		var x=58+74*i
		if i>0: g.draw_rect(Rect2(x-37,653,1,38),STEEL)
		if hot and absf(g.hover.x-x)<37:
			_select(g,key)
			g.mid(g.build.catalog[key].name,x,667,16,CYAN,true)
		else: g.sprite(g.ui.choice._stamp(key),Vector2(x,659),2)
		g.mid(g.stat_value(key),x,694,17,g.MINT if g.build.rank(key)>0 else g.WHITE,true)
	g.ui.choice._plate(g,Rect2(320,657,28,30),CYAN if hot else STEEL)
	g.mid("I",334,678,17,INK if hot else g.WHITE,true)

func navigate(dx,dy,hover):
	_focus.x=posmod(_focus.x+dx,6)
	_focus.y=posmod(_focus.y+dy,3)
	_pointer=hover

func _tile(g,r,key,tint,active):
	var rank=g.build.rank(key)
	var center=r.get_center()
	var fill=Color("142440") if rank==0 else INK.lerp(tint,0.13)
	if active:
		g.ui.choice._plate(g,r,tint)
		fill=INK.lerp(tint,0.22)
	g.ui.choice._plate(g,r.grow(-3) if active else r,fill)
	g.sprite(g.ui.choice._stamp(key),center+Vector2(0,-16),2)
	if rank>0: g.label("×%d"%rank,r.position.x+10,r.position.y+20,14,tint,true)
	var value=g.stat_value(key)
	if key=="regen": value+=" / 10s"
	g.mid(value,center.x,center.y+26,21,tint if rank>0 else g.WHITE,true)

func stats(g):
	g.box(Rect2(108,72,1064,578))
	g.solo_art.draw_portrait(g,g.solo_id,Vector2(170,118),1)
	g.mid(g.run_rules.hunters[g.solo_id]+"   /   "+g.ui._weapon_name(g),640,131,28,g.WHITE,true)
	g.label("Lv. %d"%g.night.level,1058,126,20,CYAN,true)
	if _pointer!=g.hover:
		_pointer=g.hover
		var pointer=(_pointer-GRID)/STEP
		if Rect2(0,0,6,3).has_point(pointer):
			var cell=Vector2i(pointer)
			if Rect2(GRID+Vector2(cell)*STEP,TILE).has_point(_pointer): _focus=cell
	var row=0
	var selected=""
	for name in g.build.rules.groups:
		var tint=GROUP_COLORS[row]
		var y=GRID.y+row*STEP.y
		g.mid(name,173,y+50,20,tint,true)
		var keys=g.build.rules.groups[name]
		for i in keys.size():
			var active=_focus==Vector2i(i,row)
			if active: selected=keys[i]
			_tile(g,Rect2(GRID+Vector2(i,row)*STEP,TILE),keys[i],tint,active)
		row+=1
	var card=g.build.catalog[selected]
	var hue=GROUP_COLORS[_focus.y]
	g.ui.choice._plate(g,Rect2(140,466,1000,62),Color("0a1227"))
	g.sprite(g.ui.choice._stamp(selected),Vector2(174,497),2)
	g.label(card.name,212,504,20,hue,true)
	g.label(card.tip,348,504,18,g.WHITE)
	var next=g.stat_value(selected)
	if g.build._available(card): next+="   →   "+g.stat_value(selected,1)
	else: next+="   MAX"
	g.draw_string(g.heavy,Vector2(752,505),next,HORIZONTAL_ALIGNMENT_RIGHT,354,20,hue)
	g.button(Rect2(484,551,312,56),"返回   Esc","pause",0,true)
