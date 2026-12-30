extends RefCounted

# Pixel layers are stamped only once. Both silhouettes face right.
const PAL={
	"#":Color("080e22"),"n":Color("121d3d"),"b":Color("23375e"),"c":Color("365488"),
	"d":Color("517ab7"),"h":Color("91caff"),"i":Color("e9f7ff"),"q":Color("6cf8eb"),
	"e":Color("1f9cae"),"o":Color("733542"),"f":Color("b85e4f"),"t":Color("fb976b"),
	"s":Color("ffcb90"),"w":Color("fff2d4"),"m":Color("491530"),"v":Color("932043"),
	"r":Color("d83049"),"p":Color("ff5a4e"),"a":Color("65364a"),"l":Color("b4633b"),
	"g":Color("ffa147"),"y":Color("ffde74"),"u":Color("9088ab"),"k":Color("544569")
}

const CLOAK=[
	".............#######################",
	"..........###ddbccccccccccccdddddcbb##",
	".......###dhhiihhccbbdddddhhhcccccdihc##",
	"......#hdccccccdb#########bbbb#######cch#",
	".....#hccbbbbbnddbbgoylwcn##nnbbnnbnnglg##",
	"....#dccbbnnnnbbdcbb#yllglnn#nndbnnnnlgga##",
	"...#dccbbbnnnnbcddcbc#gglllgn#nnbbbnn#glgac#",
	"..#hccbbnnnnddhhbccbbb#allglloccnnbbc#bglac#",
	"..#hbbnnnndhhgghhbbbnngg##glllynbnbbdcn#llnn#",
	".#dcbnnnbdhg##gyhdcbnn#yy##wggla#bbddbc#aanbn#",
	".#dcbnnbdhy#iu#gyicbnnnn#yn##glaylbbbdc#ocnnb#",
	"#hcbnnnbdhg#qi#ygdcbnnnnn#nnn##gglacbbd#ocbbnb#",
	"#dcbnnbccdhg##gyducbnnbbb#nnnnd##gllacbkncccnb#",
	"#dbnnnbcccdhygyhdcbbnbbbbb#nnnbdd#glgglc#bddcn#",
	"#cbnnnbccbbchhhccbbbnnbbbc#nnbbddd#glglga#bbcb#",
	"#bbnnnbbcbbbccdcbnbbbnbccb#nnnbccdd#oggglc#bnb#",
	"#bnnnnbbcbbbdcbnnnnbbbbbbbbnnbbbccbc#ogllya#mb#",
	"#bnnnnbbbbbbcbnnnnnbbbbbbbbnnbbbbbbbc#oolgggmb#",
	"#nnnnnnnnnnnbnnnnnnnnnnnnnnnnnnnnnnnbbb#ooolon#",
	"###############################################"
]
const HOOD=[
	".............##############",
	"..........###dhhhiihhhhhhdd##",
	"........##dhhddddddddcccccddd##",
	"......##hhdccccccccbbbbbbbcddhh#",
	".....#hdcccccbbbbbbbbbbbbbccccdh#",
	"....#hdccbbbbbnnnnnnbbbbccddhhhih#",
	"...#hccbbbnnnnnnnnnbbcdhhhhhddh#",
	"...#dcbbnnnnnnnnbbcdhhddccbbbn#",
	"..#hcbbbnnnnnnbbcdhdccbbnnn#####",
	"..#dcbbnnnnnbbcdhdcbbn#####ddcb#",
	".#dcbbnnnnbbbcdhcbbn##hhddcobbb#",
	".#dcbbnnnbbcdhcbbn#hhdcbbaaobnb#",
	".#hcbnnnbbcdhcbnn#dcbbbaaat#on#",
	"#dcbbnnbbcdhcbbn#ccbb#aoftfffb#",
	"#dcbbnnbcdhcbbn#bbcbaofffftof##",
	"#dcbnnbbcdhcbn#bbbaoffoofft#ii#",
	"#dcbnnbcdhcbn#nbba###oooott#qi#",
	"#dcbnbbcdhcbn#baofiwq#ofttt#eh#",
	"#ccbnbcdhcbn#nboftiwe#fttstsoo#",
	"#ccbbcdhdcbn#bboftrrffttsssstfo#",
	"#ccbbcdhcbn#obboftttttsssststf#",
	"#cbbcdhdcbn#noboofttsssstttf##",
	"#cbcdhdcbnn#n#booffttttttsst#",
	"#ccdhhcbnnn#nn#boooffttssst#",
	"#cdhhdcbnnb#nnn##ooooffttf#",
	".#hhdccbnncb#nnnn##ooooof#",
	".#ddccbbnndh#nnnnbb##ooo#",
	"..#dccbbnbci#nbbbcccooo#",
	"...#ccbbnbdh#ccccdoooo#",
	"....##ccbbdi#ddhhoooo#",
	"......####dh#hioooo#",
	"..........#######"
]
const MASK=[
	"...##..........................##",
	"..#dh##.......................#yh#",
	"..#ghih##...................##ywi#",
	"..#gwyhhw##................#yiwiu#",
	"..#ygwuihii###...........##giiuyu#",
	"..#iharruhwwghhhhhhhhyyyywwgnrru#",
	"..#hwaorvuwwyhiiiiiiiiiihwg#rru#",
	"..#uykorrmiwuiiwyywwwiiiiyg#vkk#",
	"..#uykarmwiiiiiiygwwwwwwwygnuuk#",
	"..#dggkmiwuiiiiwgyyyyywiiwwuukc#",
	".#ccghyyhhiiiiwywyywiygiiihukc#",
	".#cdgwhohhiiiwgywyyyywwiiwwuh#",
	"#cchhuyyiiiwwwwhgyggywwuwwwih#",
	"#cduuhhyiiiiwwihgppgyhhiihhuki#",
	"#cducuuuwwwwwwiiwyrywuuiukwkih#",
	".#ckhhuhwgrhhwwiiygwuk#nn#ugi#",
	"..#kuiyhugrookuhwiwn#rm#oyhi#",
	".#dkuuhyy#mmvoouhi#myywwgiii#",
	"#dhkuhuuyywrgooo##oywwy#iwwi#",
	"#uukhiiuhyyrwwyyo#r###uuwhrw#",
	".#dkuwihhhy#####uwuuuuuwyoviw#",
	"..#khhgwyhhuyywuuiiiiiwyiuiwu#",
	".#dkuimgiwrrvuiiiwwwwwyiiiiy###",
	"#uukiikmuwrrugwiiwyyiiihhbnnnb#",
	".#kihkmghuhwwyggwwiiiuhh#bnnn#",
	"..#hk##kuguhwwwwyyuhyywwu###",
	"..###n#kuuuwwwwwiwwwywgyy#",
	"...#vnnyyknwyg#uiywyi##w#",
	"...#rrmgv#kwu#o#uwnn#rv##",
	"..#rprmvmn##hh#n##oo##v#",
	"...#rrvmnnk##ucn##onn##",
	"....##mmnkuuhn#nkoov#",
	"......##kkihdnnoov#",
	"........##########"
]
const SCARF=[
	".....######...........############",
	"....#ppprrr###.....###ppppprppprrr##",
	"..##rrvvvvvrrp#####rprrrrvvvvrrrrrrr###.....###",
	".#rvvm####vvrrrprrrpprrvvmmmvrrrppprrrr#####rpp#",
	"#mv###....#vvrmvvvrr#####mmm#vvrprrpprprrrrrrvr#",
	"###......#rvmm##rprrrrppprrrrrrvvvrppprppprvvvvm#",
	".......##vrmm##prrvrrrrrpppppprrvvmvrrppprrvmm#",
	"......#rrmm##.##vvmmmvrrrrrrrrrrrvvvmvrvvvmm##",
	"......#rmm#....#vvvmnnmmvvvrrrvvvmmnmvmmm###",
	".....#rrm#......##vvvmmmnmmmmmmmmmvm##mm#",
	".....#vm#.........###mvrrvvvmmmmvvvrrrmm#",
	"....#rm#.............###vvvrrrrrrrvvvvmm#",
	"....#m#.................###mmmmmmmvm####",
	"....##.....................#########"
]
const XBOW=[
	"..................###",
	".................#gyl#",
	".................#why#",
	"................#iil#",
	"................#gyg#",
	"...............#qhy##",
	"...............#ie#h#",
	"..............#gy#h#..............#iw#",
	".............#glo#h#............#iiqy#",
	"............#ilg#q#..........##hhqw#",
	"...........#igg#eh#......###ihhhy#",
	"...........#wygg#h#.....#gyiiyg##",
	"...........#hwoo#q##..##giygal#",
	"...........#cwgg#i#n##gigllgo##",
	"...........#byll#i#yhiglgaail#",
	"............#gllg#iyyygoooodh#",
	".............#algqygggooagib#",
	"............##wqyioolllggill#",
	"..........##wiqygyyllggiliha##",
	".......###iwwyg##cglluyaaabhl#",
	"....###wuuyygol##hooaailgllo#",
	".###ihhggygoall#iug#ohhnolgw#",
	"#iihgyyollloo##ynu##oahhuogy#",
	"#gggllloaaa##lglh#.##mcuigln#",
	"#aaaaaaa###ggllo##...###lggl#",
	".#######...#####........#ggy#",
	".........................#g##"
]
const SHOTGUN=[
	"...................................####",
	"................................###ddhu#",
	"............................####ihiiuyk#",
	"........................####ihiiuukk##u#",
	"...................#####ihiuuukk##bguuk#",
	"...............####ywiiuuukk##ghhhdgkk#",
	"............###wwyywuhkk##ghhhdddb#kk#",
	"..........##llggygkk##ghhhdddbb#bb###",
	"........##wvyghhykwghhhdddbb#bbb###",
	".....###hfvvgylgguiuddbb#bbc####",
	"..###gy##rr#gywhgybb#bnnn####",
	".#glagylglayuyoagy###nn##",
	"#yglglolagyyuo#ar######",
	"#lgoolggaykkalu#yo#",
	"#oallgllygkygnng##",
	"#llygglygl##ynn#",
	"#aaglggao#..###"
]
const GLOVE=[
	"...#######",
	".##hhuuccc#",
	"#ddhiiwucb#",
	"#cb#bb##nn#",
	"#bhhuihucb#",
	"#cddcbcbnn#",
	"#b#nn#nb#c#",
	"#cbhhddhcb#",
	"#nccbbnbnn#",
	"#nbnnnnn##"
]
const RANGER=[
	"......########",
	"....##dhhhhddh#",
	"...#hdccccddhih#",
	"..#hccbbcdhhcb#",
	"..#dcbndhhbcnd#",
	".#hbbbcdbnnoft#",
	".#cbbcdbofftfi#",
	".#cbbdbowi#tth#",
	".#dccdbohqttss#",
	".#cchdnoofttf#",
	"..#hbbprrrppp#",
	"..#rprrvvrrvm#",
	"..#dvhrvvmmng#",
	".#hdcygdbnbbgc#",
	".#cbhicclgnbcdb#",
	".#nncbbbcdgoon#",
	"#nnbbcggylgcnn#",
	"#bbnnnbnncbcbnn#"
]
const WOLF=[
	"..##.........###",
	".#yy##......#yy#",
	".#iwwh######wiu#",
	".#hgriyyiwiyrgk#",
	".#uvyhhiyyywvu#",
	"#uhhhhiygygwwwu#",
	"#khwyywwryhhwuh#",
	".#uhwy#vyw#vyw#",
	"#uhuyywy#oww#iu#",
	".#wig##ugihwhu#",
	"#uhuwwywwuyw##",
	".##yyigywwyg#",
	"..#vrpgvrrpr#",
	".#prrvrrvvvrr#",
	".#rviwgvmlglvh#",
	"#rmvbdhbiigohb#",
	"#vnnmrggylgkbn#",
	"#mnvmvbnnkbmnv#"
]
const FEET=[
	"..#bnh#..#bnb#",
	"..#ahd#..#ald#",
	".######..######"
]
const FEETA=[
	"..#hdc####nnnbn#",
	".#ddb#.....#all#",
	".####.......###"
]
const FEETB=[
	"...#bbncb#lb#",
	"....#glln##c#",
	".....####..#"
]
const XB=[
	"..........#y#",
	".........#gc#",
	"........#gih#",
	".......#gyh#",
	".......#yh#",
	"......#lyh#",
	"...####uhh#######i",
	".ilgllgiwiiiyyyhhq",
	".##aalyggygggglba#",
	"#alg##ndhggla####",
	"####..#lyh#",
	".......#yh#",
	".......#lgh#",
	"........#gih#",
	".........#gg#",
	"..........#y#"
]
const GUN=[
	".........##.....##",
	"......###yiihhhhh#",
	"...###gyygkkkuuuc#",
	"##lyorllgydddddcd#",
	"#lg#gyagybnnnbbbn#",
	"#g#.#y##agglggl###",
	"##..#a###ooall#",
	"....##...#####"
]
const MUZZLE=[
	".....p",
	".....gr....p",
	".p...gyyrryg..r",
	"..rpyywwyyggrr",
	"rpgywwiiiiwyygyrp",
	"..rpyywwyyggrr",
	".p...gyyrryg..r",
	".....gr....p",
	".....p"
]

const DIRECTIONS=32
const LIMIT=80
const WARM=Color("ff9d47")
const COLD=Color("9fe8ff")
var _portraits=[]
var _bodies=[]
var _weapons=[]
var _flashes=[]
var _live=[]
var _pool=[]
var _recoil=0.0
var _fired=Vector2.RIGHT
var _blast=false
var _snap=0.0

func _stamp(img,rows,x,y,coat=false):
	var red={"b":"m","c":"v","d":"r","i":"y","q":"p","h":"p"}
	for j in mini(rows.size(),img.get_height()-y):
		for i in mini(rows[j].length(),img.get_width()-x):
			var code=rows[j][i]
			if code==".": continue
			img.set_pixel(x+i,y+j,PAL[red.get(code,code) if coat else code])

func _portrait(id):
	var img=Image.create(60,52,false,Image.FORMAT_RGBA8)
	_stamp(img,CLOAK,8,33,id==1)
	if id==0:
		_stamp(img,HOOD,13,2)
		_stamp(img,SCARF,1,26)
		_stamp(img,XBOW,21,27)
		_stamp(img,GLOVE,36,47)
	else:
		_stamp(img,MASK,13,1)
		_stamp(img,SCARF,1,29)
		_stamp(img,SHOTGUN,18,33)
		_stamp(img,GLOVE,38,44)
	return ImageTexture.create_from_image(img)

func draw_portrait(g,id,center:Vector2,scale_px:int):
	if _portraits.is_empty(): _portraits=[_portrait(0),_portrait(1)]
	g.sprite(_portraits[id],center,scale_px)

func _orient(rows,height):
	var base=Image.create(18,height,false,Image.FORMAT_RGBA8)
	_stamp(base,rows,0,0)
	var center=Vector2(8.5,(height-1)*0.5)
	var frames=[]
	for i in DIRECTIONS:
		var axis=Vector2.from_angle(TAU*i/DIRECTIONS)
		var normal=Vector2(-axis.y,axis.x)
		if axis.x< -0.001: normal=-normal
		var img=Image.create(26,26,false,Image.FORMAT_RGBA8)
		for y in 26:
			for x in 26:
				var delta=Vector2(x-12.5,y-12.5)
				var cell=Vector2i((center+Vector2(axis.dot(delta),normal.dot(delta))).round())
				if cell.x>=0 and cell.x<18 and cell.y>=0 and cell.y<height:
					img.set_pixel(x,y,base.get_pixelv(cell))
		frames.append(ImageTexture.create_from_image(img))
	return frames

func _prepare():
	if not _bodies.is_empty(): return
	for rows in [RANGER,WOLF]:
		var frames=[]
		for legs in [FEET,FEETA,FEETB]:
			var img=Image.create(16,21,false,Image.FORMAT_RGBA8)
			_stamp(img,rows,0,0)
			_stamp(img,legs,0,18)
			frames.append(ImageTexture.create_from_image(img))
		_bodies.append(frames)
	_weapons=[_orient(XB,16),_orient(GUN,8)]
	_flashes=_orient(MUZZLE,9)

func _angle(dir):
	return posmod(roundi(dir.angle()*DIRECTIONS/TAU),DIRECTIONS)

func reset():
	_pool.append_array(_live)
	_live.clear()
	_recoil=0.0
	_fired=Vector2.RIGHT
	_blast=false
	_snap=0.0

func _emit(kind,p,dir,life):
	if _live.size()>=LIMIT:
		if kind!="critical": return
		_pool.append(_live.pop_front())
	var f=_pool.pop_back() if not _pool.is_empty() else {}
	f.kind=kind
	f.p=p
	f.dir=dir
	f.life=life
	f.age=0.0
	_live.append(f)

func shoot(g,kind:String,dir:Vector2):
	match kind:
		"shot","skill":
			_recoil=1.0
			_fired=dir.normalized() if dir!=Vector2.ZERO else Vector2.RIGHT
			_blast=kind=="skill"
			if not g.subtle and g.solo_id==1:
				_emit("smoke",g.hero+_fired*38,_fired,0.27)
				if _blast:
					var w=g.firearm.profile
					_emit("shock",g.hero,_fired,w.shock.reach/w.speed)
		"rapid": _emit("rapid",g.hero,Vector2.ZERO,0.38)
		"reload":
			if g.subtle: return
			var facing=-1 if dir.x>=0 else 1
			var origin=g.hero+Vector2(0,5)+dir*14
			var count=g.firearm.capacity
			for i in count:
				var lane=float(i)/maxi(1,count-1)
				_emit("brass",origin,Vector2(facing*(51+lane*45),-96-lane*39),0.65)
		"loaded": _snap=0.18

func impact(g,p,crit,dir):
	if crit: _emit("critical",p,dir,0.27)
	elif not g.subtle: _emit("spark",p,dir,0.14)

func tick(g,dt):
	_recoil=maxf(0.0,_recoil-dt/(0.18 if g.solo_id==1 else 0.12))
	_snap=maxf(0.0,_snap-dt)
	for i in range(_live.size()-1,-1,-1):
		var f=_live[i]
		f.age+=dt
		if f.age>=f.life:
			_live.remove_at(i)
			_pool.append(f)

func _scarf(g,p,face,tint):
	var away=-g.look if g.moving else Vector2(-face,0)
	var n=away.orthogonal()
	for i in 12:
		var wave=sin(g.elapsed*10-i*0.56)
		var at=(p+Vector2(0,4)+away*(6+i*2.25)+n*(wave*(1+i*0.32))).round()
		g.draw_rect(Rect2(at,Vector2(5,7 if i<9 else 4)),PAL.v*tint)
		g.draw_rect(Rect2(at,Vector2(4,4 if i<9 else 2)),(PAL.p if i<6 else PAL.r)*tint)

func _ammo(g):
	var gun=g.firearm
	var count=int(gun.capacity)
	var p=(g.hero+Vector2(0,36 if g.hero.y<111 else -34)).round()
	if g.solo_id==0:
		if gun.rapid_left>0:
			for i in [-1,0,1]:
				g.diamond(p+Vector2(i*8,0),4,COLD)
		return
	var left=p.x-count*5+1
	for i in count:
		var shell=Rect2(left+i*10,p.y-4,8,12)
		g.draw_rect(shell,PAL["#"])
		g.draw_rect(shell.grow(-2),PAL.y if i<gun.ammo else PAL.b)
		if i<gun.ammo:
			g.draw_rect(Rect2(shell.position+Vector2(2,3),Vector2(4,4)),PAL.p if _snap<=0 else PAL.i)
	if gun.reload_left>0:
		var progress=clampf(1.0-gun.reload_left/gun.reload_time,0,1)
		var width=maxi(38,count*10-2)
		g.draw_rect(Rect2(p.x-width*0.5,p.y+9,width,6),PAL["#"])
		g.draw_rect(Rect2(p.x-width*0.5+2,p.y+11,ceilf((width-4)*progress),2),PAL.y)

func draw_player(g):
	_prepare()
	var id=g.solo_id
	var p=g.hero.round()
	var dir:Vector2=_fired if _recoil>0.45 else g.aim
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	var facing=-1 if dir.x<0 else 1
	var frame=int(g.stride_distance/16.0)%4
	var running=g.moving
	var tint=Color(1,1,1,0.62) if g.invul>0 and not g.subtle and int(g.elapsed*11)%2 else Color.WHITE
	g.draw_circle(p+Vector2(0,18),15,Color("0508199d"))
	if running:
		if frame%2==0: p.y-=2
		p.x+=roundf(g.look.x*2)
	elif not g.subtle: p.y+=roundf(sin(g.elapsed*4.1))
	var kick=_recoil*_recoil
	if not g.subtle: p-=dir*kick*(3 if id==1 else 1)
	var body=_bodies[id][1+frame%2 if running else 0]
	_scarf(g,p,facing,tint)
	var hand=p+Vector2(0,7)
	var loading=id==1 and g.firearm.reload_left>0 and _recoil<=0
	var tilt=0.0
	if loading:
		tilt=sin(PI*g.firearm.reload_left/g.firearm.reload_time)
		dir=dir.slerp(Vector2(facing,0.85).normalized(),tilt)
	var up=dir.y< -0.48
	if not up: g.sprite(body,p,2,tint,facing==-1)
	var amount=(8 if id==1 else 4)*kick
	var center=(hand+dir*(18-amount-tilt*4)).round()
	g.draw_line(hand,center,PAL.b*tint,6)
	var rotated=dir.rotated(-facing*kick*0.18)
	var angle=_angle(rotated)
	g.sprite(_weapons[id][angle],center,2,tint)
	g.draw_rect(Rect2(center+Vector2(-5,3),Vector2(6,5)),PAL.l*tint)
	var muzzle=center+rotated*17
	if _recoil>0.32:
		if id==1:
			var size=3 if _blast else 2
			if g.subtle: size=1
			g.sprite(_flashes[angle],muzzle+rotated*size*6,size,Color(1,1,1,_recoil))
		else: g.diamond(muzzle,6*_recoil,PAL.i)
	if up: g.sprite(body,p,2,tint,facing==-1)
	_ammo(g)

func _particle(g,f):
	var t=f.age/f.life
	var p:Vector2=f.p
	match f.kind:
		"rapid":
			g.draw_arc(p,15+t*40,0,TAU,24,Color(COLD,1-t),3)
		"shock":
			# Broken wave following the actual pellet front. The gaps stay
			# open so charge warnings and hostile projectiles remain visible.
			var span=deg_to_rad(g.firearm.profile.shock.spread)
			var radius=t*g.firearm.profile.shock.reach
			if radius<34: return
			for i in 7:
				var a=f.dir.angle()+span*(i/7.0-0.5)
				g.draw_arc(p,radius,a,a+span*0.11,4,Color(PAL.y,0.85*(1-t)),4)
				g.draw_arc(p,radius-7,a,a+span*0.06,3,Color(PAL.w,0.6*(1-t)),2)
		"brass":
			var dt=f.age
			p+=f.dir*dt+Vector2.DOWN*dt*dt*300
			p.y=minf(p.y,f.p.y+15)
			var axis=Vector2.from_angle(f.dir.x*0.02+minf(0.38,dt)*17)
			g.draw_line(p-axis*3,p+axis*3,Color(PAL.y,minf(1,(1-t)*4)),4)
			g.draw_rect(Rect2(p.round(),Vector2(3,3)),Color(PAL.r,1-t))
		"smoke":
			for j in 3:
				var point=(p+f.dir*(5+j*6)*t+Vector2.UP*(j+1)*t*11).round()
				g.draw_rect(Rect2(point,Vector2.ONE*(4+int(t*4))),Color(PAL.h,0.31*(1-t)))
		"spark","critical":
			var crit=f.kind=="critical"
			var hue=PAL.y if crit else (COLD if g.solo_id==0 else WARM)
			if crit:
				g.diamond(p,14*(1-t),Color(PAL.p,1-t))
				g.diamond(p,10*(1-t),Color(PAL.i,1-t))
			var rays=8 if crit and not g.subtle else 4
			var len_px=(29 if rays==8 else 13)*(1.0-pow(1-t,3))
			for j in rays:
				var ray=Vector2.from_angle(f.dir.angle()+j*TAU/rays)
				var point=(p+ray*(len_px+2)).round()
				g.draw_line(point-ray*(8 if crit else 5)*(1-t),point,Color(hue,1-t),4 if crit else 2)
				if crit: g.draw_rect(Rect2(point,Vector2(3,3)),Color(PAL.i,1-t))

func draw_shots(g):
	for bullet in g.firearm.bullets:
		var dir:Vector2=bullet.dir
		var r=clampf(bullet.r,2,12)
		var p:Vector2=(bullet.p+dir.orthogonal()*(bullet.barrel*r)).round()
		var hue=COLD if g.solo_id==0 else WARM
		if bullet.skill: hue=PAL.y
		elif bullet.get("explosive",false): hue=PAL.p
		elif bullet.get("bounce",0)>0: hue=PAL.q
		var length_px=16 if g.solo_id==0 else 7
		if bullet.heavy: length_px+=6
		g.draw_line(p-dir*length_px,p,Color(hue,0.78),maxf(2,r*0.85))
		if g.solo_id==0:
			g.draw_line(p-dir*13,p,PAL.i,2)
			g.diamond((p-dir*13).round(),3,hue)
		g.diamond(p,r+1,hue)
		g.diamond(p,maxf(1,r-1),PAL.i)
	for f in _live: _particle(g,f)
