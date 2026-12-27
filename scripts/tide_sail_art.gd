extends RefCounted

# Brass diver's mask and a lacquered bow on a pair of wooden clogs.
const COLORS={
	"#":"060c20","n":"1f2743","b":"385175","l":"88aff1","s":"2d8192",
	"t":"50d6cb","o":"ae5b30","y":"ffc153","w":"fff4c8","r":"c72d52"
}
const GUNNER=[
	"........ooyy.....",".......oywwy.....","....###ooyo##....",
	"..##bsstttyyo#...",".#bsttyyoyyyyo#..","#lstto##bb#oyy#..",
	"#loyo##b#ww##o#..",".###lbn###y##y#..","...#bbnoyyyyo#...",
	"..#ysstsn###o#...",".#ottstoyoooyy#..","#yr##oo#ywwy#oy#.",
	"#onbbbyooooo#bs#.","##blllbo#nyy#yo#.","#ssbb#oo#noyo##..",
	"#bs##bnns#bntt#..",".###nnb##nnn##...","...#oyy##oyyo#...",
	"...####..####...."
]
var pier
var gunner

func _gunner():
	if gunner==null:
		var img=Image.create(GUNNER[0].length(),GUNNER.size(),false,Image.FORMAT_RGBA8)
		for y in GUNNER.size():
			for x in GUNNER[y].length():
				var k=GUNNER[y][x]
				if k!=".": img.set_pixel(x,y,Color(COLORS[k]))
		gunner=ImageTexture.create_from_image(img)
	return gunner

func _block(img,x,y,w,h,c):
	img.fill_rect(Rect2i(x,y,w,h),Color(c))

func _junk(img,x,y,d):
	for i in 7:
		_block(img,x-32+i,y+i,65-2*i,1,"0a1229" if i!=2 else "604051")
	_block(img,x-1,y-36,3,36,"10182c")
	for j in 29:
		var width=10+roundi(12*sin(j*0.077))
		var left=x-2 if d>0 else x-width+2
		_block(img,left,y-34+j,width,1,"141f3b" if j%6==0 else "4f3654")
		_block(img,left,y-34+j,2,1,"a76463")
	for j in [-24,-16,16,24]:
		_block(img,x+j-2,y-6,5,7,"171635")
		_block(img,x+j-1,y-5,3,4,"e8934b")
		_block(img,x+j-2,y+9,5,1,"9f5347")

func _bollard(img,x,y):
	_block(img,x-6,y-11,13,20,"080f21")
	_block(img,x-5,y-10,11,17,"3c3146")
	_block(img,x-4,y-8,3,15,"896059")
	for j in [-6,-3,0]: _block(img,x-6,y+j,13,2,"bd885b")
	_block(img,x-6,y-12,13,5,"a47156")
	_block(img,x-4,y-11,9,2,"5d4044")

func _harbor():
	# Static scenery never consumes the encounter seed or churns texture data.
	var rng=RandomNumberGenerator.new()
	rng.seed=7309
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("102a49"))
	for x in 640:
		var h=roundi(43+3*sin(x*0.035)+4*cos(x*0.1))
		_block(img,x,29,1,h-29,"506890")
		_block(img,x,h,1,53-h,"273853")
	for i in 1500:
		var w=rng.randi_range(3,18)
		_block(img,rng.randi_range(0,639),rng.randi_range(53,325),w,1,"235477" if i%2 else "0b1e39")
	for j in range(-15,16):
		var radius=roundi(sqrt(256-j*j))
		_block(img,321-radius,42+j,2*radius,1,"d1e4e4")
	for i in 16:
		var drift=rng.randi_range(-7,7)
		_block(img,304+drift,53+i,33,1,"73abc4" if i%3 else "387099")
	for x in [61,192,444,578]: _junk(img,x,56,1 if x<320 else -1)
	# The outer ropes and mooring posts frame the broad open firing deck.
	for row in 20:
		var y=69+row*12
		var x=21
		while x<619:
			var w=mini(619-x,rng.randi_range(62,117))
			var color=["242840","222740","1f293f","1e263d"][rng.randi_range(0,3)]
			_block(img,x,y,w,12,"10162d")
			_block(img,x,y,w-1,11,color)
			_block(img,x,y,w-1,1,"36334b")
			if w>16:
				for i in 6:
					var length=rng.randi_range(4,mini(33,w-4))
					_block(img,x+rng.randi_range(1,w-length-1),y+rng.randi_range(2,9),length,1,"2b3049" if i%2 else "1a2138")
				for end in [x+3,x+w-5]: _block(img,end,y+4,2,2,"121a2f")
			x+=w
	for x in [23,616]:
		_block(img,x-5,67,11,245,"111831")
		_block(img,x-3,67,7,245,"544257")
		for j in 6:
			_bollard(img,x,87+39*j)
	for y in [68,309]:
		_block(img,16,y-3,608,9,"0f162c")
		_block(img,16,y-2,608,3,"604450")
		for i in 12:
			var at=20+i*50
			for j in 50:
				var sag=roundi(6*sin(PI*j/50))
				_block(img,at+j,y-7+sag,1,2,"957153")
		for i in 13: _bollard(img,20+i*50,y)
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if pier==null: pier=_harbor()
	g.draw_texture_rect(pier,g.SCREEN,false)
	if g.subtle: return
	for i in 32:
		var u=fposmod(g.elapsed*0.55+i*0.733,1)
		var x=18 if i%2 else 1260
		var y=150+(i*83)%446+roundf(u*9)
		g.draw_rect(Rect2(x-12+roundf(4*sin(i+u*TAU)),y,22,2),Color(g.MINT,0.51*sin(PI*u)))

func monster(g,e,p,tint):
	var s=g.sail
	var d=s.dir
	g.sprite(_gunner(),p,3,tint,d.x<0)
	var recoil=0.0 if g.subtle else 7*s.flash/s.rules.flash
	var hub=p+Vector2.DOWN*8+d*(21-recoil)
	var color=g.GOLD if s.phase=="track" else g.RED
	for signum in [-1,1]:
		var wing=hub+d*6+Vector2.DOWN*signum*20
		g.draw_line(hub-d*14,wing,Color("e1b675"),2)
		g.draw_line(hub,wing,g.INK,8)
		g.draw_line(hub,wing,Color("ce894f")*tint,4)
		g.diamond(wing,5,color)
	g.draw_line(hub-d*16,hub+d*19,g.INK,9)
	g.draw_line(hub-d*16,hub+d*19,g.GOLD,3)
	g.diamond(hub+d*19,6,g.WHITE)

func _arrow(g,tip,d,hue):
	for side in [-1,1]:
		var end=tip-d.rotated(side*0.68)*10
		g.draw_line(tip,end,g.INK,6)
		g.draw_line(tip,end,hue,3)

# One strip per exposed interval. The middle one ends at the mast, so even
# the flash and the moving arrowheads never pass through the safe rectangle.
func _strip(g,s,end,top,bottom,hue,previous_gate):
	var lo=maxf(top,g.FIELD.position.y)
	var hi=minf(bottom,g.FIELD.end.y)
	var length=absf(end-s.source.x)
	if hi<=lo or length<=0: return
	var rect=Rect2(minf(s.source.x,end),lo,length,hi-lo)
	var flash=clampf(s.flash/s.rules.flash,0,1)
	var alpha=0.08 if s.phase=="track" else 0.15
	g.draw_rect(rect,Color(hue,alpha+flash*(0.05 if g.subtle else 0.14)))
	if hi-lo<16: return
	var rows=maxi(1,floori((hi-lo)/40))
	for i in rows:
		var y=lo+(i+0.5)*(hi-lo)/rows
		var from=Vector2(s.source.x,y)
		var to=Vector2(end,y)
		if flash>0:
			# The first salvo was resolved at the old cover. Never show its
			# arrowheads crossing that lane as the new cover opens.
			if absf(y-previous_gate.y)<=s.rules.cover: to.x=previous_gate.x
			g.draw_line(from,to,Color(hue,flash*0.74),3)
			var tip=from.lerp(to,1-flash)
			if g.subtle: tip=from.lerp(to,0.74)
			g.draw_line(tip,tip-s.dir*minf(56,absf(tip.x-from.x)),g.GOLD,4)
			if absf(tip.x-from.x)>18: _arrow(g,tip,s.dir,g.WHITE)
		elif i==floori(rows*0.5):
			var n=maxi(1,floori(length/218))
			for j in n:
				var tip=from.lerp(to,(j+0.52)/n)
				if tip.distance_to(g.hero)>29: _arrow(g,tip,s.dir,hue)

func draw(g):
	_lane(g,g.sail,g.sail.gate)

func _lane(g,s,previous_gate):
	if s.phase=="idle" and s.flash<=0: return
	var tracking=s.phase=="track"
	var hue=g.GOLD if tracking else g.RED
	var edge=g.FIELD.end.x if s.dir.x>0 else g.FIELD.position.x
	var top=s.lane_y-s.rules.width
	var bottom=s.lane_y+s.rules.width
	var upper=s.gate.y-s.rules.cover
	var lower=s.gate.y+s.rules.cover
	_strip(g,s,edge,top,upper,hue,previous_gate)
	_strip(g,s,s.gate.x,upper,lower,hue,previous_gate)
	_strip(g,s,edge,lower,bottom,hue,previous_gate)
	var a=Vector2(s.source.x,maxf(g.FIELD.position.y,top))
	var b=Vector2(s.source.x,minf(g.FIELD.end.y,bottom))
	g.draw_line(a,b,g.INK,6)
	g.draw_line(a,b,hue,3)
	for point in [a,b]:
		var end=Vector2(edge,point.y)
		g.draw_line(point,end,g.INK,6)
		if tracking: g.draw_dashed_line(point,end,hue,3,12)
		else: g.draw_line(point,end,hue,3)
	var shelter=Rect2(minf(edge,s.gate.x),upper,absf(edge-s.gate.x),lower-upper)
	g.draw_rect(shelter,Color("11caab3b"))
	g.draw_rect(shelter,g.INK,false,7)
	g.draw_rect(shelter,g.MINT,false,3)
	# The hatch marks stay on the inside of the cover boundaries.
	var count=maxi(1,floori(shelter.size.x/64))
	for i in count:
		var x=shelter.position.x+(i+0.5)*shelter.size.x/count
		for signum in [-1,1]:
			var p=Vector2(x,s.gate.y+signum*(s.rules.cover-5))
			g.draw_line(p,p+s.dir*7-Vector2.DOWN*signum*7,Color(g.MINT,0.78),3)
	if not tracking and s.danger(g.hero):
		var spot=Vector2(clampf(g.hero.x,shelter.position.x+20,shelter.end.x-20),s.gate.y)
		var d=g.hero.direction_to(spot)
		if spot.distance_to(g.hero)>38: _arrow(g,spot,d,g.MINT)

func overlay(g):
	_sail(g,g.sail)

func _sail(g,s):
	if s.phase=="idle" and s.flash<=0: return
	var hue=g.MINT if s.owner<0 else g.HUES[s.owner]
	var p=s.gate
	var d=s.dir
	var height=s.rules.cover
	var shade=0.48 if p.distance_to(g.hero)<53 else 1.0
	var ripple=0.0 if g.subtle else 3*sin(g.elapsed*6)
	var ink=Color(g.INK,shade)
	# Pleats bow towards the archer, outside the player's cover.
	g.draw_line(p-Vector2.DOWN*(height+5),p+Vector2.DOWN*(height+5),ink,8)
	g.draw_line(p-Vector2.DOWN*height,p+Vector2.DOWN*height,Color(g.GOLD,shade),4)
	for j in 23:
		var u=j/22.0
		var y=roundf((u-0.5)*(2*height-8))
		var w=roundf(13+sin(PI*u)*(13+ripple))
		var start=p+Vector2.DOWN*y-d*3
		var tip=start-d*w
		g.draw_line(start,tip-d*3,ink,5)
		var cloth=hue.darkened(0.6 if j%7==0 else 0.36)
		g.draw_line(start,tip,Color(cloth,shade),4)
		g.draw_line(tip,tip+d*4,Color(hue,shade),4)
	for signum in [-1,1]:
		var at=p+Vector2.DOWN*height*signum
		g.diamond(at,7,ink)
		g.diamond(at,5,hue)
	var badge=p-d*17
	g.diamond(badge,16,ink)
	g.diamond(badge,13,Color(hue,shade))
	g.diamond(badge,9,ink)
	if s.owner>=0:
		g.sprite(g.players[s.owner],badge,2,Color(Color.WHITE,shade))
	else: g.diamond(badge,5,Color(g.WHITE,shade))

func hud(g):
	var s=g.sail
	if s.phase=="idle":
		if s.notice_left>0: g.draw_encounter_label(s.notice,g.MINT)
		elif s.index==0: g.draw_encounter_label("潮弩手将至 · 帆后青带挡箭，锁定后按 E 撑帆",g.GOLD)
		return
	var tracking=s.phase=="track"
	var title="潮弩追踪" if tracking else "齐射 %d / %d"%[s.shots+1,int(s.rules.salvos)]
	g.mid(title,896,25,17,g.GOLD if tracking else g.RED,true)
	g.mid("%.1f 秒"%(ceilf(s.left*10)/10),896,48,16,g.WHITE,true)
	var hue=g.MINT
	var msg=""
	if tracking:
		msg="金带跟踪 · 等红带锁定后进青带按 E"
		hue=g.GOLD
	elif s.danger(g.hero):
		msg="快进青带，或离开红带"
		if s.phase=="lock" and s.duration>s.rules.lock: msg="冰封定向 · "+msg
		if s.owner>=0: msg=g.MASKS[s.owner]+"已撑帆 · "+msg
		hue=g.RED
	elif s.owner>=0:
		msg=g.MASKS[s.owner]+"撑帆 · "+s.rules.masks[s.owner].tip
		if s.covered(g.hero): msg+=" · 留在青带"
		if s.hits>0: msg+=" · 命中 %d 敌"%s.hits
	elif not s.covered(g.hero):
		msg="已在红带外 · 也可进青带按 E 撑帆" if g.card_cd<=0 else "已在红带外 · 等齐射结束"
	elif g.card_cd<=0:
		var reserve=g.pair[1-g.hand]
		msg="E 撑帆 · "+g.MASKS[reserve]+s.rules.masks[reserve].tip
		if g.mask_cd<=0 and g.other_card_cd<=0:
			msg+="    /    Q 再 E · "+g.MASKS[g.current()]+s.rules.masks[g.current()].tip
	elif g.other_card_cd<=0 and g.mask_cd<=0:
		msg="青带挡箭 · Q 换面再按 E，让"+g.MASKS[g.current()]+"反击"
	else:
		msg="留在青带挡箭 · E 就绪后可撑帆"
	g.draw_encounter_label(msg,hue,s.gate.y<176 and g.hero.y<531)

# The keeper conjures a spectral crossbow instead of an attackable crewman.
func _ghost_bow(g,s):
	var d=s.dir
	var p=s.source
	var hue=Color("69cdec")
	var glare=g.GOLD if s.phase=="track" else g.RED
	var recoil=0.0 if g.subtle else s.flash/s.rules.flash*8
	var hub=p+d*(12-recoil)
	var tail=p-d*(14+12*s.progress)
	for side in [-1,1]:
		var v=Vector2.DOWN*side
		var tip=hub+v*55-d*11
		var arm=PackedVector2Array([hub,hub+d*10+v*16,hub+d*10+v*30,tip,tip+d*8+v*8])
		g.draw_line(tail,tip,g.INK,5)
		g.draw_line(tail,tip,Color("d5f5ff"),2)
		g.draw_polyline(arm,g.INK,12)
		g.draw_polyline(arm,Color("4267aa"),8)
		g.draw_polyline(arm,hue,3)
		g.diamond(tip,7,g.INK)
		g.diamond(tip,5,glare)
	for i in 3:
		var row=hub+Vector2.DOWN*(i-1)*12
		var head=row+d*(43-abs(i-1)*12)
		g.draw_line(row-d*27,head,g.INK,7)
		g.draw_line(row-d*27,head,hue,3)
		_arrow(g,head,d,glare)
	g.diamond(hub,16,g.INK)
	g.diamond(hub,13,hue)
	g.diamond(hub,10,Color("244582"))
	g.sprite(g.bell,hub,1)

func _next_sail(g,s):
	# A short white outline beside the mast previews where it will move.
	# The dangerous floor beneath stays red until the first shot resolves.
	var p=s.second_gate
	var d=s.dir
	var height=s.rules.cover
	var edge=Color("ffe2ab")
	var shift=s.gate.direction_to(p)
	var path=p-shift*(height+4)
	g.draw_line(path-shift*16,path,g.INK,5)
	g.draw_line(path-shift*16,path,edge,2)
	_arrow(g,path,shift,edge)
	var a=p-Vector2.DOWN*(height-3)
	var b=p+Vector2.DOWN*(height-3)
	g.draw_dashed_line(a,b,g.INK,6,8)
	g.draw_dashed_line(a,b,edge,3,8)
	for tip in [a,b]:
		g.draw_dashed_line(tip,p-d*27,edge,2,7)
		g.draw_dashed_line(tip,tip+d*66,edge,2,7)
	# Show the next row near the hunter too. Keep it red until the shot.
	var far_x=g.FIELD.end.x if d.x>0 else g.FIELD.position.x
	var x=clampf(g.hero.x,minf(far_x,p.x)+96,maxf(far_x,p.x)-96)
	var next=Vector2(x,p.y)
	if g.hero.distance_to(next)>65:
		for side in [-1,1]:
			var from=next+Vector2.DOWN*side*(height-4)
			g.draw_dashed_line(from-Vector2.RIGHT*60,from+Vector2.RIGHT*60,g.INK,5,9)
			g.draw_dashed_line(from-Vector2.RIGHT*60,from+Vector2.RIGHT*60,edge,2,9)
		for i in 2:
			_arrow(g,next-shift*(i*13-6),shift,edge)
	var mark=p-d*13
	if mark.distance_to(g.hero)>32:
		g.diamond(mark,16,g.INK)
		g.mid("2",mark.x,mark.y+6,16,edge,true)

func echo_draw(g):
	var s=g.bell_sail
	if s.phase=="idle" and s.flash<=0: return
	_lane(g,s,s.first_gate if s.shots==1 else s.gate)
	_ghost_bow(g,s)
	if s.phase=="lock" and not s.pinned: _next_sail(g,s)

func echo_overlay(g):
	var s=g.bell_sail
	_sail(g,s)
	if not s.pinned or (s.phase=="idle" and s.flash<=0): return
	for signum in [-1,1]:
		var at=s.gate+Vector2.DOWN*signum*(s.rules.cover-10)-s.dir*11
		g.diamond(at,8,g.INK)
		g.diamond(at,6,g.GOLD)
		g.diamond(at,3,g.WHITE)

func echo_clock(g):
	var s=g.bell_sail
	if s.phase=="idle": return
	var title="潮帆回响"
	var color=g.GOLD
	if s.phase!="track":
		title="齐射 %d / %d"%[s.shots+1,int(s.rules.salvos)]
		color=g.MINT if s.pinned else g.RED
	g.mid(title,896,25,17,color,true)
	g.mid("%.1f 秒"%(ceilf(s.left*10)/10),896,48,16,g.WHITE,true)

func echo_hud(g):
	var s=g.bell_sail
	if s.phase=="idle":
		if s.notice_left>0: g.draw_encounter_label(s.notice,g.MINT,g.boss!=null and g.boss.p.y<200 and g.hero.y<531)
		return
	var msg=""
	var hue=g.MINT
	var first=s.shots==0
	var flip="首发后帆下移" if s.second_gate.y>s.first_gate.y else "首发后帆上移"
	var key="E" if g.card_cd<=0 else ("Q 再 E" if g.other_card_cd<=0 and g.mask_cd<=0 else "")
	var sub=g.pair[1-g.hand] if g.card_cd<=0 else g.current()
	if s.phase=="track":
		msg=("假身引弩" if s.lured else "虚弩追踪")+" · 等锁定后进青带按 E 钉帆"
		hue=g.GOLD
	elif s.danger(g.hero):
		if not first and not s.pinned: msg="帆已换边 · 快进新青带或离开红带"
		elif s.pinned: msg="帆已钉住 · 回青带或离开红带"
		else: msg="快进青带按 E 钉帆，或离开红带" if g.card_cd<=0 else "快进青带或离开红带"
		hue=g.RED
	elif s.pinned:
		msg=g.MASKS[s.owner]+"钉帆 · 留在原青带，连反两次令首领易伤"
	elif s.owner>=0:
		msg=g.MASKS[s.owner]+"撑帆 · 末发反击一次"
	elif not s.covered(g.hero):
		msg="已在红带外 · 进青带可钉帆连反两次" if first else "已在红带外 · 进新青带可反击末发"
	elif first:
		if key!="": msg=flip+" · "+key+" 钉住，"+g.MASKS[sub]+"连反两次令首领易伤"
		else: msg=flip+" · 跟帆换位或离开红带"
	elif key!="": msg=key+" 撑帆 · "+g.MASKS[sub]+"反击末发"
	else: msg="留在新青带躲开末发"
	var high=s.gate.y<176 or (first and not s.pinned and s.second_gate.y<176) or g.boss.p.y<200
	g.draw_encounter_label(msg,hue,high and g.hero.y<531)
