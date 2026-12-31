extends RefCounted

# Inked poses are baked once, including the pieces articulated by the
# captain. Timing, direction and damage areas come from the live enemy.
const INK=Color("080c20")
const WHITE=Color("fffadd")
const AQUA=Color("60fff2")
const HOT=Color("ff8f52")
const AMBER=Color("ffc04f")
const BLOOD=Color("ff4256")
const PALETTE={
	"#":INK, "n":Color("171733"), "m":Color("41203d"),
	"v":Color("542690"), "l":Color("9251e4"), "p":Color("d39aff"),
	"w":WHITE, "s":Color("e1fbff"), "i":Color("98cfff"),
	"b":Color("507bb9"), "a":Color("30416e"), "u":Color("1e274e"),
	"c":AQUA, "t":Color("24b8bd"), "d":Color("186686"),
	"r":BLOOD, "o":HOT, "j":Color("a52142"), "f":Color("681935"),
	"y":AMBER, "g":Color("c1723b"), "h":Color("793e3c")
}
const PUP=[
	[
		"..l......l.",
		".lv..ll.lv.",
		".vlnlllvnv.",
		".#vvvnvnnn#",
		"#lvnnn#nn##",
		"#vvnn#pw#pw",
		".#vnnn#nn##",
		".#vvnnnnnv#",
		"##vlv#vnv##",
		".##..#v#...",
		".....##...."
	],[
		"...........",
		"l.....l..l.",
		"lv..llvlvl.",
		".vlvvnnnnv#",
		".#vnnn#nn##",
		"#lvnn#pw#pw",
		"#vvvnn#nn##",
		".#llvnnnnv#",
		"..#vn#vv###",
		"..#v#..#vv#",
		"..##....###"
	]
]
# Wind-swept gold mane, tucked and extended stride. Their silhouette must
# stay distinct from the purple pups marked by an opening trial.
const PACK=[
	[
		".........y...o..",
		"....o...oy..oo..",
		"..oj..ojyooog#..",
		"...jroyh#rjjj##.",
		"y...ojhnn#nnnn#.",
		".ooygjnvvn#wyy##",
		"..jhnvlvnnnnnng#",
		"..#nvnvnn#n##w#.",
		".#vvn###nn##....",
		"#vn##..#vn#vnn#.",
		"###.....#nn####.",
		".........###...."
	],[
		"................",
		".......o.y...o..",
		"...o..ojry..oo..",
		"..ojrojyyoogj#..",
		"...ojh#n#rjjj##.",
		".yojhnvvn#nnnn#.",
		"..gjvvlvnn#wyy##",
		"...#nvnnnnnnnng#",
		"...#vn#nn#n##w#.",
		"....#vv#n#v#....",
		"....#nn#.#vn#...",
		"....###..###...."
	]
]
# The blue horns frame a pale mask. Keep the swept gold tail and the two
# strides of the rest of the pack, even when reduced effects are enabled.
const HORN=[
	[
		".........s.......s...",
		"....y....sc.....sc...",
		"..oy....#ict#..sct#..",
		"...royyw#dcti#ictd#..",
		"y..jywyg#idissiib#...",
		".oyyog#un#bbiisib##..",
		"..jh#ibbun#ssb#csw##.",
		"..#ubbauun#cct##nns#.",
		".#aainnuab#ddiisssi##",
		"#aab#u##uuiib#wn##s#.",
		"#bu#...#ubbbc#s#..#..",
		"##.....#nu##tuub##...",
		"......#ai#..##bbbi#..",
		".....#bi#.....####...",
		".....###............."
	],[
		".....................",
		".........s.......s...",
		"......y..sc.....sc...",
		"....oy..#ict#..sct#..",
		".yo.oyyw#dcti#ictd#..",
		"..ryywyg#idissiib#...",
		"..jrog#un#bbiisib##..",
		"...h#ibbun#ssb#csw##.",
		"...#bauuun#cct##nns#.",
		"....#nnuab#ddiisssi##",
		"....#u##uuiib#wn##s#.",
		".....#b#ubbbc#s#..#..",
		".....#bi##u#t#.......",
		".....#bi#..#bb#......",
		".....###...####......"
	]
]
const RAGE=[
	[
		"..r....y......o..",
		".or...yo#....or..",
		".rr..#or####orr..",
		".jr##rrrjfrjrj#..",
		"rffrrojjnnnrrfn#.",
		".jrjrnnj#nyjjyo#.",
		"#rrjnfrr##ww##ww#",
		".jfjn#jjnnn#nnn##",
		"#jorr#njornnnnnj#",
		".n#fornnoojw#w#g.",
		"..njrjnrjnnnff#..",
		"..#jjf#jnnrjj#...",
		".#rj#..njr#f#....",
		".yo#...#j#..o....",
		".......yr........"
	],[
		"...r.............",
		"..rr..yo.....o...",
		".ory.#or#...or...",
		"..jr#rrr###orr...",
		".orfrojjffrrjj#..",
		"rjffrnnjjnnrrfn#.",
		".jrrnffj#nyjjyo#.",
		"#rjnrjrj##ww##ww#",
		".jjrj#nnorn#nnn##",
		"#rojr#nnoojnnnnj#",
		".n#rj#nrjnnw#w#g.",
		"..#fjr#jnnnfff#..",
		"...nrj#jn#rjj#...",
		"...yr#..o#.jr#...",
		"...........yo...."
	],[
		".................",
		"......y......o...",
		".or..orr#...orr..",
		"..rojroo###orr#..",
		"r.jrroyrrjryrjn#.",
		".orjrnnjrnojjro#.",
		"..jrfjrr##ny##ny#",
		"orrrj#jnn#ww##ww#",
		"##jor#nnorjnnnnn#",
		"##rfyrnnowrwwwyg.",
		".jrjornryrrfff#..",
		"..#jff#jjrrjn#...",
		"..yo##..#j##yo...",
		".................",
		"................."
	]
]
const WARD=[
	[
		".....y......y.....",
		"....yg#....#gy....",
		"...#g#c####c#g#...",
		"..#duccstttccud#..",
		".#dtcttdudddttcd#.",
		".#tnugggyyygggut#.",
		"#guugdnn##nndguug#",
		"#gudtcw#ww#wwtdug#",
		".#udctt####ttcdu#.",
		".#udttdnyyndttdu#.",
		".#gunngywwygnnug#.",
		"#duc#udgyygdu#cud#",
		"tc#.#duggggud#.#ct",
		"c..dgduc##cudgd..c",
		"...t#..#..#..#t...",
		"..c#..........#c.."
	],[
		"..................",
		"....yy......yy....",
		"...#g#c####c#g#...",
		"..#duccstttccud#..",
		".#dtcttdudddttcd#.",
		".#tnugggyyygggut#.",
		"#guugdnn##nndguug#",
		"#gudtcw#ww#wwtdug#",
		".#udctt####ttcdu#.",
		".#udttdnyyndttdu#.",
		"dgounngywwygnnuogd",
		"c#uc#udgyygdu#cu#c",
		"..#.#duggggud#.#..",
		"..dg#duc##cud#gd..",
		"..ct..t#..#t..tc..",
		"...c.#c....c#.c..."
	]
]
const CAPE=[
	[
		"............#ffj#",
		".........#jjrrjf#",
		".....#jjrrrjjff#.",
		"...#jrrojjffmff#.",
		"..#rrrjjffmfmf#..",
		"#jrjjjjfmffmf#...",
		"..#ffjrjfmff#....",
		"....#jjffmf#.....",
		"..#jrrffmf#......",
		".#rjjff##f#......",
		"#jfff#..##.......",
		"..##............."
	],[
		"............#ffj#",
		".........#jjrrjf#",
		".......#rrrjjff#.",
		"....#jjrojffmff#.",
		".#jrrrjjffmfmf#..",
		"##jjjjjfmffmf#...",
		"..#ffjrjfmff#....",
		"..#fjjrffmf#.....",
		".#jrjjffmf#......",
		"#jf#fff##f#......",
		"#...##..##.......",
		"................."
	]
]
const HELM=[
	"...#y..........y#...",
	"...#gy..####..yg#...",
	"...#ggy#iisi#ygg#...",
	"....#yyiibsiiyy#....",
	"....#bhgyyyygbb#....",
	"...#ibbuywwyubbi#...",
	"...#abbyggggybba#...",
	"...#uu########uu#...",
	"..#bbu#ryy#yyruub#..",
	".#yibau###y###abiy#.",
	"#ywgibau#ygy#uabigw#",
	"#gibgaybbibiibyagib#",
	"#bbgh#bjrywwyrjb#gb#",
	".##aag#fjjrrjj#ga##.",
	".#ibu#gibaayaybi#u#.",
	".#abu#ugggygggu#bu#.",
	".#uau#aybbuubby#au#.",
	"..##.#bbaagaaabb##..",
	".....#uagyyygau#....",
	"....#bbguu##ugb#...."
]
const FEET=[
	[".sibb#..#ibb.","#bbaa#..#baa#","#aaa#...#uan#","####........."],
	[".ibb#..#sbbi.","#aau#..#aabb#","#uau#...#abb#","........#####"]
]
const SHIELD=[
	".....#y#.....",
	"...#gywyg#...",
	".#gygggggyg#.",
	"#ygibbbbbigy#",
	"#ybiugggaaby#",
	"#gbaguyugabg#",
	"#gbuygygyubg#",
	"#gbgyywyygbg#",
	"#gbuygygyubg#",
	"#gbuguyugubg#",
	".#gbugggubg#.",
	".#gbaauaabg#.",
	"..#gbbuubg#..",
	"...#gabag#...",
	"....#ggg#....",
	".....#g#....."
]
const HAMMER=[
	".###..##..###.",
	"#siy##yy##yis#",
	"#ibggywwyggbi#",
	"#ibubyggybuai#",
	"#bbuagyygauab#",
	"#bbuuayyauuab#",
	"#aauubggbuuaa#",
	"#abyggyyggyba#",
	"#iig##gg##gii#",
	".###..##..###."
]

const ROLES=["pup","rage","ward","captain"]
const Swarm=preload("res://scripts/solo_swarm.gd")
var pups=[]
var pack=[]
var horns=[]
var pursuers=[]
var beetles=[]
var capes=[]
var boots=[]
var armor
var shield
var hammer

func handles(e):
	return e.get("open_role","") in ROLES

func _texture(rows):
	var image=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key=rows[y][x]
			if key!=".": image.set_pixel(x,y,PALETTE[key])
	return ImageTexture.create_from_image(image)

func _prepare():
	for rows in PACK: pack.append(_texture(rows))
	for rows in HORN: horns.append(_texture(rows))
	for rows in PUP: pups.append(_texture(rows))
	for rows in RAGE: pursuers.append(_texture(rows))
	for rows in WARD: beetles.append(_texture(rows))
	for rows in CAPE: capes.append(_texture(rows))
	for rows in FEET: boots.append(_texture(rows))
	armor=_texture(HELM)
	shield=_texture(SHIELD)
	hammer=_texture(HAMMER)

func monster(g,e):
	if armor==null: _prepare()
	var p=e.p.round()
	var flip=e.dir.x<0
	var pose=int(g.elapsed*(10 if e.open_role=="pup" else 7)+e.phase)%2
	var tint=Color(5,5,5) if e.hurt>0 else Color.WHITE
	g.draw_circle(p+Vector2.DOWN*e.r*0.7,e.r,Color("01061580"))
	if e.open_role=="captain":
		_captain(g,e,p,pose,tint,flip)
		return
	if e.rest>0:
		pose=0
		p.y+=3
	elif e.charge>0 and not g.subtle:
		var hue=AQUA if e.open_role=="ward" else HOT
		for side in [-1,1]:
			var edge=p+e.dir.orthogonal()*side*9
			g.draw_line(edge,edge-e.dir*34,Color(hue,0.7),3)
	elif e.windup>0:
		p-=e.dir*roundf(4*(1-e.windup/e.windup_total))
	match e.open_role:
		"pup":
			if e.has("surge"):
				var scattered=e.get("scatter_until",0.0)>g.elapsed
				if scattered:
					# A muted body and a split mint trail indicate lost contact.
					if e.hurt<=0: tint=Color("87daddb0")
					var scatter=g.night.director.surge.rules.scatter
					if not g.subtle and e.scatter_until-g.elapsed>scatter.time-scatter.move_time:
						var away=Vector2(0,e.scatter_dir)
						g.draw_line(p-away*12,p-away*24,Color(g.MINT,0.65),3)
						g.draw_rect(Rect2(p-away*30-Vector2(1,1),Vector2(3,3)),g.MINT)
				elif e.contact_after>g.elapsed and not g.subtle:
					g.draw_line(p-e.dir*12,p-e.dir*25,Color(HOT,0.55),2)
				g.sprite(horns[pose] if e.get("leader",false) else pack[pose],p,2,tint,flip)
			else: g.sprite(pups[pose],p,2,tint,flip)
		"rage":
			var lunging=e.windup>0 or e.charge>0
			g.sprite(pursuers[2 if lunging else pose],p,2,tint,flip)
		"ward":
			g.sprite(beetles[pose],p,2,tint,flip)
			_plates(g,e,p)
	if e.weak>0: broken(g,e)
	if e.hp<e.maxhp:
		var w=e.r*2
		var at=e.p.round()+Vector2(-e.r,-e.r-13)
		if e.get("leader",false): at.y=p.y+(17 if p.y<g.FIELD.end.y-12 else -43)
		g.draw_rect(Rect2(at-Vector2.ONE,Vector2(w+2,5)),INK)
		g.draw_rect(Rect2(at,Vector2(ceilf(w*e.hp/e.maxhp),3)),BLOOD)

func _plates(g,e,p):
	if e.plates<=0:
		# The glowing exposed core replaces the intact gold breastplate.
		g.diamond(p+Vector2.DOWN*6,10,INK)
		g.diamond(p+Vector2.DOWN*6,8,BLOOD)
		g.diamond(p+Vector2.DOWN*6,4,WHITE)
	else:
		var count=int(Swarm.rules.ward.plates)
		var arc=TAU/count
		for i in count:
			var angle=PI*0.5+i*arc
			var lit=i<e.plates
			g.draw_arc(p,e.r+4,angle-arc*0.4,angle+arc*0.4,8,INK,7)
			g.draw_arc(p,e.r+4,angle-arc*0.37,angle+arc*0.37,8,AQUA if lit else PALETTE.a,4)
			if lit:
				var stud=p+Vector2.from_angle(angle)*(e.r+4)
				g.diamond(stud,5,INK)
				g.diamond(stud,3,AMBER)
	if e.crack>0 and not g.subtle:
		for i in 4:
			var axis=Vector2.from_angle(i*PI*0.5+PI*0.25)
			var start=p+axis*(e.r+6)
			g.draw_line(start,start+axis*9,WHITE,3)

func broken(g,e):
	# The same mark also appears on the heavy guard stunned by a charge.
	var p=e.p.round()+Vector2(e.r+6,-e.r*0.55)
	g.diamond(p,9,INK)
	g.diamond(p,7,AMBER)
	g.draw_line(p+Vector2(-2,-6),p+Vector2(2,-1),INK,3)
	g.draw_line(p+Vector2(2,-1),p+Vector2(-2,1),INK,3)
	g.draw_line(p+Vector2(-2,1),p+Vector2(2,6),INK,3)

func _captain(g,e,p,pose,tint,flip):
	var exposed=e.cap_state=="open"
	var progress=1-e.cap_left/e.cap_span
	var side=-1 if flip else 1
	var lift=0.0
	var head_height=-13
	if e.cap_state=="warn":
		head_height-=roundf(30*progress)
	elif e.cap_state=="leap":
		lift=roundf(28*sin(progress*PI))
		head_height=roundf(lerpf(-43,18,progress*progress))
	elif exposed:
		head_height=18
		pose=0
		if not g.subtle: g.draw_circle(p,e.r+9,Color(AMBER,0.15+0.07*sin(g.elapsed*14)))
		if e.cap_flash>0:
			var left=e.cap_flash/(e.cap_flash+e.cap_span-e.cap_left)
			g.draw_arc(e.cap_target,lerpf(25,e.cap_radius,1-left),0,TAU,44,Color(AMBER,left),5)
	var body=p+Vector2(0,-5-lift+(5 if exposed else -2*pose))
	var plate=p+Vector2(26*side,16) if exposed else body+e.dir*24+Vector2.DOWN*7
	# Keep the visor clear when the shield points towards the top edge.
	var behind=exposed or e.dir.y< -0.55
	if behind and not exposed: plate+=e.dir*12
	g.sprite(capes[pose],body+Vector2(-19*side,14),3,tint,flip)
	if behind: g.sprite(shield,plate,2,tint,flip)
	g.sprite(boots[pose],p+Vector2(0,24-lift),3,tint,flip)
	g.sprite(armor,body,3,tint,flip)
	var hand=body+Vector2(-19*side,12)
	var head=body+Vector2(-34*side,head_height)
	g.draw_line(hand,head,INK,9)
	g.draw_line(hand,head,PALETTE.g,5)
	g.sprite(hammer,head,2,tint)
	if not behind: g.sprite(shield,plate,2,tint,flip)
	if exposed:
		g.draw_arc(p,e.r+10,-PI/2,TAU*(1-progress)-PI/2,40,INK,7)
		g.draw_arc(p,e.r+10,-PI/2,TAU*(1-progress)-PI/2,40,AMBER,3)
		_target(g,body+Vector2.DOWN*7,12)
	else:
		var angle=e.dir.angle()
		g.draw_arc(p,e.r+10,angle-e.cap_angle,angle+e.cap_angle,24,INK,7)
		g.draw_arc(p,e.r+10,angle-e.cap_angle,angle+e.cap_angle,24,AMBER,3)
		_target(g,p-e.dir*(e.r+8),8)

func _target(g,p,r):
	g.diamond(p,r+2,INK)
	g.diamond(p,r,AMBER)
	g.diamond(p,r-3,BLOOD)
	g.diamond(p,r-5,WHITE)

func warning(g,e):
	if e.open_role=="captain":
		if e.windup>0: _hammer_warning(g,e)
		return
	if e.windup<=0 and e.charge<=0: return
	var p=e.p
	var end=e.sprint_end
	if p.is_equal_approx(end): return
	var axis=p.direction_to(end)
	var radius=e.r+g.PLAYER_RADIUS
	var edge=axis.orthogonal()*radius
	var left=clampf(e.windup/e.windup_total,0,1)
	var hue=AQUA if e.open_role=="ward" else HOT
	# The collision test sweeps a disc along the remaining locked path.
	var fill=Color(BLOOD,0.22-0.10*left)
	g.draw_line(p,end,fill,radius*2)
	for side in [-1,1]:
		var offset=edge*side
		g.draw_line(p+offset,end+offset,INK,4)
		g.draw_line(p+offset,end+offset,BLOOD,2)
		var center=end if side==1 else p
		var angle=(axis*side).angle()
		g.draw_arc(center,radius,angle-PI/2,angle+PI/2,18,INK,4)
		g.draw_arc(center,radius,angle-PI/2,angle+PI/2,18,BLOOD,2)
	g.draw_dashed_line(p,end,Color(hue,0.8),2,9)
	g.night.forms.chevron(g,p.lerp(end,1-0.8*left),axis,10,hue)

func _hammer_warning(g,e):
	var p=e.cap_target
	var r=e.cap_radius
	var left=clampf(e.windup/e.cap_warning,0,1)
	g.draw_circle(p,r,Color(BLOOD,0.23-0.12*left))
	g.draw_arc(p,r,0,TAU,64,INK,7)
	g.draw_arc(p,r,0,TAU,64,BLOOD,4)
	if left>0.05: g.draw_arc(p,r*left,0,TAU,48,AMBER,2)
	if e.p.distance_to(p)>e.r+12:
		g.draw_dashed_line(e.p+e.p.direction_to(p)*e.r,p,Color(HOT,0.8),2,9)
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		g.night.forms.chevron(g,p+axis*(r-10),-axis,8,WHITE)
