extends RefCounted

const COLORS={
	"#":"090e23", "n":"28264b", "w":"fff6db", "j":"c9eaff",
	"x":"b7fbff", "s":"60ceff",
	"b":"5386ec", "i":"4341ac", "v":"8050d6", "l":"bf99ff", "p":"ff76aa",
	"m":"b3ffe3", "c":"53e6d0", "t":"239b9b", "d":"176064", "g":"51d87c", "a":"c7f461",
	"y":"ffda71", "u":"cf873f", "h":"874333", "o":"ff832c", "r":"f33542", "f":"a02641"
}

const FRAMES={
	"reaver":[[
		".....#.....#.......",
		"....#o##..#o#..#...",
		"....#oy####o#..ww#.",
		"...##fyooooo##.#jw#",
		"..#f#yyrffrry#..#jw",
		".#rrnfn#y#ny##..#jw",
		"#ro#nnf#wn#w#..#jw#",
		"#f#nifh#jwyw###jw#.",
		"#n#vvnruhn#nooyw#..",
		".#nvifnyuh#yy#n#...",
		"..#ifn#n###w#f#....",
		"..#ho#....#oy#.....",
		"..###......##......"
	],[
		"...................",
		".....#.....#...#...",
		"....#o##..#o#..ww#.",
		"....#oy####o#..#jw#",
		"...##fyooooo##..#jw",
		".##f#yyrffrry#..#jw",
		"#ornnfn#y#ny##.#jw#",
		"#f#nifn#wn#w###jw#.",
		"#n#vvfh#jwyw#oyw#..",
		".##vifnuyhnoy#n#...",
		"..#if#n#u##w#f#....",
		".#ho#...#n#..#oy#..",
		".###.....#....##..."
	],[
		"...#wwwwwwwww#.....",
		"..#wjjjyyjjjjw#....",
		".#wj#o#ff#o##jw#...",
		".w#.#y####y#..#w...",
		".#.#fyoyyoyf#..#...",
		"..#oyyrffryyo#.....",
		".##ffn#y#ynff##....",
		"#orrfn#wnwnfrro#...",
		"#fff#h#wwnww#ff#...",
		".#nn#iroyyori##....",
		"..#vn#nuyun#n#.....",
		"..#oy##nih##yo#....",
		"..###..###..###...."
	],[
		"...................",
		".....#.....#.......",
		"....#o##..#o#......",
		"....#oy####o#......",
		"...##fyooooo##.....",
		"..#f#yyrffrry#.....",
		".#rrnfn#y#ny##..##.",
		"#ro#nfn#wn#w###oy#.",
		"#f#nivh#jwyw#nny#..",
		"#n#vvfnuyhri###....",
		".##if#n#u##foy#....",
		".#ho#...#n#.##.....",
		".###.....#........."
	]],
	"mouse_gate":[[
		"....#...........#....",
		"...#o#.........#o#...",
		".#.#o#.........#o#.#.",
		"#o#oy#.........#yo#o#",
		"#ooyyo#.......#oyyoo#",
		"#oywyo#.......#oywyo#",
		".#oyo###########oyo#.",
		".#u#ywwwwwwwwwwwy#u#.",
		".#u#ooooooooooooo#u#.",
		".#h###############h#.",
		"..#...............#.."
	]],
	"mouse":[[
		"......##.........",
		".....#wx#........",
		"....#wxsb#..##...",
		"....#xsbb###lp#..",
		".....#sb#jw#lv#..",
		".##.##yu#lp#jj#..",
		"#p##lllv#lvjj#j#.",
		".#p#vvvnlvljjjwp#",
		"..#nivvijlwwwww#.",
		"...#iv#nwn###p#..",
		"..#pp#..###..##..",
		"...##............"
	],[
		".................",
		"......##.........",
		".....#wx#...##...",
		"....#wxsb#.#lp#..",
		"....#xsbb###lv#..",
		"##...#sb#jw#jj#..",
		"#p#.##yu#lp#j#j#.",
		".#p#lllv#lvjjjwp#",
		"..#nvvvnlvwwwww#.",
		"...#ivvijww###...",
		"....#p##p##......",
		".....#..#........"
	],[
		"......##.........",
		".....#wx#........",
		"....#wxsb#.......",
		"....#xsbb#..##...",
		".....#sb####lp#..",
		"....##yu#jw#lv#..",
		"..##lllv#lp#jj#..",
		".#pnvvvn#lvj##j#.",
		"#p##ivvijlljjjwp#",
		".#..#vijwwwwwww#.",
		"....#pp####pp#...",
		".....##....##...."
	],[
		".................",
		".................",
		"..##.............",
		".#p#.............",
		".#p#..##.........",
		"..#p##wx#........",
		"...##wxsb#.......",
		"....#xsbb###.....",
		".....#sb#jw#.....",
		"....##yu#lp###...",
		"....#llv#lvjjj#..",
		".....#########..."
	]],
	"bat":[[
		"..##.....##..",
		".#b#.....#b#.",
		"#bi#.#.#.#ib#",
		"#li##b#b##il#",
		"#vib#vbv#biv#",
		"#ivv#####vvi#",
		"#n#i#p#p#i#n#",
		"##.#nw#wn#.##",
		"....#nin#....",
		".....#v#.....",
		"......#......"
	],[
		".............",
		"....#...#....",
		"....#b#b#....",
		"..###vbv###..",
		".#lb#####bl#.",
		"#bvi#p#p#ivb#",
		"#iv#nw#wn#vi#",
		"#v#i#nin#i#v#",
		"#i#.#nvn#.#i#",
		"#n...###...n#",
		".#.........#."
	],[
		".##.....##.",
		".#b#...#b#.",
		"#li#b#b#il#",
		"#bv#vbv#vb#",
		".#i#####i#.",
		".#vrw#wrv#.",
		".#in#f#ni#.",
		"..#y#n#y#..",
		"..#w###w#..",
		".#w#...#w#.",
		"..#.....#.."
	],[
		"....#...#....",
		"##..#b#b#..##",
		"#b##ivbvi##b#",
		"#lbv#####vbl#",
		".#ivrw#wrvi#.",
		"..#n#fff#n#..",
		".#y#nw#wn#y#.",
		"#w#.#####.#w#",
		".#.........#."
	],[
		"....#...#....",
		"....#b#b#....",
		"...##vbv##...",
		"..#bi###ib#..",
		".#iv#l#l#vi#.",
		"#vi#nnnnn#iv#",
		"#i##nw#wn##i#",
		"#n..#####..n#",
		".##.......##."
	]],
	"beetle":[[
		".......#...#.",
		"...####u#.#y#",
		"..#yyuu#u#yu#",
		".#ywuuuh#yyh#",
		"#uyuhh#n#yuh#",
		"#uuhd#cy#uwu#",
		"#hhdtn###yuh#",
		".##n#dn#huy#.",
		".#t#.#t##hh#.",
		"#d#..#d#.#d#.",
		"##...##..###."
	],[
		"...........#.",
		".......#..#y#",
		"...####u##yu#",
		"..#yyuu#uyyh#",
		".#ywuuuh#yuh#",
		"#uyuhh#n#uwu#",
		"#uuhd#cy#yuh#",
		"#hhdtn###uy#.",
		".##n#dn#hh#..",
		"..#t#.#t##d#.",
		"..#dd##dd####"
	]],
	"beetle_open":[[
		".......#.....",
		"...####u#....",
		"..#yyuu#u#...",
		".#ywuuuh###..",
		"#uyuhh#n#c#..",
		"#uuhd#cm#ct#.",
		"#hhdtn###dd#.",
		".##n#dn#h##..",
		".#t#.#t##dt#.",
		"#d#..#d#..#..",
		"##...##......"
	],[
		".............",
		".......#.....",
		"...####u#....",
		"..#yyuu#u#...",
		".#ywuuuh##...",
		"#uyuhh#n#c#..",
		"#uuhd#cm#ct#.",
		"#hhdtn###dd#.",
		".##n#dn#h##..",
		"..#t#.#t#dt#.",
		"..#dd##dd##.."
	]],
	"spider":[[
		"..d.#####.d..",
		".#g#gaagd#g#.",
		"#gdgdagadgdg#",
		"#d#ddgdgdd#d#",
		".#g#######g#.",
		"#gg#a###a#gg#",
		"#d#nya#ayn#d#",
		"#.gd#####dg.#",
		".#g##w#w##g#.",
		"#d#..###..#d#"
	],[
		"#.d.#####.d.#",
		"dgg#gaagd#ggd",
		"#dg#dagad#gd#",
		".##d#####d##.",
		"#gg#a###a#gg#",
		"#d#nya#ayn#d#",
		"#..d#####d..#",
		"..#g#w#w#g#..",
		"..#d#...#d#..",
		"..#.......#.."
	]],
	"lantern":[[
		"....###....",
		"...#y#u#...",
		"...#ucu#...",
		"..#tcmct#..",
		".#cdtttdc#.",
		"#tyyyyyyyt#",
		".#cmwwwmc#.",
		".#m#www#m#.",
		".#c#mwm#c#.",
		".#tcmmmct#.",
		"..#uyyyu#..",
		".ct#dcd#tc.",
		".t...m...t."
	],[
		"...###.....",
		"..#y#u#....",
		"...#ucu#...",
		"..#tcmct#..",
		".#cdtttdc#.",
		"#tyyyyyyyt#",
		".#cmwwwmc#.",
		".#m#www#m#.",
		".#c#mwm#c#.",
		"m#tcmmmct#m",
		".ctuyyyutc.",
		"...#dcct#..",
		"......m...."
	]],
	"moth":[[
		".#..j...j..#.",
		"#j#..b.b..#j#",
		"#wj##n#n##jw#",
		"#wiij#w#jiiw#",
		"#jbwi#b#iwbj#",
		".#iii#y#iii#.",
		".jwwb#w#bwwj.",
		"#bib#nyn#bib#",
		"#jwji#b#ijwj#",
		".#ji#.#.#ij#.",
		"..b.......b.."
	],[
		"....j...j....",
		"...#.b.b.#...",
		"..#j#n#n#j#..",
		"..#wj#w#jw#..",
		"..#ii#b#ii#..",
		"..#wb#y#bw#..",
		".#bij#w#jib#.",
		".#jw#nyn#wj#.",
		"#jbi#nbn#ibj#",
		"#wi#..#..#iw#",
		".j.........j."
	]],
	"bomb":[[
		".....o.......",
		".....ro.o....",
		"....#ryr#....",
		"..y#hfuhf#y..",
		"..uoyyyyrou..",
		"..#wyooyor#..",
		".#ry##ro##r#.",
		".#ro#wrrw#o#.",
		"..#frroyrr#..",
		"..#nfffffn#..",
		".#uh##.##hu#.",
		".###.....###."
	],[
		"......o......",
		"....o.y......",
		"....ryor.....",
		".y##frrhf##y.",
		".#uoyyyyoyu#.",
		"#roywwyyyoor#",
		"#oyw##oo##or#",
		"#oyo#wrrw#yo#",
		"#rooyyoyyoof#",
		".#frroooorf#.",
		"..#nhfffhn#..",
		"..#u#...#u#.."
	]],
	"mantis":[[
		"...g.....g...",
		".m..d...d..m.",
		"mg.##d#d##.gm",
		"mg#gggaggg#gm",
		"g##aygdgya##g",
		"t.#dddgddd#.t",
		".g#.##a##.#g.",
		".#dt#dgd#td#.",
		"...#dgagd#...",
		".#gg#dgd#gg#.",
		"#d..#tdt#..d#",
		"#....#d#....#",
		"......#......"
	],[
		".............",
		"..g.......g..",
		"...dd...dd...",
		"...##d#d##...",
		"..#gggaggg#..",
		"..#aygdgya#..",
		".gd#ddgdd#dg.",
		"#t#d##a##d#t#",
		"#g##dgagd##g#",
		".mg##dgd##gm.",
		"..mg#tdt#gm..",
		".#d.m#d#m.d#.",
		"#d....#....d#"
	]],
	"oracle":[[
		"....#y#......",
		"...#uvu#.....",
		"..#vlvvi#.y..",
		"..#viyii#uyu#",
		".#uyyuyyu#wyu",
		"#v#n#n#n#uyyy",
		"#i#y###y#.#u#",
		".#ivvyvv##h#.",
		".#lviuiivyh#.",
		"#vi#iyi#i##..",
		"#i#viyi#v#...",
		".#uyuiuyu#...",
		"..##...##...."
	],[
		"...#y#.....y.",
		"..#uvu#...uy#",
		"..#vlvvi##wyu",
		"..#viyii#uyyy",
		".#uyyuyyu##u#",
		"#v#n#n#n#ih#.",
		"#i#y###y#vh#.",
		".#ivvyvvyh#..",
		"#lviuiiv##...",
		"#i#viyi#v#...",
		".#viiyi#iv#..",
		"#uyuuiiuyu#..",
		".##.....##..."
	]]
}

var textures={}

func _texture(rows:Array) -> ImageTexture:
	var image=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var symbol=rows[y][x]
			if symbol!=".": image.set_pixel(x,y,Color(COLORS[symbol]))
	return ImageTexture.create_from_image(image)

func draw(g,id:String,p:Vector2,scale_px:int,tint:Color,face_left:bool,frame:int):
	if not textures.has(id):
		textures[id]=[]
		for rows in FRAMES[id]: textures[id].append(_texture(rows))
	g.sprite(textures[id][frame],p,scale_px,tint,face_left)

func _mouse_path(g,a:Vector2,b:Vector2,returning:bool):
	if a.distance_squared_to(b)<84*84: return
	var center=a.lerp(b,0.5)
	var axis=a.direction_to(b)
	var hue=g.night_art.HONEY if returning else g.night_art.ICE
	if not g.subtle:
		g.draw_dashed_line(a+axis*30,b-axis*22,Color(hue,0.46),2,5)
	if center.distance_squared_to(g.hero)>28*28:
		g.night.forms.chevron(g,center.round(),axis,6,hue)
		if returning: g.night.forms.chevron(g,(center+axis*11).round(),axis,6,hue)

func mouse(g,e,p,tint,pose):
	var state=e.mouse_state
	if state=="escaped": return
	var ice=g.night_art.ICE
	var returning=e.get("mouse_returned",false)
	# The hollow turn and the suspended crystal are distinct from loose XP.
	var goal=e.lock+Vector2.UP*56
	if goal.distance_squared_to(g.hero)<38*38: goal=e.lock+Vector2.DOWN*56
	if g.night.creatures.mouse.sealed(g,e):
		draw(g,"mouse_gate",goal,3,Color.WHITE,false,0)
		g.sprite(g.night_art.stamps[0],goal+Vector2.UP*6,2)
	else:
		g.sprite(g.night_art.stamps[0],goal,2)
		var inward=goal.direction_to(e.lock)
		g.night.forms.chevron(g,goal+inward*23,inward,6,g.night_art.HONEY if returning else ice)
	if not e.mouse_turned:
		var turn=e.mouse_turn
		_mouse_path(g,e.launch if state=="approach" else e.p,turn,returning)
		_mouse_path(g,turn,e.lock,returning)
		if not e.mouse_blocked and turn.distance_squared_to(e.p)>26*26:
			var reach=g.night.creatures.by_id.mouse.catch_radius
			if turn.distance_squared_to(g.hero)<=reach*reach:
				for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
					g.night.forms.chevron(g,turn+dir*reach,-dir,6,g.GOLD)
			else:
				g.diamond(turn,15,g.INK)
				g.diamond(turn,12,ice)
				g.diamond(turn,8,g.INK)
				g.diamond(turn,3,g.WHITE)
	else:
		_mouse_path(g,e.p,e.lock,returning)
	if state=="stumble":
		pose=2
		for side in [-1,1]:
			var lift=0 if g.subtle else roundi(3*sin(g.elapsed*19))*side
			var star=(p+Vector2(side*22,-19+lift)).round()
			g.diamond(star,6,g.INK)
			g.diamond(star,4,g.GOLD)
	elif state=="hide":
		pose=3
	elif state=="pause":
		pose=1
	elif e.ice<=0:
		pose=int(g.elapsed*12+e.phase)%2
		if not g.subtle:
			for i in 3:
				var age=fposmod(g.elapsed*5+i/3.0,1.0)
				var dust=(e.p-e.dir*(20+age*34)+Vector2.DOWN*(6-i*5)).round()
				g.draw_rect(Rect2(dust,Vector2(4,4)),Color(ice,1.0-age))
	# Separate the pale crystal from lit foliage without hiding the patch rim.
	if state in ["pause","hide","approach"]:
		g.draw_circle(p,25,Color(g.INK,0.84))
		for side in [-1,1]:
			g.night.forms.chevron(g,p+Vector2(29*side,0),Vector2.LEFT*side,6,ice)
	draw(g,"mouse",p,3,tint,e.dir.x<0,pose)

# Frames 0 and 1 are also used in the bestiary.
func bat(g,e,p,tint,pose):
	if e.windup>0:
		pose=2
		p=e.launch
	elif e.charge>0:
		pose=3
		p=e.p
		if not g.subtle:
			var trail=minf(36,e.launch.distance_to(p))
			for side in [-1,1]:
				var from=p+e.dir.orthogonal()*side*9
				g.draw_line(from,from-e.dir*trail,Color("a583ff92"),3)
	elif e.get("bound_until",0)>g.elapsed:
		pose=4
		p=e.p+Vector2.DOWN*4
		# Drooping wings and a pair of sparks clear of the health bar.
		for side in [-1,1]:
			var rise=0 if g.subtle else roundi(3*sin(g.elapsed*17))*side
			var star=(p+Vector2(side*15,-17+rise)).round()
			g.diamond(star,6,g.INK)
			g.diamond(star,4,g.GOLD)
	draw(g,"bat",p,3,tint,e.dir.x<0,pose)
