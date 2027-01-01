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
	".........##....###",
	"......###yiiihhiy#",
	"...###gywgduuuuul#",
	"##gyprllgy######n#",
	"#ll#gyagyiihhhhdg#",
	"#a#.#y##aldggllbl#",
	"##..#l###ooall###",
	"....##...#####"
]
const STORM=[
	"......###......##",
	"......#iq#######q##",
	"....###ee#iqiqi#hi##",
	"...#iiwwiqqeqeqeqqq#",
	"####ehqeydbdbdb#ccn#",
	"#db#bcnciqqqqqqqiqq#",
	"#c#.#q##leebebb#een#",
	"##..#d##bbdddb#####",
	"....##.#diqqhd#",
	".......#he##qe#",
	"........#eee##",
	".........###"
]
const CANNON=[
	".......####......####",
	"......#lgwy#.....#yyg#",
	"....##gyygl#######igk#",
	"...#iwggiwiihhyhiywgl#",
	"###glglyglccddlbbbgkn#",
	"#llooggokn########gln#",
	"#ao##gylggyygwgllgigl#",
	"##.#gf##auukkaggg#yll#",
	"...#a#..#####.##.#lgk#",
	"...##............####"
]
const DEMOLITION=[
	".............#####",
	".......##...#ywwgg#",
	".....##rr####iggll##",
	"...##gyyipywr#wpdgg#",
	"###gwgoolgygv#rpbkk#",
	"#lpglolgywgrv#vmnnn#",
	"#a##yl#groorg#vubdd#",
	"##.#g#grpygpp#rpgll#",
	"...#a#pyg#glr#ploo##",
	"...###rpgygpv#vmvn#",
	"......#vroov#.####",
	".......#####"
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
const ICICLE=[
	"....e",
	".....qe..e",
	"..e...qqqhhe....e",
	"...hqiiiiqqqqqhe",
	"qqiiiiiiiiiiiihqqq",
	"...hqiiiiqqqqqhe",
	"..e...qqqhhe....e",
	".....qe..e",
	"....e"
]
const FIREBALL=[
	"...pp..g.",
	"..pyyggggp",
	".pyywwyyygg",
	"pgywwwwwyyg",
	"rgywwwwyyygr",
	"rpgyywygyggp",
	".vggyyyggrp",
	"..rrggggpr",
	"..vrppprv",
	"....vrr"
]
const VAPOUR=[
	".....cuu",
	"..cuuuuub",
	".cddukkck",
	"cdddkcbbck",
	"cdkcbbbcb",
	".ckbbnnbb",
	".kbbnnbb",
	"...bbbb"
]

const DIRECTIONS=32
const LIMIT=80
const WARM=Color("ff9d47")
const COLD=Color("9fe8ff")
const FIRE=Color("ff7035")
const GOLDEN=Color("ffe56e")
const AQUA=Color("6bfff2")
var _portraits=[]
var _bodies=[]
var _bows=preload("res://scripts/solo_bow_art.gd").new()
var wolf=preload("res://scripts/solo_wolf_art.gd").new()
var _flashes=[]
var _guns={}
var _flame
var _smoke
var _live=[]
var _pool=[]
var _recoil=0.0
var _fired=Vector2.RIGHT
var _blast=false
var _snap=0.0
var _barrels=1
var _force=1.0
var _recovery=0.18
var _hot=0.0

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

func _texture(rows):
	var width=0
	for row in rows: width=maxi(width,row.length())
	var base=Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
	_stamp(base,rows,0,0)
	return ImageTexture.create_from_image(base)

func _orient(rows,height,width=18):
	var base=Image.create(width,height,false,Image.FORMAT_RGBA8)
	_stamp(base,rows,0,0)
	var center=Vector2(width-1,height-1)*0.5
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
				if cell.x>=0 and cell.x<width and cell.y>=0 and cell.y<height:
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
	_flashes=[_orient(MUZZLE,9),_orient(ICICLE,9)]
	_flame=_texture(FIREBALL)
	_smoke=_texture(VAPOUR)

func _angle(dir):
	return posmod(roundi(dir.angle()*DIRECTIONS/TAU),DIRECTIONS)

func _tint(w):
	if w.cannon: return GOLDEN
	if w.demolition: return FIRE
	if w.storm: return AQUA
	return WARM

# The preview and combat use the same gun. Combine a main silhouette with
# coloured receiver bands and a thicker collar for large-calibre builds.
func _gun(g,gun,center,angle,px,tint):
	var w=gun.profile
	var model=2 if w.cannon else (3 if w.demolition else (1 if w.storm else 0))
	if not _guns.has(model):
		var rows=[GUN,STORM,CANNON,DEMOLITION][model]
		var width=0
		for row in rows: width=maxi(width,row.length())
		_guns[model]=[_orient(rows,rows.size(),width),width]
	var parts=_guns[model]
	g.sprite(parts[0][angle],center,px,tint)
	var axis=Vector2.from_angle(TAU*angle/DIRECTIONS)
	var n=axis.orthogonal()
	if axis.x< -0.001: n=-n
	if w.storm and model!=1:
		for j in 3:
			var port=(center+axis*(j*2-4)*px+n*2*px).round()
			g.draw_rect(Rect2(port,Vector2.ONE*px),AQUA*tint)
	if w.demolition and model!=3:
		var band=center+axis*px*4
		g.draw_line((band+n*2*px).round(),(band-n*2*px).round(),PAL.p*tint,px*2)
		g.draw_rect(Rect2((band+n*px).round(),Vector2.ONE*px),PAL.y*tint)
	var end=center+axis*px*(parts[1]-1)*0.5
	if w.bore>0:
		var rim=n*px*(3.5+minf(1.5,w.bore*0.5))
		g.draw_line((end-rim).round(),(end+rim).round(),PAL["#"]*tint,px*4)
		g.draw_line((end-rim).round(),(end+rim).round(),PAL.u*tint,px*2)
		g.draw_line(end.round(),(end+rim).round(),PAL.w*tint,px)
		end+=axis*px
	wolf.attachment(g,gun,end,axis,n,px,tint)
	return end

func preview_gun(g,gun,center:Vector2):
	_gun(g,gun,center,0,3,Color.WHITE)

func preview_bow(g,w,center:Vector2):
	_bows.preview(self,g,w,center)

func preview_arrow(g,b,p:Vector2,trail:float):
	_bows.arrow(g,b,p,clampf(b.r*0.76,2,6),trail,true)

func preview_branch(g,weapon,origin,scale_px,kind,at,age):
	if weapon.pin_foe!=null:
		_bows.focus(g,weapon,(origin+weapon.pin_foe.p*scale_px).round(),13)
	if age<1: _bows.branch_hit(g,kind,(origin+at*scale_px).round(),age)

func reset():
	_pool.append_array(_live)
	_live.clear()
	_recoil=0.0
	_fired=Vector2.RIGHT
	_blast=false
	_snap=0.0
	_barrels=1
	_recovery=0.18
	_force=1.0
	_hot=0.0

func _emit(kind,p,dir,life):
	if _live.size()>=LIMIT:
		if kind not in ["critical","headshot","burst","shock","rapid","pin","breach","crossfire","detonate"]: return null
		_pool.append(_live.pop_front())
	var f=_pool.pop_back() if not _pool.is_empty() else {}
	f.kind=kind
	f.p=p
	f.dir=dir
	f.life=life
	f.age=0.0
	f.strength=1.0
	f.span=0.0
	f.hue=WARM
	_live.append(f)
	return f

func blast(g,at:Vector2,radius:float):
	var f=_emit("burst",at,Vector2.ZERO,0.18 if g.subtle else 0.39)
	f.strength=radius

func armor(g):
	_emit("plate",g.hero,g.hit_dir,0.21)

func recover(g):
	_emit("restore",g.hero,Vector2.UP,0.46)

func shoot(g,kind:String,dir:Vector2):
	match kind:
		"shot","skill":
			_recoil=1.0
			_fired=dir.normalized() if dir!=Vector2.ZERO else Vector2.RIGHT
			_blast=kind=="skill"
			if g.solo_id!=1: return
			var w=g.firearm.profile
			_barrels=2 if _blast else g.firearm.barrels
			_hot=clampf(g.build.stat("damage")+0.22*w.bore,0.0,1.25)
			_force=1.0+_hot*0.26+(0.45 if w.cannon else 0.0)+(0.28 if _barrels>1 else 0.0)
			_recovery=clampf(w.interval*0.59,0.10,0.25)
			if _blast: _recovery=0.25
			if g.subtle: return
			var f=_emit("smoke",g.hero+_fired*38,_fired,0.26)
			if f!=null: f.hue=_tint(w)
			if _blast:
				f=_emit("shock",g.hero,_fired,w.shock.reach/w.speed)
				f.hue=_tint(w)
				f.strength=w.shock.reach
				f.span=deg_to_rad(w.shock.spread)
		"rapid":
			var w=g.firearm.profile
			var f=_emit("rapid",g.hero,Vector2.ZERO,0.38)
			f.hue=_bows.hue(w)
			f.strength=-1.0 if w.moon else 1.0
		"pin","relay","crescent","lance":
			if kind=="pin" or not g.subtle:
				_emit(kind,dir,Vector2.ZERO,0.22 if kind=="pin" else 0.16)
		"breach": _emit(kind,g.firearm.wave_point,dir,0.24)
		"focus":
			if not g.subtle: _emit(kind,g.hero,dir,0.12)
		"crossfire","detonate","sunder":
			_emit(kind,dir,Vector2.ZERO,0.32 if kind=="detonate" else 0.22)
		"ricochet","return":
			# For turns the event carries a contact point, not an aim vector.
			if g.subtle: return
			_emit(kind,dir,Vector2.ZERO,0.18)
		"reload":
			if g.subtle: return
			var facing=-1 if dir.x>=0 else 1
			var origin=g.hero+Vector2(0,5)+dir*14
			var count=g.firearm.capacity
			for i in count:
				var lane=float(i)/maxi(1,count-1)
				var arc=Vector2(facing*(46+lane*76),-92-lane*28-(i%2)*32)
				_emit("brass",origin,arc,0.68)
		"loaded": _snap=0.18

func impact(g,p,crit,dir):
	if g.subtle and not crit: return
	# A tight cluster hitting one body draws one strong strike. Never spawn
	# dozens of overlapping starbursts at a point or bury enemy warnings.
	var kind="critical" if crit else "spark"
	if crit and g.solo_id==0 and g.firearm.profile.headshot: kind="headshot"
	for j in range(_live.size()-1,-1,-1):
		var previous=_live[j]
		if previous.age>0.04: break
		if previous.kind==kind and previous.p.distance_squared_to(p)<81:
			previous.strength=minf(1.65,previous.strength+0.16)
			return
	var f=_emit(kind,p,dir,0.27 if crit else 0.14)
	if f!=null:
		f.hue=_bows.hue(g.firearm.profile) if g.solo_id==0 else _tint(g.firearm.profile)
		if g.solo_id==1 and g.firearm.profile.cannon: f.strength=1.55

func tick(g,dt):
	_recoil=maxf(0.0,_recoil-dt/(_recovery if g.solo_id==1 else 0.12))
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
	var pace=g.build.rank("move") if g.moving and not g.subtle else 0
	if pace>0:
		for i in mini(5,pace+2):
			var age=fposmod(g.stride_distance/48.0+i*0.29,1.0)
			var dust=p+Vector2(0,17)+away*(10+age*24)+n*(i%2*10-5)
			g.draw_rect(Rect2(dust.round(),Vector2.ONE*4),Color(PAL.h,0.56*(1-age)))
	for i in 12:
		var wave=sin(g.elapsed*10-i*0.56)
		var at=(p+Vector2(0,4)+away*(6+i*(2.25+pace*0.12))+n*(wave*(1+i*0.32))).round()
		g.draw_rect(Rect2(at,Vector2(5,7 if i<9 else 4)),PAL.v*tint)
		g.draw_rect(Rect2(at,Vector2(4,4 if i<9 else 2)),(PAL.p if i<6 else PAL.r)*tint)

func _ammo(g):
	var gun=g.firearm
	var count=int(gun.capacity)
	var p=(g.hero+Vector2(0,36 if g.hero.y<111 else -34)).round()
	if g.solo_id==0:
		if gun.rapid_left>0:
			var color=_bows.hue(gun.profile)
			for i in [-1,0,1]:
				var point=p+Vector2(i*9,0)
				g.diamond(point,5,PAL["#"])
				g.diamond(point,4,color if gun.rapid_left*3>gun.profile.rapid*(i+1) else PAL.c)
		return
	var left=p.x-count*5+1
	var w=gun.profile
	for i in count:
		var shell=Rect2(left+i*10,p.y-4,8,12)
		g.draw_rect(shell,PAL["#"])
		g.draw_rect(shell.grow(-2),PAL.y if i<gun.ammo else PAL.b)
		if i<gun.ammo:
			var cap=_tint(w) if w.storm or w.cannon or w.demolition else PAL.p
			g.draw_rect(Rect2(shell.position+Vector2(2,3),Vector2(4,4)),cap if _snap<=0 else PAL.i)
			if i==0 and w.last: g.diamond(shell.position+Vector2(4,5),4,PAL.i)
			if i==gun.ammo-1 and gun.breach_ready():
				var tip=shell.position+Vector2(4,-2)
				g.diamond(tip,6,PAL["#"])
				g.diamond(tip,5,PAL.g)
				g.diamond(tip,3,PAL.w)
	if gun.reload_left>0:
		var progress=clampf(1.0-gun.reload_left/gun.reload_time,0,1)
		var width=maxi(38,count*10-2)
		g.draw_rect(Rect2(p.x-width*0.5,p.y+9,width,6),PAL["#"])
		var fill=ceilf((width-4)*progress)
		g.draw_rect(Rect2(p.x-width*0.5+2,p.y+11,fill,2),COLD if w.evade else PAL.y)
		if w.compact: g.diamond(Vector2(p.x-width*0.5+2+fill,p.y+12),3,PAL.w)

func _flash(g,w,muzzle,axis):
	var n=axis.orthogonal()
	var jet=_flashes[1 if w.storm and not w.cannon else 0]
	var size=1 if g.subtle else (3 if _blast or _force>=1.4 else 2)
	var light=Color(_tint(w),_recoil)
	var length=(21+_hot*12+(13 if w.cannon else 0))*_recoil
	for i in _barrels:
		var side=0 if _barrels==1 else 2*i-1
		var p=muzzle+n*side*4
		var dir=axis.rotated(side*0.19)
		if not g.subtle:
			g.draw_line(p,p+dir*length,light,4)
			if _hot>0 or w.cannon:
				g.draw_line(p+dir*length,p+dir*(length+6+_hot*6),light,2)
		var col=Color(1,1,1,_recoil)
		g.sprite(jet[_angle(dir)],(p+dir*size*6).round(),size,col)
	if g.subtle: return
	for side in [-1,1]:
		var start=muzzle+n*side*5
		var vent=n*side-axis*(0.76 if w.cannon else -0.5)
		g.draw_line(start.round(),(start+vent*_force*9*_recoil).round(),light,3)
		g.draw_rect(Rect2((start+vent*14*_force).round(),Vector2(3,3)),light)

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
		if id==1 and g.firearm.profile.evade and g.firearm.reload_left>0 and not g.subtle:
			wolf.sprint(g,p+Vector2(0,12),-g.look,fposmod(g.stride_distance/32.0,1.0))
		if frame%2==0: p.y-=2
		p.x+=roundf(g.look.x*2)
	elif not g.subtle: p.y+=roundf(sin(g.elapsed*4.1))
	var kick=_recoil*_recoil
	if id==1: kick*=_force if not g.subtle else 0.46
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
	var amount=minf(12,(8 if id==1 else 4)*kick)
	var center=(hand+dir*(18-amount-tilt*4)).round()
	g.draw_line(hand,center,PAL.b*tint,6)
	var rotated=dir.rotated(-facing*kick*0.18)
	var angle=_angle(rotated)
	var muzzle=center+rotated*17
	if id==0:
		_bows.bow(self,g,g.firearm.profile,center,angle,tint,_recoil)
	else:
		muzzle=_gun(g,g.firearm,center,angle,2,tint)
		if _snap>0 and not g.subtle:
			g.diamond((center+rotated*6).round(),5,Color(PAL.i,_snap/0.18))
	g.draw_rect(Rect2(center+Vector2(-5,3),Vector2(6,5)),PAL.l*tint)
	if id==1 and _recoil>0.44: _flash(g,g.firearm.profile,muzzle,rotated)
	if up: g.sprite(body,p,2,tint,facing==-1)
	_ammo(g)

func _burst(g,p,radius,t):
	# Shock front marks the real damage footprint. Leave most of its interior
	# transparent and let the physical shards provide the radial flight.
	var reach=radius*(1.0-pow(1.0-t,5))
	if g.subtle:
		g.draw_arc(p,reach,0,TAU,26,Color(PAL.g,0.8*(1-t)),2)
		return
	for i in 10:
		var a=TAU*i/10.0+0.1
		var ray=Vector2.from_angle(a)
		g.draw_arc(p,reach,a,a+0.42,5,Color(PAL.g,0.87*(1-t)),3)
		var ember=p+ray*reach
		g.draw_rect(Rect2(ember.round(),Vector2(4,4)),Color(PAL.y,1-t))
		if i%2==1: continue
		var at=(p+ray*(6+t*radius*0.44)+Vector2.UP*t*t*20).round()
		if t>0.24:
			g.sprite(_smoke,at,3,Color(1,1,1,0.52*(1-t)),i%4==0)
		if t<0.69:
			g.sprite(_flame,at,2 if t<0.44 else 1,Color(1,1,1,1-t*1.44),i%4==0)
	if t<0.3:
		g.diamond(p,24*(1-t*3),Color(PAL.w,1-t*3))

func _particle(g,f):
	var t=f.age/f.life
	var p:Vector2=f.p
	match f.kind:
		"pin","relay","crescent","lance":
			_bows.branch_hit(g,f.kind,p,t)
		"breach","focus","crossfire","detonate","sunder":
			wolf.effect(self,g,f.kind,p,f.dir,t)
		"burst":
			_burst(g,p,f.strength,t)
		"restore":
			for i in (1 if g.subtle else 4):
				var point=p+Vector2([-16,18,-22,13][i],5.0+i*3-t*37)
				var alpha=sin(PI*t)
				g.draw_rect(Rect2((point-Vector2(5,2)).round(),Vector2(10,4)),Color(PAL.q,alpha))
				g.draw_rect(Rect2((point-Vector2(2,5)).round(),Vector2(4,10)),Color(PAL.q,alpha))
		"plate":
			var facing=f.dir.angle()
			g.draw_arc(p,22+t*6,facing-0.84,facing+0.84,9,Color(PAL.i,1-t),4)
			if not g.subtle:
				for i in 5:
					var axis=Vector2.from_angle(facing+(i-2)*0.45)
					var q=p+axis*(24+t*(28+i%2*14))
					g.draw_line(q-axis*8,q,Color(COLD,1-t),3)
		"rapid":
			var size=15+40*(1-t if f.strength<0 else t)
			g.draw_arc(p,size,0,TAU,24,Color(f.hue,1-t),3)
			if not g.subtle:
				for i in 6:
					var angle=t*f.strength+TAU*i/6
					g.diamond((p+Vector2.from_angle(angle)*size).round(),5,Color(PAL.i,1-t))
		"ricochet","headshot":
			var heavy=f.kind=="headshot"
			var tint=PAL.y if heavy else _bows.AZURE
			var radius=(24 if heavy else 14)*(1-t)
			if g.subtle: radius*=0.55
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var ray=axis*radius
				g.draw_line(p-ray,p+ray,Color(tint,1-t),4)
				g.draw_line(p-ray*0.72,p+ray*0.72,Color(PAL.i,1-t),2)
			g.diamond(p,radius*0.45,Color(PAL.w,1-t))
			if heavy and not g.subtle:
				for j in 4:
					var a=(0.5+j)*PI/2
					g.draw_arc(p,11+t*12,a-0.33,a+0.33,4,Color(tint,1-t),3)
		"return":
			var radius=6+12*t
			var angle=PI*t
			g.draw_arc(p,radius,angle,angle+PI*1.4,10,Color(_bows.SILVER,1-t),3)
		"shock":
			# Broken wave following the actual pellet front. The gaps stay
			# open so charge warnings and hostile projectiles remain visible.
			var span=f.span
			var radius=t*f.strength
			if radius<34: return
			for i in 7:
				var a=f.dir.angle()+span*(i/7.0-0.5)
				g.draw_arc(p,radius,a,a+span*0.11,4,Color(f.hue,0.85*(1-t)),4)
				g.draw_arc(p,radius-7,a,a+span*0.06,3,Color(PAL.w,0.6*(1-t)),2)
		"brass":
			var dt=f.age
			p+=f.dir*dt+Vector2.DOWN*dt*dt*300
			p.y=minf(p.y,f.p.y+15)
			var axis=Vector2.from_angle(f.dir.x*0.02+minf(0.38,dt)*17)
			var alpha=minf(1,(1-t)*4)
			g.draw_line(p-axis*5,p+axis*5,Color(PAL["#"],alpha),6)
			g.draw_line(p-axis*4,p+axis*4,Color(PAL.y,alpha),4)
			g.draw_line(p-axis*4,p+axis,Color(PAL.r,alpha),4)
		"smoke":
			for j in 3:
				var point=(p+f.dir*(5+j*6)*t+Vector2.UP*(j+1)*t*11).round()
				g.draw_rect(Rect2(point,Vector2.ONE*(4+int(t*4))),Color(f.hue,0.31*(1-t)))
		"spark","critical":
			var crit=f.kind=="critical"
			var hue=PAL.y if crit else f.hue
			var scale_fx=1.0 if g.subtle else f.strength
			if crit:
				g.diamond(p,14*(1-t),Color(PAL.p,1-t))
				g.diamond(p,10*(1-t),Color(PAL.i,1-t))
				if not g.subtle:
					var slash=Vector2(0.72,-0.7)*scale_fx*(1-t)*27
					g.draw_line(p-slash,p+slash,Color(PAL.w,1-t),4)
			var rays=8 if crit and not g.subtle else 4
			var len_px=(29 if rays==8 else 13)*(1.0-pow(1-t,3))*scale_fx
			for j in rays:
				var ray=Vector2.from_angle(f.dir.angle()+j*TAU/rays)
				var point=(p+ray*(len_px+2)).round()
				g.draw_line(point-ray*(8 if crit else 5)*scale_fx*(1-t),point,Color(hue,1-t),4 if crit else 2)
				if crit: g.draw_rect(Rect2(point,Vector2(3,3)),Color(PAL.i,1-t))

func _round(g,b,p,dir,r):
	var flight=b.p.distance_to(b.origin)
	if b.breach or b.focused or b.echo:
		wolf.tracer(g,b,p,r,flight)
		return
	var hue=AQUA if b.storm else WARM
	if b.skill: hue=PAL.y
	if b.explosive: hue=FIRE
	var speed=clampf(b.speed/630.0,0.65,2.4)
	var trail=minf(flight,12*speed)
	if b.shard:
		g.draw_line(p-dir*trail,p,Color(FIRE,0.86),3)
		g.diamond(p,r+1,PAL.y)
		return
	if b.cannon:
		# Bright solid core and parallel rails are unique to the heavy slug.
		var tail=minf(flight,clampf(39*speed,33,86))
		var edge=AQUA if b.storm else (FIRE if b.explosive else PAL.g)
		if not g.subtle:
			var n=dir.orthogonal()
			g.draw_line(p-dir*tail,p,Color(edge,0.4),r*1.4)
			for side in [-1,1]:
				var rail=p+n*r*0.91*side-dir*tail*0.12
				g.draw_line(rail,rail-dir*tail*0.44,Color(edge,0.85),3)
				g.diamond((rail-dir*tail*0.59).round(),3,GOLDEN)
		g.draw_line(p-dir*tail*0.69,p,GOLDEN,r)
		g.draw_line(p-dir*tail*0.4,p,PAL.i,maxf(2,r*0.46))
		g.diamond(p,r+2,FIRE if b.explosive else PAL.g)
		g.diamond(p,r,GOLDEN)
		g.diamond((p+dir*3).round(),r*0.63,PAL.i)
		return
	if b.storm:
		# A bright narrow dart stays legible when a full fan is in flight.
		g.draw_line(p-dir*trail*1.3,p,Color(AQUA,0.56),maxf(2,r*0.88))
		g.draw_line(p-dir*trail*0.59,p,PAL.i,2)
	else:
		g.draw_line(p-dir*trail,p,Color(hue,0.78),maxf(2,r*0.85))
	if b.explosive and not g.subtle:
		g.diamond(p,r+2,PAL.v)
		g.draw_rect(Rect2((p-dir*trail).round(),Vector2(3,3)),PAL.g)
	g.diamond(p,r+1,hue)
	g.diamond(p,maxf(1,r-1),PAL.w if b.explosive else PAL.i)

func draw_shots(g):
	_prepare()
	if g.firearm.casing!=null:
		wolf.casing(self,g,g.firearm.casing.round())
	for bullet in g.firearm.bullets:
		var dir:Vector2=bullet.dir
		var r=clampf(bullet.r,2,12)
		# Keep size upgrades visible for the largest heavy shells while
		# preventing the two barrel markers from hiding adjacent warnings.
		if bullet.r>12 and g.solo_id==1: r+=minf(8,(bullet.r-12)*0.36)
		if g.solo_id==1:
			var p:Vector2=(bullet.p+dir.orthogonal()*(bullet.barrel*minf(r,12))).round()
			_round(g,bullet,p,dir,r)
			continue
		_bows.arrow(g,bullet,bullet.p.round(),r,bullet.p.distance_to(bullet.pivot))
	for f in _live: _particle(g,f)
	var marked=g.firearm.pin_foe
	if marked!=null and marked.hp>0:
		_bows.focus(g,g.firearm,marked.p.round(),marked.r)
