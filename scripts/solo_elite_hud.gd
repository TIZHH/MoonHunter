extends RefCounted

# Portraits share a palette, but the brow, eyes and silhouette identify each
# opponent. Rows run from the left edge to the centre pixel, inclusive.
const PALETTE={
	"#":Color("050b1b"),"d":Color("182441"),"b":Color("34446d"),
	"s":Color("647da6"),"i":Color("bdddf5"),"w":Color("fff8dc"),
	"o":Color("af5131"),"g":Color("f59c3c"),"y":Color("ffe381"),
	"r":Color("e23654"),"f":Color("ff8363"),"v":Color("125563"),
	"t":Color("25b6a8"),"m":Color("a5ffe4")
}
const HEADS={
	"king":[
		"..y.......","..g..y....","y.g..g....","ggy.gg...y",
		".gyyg..#yg","..ogyygygd","..#ioggdbm",".#mti##gtw",
		"..#tvdyggm","...#b#dygy","...#i##dgb","...#bgmm#s",
		"..#tis##db",".#tvbby#si","..#db#ggy#","....#bo#dg",
		".....#bg##",".......###"
	],
	"captain":[
		"..y.......","..gy....ii","..oyg.issb","...oyissbb",
		"...#syyyyy","..#isbgoyw","..#sbbgygg","..#bbd####",
		".#ybs#fyw#","#ygibd#rry","#gdbsg##dg",
		"#od#bby#si",".##r#bdyyg",".#frro#bgg",
		"#frddi#rry","#odiisdrro","..#sbgyd#o","...#bo#d##"
	],
	3:[
		".........y",".....y..yw",".....gygyy",".....#goog",
		"....#iiiii","...#issbbs","..#bsigbgb","..#bsggggg",
		".isbdd####","isbdb#rffy","b#d#sd####","d#s#ssddbb",
		"b#igbsb#s#","s#gbdbb#b#","#b#dbdb#d#","..##sydbbb",
		"....#ggo##","......####"
	],
	2:[
		".........y",".....y..yw",".....gygyy",".....#goog",
		".....#mmmm","....#mtttv","...#mtvvdd","..#ttvd###",
		"..#tvd####",".#tvd#tmm#",".#vd##vt##",".#vdd##dbs",
		"#tvd#vvddi","#vd##ttvdb","##di#vmmvt",".#svv#vtmm",
		"..#vd#dvtv","...##dd#dd"
	],
	1:[
		".........y",".....y..yw","..y..gygyy","..gy.#goog",
		"..oygfffrf","r..gffroor","rf#ofroddb","orf#oro#bg",
		".orf###org",".#rofyw##y","..#orff#bg",".#f#or##sg",
		".#rdo##w#s","#ro#d#i##d","##dbd##rr#",
		".#db#ri##w","..##d#orr#",".....##dd#"
	]
}
const NAMES={0:"金冠追兵",1:"金冠冲锋",2:"金冠射手",3:"金冠重甲","captain":"铁甲首领","king":"月角王"}
const DANGER=Color("ff8790")
const FRAME=Color("101d36")
const DARK=Color("060d21")
var _faces={}
var _shown=null
var _last_time=0.0
var _trail=0.0
var _others=0

func _face(kind):
	if _faces.has(kind): return _faces[kind]
	var rows=HEADS[kind]
	var size=rows[0].length()*2-1
	var image=Image.create(size,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var c=rows[y][x]
			if c==".": continue
			image.set_pixel(x,y,PALETTE[c])
			image.set_pixel(size-x-1,y,PALETTE[c])
	_faces[kind]=ImageTexture.create_from_image(image)
	return _faces[kind]

func _target(g):
	_others=0
	var n=g.night
	if n.king.active and n.king.foe!=null and n.king.foe.hp>0: return n.king.foe
	var opening=n.director.opening
	if opening.active:
		if opening.boss!=null and opening.boss.hp>0: return opening.boss
		var t=opening.trials
		if t.mode=="focus" and not t.targets.is_empty() and t.targets[0].hp>0:
			return t.targets[0]
		if t.mode!="" or t.until>g.elapsed: return null
	# Keep the oldest elite until it dies. A pair changing distance to the
	# player must not make the portrait and health bar swap every few frames.
	var first=null
	for e in g.enemies:
		if e.hp<=0 or not e.get("night_elite",false): continue
		if first==null: first=e
		else: _others+=1
	return first

func _plate(g,x,y,w,h,color):
	g.draw_rect(Rect2(x+6,y,w-12,h),color)
	g.draw_rect(Rect2(x,y+6,w,h-12),color)
	g.draw_rect(Rect2(x+3,y+3,w-6,h-6),color)

func _frame(g,e,kind,rim):
	_plate(g,382,627,516,80,DARK)
	_plate(g,385,630,510,74,rim.darkened(0.42))
	_plate(g,387,632,506,70,FRAME)
	g.draw_rect(Rect2(454,664,437,35),Color("0a142b"))
	for side in [-1,1]:
		var y=667+side*36
		g.draw_rect(Rect2(452,y-1,58,2),rim)
		g.diamond(Vector2(514,y),4,rim)
		g.draw_rect(Rect2(841,y-1,42,2),rim)
	_plate(g,382,629,74,76,rim)
	_plate(g,385,632,68,70,DARK)
	_plate(g,389,636,60,62,FRAME.lerp(rim,0.12))
	for side in [-1,1]:
		g.diamond(Vector2(419+side*35,667),5,rim)
		g.diamond(Vector2(419+side*35,667),2,DARK)
	var flash=clampf(e.hurt*9,0,0.45) if not g.subtle else 0.0
	var tex=_face(kind) if HEADS.has(kind) else g.mobs[0]
	g.sprite(tex,Vector2(419,667),3,Color(1+flash,1+flash,1+flash))
	g.label(NAMES[kind],468,656,19,g.WHITE,true)
	if _others>0: g.label("+%d"%_others,550,655,16,rim,true)

func _health(g,e):
	var ratio=clampf(e.hp/float(e.maxhp),0,1)
	if g.subtle or not is_same(_shown,e) or g.elapsed<_last_time:
		_trail=ratio
	else:
		_trail=maxf(ratio,_trail-(g.elapsed-_last_time)*0.90)
	_last_time=g.elapsed
	_shown=e
	var size=ceili(350*ratio)
	var fill=Color("fe5368")
	g.draw_rect(Rect2(466,670,356,22),Color("3c4d72"))
	g.draw_rect(Rect2(468,672,352,18),DARK)
	g.draw_rect(Rect2(469,673,350,16),Color("39243e"))
	if _trail>ratio:
		g.draw_rect(Rect2(469,673,ceili(350*_trail),16),Color("ffd09a"))
	g.draw_rect(Rect2(469,673,size,16),fill.darkened(0.32))
	g.draw_rect(Rect2(469,673,size,12),fill)
	g.draw_rect(Rect2(469,673,size,3),Color("ffad9c"))
	for i in range(1,10):
		g.draw_rect(Rect2(468+i*35,673,2,16),Color("0a0a21a8"))
	g.mid("%d%%"%ceili(100*ratio),855,688,19,g.WHITE,true)

func _cue(g,label,hue,remaining=-1.0):
	var warning=hue==DANGER
	_plate(g,580,637,180,24,FRAME.lerp(hue,0.16))
	if warning:
		for side in [-1,1]:
			g.draw_rect(Rect2(669+side*72,642,3,8),hue)
			g.draw_rect(Rect2(669+side*72,652,3,3),hue)
	g.mid(label,670,655,17,hue,true)
	if remaining>=0:
		g.draw_rect(Rect2(584,661,172*clampf(remaining,0,1),2),hue)

func _timer(g,label,seconds):
	var color=DANGER if seconds<5 else g.GOLD
	g.mid("%s  %ds"%[label,ceili(maxf(seconds,0))],827,655,16,color,true)

func _king(g):
	var k=g.night.king
	var remaining=k.left/maxf(k.duration,0.001)
	var move="飞扑"
	match k.phase:
		"approach":
			_cue(g,"等红圈",g.GOLD,remaining)
			move="举锤"
		"hammer":
			_cue(g,"躲开红圈",DANGER,remaining)
			move="重锤"
		"track":
			if g.glade.aligned: _cue(g,"等红线",g.MINT,remaining)
			else: _cue(g,"引向萤草",g.GOLD,remaining)
		"lock","rush": _cue(g,"横移躲扑",DANGER,remaining)
		"stun","rest":
			_cue(g,"反击  %.1fs"%(ceilf(k.left*10)*0.1),g.MINT,remaining)
			move="破甲" if k.phase=="stun" else "收势"
		"retreat":
			_cue(g,"追击",g.MINT,remaining)
			move="撤退"
	g.mid(move,827,655,17,g.PALE,true)

func _captain(g,e):
	match e.cap_state:
		"warn","leap": _cue(g,"躲开红圈",DANGER,e.windup/e.cap_warning)
		"open": _cue(g,"反击  %.1fs"%(ceilf(e.cap_left*10)*0.1),g.MINT,e.cap_left/e.cap_span)
		"march":
			var back=e.dir.dot(e.p.direction_to(g.hero))<=-cos(e.cap_angle)
			if back: _cue(g,"背后追击",g.MINT)
			else: _cue(g,"绕背攻击",g.GOLD)
	_timer(g,"撤退",g.captain.rules.leave_at-g.elapsed)

func _elite(g,e):
	var t=g.night.director.opening.trials
	if t.mode=="focus": _timer(g,"集火",t.deadline-g.elapsed)
	else: g.mid("%d / %d"%[ceili(e.hp),ceili(e.maxhp)],827,655,16,g.PALE,true)
	if e.windup>0 or e.charge>0:
		match e.k:
			1: _cue(g,"横移躲冲锋",DANGER)
			2: _cue(g,"横移躲箭",DANGER)
			3: _cue(g,"躲开红圈",DANGER,e.windup/g.SLAM_WINDUP)
	elif e.weak>0:
		_cue(g,"破甲  %.1fs"%(ceilf(e.weak*10)*0.1),g.MINT)
	elif e.has("star_group") and not e.star_group.paid and not e.has("clash_pair"): _cue(g,"击杀一只破甲",g.GOLD)
	elif e.has("clash_pair"): _cue(g,"引冲锋撞重甲",g.GOLD)
	elif e.k==3 and e.pattern==0 and e.has("slam"): _cue(g,"引追兵入圈",g.GOLD)
	else: _cue(g,"集中攻击",g.GOLD)

func draw(g) -> bool:
	var e=_target(g)
	if e==null:
		_shown=null
		return false
	var kind=e.k
	var rim=g.GOLD
	if e.has("king"):
		kind="king"
		rim=Color("66ebd6")
	elif e.get("open_role","")=="captain":
		kind="captain"
		rim=Color("ff9c5c")
	elif not NAMES.has(kind): kind=0
	_frame(g,e,kind,rim)
	_health(g,e)
	match kind:
		"king": _king(g)
		"captain": _captain(g,e)
		_: _elite(g,e)
	return true
