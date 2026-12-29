extends RefCounted

const COLORS={
	"#":"090e23", "n":"28264b", "w":"fff6db", "j":"c9eaff",
	"b":"5386ec", "i":"4341ac", "v":"8050d6", "l":"bf99ff", "p":"ff76aa",
	"m":"b3ffe3", "c":"53e6d0", "t":"239b9b", "d":"176064", "g":"51d87c", "a":"c7f461",
	"y":"ffda71", "u":"cf873f", "h":"874333", "o":"ff832c", "r":"f33542", "f":"a02641"
}

const FRAMES={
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
