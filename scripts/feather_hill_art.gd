extends RefCounted

const PALETTE={"#":"070d24","n":"231b3b","v":"643353","r":"c23a46","o":"e8763e",
	"g":"ffcc63","w":"fff6e6","b":"667bb5","i":"a7cee1","s":"364878"}
const BIRD=[
	".....#...#.","....#w#.#g#","....#wg#gog","...#wiggowg","..#iwiiiowo",
	".#biwwwwwww","#siwwiiiiww","..#i##nn#ii",".#iw#gwg#no","#iibnnnnggw",
	"..#ssiiiggo",".#vbbsiibgo","..#orbsiiio",".#gorvgbbbi","#orvvoroggg",
	"##nvvrvrrro",".#snvvnvvrr","..#bsnnsvvv","..#go#sibns",".#ogo##bsin",
	".#g#g#.#bsn",".#o#o#..#bs","..#.#....##"]
const QUILL=[
	".........###",".......##cc#","......#cwic#",".....#cwiic#",
	"....#cwiicc#","...#cwiccc#.","..#cwiicc#..","..#wi#cc#...",
	"..#wc###....",".#w##.......","#w#.........",".#.........."]
var bird
var quills={}
var slope

func _hawk():
	if bird!=null: return bird
	var img=Image.create(21,BIRD.size(),false,Image.FORMAT_RGBA8)
	for y in BIRD.size():
		for x in 11:
			var k=BIRD[y][x]
			if k==".": continue
			img.set_pixel(x,y,Color(PALETTE[k]))
			img.set_pixel(20-x,y,Color(PALETTE[k]))
	bird=ImageTexture.create_from_image(img)
	return bird

func _quill(c):
	if quills.has(c): return quills[c]
	var img=Image.create(12,12,false,Image.FORMAT_RGBA8)
	var shades={"#":Color("080d21"),"w":Color.WHITE,"c":c,"i":c.darkened(0.37)}
	for y in 12:
		for x in 12:
			var k=QUILL[y][x]
			if k!=".": img.set_pixel(x,y,shades[k])
	quills[c]=ImageTexture.create_from_image(img)
	return quills[c]

func _box(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _hill():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=124022
	for y in 360:
		var t=clampf((y-25)/65.0,0,1)
		img.fill_rect(Rect2i(0,y,640,1),Color("0c1738").lerp(Color("916985"),t))
	for i in 130:
		_box(img,rng.randi_range(0,639),rng.randi_range(33,77),1,1,"c9bfd2")
	for j in range(-17,18):
		var w=roundi(sqrt(289-j*j))
		_box(img,173-w,56+j,2*w+1,1,"ffdfab")
	for i in 33:
		_box(img,rng.randi_range(0,592),rng.randi_range(55,80),rng.randi_range(12,64),1,"af8294")
	for x in 640:
		var y=roundi(75+9*sin(x*0.032)+4*sin(x*0.061))
		_box(img,x,y,1,360-y,"3b436d")
		var crest=roundi(90+9*sin(x*0.018+4)+6*cos(x*0.009))
		_box(img,x,crest,1,360-crest,"203654")
		_box(img,x,crest+7,1,350-crest,"17344a")
		_box(img,x,crest+17,1,340-crest,"132942")
	for i in 2150:
		var x=rng.randi_range(0,637)
		var y=rng.randi_range(104,330)
		var col=["153148","193248","10243e","233650"][i%4]
		for j in 3: _box(img,x+j*2,y-j,3,1,col)
	# Silver grass frames the newly mown path; its seed heads point downslope.
	for i in 550:
		var x=rng.randi_range(0,633)
		var y=rng.randi_range(313,337)
		if i%3:
			x=rng.randi_range(0,28) if i%2 else rng.randi_range(602,635)
			y=rng.randi_range(96,324)
		var h=rng.randi_range(8,22)
		for j in h:
			var tip=j>=h-6
			var hue="32616c" if not tip else ("628499" if i%4 else "c5b18e")
			_box(img,x+roundi(0.035*j*j),y-j,3 if tip else 1,1,hue)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if slope==null: slope=_hill()
	g.draw_texture_rect(slope,g.SCREEN,false)
	for i in 7:
		var x=330+i*23+(0 if g.subtle else int(g.elapsed*5))
		var y=103+abs(3-i)*7
		for side in [-1,1]:
			for j in 3: g.draw_rect(Rect2(x+j*4*side,y-j*2,5,3),Color("14203d"))
	if g.subtle: return
	for i in 12:
		var p=Vector2(fposmod(i*119+g.elapsed*22,1280),155+fposmod(i*239+g.elapsed*14,450))
		g.sprite(_quill(g.PALE),p,1,Color(Color.WHITE,0.24))

func enemy(g,e,p,tint):
	var f=g.plumes
	var sweep=f.phase=="sweep"
	var flap=0.0 if g.subtle else sin(g.elapsed*(16 if sweep else 8))
	for side in [-1,1]:
		var root=p+Vector2(12*side,-2)
		for i in 5:
			var d=Vector2((36-i*5)*side,-15+i*8+10*flap)
			var tip=(root+d).round()
			g.draw_line(root,tip,g.INK,11)
			g.draw_line(root,tip,Color("983343") if i%2 else Color("dd5e3f"),7)
			g.draw_line(root.lerp(tip,0.72),tip,g.GOLD,4)
	g.sprite(_hawk(),p,2,tint)

func _arrow(g,at,d,c):
	if at.distance_to(g.hero)<26: return
	for side in [-1,1]:
		var q=at-d.rotated(side*0.64)*11
		g.draw_line(q,at,g.INK,6)
		g.draw_line(q,at,c,3)

func _lane(g,f,i):
	var a=f.heads[i]
	var b=f.endpoint(g,i)
	if a.distance_to(b)<2: return
	var r=f.rules.radius+g.PLAYER_RADIUS
	var live=f.launched[i]
	var color=g.PALE if f.hit else g.RED
	if not f.hit:
		g.draw_line(a,b,Color(color,0.14 if live else 0.075),2*r)
		for side in [-1,1]:
			var offset=Vector2.DOWN*r*side
			if live: g.draw_line(a+offset,b+offset,color,2)
			else: g.draw_dashed_line(a+offset,b+offset,Color(color,0.69),2,9)
	for j in range(53,int(a.distance_to(b)),115):
		_arrow(g,a+f.dir*j,f.dir,color)

func world(g):
	var f=g.plumes
	if f.phase=="idle": return
	if f.phase=="warn":
		for i in range(1,f.spots.size()):
			var a=f.spots[i-1]
			var b=f.spots[i]
			g.draw_dashed_line(a,b,Color(g.GOLD,0.7),2,7)
			_arrow(g,a.lerp(b,0.5),a.direction_to(b),g.GOLD)
	for i in f.spots.size():
		if f.taken[i] and f.phase!="rest":
			var p=f.spots[i]
			var end=f.endpoint(g,i)
			var r=f.rules.radius+g.PLAYER_RADIUS
			g.draw_line(p,end,Color(g.MINT,0.095),r*2)
			for side in [-1,1]:
				var offset=Vector2.DOWN*side*r
				g.draw_dashed_line(p+offset,end+offset,Color(g.MINT,0.6),2,11)
			var mark=end-f.dir*21
			if mark.distance_to(g.hero)>28:
				g.draw_line(mark-Vector2(9,1),mark+Vector2(-3,6),g.MINT,4)
				g.draw_line(mark+Vector2(-3,6),mark+Vector2(10,-8),g.MINT,4)
		elif not f.spent[i]: _lane(g,f,i)

func overlay(g):
	var f=g.plumes
	if f.phase=="idle": return
	var k=g.pluck
	var aim=k.preview(g) if f.phase=="warn" else -1
	var extra=k.extra(g) if f.phase=="warn" else -1
	for i in f.spots.size():
		if f.spent[i]: continue
		var p=f.heads[i]
		if f.launched[i]:
			var c=g.PALE if f.hit else g.RED
			for j in 3:
				var a=p-f.dir*(5+j*6)
				for side in [-1,1]:
					var b=a-f.dir*11+Vector2(0,side*(11-j*2))
					g.draw_line(a,b,g.INK,7)
					g.draw_line(a,b,c,4)
			g.diamond(p,f.rules.radius+2,g.INK)
			g.diamond(p,f.rules.radius,c)
			g.draw_line(p-f.dir*24,p+f.dir*8,g.WHITE,2)
			continue
		var taken=f.taken[i]
		var col=g.HUES[k.owners[i]] if taken and k.owners[i]>=0 else g.GOLD
		var rim=g.MINT if taken else (g.WHITE if aim==i else g.GOLD)
		if p.distance_to(g.hero)>21:
			g.draw_circle(p,19,g.INK)
			g.draw_arc(p,19,0,TAU,24,rim,2)
			g.sprite(_quill(col),p,2,Color.WHITE,f.dir.x<0)
		if aim==i:
			for signum in [-1,1]:
				var d=Vector2.RIGHT*signum
				_arrow(g,p+d*23,-d,g.WHITE)
		var mark=p-f.dir*36
		if mark.distance_to(g.hero)<27: continue
		if taken:
			var partner=k.partner(i)
			if partner>=0:
				g.draw_circle(mark,13,g.INK)
				g.draw_arc(mark,13,0,TAU,16,g.HUES[partner],2)
				g.sprite(g.players[partner],mark,1)
		elif extra==i:
			g.draw_circle(mark,13,g.INK)
			g.mid("E",mark.x,mark.y+6,17,g.MINT,true)

func _risk(g,f):
	if f.hit: return false
	for i in f.spots.size():
		if f.spent[i] or f.taken[i]: continue
		var a=f.heads[i]
		var b=f.endpoint(g,i)
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(g.hero,a,b)
		if g.hero.distance_to(foot)<=f.rules.radius+g.PLAYER_RADIUS: return true
	return false

func _warn(g,f,k):
	var extra=k.extra(g)
	var left=k.remaining(g)
	if f.taken.count(true)==f.spots.size(): return "三羽已截 · 等掠羽鸢触发反击"
	if k.notice_left>0:
		if extra>=0: return k.notice+" / E 再截一羽"
		if left>0: return k.notice+" / 左键瞄另一枚"
		return k.notice+" · 避开红道"
	if left<=0:
		if extra>=0: return "青道免飞羽 · E 出招再截一枚"
		return "靠近羽排按 E 再截一枚" if k.skill<0 and g.card_cd<=0 else "走进青道 · 避开飞羽"
	var msg="按住左键瞄金羽" if k.preview(g)<0 else "已对准 · 左键截羽"
	if left>1: msg+="，分开瞄两枚"
	elif g.imprint_form(g.current())==g.growth.FOCUSED: msg+="，反击加重"
	if extra>=0: msg+=" / E 多截一羽"
	elif f.taken.has(true): msg+=" / 换个目标"
	else: msg+=" · 鸢掠过时反击"
	return msg

func hud(g,top_free=true):
	var f=g.plumes
	var k=g.pluck
	var msg=""
	var title=""
	var c=g.GOLD
	if f.phase=="warn":
		title="截羽 %d / 3"%f.taken.count(true)
		msg=_warn(g,f,k)
		if f.left<0.48 and _risk(g,f):
			msg="即将掠羽 · 上下走出红道"
			c=g.RED
		elif f.taken.has(true): c=g.MINT
	elif f.phase in ["sweep","rest"] and _risk(g,f):
		title="飞羽"
		c=g.RED
		msg="上下走出红道 · 或冲刺穿过" if g.dash_cd<=0 else "上下走出红道，避开飞羽"
	elif k.notice_left>0:
		c=g.MINT
		msg=k.notice
	elif f.phase=="sweep":
		title="掠羽"
		msg="余下飞羽不再伤人" if f.hit else "走进红道间隙"
		if f.taken.has(true) and not f.hit: msg="留在青道 · 等掠羽鸢触发反击"
	elif f.index==0:
		msg="左键瞄金羽 · 靠近按 E 多截一枚"
	if top_free and not title.is_empty():
		g.mid(title,896,25,17,c,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	if msg.is_empty(): return
	var y=105 if g.hero.y>=163 else 593
	var x=640
	if f.phase!="idle" and absf(y-f.p.y)<73:
		x=338 if f.p.x>=640 else 942
	var width=g.heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	g.draw_rect(Rect2(x-width/2,y-25,width,37),Color("080e20ed"))
	g.mid(msg,x,y,18,c,true)
