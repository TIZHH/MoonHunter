extends RefCounted

# Slate, dull copper bands, and a bright fault running through the face.
const INKS={
	"#":"090d21","n":"1c233d","v":"432e54","b":"37456b","s":"65759b",
	"l":"adc0d4","w":"fff8e1","o":"aa5b36","g":"f8b351","r":"ed4744",
	"i":"79ecf8","t":"297eae","p":"8063c7","y":"ffe68d"
}
const GIANT=[
	"...........##",".........##ll","....##..#lsbb","...#ls##bboog",
	"..#lsb#oggggo",".#lss#vsbnn##",".#bsb#vb#rrwg","..##n#vb#n##s",
	".#ogoo#vbsogo","#ogbbso##nbby","#gbssbgo##n##","#obbnnogssbyo",
	".#onnn#ssongw","..####bsboorg",".#llss#bonogy","#lsbsbn#non##",
	"#bsbsbn##bsbs","#bbnbnn##nbsb",".#nnnn##osnn#","..####n#gggo#",
	"....#ls#bsbn#","....#sbbbsbn#",".....#######."
]
const FACINGS=32
var landscape
var body
var wheels={}

func _block(img,x,y,w,h,color):
	img.fill_rect(Rect2i(x,y,w,h),Color(color))

func _crystal(img,x,y,h,tilt):
	for step in h:
		var tip=x+roundi(tilt*step/float(h))
		var edge=mini(h-step,ceili(h*0.2))
		_block(img,tip-edge,y-step,edge*2+1,1,"131c3c")
		_block(img,tip-edge+1,y-step,edge,1,"426eae" if step<h*0.7 else "80c9d0")
		_block(img,tip+1,y-step,edge,1,"40478d" if step<h*0.7 else "548cc5")
		if step>h*0.52: _block(img,tip,y-step,1,1,"cbf6ef")

func _cart(img,x,y):
	for side in [-1,1]:
		var hub=x+10*side
		_block(img,hub-4,y-4,9,9,"090f24")
		_block(img,hub-3,y-3,7,7,"697694")
		_block(img,hub-2,y-2,5,5,"141c3a")
		_block(img,hub-1,y-1,3,3,"d69754")
		_crystal(img,x+side*8,y-12,14,side*5)
	_crystal(img,x,y-11,19,2)
	_block(img,x-15,y-15,31,13,"0c1128")
	for i in 3:
		_block(img,x-14,y-14+4*i,29,3,"664052")
		_block(img,x-14,y-14+4*i,29,1,"ac6949")
	for side in [-1,1]:
		_block(img,x+side*9-1,y-15,3,13,"273555")
		for level in [4,13]: _block(img,x+side*9,y-level,1,1,"dfa975")
	_block(img,x-16,y-16,33,3,"778497")

func _mine():
	var img=Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("0a1227"))
	var rng=RandomNumberGenerator.new()
	rng.seed=83024
	# Cut rock shelf above the shaft. Irregular cool seams give the center
	# texture without introducing any long straight lines across the lane.
	_block(img,21,50,598,258,"151f39")
	for i in 260:
		var x=rng.randi_range(25,596)
		var y=rng.randi_range(54,298)
		var width=rng.randi_range(4,23)
		var hue=["182743","111c36","1c2946","171f3e"][i%4]
		for j in rng.randi_range(2,8):
			_block(img,x+j,y+j,width,1,hue)
		_block(img,x,y,width,1,"27304b")
	for x in range(0,635,5):
		var h=rng.randi_range(3,11)
		_block(img,x,306,5,h,"222542")
		_block(img,x,306,5,2,"403957")
	for y in [52,310]:
		for x in range(1,640,10):
			_block(img,x,y-9,4,20,"46324a")
			_block(img,x+1,y-9,1,20,"7b5050")
		for offset in [-6,6]:
			_block(img,0,y+offset,640,4,"0c1026")
			_block(img,0,y+offset,640,1,"667190")
			_block(img,0,y+offset+1,640,1,"363f61")
			for x in range(3,640,20): _block(img,x,y+offset,2,2,"bb8350")
	for x in [84,128,454,553]: _cart(img,x,58)
	for x in [173,385,429,473]: _cart(img,x,316)
	for side in [-1,1]:
		var edge=320+side*302
		for i in 13:
			var y=69+i*18
			var w=rng.randi_range(8,16)
			_block(img,edge-w,y,2*w,17,"1a1e39")
			_block(img,edge-w,y,2*w,2,"384068")
			_block(img,edge-w,y+5,w,11,"202944")
		for y in [106,166,246,296]:
			_crystal(img,edge-6,y,17,-7)
			_crystal(img,edge+5,y,23,4)
			_crystal(img,edge,y+4,15,-1)
			_block(img,edge-14,y+2,29,3,"1b2346")
		for y in [122,209,266]:
			_block(img,edge-9,y-7,19,16,"080e21")
			_block(img,edge-5,y-4,11,10,"ae543d")
			_block(img,edge-3,y-3,7,8,"ffd57e")
			_block(img,edge,y-4,1,10,"904648")
	return ImageTexture.create_from_image(img)

func floor_art(g):
	if landscape==null: landscape=_mine()
	g.draw_texture_rect(landscape,g.SCREEN,false)
	if g.subtle: return
	for i in 10:
		var t=fposmod(g.elapsed*0.38+i*0.32,1)
		var x=(36 if i%2 else 1244)+roundf(17*sin(i+t*3))
		var y=roundf(185+(i%5)*94-81*t)
		g.draw_rect(Rect2(x,y,3,4),Color(g.MINT,0.7*sin(t*PI)))

func _giant():
	var width=GIANT[0].length()
	var img=Image.create(2*width-1,GIANT.size(),false,Image.FORMAT_RGBA8)
	for y in GIANT.size():
		for x in width:
			var key=GIANT[y][x]
			if key==".": continue
			img.set_pixel(x,y,Color(INKS[key]))
			img.set_pixel(img.get_width()-1-x,y,Color(INKS[key]))
	return ImageTexture.create_from_image(img)

func enemy(g,e,p,tint):
	if body==null: body=_giant()
	var f=g.quarry
	var pushing=f.phase in ["track","lock"]
	var lean=f.dir*4*f.progress if pushing and not g.subtle else Vector2.ZERO
	var at=p+lean
	g.sprite(body,at,3,tint)
	var eye=at+Vector2(0,4)
	var color=g.GOLD if f.phase=="track" else g.RED
	if e.ice>0: color=g.HUES[g.CROW]
	elif not pushing: color=g.MINT if e.weak>0 else g.PALE
	g.diamond(eye,9,g.INK)
	g.diamond(eye,6,color)
	g.diamond(eye,3,g.WHITE)

# Rotate the mineral fault in discrete frames, but leave the illumination in
# world space. A ridge catches the light as it rolls over the top of the rock.
func _stone(angle):
	var index=posmod(roundi(angle*FACINGS/TAU),FACINGS)
	if wheels.has(index): return wheels[index]
	var img=Image.create(21,21,false,Image.FORMAT_RGBA8)
	for y in 21:
		for x in 21:
			var pos=Vector2(x-10,y-10)
			var d=pos.rotated(-TAU*index/FACINGS).round()
			var r=maxf(maxf(absf(d.x),absf(d.y)),(absf(d.x)+absf(d.y))*0.72)
			if r>10.5: continue
			var light=pos.x*0.6+pos.y
			var key="s" if light<-2 else ("b" if light<5 else "n")
			if r>=7.5: key="l" if light<-4 else ("s" if light<1 else "v")
			if d.y>0 and d.y<4 and d.x<0: key="b"
			var split=d.x+roundf(d.y*0.55)+(3 if d.y>0 else 0)
			if absf(split)<=1.0 or (d.x>0 and d.x+d.y==3): key="n"
			if split==0 or (d.x>1 and d.x+d.y==4): key="i" if r<6 else "t"
			if d.distance_squared_to(Vector2(3,-5))<=4: key="p"
			if r>=9.45: key="#"
			img.set_pixel(x,y,Color(INKS[key]))
	wheels[index]=ImageTexture.create_from_image(img)
	return wheels[index]

func _arrow(g,tip,d,color):
	if tip.distance_to(g.hero)<28: return
	for side in [-1,1]:
		var tail=tip-d.rotated(side*0.67)*15
		g.draw_line(tip,tail,g.INK,7)
		g.draw_line(tip,tail,color,3)

func _lane(g,f,color):
	var distance=f.p.distance_to(f.end)
	if distance<2: return
	var d=f.p.direction_to(f.end)
	var width=f.radius+g.PLAYER_RADIUS
	var tracking=f.phase=="track"
	var friendly=f.phase=="return"
	var hot=not tracking and not friendly and not f.hit_player
	var wash=Color(color,0.16 if hot else 0.065)
	# Capsule extends beyond the endpoint by the same amount as the collision.
	g.draw_line(f.p,f.end,wash,width*2)
	g.draw_circle(f.end,width,wash)
	for side in [-1,1]:
		var edge=d.orthogonal()*width*side
		var a=f.p+edge
		var b=f.end+edge
		g.draw_line(a,b,Color(g.INK,0.9),5)
		if hot: g.draw_line(a,b,color,3)
		else: g.draw_dashed_line(a,b,color,2,9)
	for center in [f.p,f.end]:
		var angle=d.angle()+(-PI/2 if center==f.end else PI/2)
		g.draw_arc(center,width,angle,angle+PI,22,g.INK,6)
		g.draw_arc(center,width,angle,angle+PI,22,color,3)
	if distance<64: return
	var count=maxi(1,roundi(distance/115))
	var shift=0.5 if g.subtle else fposmod(g.elapsed*1.5,1)
	for j in count:
		var pos=f.p+d*(45+(distance-45)*(j+shift)/count)
		_arrow(g,pos,d,color)

func _color(g,f):
	match f.phase:
		"track": return g.GOLD
		"cover": return g.HUES[g.CROW]
		"return": return g.MINT
		"roll": return g.PALE if f.hit_player else g.RED
	return g.RED

func _shatter(g,f):
	var t=1.0-f.impact_left/f.rules.shatter_time
	var count=5 if g.subtle else 12
	for i in count:
		var d=Vector2.from_angle(TAU*i/count+0.2)
		var reach=30+(22 if g.subtle else 48+i%3*15)*(1.0-(1.0-t)**2)
		var at=(f.source+d*reach+Vector2.DOWN*(t*t*32)).round()
		if not g.FIELD.has_point(at) or at.distance_to(g.hero)<31: continue
		var size=roundf((8+i%3)*(1.0-t))
		if size<2: continue
		g.diamond(at,size+2,g.INK)
		g.diamond(at,size,g.HUES[f.owner])
		g.diamond(at+Vector2.UP*2,maxf(1,size-3),g.WHITE)

func draw(g):
	_draw_rock(g,g.quarry)

func _draw_rock(g,f):
	if f.impact_left>0: _shatter(g,f)
	if f.phase in ["idle","rest"]: return
	var color=_color(g,f)
	var moving=f.phase in ["roll","return"]
	var rotation=0.0
	if f.phase!="cover": _lane(g,f,color)
	if moving or f.phase=="cover":
		var outward=-f.dir if f.phase=="return" else f.dir
		var spin=-1 if outward.x<0 else 1
		rotation=(f.p.distance_to(f.source)-f.rules.offset)*spin/f.radius
	if moving:
		var d=f.dir
		if not g.subtle:
			for i in 7:
				var k=fposmod(g.elapsed*4.2+i/7.0,1)
				var normal=d.orthogonal()*(1 if i%2==0 else -1)
				var at=f.p-d*(20+36*k)+normal*(22+k*16)
				g.diamond(at.round(),6-k*4,Color(color,0.76-k*0.55))
	g.draw_circle(f.p+Vector2.DOWN*6,f.radius,g.INK)
	g.sprite(_stone(rotation),f.p,3)
	g.draw_arc(f.p,f.radius+2,0,TAU,32,g.INK,5)
	g.draw_arc(f.p,f.radius+2,0,TAU,32,color,2)
	if f.phase=="cover":
		# A notched shield marks the resting stone as cover for ordinary shots.
		var top=f.p-Vector2(0,9)
		var plate=PackedVector2Array([top+Vector2(-10,0),top+Vector2(10,0),
			top+Vector2(9,12),top+Vector2(0,20),top+Vector2(-9,12)])
		g.draw_colored_polygon(plate,g.INK)
		plate.append(plate[0])
		g.draw_polyline(plate,color,3)
		g.diamond(f.p,5,g.WHITE)
	if not moving and f.progress<0.999:
		g.draw_arc(f.p,f.radius+6,-PI/2,-PI/2+TAU*(1-f.progress),40,g.WHITE,3)

func _aim(g,card):
	if card!=g.THROW: return g.hero
	var target=null if g.manual else g.auto_target(g.hero,g.current())
	var mark=g.cursor if g.manual else (target.p if target!=null else g.hero+g.aim*140)
	return g.cast_point(g.current(),card,mark)

func _reticle(g,point,r,ready):
	var color=g.MINT if ready else g.PALE
	for i in 8:
		var angle=TAU*i/8
		g.draw_arc(point,r,angle+0.12,angle+0.66,9,Color(g.INK,0.8),4)
		g.draw_arc(point,r,angle+0.12,angle+0.66,9,color,2)
	if point.distance_to(g.hero)>28:
		g.diamond(point,9,g.INK)
		g.diamond(point,6,color)
		g.diamond(point,3,g.WHITE)

func overlay(g):
	_cast_overlay(g,g.quarry)

func _cast_overlay(g,f):
	if f.phase not in ["track","lock","roll","cover"] or g.card_cd>0: return
	var card=g.next_card()
	if card not in [g.THROW,g.WIND]: return
	var point=_aim(g,card)
	var ready=f.can_cast(g,card,point)
	if card==g.THROW and (g.manual or ready): _reticle(g,point,f.rules.throw_radius,ready)
	if not ready: return
	# Put the green E key off the side of the dangerous lane. Neither aiming
	# the throw nor coming within wind range makes the rock safe by itself.
	for side in [-1,1]:
		var at=(f.p+f.dir.orthogonal()*side*(f.radius+30)).round()
		if not g.FIELD.grow(-15).has_point(at) or at.distance_to(g.hero)<42: continue
		if at.distance_to(f.source)<55: continue
		g.diamond(at,19,g.INK)
		g.diamond(at,17,g.MINT)
		g.diamond(at,14,g.INK)
		g.mid("E",at.x,at.y+6,17,g.WHITE,true)
		break

func _title(f):
	match f.phase:
		"track": return "假身诱石" if f.lured else "巨像瞄准"
		"lock": return "滚石锁定"
		"roll": return "滚石已撞" if f.hit_player else "滚石来袭"
		"cover": return "岩石掩体"
		"return": return "碾过 %d 敌"%f.hits if f.hits else "巨石反击"
	return "巨像易伤"

func _danger(g,f):
	if f.phase not in ["lock","roll"] or f.hit_player: return false
	var at=f.p if f.p==f.end else Geometry2D.get_closest_point_to_segment(g.hero,f.p,f.end)
	return at.distance_to(g.hero)<=f.radius+g.PLAYER_RADIUS

func _tip(g,f,danger):
	if f.phase=="return":
		if f.notice_left>0: return f.notice
		return "反滚碾敌 · 追击巨像" if f.foe!=null else "反滚碾敌"
	if f.phase=="rest": return "巨像易伤 · 追击！" if f.notice_left<=0 else f.notice
	var card=g.next_card()
	var cast=g.card_cd<=0 and f.can_cast(g,card,_aim(g,card))
	if cast:
		var action="按 E 聚风反滚" if card==g.WIND else "按 E 远投反滚"
		return action+(" · 或侧移躲开" if danger else " · 碾过沿途敌人")
	if danger:
		if f.foe==null: return "巨像倒下，滚石仍在 · 快离开红道"
		return "快离开红道 · 滚石停下后能挡弹"
	if f.phase=="track" and f.lured: return "假身正在诱导 · 锁定后避开红道"
	if card==g.THROW and g.card_cd<=0: return "按住左键瞄准滚石 · 准星变青时按 E 反滚"
	if f.phase=="track" and f.foe!=null and g.current()==g.CROW: return "按住左键射击巨像 · 冻结可反推滚石"
	if card==g.WIND and g.card_cd<=0 and f.phase!="cover": return "从侧面靠近滚石 · 出现 E 时按聚风反击"
	if f.phase=="cover":
		if card==g.WIND and g.card_cd<=0: return "石后挡弹 · 靠近后按 E 聚风反击"
		if f.foe!=null and g.current()==g.CROW: return "石后可挡普通弹 · 冻住巨像使岩石反滚"
		return "躲在石后挡普通弹 · 本幕已挡 %d 发"%f.blocked
	if f.hit_player: return "这颗滚石已无伤害 · 停下后可做掩体"
	if f.foe!=null and g.current()==g.CROW: return "冻住巨像反滚 · 锁定后侧移"
	return "等红线锁定再侧移 · 滚石停下可挡弹" if f.phase=="track" else "保持在红道外 · 石后可挡普通弹"

func hud(g,show_clock=true):
	var f=g.quarry
	if f.phase=="idle":
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.MINT)
		elif f.index==0: g.draw_encounter_label("推石巨像将至 · 侧移躲滚石，聚风或远投可反滚",g.GOLD)
		return
	var danger=_danger(g,f)
	var hue=_color(g,f) if f.phase!="rest" else g.MINT
	if show_clock:
		g.mid(_title(f),896,25,17,hue,true)
		g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)
	var low=minf(f.p.y,f.source.y)<174 and g.hero.y<530
	g.draw_encounter_label(_tip(g,f,danger),g.RED if danger else (g.GOLD if f.phase=="track" else g.MINT),low)

# The bell casts an instantaneous fan, not projectiles. Each ray already
# ends at its first collision with the boulder or the arena boundary.
func _fan(g,f):
	var firing=f.flash>0
	var width=f.rules.width
	for edge in f.rays:
		var distance=f.source.distance_to(edge)
		if distance<1: continue
		var d=f.source.direction_to(edge)
		if firing:
			var alpha=clampf(f.flash/f.rules.flash,0,1)
			g.draw_line(f.source,edge,Color(g.RED,0.36*alpha),width*2)
			g.draw_line(f.source,edge,Color(g.GOLD,alpha),8)
			g.draw_line(f.source,edge,Color(g.WHITE,alpha),3)
			continue
		var fill=Color(g.RED,0.12+0.12*f.progress)
		g.draw_line(f.source,edge,fill,width*2)
		g.draw_circle(edge,width,fill)
		var side=d.orthogonal()*width
		for signum in [-1,1]:
			var off=side*signum
			g.draw_line(f.source+off,edge+off,Color(g.RED,0.92),2)
		g.draw_arc(edge,width,d.angle()-PI/2,d.angle()+PI/2,14,g.RED,2)
		g.draw_dashed_line(f.source,edge,Color(g.RED,0.83),2,10)
		if distance>82:
			var head=f.source.lerp(edge,0.67 if g.subtle else 0.33+0.59*f.progress)
			_arrow(g,head,d,g.GOLD)

func _shelter(g,f):
	var a=f.safe_start
	var b=f.safe_end
	var length=a.distance_to(b)
	if length<2: return
	var d=a.direction_to(b)
	var across=d.orthogonal()*f.rules.safe_width
	var solid=f.phase=="cover"
	var inside=f.covered(g.hero)
	var hue=g.MINT
	var box=PackedVector2Array([a-across,a+across,b+across,b-across])
	g.draw_colored_polygon(box,Color("083638",0.87 if solid else 0.49))
	g.draw_colored_polygon(box,Color(hue,0.22 if inside else 0.08))
	for i in 4:
		var start=box[i]
		var finish=box[(i+1)%4]
		g.draw_line(start,finish,g.INK,6)
		if solid: g.draw_line(start,finish,hue,3)
		else: g.draw_dashed_line(start,finish,hue,2,8)
	if length<40: return
	# The reserve is sampled at the shot, so this portrait follows Q right
	# up to release. Keep it away from the hunter already standing in cover.
	var slot=a.lerp(b,0.5)
	if slot.distance_to(g.hero)<44:
		slot=a+d*20 if a.distance_to(g.hero)>b.distance_to(g.hero) else b-d*20
	if slot.distance_to(g.hero)>=40 and g.FIELD.grow(-8).has_point(slot):
		var sub=g.pair[1-g.hand]
		g.diamond(slot,23,g.INK)
		g.diamond(slot,20,g.HUES[sub])
		g.diamond(slot,17,g.INK)
		g.draw_texture_rect_region(g.players[sub],Rect2(slot.round()-Vector2(12,8),Vector2(24,15)),
			Rect2(0,0,16,10))
	if not inside and length>78:
		for signum in [-1,1]:
			var tip=a.lerp(b,0.5)+across*signum*0.9
			_arrow(g,tip,-d.orthogonal()*signum,hue)

func echo_draw(g):
	var f=g.bell_quarry
	if f.phase=="cover" or f.flash>0: _fan(g,f)
	_draw_rock(g,f)
	if f.phase in ["track","lock","roll","cover"]: _shelter(g,f)

func echo_overlay(g):
	var f=g.bell_quarry
	if f.phase=="cover" and f.covered(g.hero):
		# Keep the E badge out of the way of a charged hands-free counter.
		var sub=g.pair[1-g.hand]
		for side in [-1,1]:
			var at=g.hero+Vector2(25*side,15)
			g.diamond(at,7,g.INK)
			g.diamond(at,5,g.HUES[sub])
			g.diamond(at,2,g.WHITE)
		return
	_cast_overlay(g,f)

func echo_clock(g):
	var f=g.bell_quarry
	if f.phase=="idle": return
	var title="矿场回响"
	var hue=_color(g,f)
	match f.phase:
		"track": title="假身诱石" if f.lured else "滚石瞄准"
		"lock": title="滚石锁定"
		"roll": title="滚石推进"
		"cover":
			title="后备就位" if f.covered(g.hero) else "五线齐射"
			hue=g.MINT if f.covered(g.hero) else g.RED
		"return": title="后备重击" if f.charged else "提前反滚"
	g.mid(title,896,25,17,hue,true)
	g.mid("%.1f 秒"%(ceilf(f.left*10)/10),896,48,16,g.WHITE,true)

func echo_hud(g):
	var f=g.bell_quarry
	var low=minf(f.p.y,f.safe_start.y)<174 and g.hero.y<531
	if f.phase in ["idle","rest"]:
		if f.notice_left>0: g.draw_encounter_label(f.notice,g.RED if f.salvo_hit else g.MINT,low)
		return
	var msg=""
	var hue=g.MINT
	var card=g.next_card()
	var ready=g.card_cd<=0 and f.can_cast(g,card,_aim(g,card))
	var action="E 聚风" if card==g.WIND else "E 远投"
	if f.phase=="return":
		msg=g.MASKS[f.owner]+("反推 · 追加"+g.post_shot.rules[f.owner].name+"，首领易伤" if f.charged else "反推 · 已打断齐射")
	elif f.phase=="cover":
		if f.covered(g.hero):
			var sub=g.pair[1-g.hand]
			msg="守住青带 · "+g.MASKS[sub]+"反推并补"+g.post_shot.rules[sub].name+"，首领易伤"
		elif f.danger(g.hero):
			hue=g.RED
			msg="快躲开红线 · 进石后青带反击"
			if ready: msg+="，或按 "+action+" 打断"
		else:
			msg="进石后青带等齐射，后备反推令首领易伤"
			if ready: msg="进青带等后备重击，或按 "+action+" 提前打断"
	elif f.phase=="track":
		hue=g.GOLD
		msg="假身引石" if f.lured else "滚石瞄准"
		msg+=" · 锁定后侧移，再绕到石后青带"
	elif _danger(g,f):
		hue=g.RED
		msg="侧移避石，再进青带" if ready else "先侧移避石，再绕到石后青带等反击"
		if ready: msg+=" · 或按 "+action+" 打断"
	elif f.covered(g.hero):
		msg="已到石后 · 留在青带等齐射，后备自动重击"
	else:
		msg="绕到石后青带等后备重击"
		if ready: msg+=" · 或按 "+action+" 打断"
	g.draw_encounter_label(msg,hue,low)
