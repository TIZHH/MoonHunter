extends RefCounted

# Half-stamps reflected around the central seam. The troupe shares a painted
# vermilion seal, with indigo brocade on the master and folded paper on the guards.
const INKS={
	"#":"070e20","n":"162143","v":"322456","b":"453d87","l":"8277c5",
	"s":"7d94b4","p":"c0cce1","w":"fff0ca","r":"bb3049","f":"ff604c",
	"o":"975029","y":"ffbf55"
}
const MASTER=[
	"..........##",".........#wy","........#oy#","......##llbb",
	"....##lbbyoy","..##lbbyonnb",".#lllbybnnbb","##bbyownnoyy",
	"#ywyooyywyyw",".###vn#bb#ww","...#rn#nrf#s","..#oyn#nswwr",
	"..#y#v##nswp",".#o##blby###","..#lnbnyrroy",".#lbnbbyvnlo",
	"#bbvyolyvnbb","#vnyolbyvnbb","#noybbnyvnbb","##w#vvnyvnbb",
	".##.##oybblo","....#yonnooy","....###bb###",".......##..."
]
const PAPER=[
	"...##..##","...#w##wr","..#wpwpry",".#wpssswy",
	".#p#n#nwr",".#ssrr#wp","..#pswwps",".##nspww#",
	"#ww###ryr","#pswspwrw",".#s#spsws","..#nwwp#p",
	".#wppp#ry","#wppss#yr","###s##nn#","...#w#...",
	"...##...."
]
var master
var paper

func _stamp(rows):
	var w=rows[0].length()
	var img=Image.create(w*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var key=rows[y][x]
			if key==".": continue
			var color=Color(INKS[key])
			img.set_pixel(x,y,color)
			img.set_pixel(img.get_width()-1-x,y,color)
	return ImageTexture.create_from_image(img)

func _side(f):
	# Keep the control bar below the party when they appear near the top HUD.
	return 1 if f.foe.p.y<178 else -1

func _bar(f):
	return f.foe.p+Vector2(0,_side(f)*44)

func _clasp(f,e):
	return e.p+Vector2(0,_side(f)*38)

func monster(g,e,p,tint):
	if master==null:
		master=_stamp(MASTER)
		paper=_stamp(PAPER)
	if e.k==2:
		g.sprite(master,p,2,tint)
		return
	if not e.has("paper_guard"):
		g.sprite(paper,p,2,tint)
		return
	var f=g.puppet
	var bound=f.phase=="bind" and f.protected(g,e)
	# The folded waist seal fades when the paper loses its protection.
	g.sprite(paper,p,2,tint if bound else tint*Color("b0f6ff"))
	var at=p+Vector2(0,2)
	g.diamond(at,5,g.INK)
	g.diamond(at,3,g.GOLD if bound else g.MINT)

func _cord(g,f,e,i):
	var side=_side(f)
	var start=_bar(f)-f.dir*(12-i*12)
	var end=_clasp(f,e)
	var intact=f.phase=="bind" and f.protected(g,e)
	var t=clampf(f.progress*4,0,1) if f.phase=="stun" else 0.0
	if t>=1 or start.distance_squared_to(end)<4: return
	# The longer strings rise higher, keeping each line visible over the next
	# paper soldier. The ends recoil to both knots when the master is stunned.
	var arch=Vector2(0,side*(30-i*10))
	var last=start
	var hue=g.GOLD if intact else g.HUES[g.CROW]
	if f.phase=="bind":
		if intact: g.draw_line(end,e.p,hue,2)
		else: g.draw_dashed_line(end,e.p,hue,2,4)
	for j in range(1,13):
		var ratio=j/12.0
		var at=start.lerp(end,ratio)+arch*4*ratio*(1-ratio)
		var gap=absf(ratio-0.54)<t*0.55
		if not gap and (intact or j%2):
			g.draw_line(last,at,Color(g.INK,0.85),4)
			g.draw_line(last,at,hue,2)
		last=at
	if not g.subtle and intact:
		var k=fposmod(g.elapsed*1.45+i*0.33,1)
		g.diamond(start.lerp(end,k)+arch*4*k*(1-k),4,g.WHITE)

func draw(g):
	var f=g.puppet
	if f.phase=="idle" or f.foe==null: return
	for i in f.guards.size():
		var e=f.guards[i]
		if e!=null and e.hp>0: _cord(g,f,e,i)
	if f.phase!="bind" or f.foe.hp<=0: return
	var bar=_bar(f)
	var side=_side(f)
	g.draw_line(f.foe.p,bar,g.INK,6)
	g.draw_line(f.foe.p,bar,g.GOLD,2)
	g.draw_rect(Rect2(bar.x-20,bar.y-4,40,9),g.INK)
	g.draw_rect(Rect2(bar.x-18,bar.y-2,36,5),Color("805137"))
	g.draw_rect(Rect2(bar.x-18,bar.y-2,36*(1-f.progress),5),g.GOLD if f.left>0.7 else g.RED)
	for signum in [-1,1]:
		var point=bar+Vector2(signum*18,0)
		g.diamond(point,5,g.INK)
		g.diamond(point,3,g.GOLD)
	# A vermilion tassel distinguishes the controlling end of the formation.
	g.draw_rect(Rect2(bar.x-2,bar.y+side*10-5,4,10),g.RED)
	g.diamond(bar+Vector2(0,side*6),4,g.WHITE)

func _wind(g,f):
	return g.next_card()==g.WIND and g.card_cd<=0 and g.hero.distance_to(f.foe.p)<g.WIND_REACH

func _seal(g,f,e):
	var at=_clasp(f,e)
	if at.distance_to(g.hero)<28: return
	if f.protected(g,e):
		# A padlock survives even at one HP, when the life bar is nearly empty.
		var lit=e.hp<=f.rules.min_hp
		g.draw_rect(Rect2(at.x-7,at.y-5,14,12),g.INK)
		g.draw_rect(Rect2(at.x-5,at.y-9,10,8),g.INK)
		g.draw_rect(Rect2(at.x-4,at.y-8,8,7),g.GOLD,false,2)
		g.draw_rect(Rect2(at.x-5,at.y-3,10,8),g.WHITE if lit else g.GOLD)
		g.draw_rect(Rect2(at.x-1,at.y-1,2,4),g.INK)
		if lit:
			var badge=at+Vector2(-f.dir.x*17,0)
			g.draw_rect(Rect2(badge.x-7,badge.y-10,14,20),g.INK)
			g.mid("1",badge.x,badge.y+6,16,g.GOLD,true)
	else:
		g.diamond(at,9,g.INK)
		for i in 3:
			var d=Vector2.UP.rotated(PI*i/3)*7
			g.draw_line(at-d,at+d,g.HUES[g.CROW],2)
		g.diamond(at,3,g.WHITE)

func _exposed(g,f,e):
	if e==null or e.hp<=0: return
	var at=_clasp(f,e)
	if at.distance_to(g.hero)<27: return
	var separation=4 if g.subtle else 4+roundf((1-f.progress)*5)
	for signum in [-1,1]:
		var half=at+Vector2(signum*separation,0)
		g.diamond(half,6,g.INK)
		g.diamond(half,4,g.MINT)
	g.draw_line(at+Vector2(-4,7),at+Vector2(4,-7),g.INK,5)
	g.draw_line(at+Vector2(-4,7),at+Vector2(4,-7),g.WHITE,2)

func overlay(g):
	var f=g.puppet
	if f.phase=="idle" or f.foe==null: return
	if f.phase=="stun":
		_exposed(g,f,f.foe)
		for e in f.guards: _exposed(g,f,e)
		return
	if f.foe.hp<=0: return
	for e in f.guards:
		if e!=null and e.hp>0: _seal(g,f,e)
	# Keep the crosshair outside the silhouette, clear of health and ice pips.
	var hue=g.MINT if _wind(g,f) else g.GOLD
	for signum in [-1,1]:
		var at=f.foe.p+Vector2(signum*24,0)
		if at.distance_to(g.hero)<28: continue
		for dir in [-1,1]:
			var point=at+Vector2(signum*7,dir*8)
			g.draw_line(at,point,g.INK,6)
			g.draw_line(at,point,hue,3)

func _tip(g,f):
	if _wind(g,f): return "牵偶师已在范围内 · 按 E 聚风断阵"
	var ahead=0
	var at_floor=false
	for e in f.guards:
		if e==null or e.hp<=0: continue
		if not f.protected(g,e): return "冰蓝虚线 · 击杀冻结的纸兵断阵"
		if e.hp<=f.rules.min_hp: at_floor=true
		if (e.p-g.hero).dot(f.dir)>0: ahead+=1
	if at_floor and f.left<1.4: return "金锁保住 1 血 · 快断线，否则纸兵会回半血"
	if ahead==0: return "已越过纸兵 · 瞄准牵偶师，击杀断阵"
	var mask=g.current()
	var w=g.next_weapon()
	if mask==g.FOX and 1 in g.growth.owned[g.FOX]:
		return "靠近挥刀 · 飞月剑气穿过纸兵再打中牵偶师"
	if mask==g.STAG and w.get("beam",false):
		return "贯雷束 · 对准整排，穿过纸兵击中牵偶师"
	if mask in [g.CROW,g.WOLF] and w.get("pierce",1)>ahead:
		return "穿云箭 · 瞄准整排，穿过纸兵击中牵偶师" if mask==g.CROW and w.get("focused",false) else "同一发穿过纸兵再击中牵偶师"
	if mask==g.CROW and 1 in g.growth.owned[g.CROW]:
		return "寒冰爆破 · 连射前排，击杀冻住的纸兵断阵"
	if g.next_card()==g.WIND and g.card_cd<=0:
		return "金线保住纸兵 · 靠近牵偶师按 E 聚风"
	if mask in [g.CROW,g.WOLF] and w.get("pierce",1)>1:
		return "走过前排 · 同一发穿兵再中牵偶师"
	return "金线保住纸兵 · 绕后击杀牵偶师"

func hud(g,show_clock=true):
	var f=g.puppet
	if f.phase=="idle":
		if f.notice_left>0: g.draw_encounter_label(f.hint,g.GOLD)
		elif f.index==0: g.draw_encounter_label("金线保命 · 冻杀纸兵或击倒牵偶师",g.GOLD)
		return
	if f.foe==null: return
	var stun=f.phase=="stun"
	var hue=g.MINT if stun else g.GOLD
	if show_clock:
		g.mid("断线易伤" if stun else "金线护兵",896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	var low=f.foe.p.y<174 and g.hero.y<530
	if not stun and _wind(g,f): hue=g.MINT
	g.draw_encounter_label(f.hint if stun else _tip(g,f),hue,low)
