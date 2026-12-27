extends RefCounted
# Pixel silhouettes. A single palette handles hit flashes and mask silhouettes.
const PEOPLE = [
["....b......b....","...bcb....bcb...","...bcbbbbbbcb...","..bcdccccccddb..","..bdcbbbbbbcdb..",".bdcbwwwwwwbcdb.",".bcbwmawwamwbcb.",".bbbwbbwwbbwbcb.","..bbbwawwaybb...","...rbbwwwwbbrr..","..rrmrrrrrrr..rr",".r.bcccaaccb....","..bcdbbaabbcb...",".bcaabccccbaab..",".bbbbcbbbbcbbb..","...bdb....bdb..."],
[".ab..........ba.",".awb........bwa.",".awwb......bwwa.",".awwwbbbbbbwwwa.","..awwawwwwawwa..","..bwwwwaawwwwb..","..barrwwwwrrab..","..bwbbraarbbwb..","...bwwwwwwwwb...","...rbwaaaawbrra.","..arrbbbbbbbr..r",".r.bccaaarcb....","..badbcccbwab...",".baabbbcccbbaab.","..bbdbbbbbbbdb..","...bbb....bbb..."],
["..ab........ba..","..aab......baa..",".baacbbbbbbcaab.",".bcaccccccccacb.",".bccccdaaddcccb.","bcdcbbbbbbbbcdcb","bbcbbaabbaabbcbb",".bbbbwwbbwwbbbb.","..bccbaaaabccb..","...bbbwbbwbbb...","..arraarrrraar..",".baccbccccbccab.",".baabbaddabbaab.",".bbbbbcbbbcbbbb.","..bddbb..bbddb..","..bbbb....bbbb.."],
["a..a........a..a","aa.a........a.aa",".aaa........aaa.","...aa..ww..aa...","..bbaaaaaaaabb..",".bccbwwaawwbccb.","..bbbawwwwabbb..","...bwaabbaawb...","...bwbbwwbbwb...","....bwwaawwb....","..aarbbbbbbraa..","...bdcaaaacdb...","..badbcwwcbdab..","..abccbaabccba..",".abbcbbccbbcbba.","...bb......bb..."]]
# Mirror the ceremonial masks about the central seam. Weapon props move separately.
const QUEEN_HALF=[
	"............y","...a........y","...aa...y..ay","....aa..yawwy",
	"....saaaaaywa","....sayaayyaa",".....sayypppl","...apsaplllll",
	"..aasppplaaww","..ssssplawwww","...sysppwayww","....syslawssr",
	".....ssllawww",".....spaalaaw","....spapssysa","...sppalpaayy",
	"..splaylspsyr",".sppllasspssa",".ssalasppspaa","...apsppsayaa",
	"..aspplsaaays","..spppaslyyll",".sppaaasllllp","..aaplsayppps",
	".aa.lsayspysa",".a..ayay.sspa","...ayya..s.aa","...aa......sa",
	"..a.........s"]

static func queen(enraged):
	var rows=[]
	for half in QUEEN_HALF:
		rows.append(half+half.reverse())
	return texture(rows,Color("ff536c") if enraged else Color("a881ff"))

const ELITE_HALVES=[
[".........y","..y......y","..ay....yw","..yaw..yww","...yayyyya","...sayaasy","...ssaaaay","..spaassss","..spayyrss","..spaywwrs","...paysayr","...pplsayy","..ssplyysw",".saaasppyy","saayalpssa","sspsspysss",".sspaysplp",".splayspyp","..playspyp",".spylasplp",".syylaspss","syypssayya","sspssayssa","..s..ys..s"],
["..a.......","..ra......","..srra..aa","...syraapp","...spayplp","....sppplp","..sspssspp",".raasrrsss","..sspswyrr","...ssaywss","....spssaa","..rrssraay","raapspryyy","sssspaparr",".sspplpsss",".spppsaypp","..spsraaap","..spsasppp",".sprasppls",".sraaspsss","srr.sassps","s...sspss.","...spps...","...sss...."]]

static func elite(index):
	var rows=[]
	for half in ELITE_HALVES[index]:
		rows.append(half+half.reverse())
	return texture(rows,Color("ffac43") if index==0 else Color("f06585"))

const HARE = [
["........ay..ay...", ".......away.awa..", ".......awya.awa..", "........awyaawa..",
 ".........awwwwya.", ".....aaarwwwwwwa.", "..rrawwwrwwwbwby.", "aa.aywwwrywwbmwa.",
 "awaaywwwyrrwway..", ".yaaawwwwwrray...", "....aywwwwwwa....", "....ayyyayaya....",
 ".....aaa..aaa...."],
[".................", "....aaa...aa.....", "....awwaa.awya...", ".....aywwaayyya..",
 ".......aawwwwwya.", "a...aaarwwwwwwwa.", "wa.awwwrwwwwbwby.", "aywwwwwrywwwbmwa.",
 ".aywwwwyrrwwaay..", "..aywwwwwwrryaa..", ".ayayaaywwwwwyaa.", "aaa....aaayyyaaa.",
 "................."]]

const MOTHS = [
[".rr....r.r....rr.","ryyr..r...r..ryyr","rywrr.bbbbb.rrwyr","rrryrrawwwarryrrr",".ryrrbrrbrrbrryr.","..rrpybbabbyprr..","...rrybryrbyrr...","..ryrrbrwrbrryr..","..rrr..byb..rrr..","..r....brb....r..",".......r.r......."],
[".......r.r.......","......r...r......","...rr.bbbbb.rr...","..ryyrarwraryyr..","..rywbrrbrrbwyr..","...rrybbabbyrr...","...rrybryrbyrr...","....yrbrwrbry....","...ryr.byb.ryr...","...rr..brb..rr...",".......r.r......."]]
const MONSTERS = [
["..s.......s..","..ss.....ss..","..spsssssps..",".sppppppppps.",".spplpppplps.","spplssssslpps","spsrrsssrrsps","ssswysssywsss",".ssssspsssss.","..sspssspss..","..spsssssps..",".ss..sss..ss."],
["r...........r","rr....r....rr","srp..srs..prs","ssprsrprsrpss",".sspprrrppss.",".sppswwwspps.","..sssrwrsss..","...psrrrsp...","..r.ssss.r..","....rssr...."],
[".....lpl.....","....llpll....","...llpppll...","..llpppppll..",".llppsssppll.",".lppsrrrsppl.",".ppsswywsspp.",".pplsrrrslpp.","..splssslps..","..spllpllps..",".spppsssppps.",".psppslsppsp.","s..ps.l.sp..s"],
[".pp.......pp.",".plp.....plp.",".plppppppplp.","spplllllllpps","splwwlllwwlps","splpsssssplps","sppsrwswrspps","pppssrrrssppp","pplllppplllpp","spplllrlllpps",".spppwrwppps.",".pspsssspsp..",".sss.....sss."],
["y...........y","ry....y....yr","ryr..yry..ryr",".yryryryryry.",".syyyyyyyyys.",".slpppppppls.","slppwwwwwppls","splwwrrrwwlps","splwssrsswlps","sppwrwswrwpps",".spwwssswwps.","r.spwwrwwps.r","pr.pswwwsp.rp","lprpsrrrsprpl","plpprryrrpplp","spllpryrpllps","splppprppplps","spplpsssplpps","sp.ps.r.sp.ps"]]
const SIGNS = [
["......aa",".....aaa","....aaa.","a..aaa..",".aaaa...","..aa....",".a..a...","a......."],
[".aaa.aaa.","a...a...a","a...a...a","a...a...a","a...a...a","a...a...a",".aaa.aaa.","....a...."],
["..aa..","..aa..","aaaaaa","aa..aa","aaaaaa","..aa..","..aa.."],
[".aa.aa.","aaaaaaa","aaaaaaa",".aaaaa.","..aaa..","...a..."]]

# Half of the keeper's mantle and mask. The hanging bell swings independently.
const KEEPER_HALF = [
"...........y",
".....y....yw",
".....yy..yyy",
"......yaayww",
".....baawaaa",
".....baabbbb",
"....baabbwwb",
"....baybsrrs",
"...baaybbbbb",
"..bybaayyyay",
".bywyaaaayyy",
".baayyyabbbb",
"baacbaaabbcb",
"babcbbaabbbb",
"bbpbbbaaabbb",
"bpbbbbaaabbb",
".bpbbaaaabbb",
".bbbaaybaabb",
"..baybcbaybb",
".baybbcbbayb",
".bybbcb.bbay",
"byb.bb...bba",
"b...b.....bb"]
const BELL = [
"....yyy....",
"....yby....",
"...yyyyy...",
"..ywwymmm..",
"..ywyympp..",
"..yyyymmp..",
".yyyyyymmp.",
".ypppppppp.",
"wwyyyyyyyym",
"bbbbbbbbbbb"]

static func keeper(enraged):
	var rows=[]
	for i in KEEPER_HALF.size():
		var half=KEEPER_HALF[i]
		if enraged and i==7: half="....baybywwy"
		if enraged and i in [0,1,2,3]: half=["...r.......w","...yr.....yw","....yr...ywy","....ryyaayww"][i]
		rows.append(half+half.left(11).reverse())
	return texture(rows,Color("d22b54") if enraged else Color("8665c9"))

const STRIDES = [
	[".bbdcbbccbbdcbb.",".bdbb.....bddbb.","bbb.........bbb."],
	["..bbdcbbbbcbb...","...bbddbbdb.....","......bbdbb....."],
	[".bbdcbbccbbdcbb.",".bbddb.....bbdb.",".bbb.........bbb"],
	["...bbccbbbbdbb..",".....bdbbddbb...",".....bbdbb......"]]
const ARMS = [
	["..aw........","..daa.......","..d.aa......","..d..wa.....","..d...wa....","..d....a....","..d....a....","..d....a....","..d....a....","..d...wa....","..d..wa.....","..d.aa......","..daa.......","..aw........"],
	[".....y............",".....y...........w","..bbbab..wwwwwwwwa","aycccyyaaaaaaaaad.","..bbbabdddddddd...",".....y............",".....y............"],
	[".......y.....y..","......bddddddab.","...bbbaawwwwyyb.","..bccccaaadddab.","baaaaabbbbbbbbb.","bbybbby.b.......",".....bb........."],
	["............a....","..........aaaa...",".......y.aawwaa..","..bbybybyawwwway.","yycccccyyaawwaa..","..bbybyb.aaaaa...","..........a.a....","............a...."]]
const DIRECTIONS=32

static func strides(id,accent):
	var frames=[]
	for pose in STRIDES:
		var rows=PEOPLE[id].slice(0,13)
		rows.append_array(pose)
		frames.append(texture(rows,accent))
	return frames

# Rasterize rotations once on a common grid so the silhouette stays pixel aligned.
static func weapons(id,accent):
	var base=bitmap(ARMS[id],accent)
	var center=Vector2(base.get_size()-Vector2i.ONE)*0.5
	var frames=[]
	for i in DIRECTIONS:
		var angle=-i*TAU/DIRECTIONS
		var img=Image.create(21,21,false,Image.FORMAT_RGBA8)
		for y in 21:
			for x in 21:
				var local=Vector2(x-10,y-10).rotated(angle)
				if id==2 and cos(angle)< -0.001: local.y=-local.y
				var src=Vector2i((local+center).round())
				if Rect2i(Vector2i.ZERO,base.get_size()).has_point(src):
					img.set_pixel(x,y,base.get_pixelv(src))
		frames.append(ImageTexture.create_from_image(img))
	return frames

static func texture(rows,accent):
	return ImageTexture.create_from_image(bitmap(rows,accent))

static func bitmap(rows,accent):
	var img=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	var colors={"a":accent,"b":Color("090c22"),"c":Color("303a63"),"d":Color("647caa"),
		"m":Color("ffac89"),"w":Color("fff5dc"),"r":Color("e73352"),"s":Color("160e25"),
		"y":Color("ffbd63"),"l":Color("97659a"),"p":Color("4d305e")}
	for j in rows.size():
		for i in mini(rows[j].length(),img.get_width()):
			if colors.has(rows[j][i]): img.set_pixel(i,j,colors[rows[j][i]])
	return img

