extends RefCounted

const Preview=preload("res://scripts/solo_preview.gd")
const COLORS=preload("res://scripts/solo_feedback.gd").TINT
var previews={}

func clear():
	previews.clear()

func prepare(g):
	clear()
	for card in g.options:
		if card.has("step"): continue
		if g.solo_id==0 or card.id in COLORS or card.id in g.build.rules.wolf.visible or card.id in ["double","pierce"]:
			var demo=Preview.new()
			if demo.setup(g,card): previews[card.id]=demo

func advance(dt):
	for key in previews: previews[key].advance(dt)

func _mod_tip(g,card,original):
	if g.solo_id==0:
		var w=g.firearm.profile
		match card.id:
			"pierce":
				if w.moon: return "箭矢已经穿透，回程伤害提高 20%"
				if w.star: return "弹射时留下直行箭，向前再打 %d 名敌人"%(g.build.rank("pierce")+1)
			"repeater":
				if w.volley: return "每轮三连射，多射 1 次"
			"moon":
				var after=previews[card.id].firearm.profile
				if after.return_damage>1:
					return "去程 %.1f   回程 %.1f"%[after.damage,after.damage*after.return_damage]
			"star":
				if g.build.rank("pierce")>0: return "穿甲箭继续直线飞行"
		return original
	if not g.firearm.profile.cannon: return original
	match card.id:
		"choke": return "重弹射程 +30%"
		"sawed": return "重弹近距离伤害 +50%"
		"storm","pellets":
			if previews.has(card.id):
				var value=previews[card.id].firearm.profile.damage
				return "重弹伤害  %.1f  →  %.1f"%[g.firearm.profile.damage,value]
	return original

# Each icon is stamped once at native pixel size, then rendered with the
# project's nearest-neighbour filter. Dots are transparent, # is inner ink.
const INK=Color("071022")
const PAL={
	"#":INK,"w":Color("fff7dd"),"i":Color("d9f8ff"),"t":Color("88d9fc"),
	"b":Color("447bbf"),"d":Color("314878"),"s":Color("8999c4"),
	"r":Color("f03957"),"p":Color("ff8a7a"),"v":Color("961d4c"),
	"y":Color("ffdf76"),"o":Color("fa9240"),"l":Color("a14a32"),
	"a":Color("774748"),"m":Color("76ffcf"),"g":Color("21b894"),
	"e":Color("15736f"),"j":Color("ac85ff"),"k":Color("6150af")
}
const TONES={
	"进攻":Color("ff8979"), "专精":Color("7cdcff"), "生存":Color("6ef2bd"),
	"专属":Color("ffd17a"), "进化":Color("cf9cff")
}

const ICONS={
	"volley":[
		".....y..........",".....wy.........","....owy...y.....","....owyyo.wy....",
		"...oowwyo.wwy...","..oywyyyo..wwy..",".oywyyyo..oywwy.","oywyyyo..oyyywwy",
		"oywyyyo..oyyywwy",".oywyyyo..oywwy.","..oywyyyo..wwy..","...oowwyo.wwy...",
		"....owyyo.wy....","....owy...y.....",".....wy.........",".....y.........."],
	"star":[
		".......i........","......tit.......","......tit.....i.","..t..btiib...tit",
		".....btiib....t.","...bbtiiitbb....",".bttiiwwiiittb..","iiiwwwwwwwiiiii.",
		".bttiiwwiiittb..","...bbtiiitbb....",".....btiib...t..","..i..btiib......",
		".tit..tit.......","..i...tit.......",".......i........","................"],
	"moon":[
		".......iii......",".....iiij.......","...iiwjj.....i..","..iiwjj.....iji.",
		"..iwjj.......i..",".iwwjk..........",".iwwjk..........",".iwwjj..........",
		".iwwwjk.......i.","..iwwwjj.....ij.","..iiwwwijjjjiij.","...iiwwwwwwwij..",
		"....iiwwwwwij...","......iijjj.....","................","................"],
	"dual":[
		"........i....i..","...i...it...it..","...ti.iyb..iyb..","....tiyb..iyb...",
		"....sytt.iyb....","...syb.tttb..i..","..syb..ibt..it..",".syb..it..tiyb..",
		"syb...ti.iyyb...","bb.....tiyyb....",".......sytt.....","......syb.tt....",
		".....syb...tb...","....syb.........","...syb..........","...bb..........."],
	"feather":[
		".............iii","...........iiitb",".........iiiitb.","........iiittb..",
		"......iiiiitb..t",".....iiittb..ttb","....iiitb..ttbb.","...iiitb.tttbb..",
		"...iitbtttbb....","..iitbttbbb.....","..itbttbb.......","..ybttb.........",
		".yobb...........","yo..............","o...............","................"],
	"headshot":[
		".......y........",".....o.w.o......","...rr..w..rr....","..rp...y...pr...",
		"..r....o....r...",".o....rrr....o..",".....rywyr......","ywwyorywyroywwy.",
		".....rywyr......",".o....rrr....o..","..r....o....r...","..rp...y...pr...",
		"...rr..w..rr....",".....o.w.o......",".......y........","................"],
	"bore":[
		".......ww.......",".....wwyyww.....","....wyyyyyyw....","...wyyyyooyow...",
		"...yyyooolloy...","...yooolllloy...","...##########...","...wiittttbbd...",
		"...wiittttbbd...","...wiittttbbd...","...wiittttbbd...","...ittiittbbd...",
		"...bbbbbbbddd...","..wwyyyyyyyool..","..yyyyooooooll..","...llllllllll..."],
	"storm":[
		"..........it....",".........itt..it","......bbitb..itt","....bbttb..bbtb.",
		"...btbb..bbtb...","..bb...btbb...it","......bb...bbitt","....bbbbttttttb.",
		"..bbbttttbbbb...","......bb...bbitt","..bb...btbb...it","...btbb..bbtb...",
		"....bbttb..bbtb.","......bbitb..itt",".........itt..it","..........it...."],
	"damage":[
		".............iii","............iitt","...........iitbt","..........iitbb.",
		".........iitbb..","...y....iitbb...","...wo..iitbb....","...oyoiitbb.....",
		"....oyyibb......",".....ywoo.......","....rryoyo......","...rrv..oyy.....",
		"..rrv.....o.....",".yyv............","wyo.............","yo.............."],
	"haste":[
		".........wyyyyy.","........wyyyyo..",".......wyyyyo...","......wyyyyo....",
		".ii..wyyyyo.....","itt.wyyyyo......","bb.wyyyywwwwwyo.",".twyyyyyyyyyoo..",
		".bbooooyyyoo....",".......yyoo..it.","..ii..yyoo..itb.","..tt.yyoo..itb..",
		"..b.yyoo..itb...","...yyo....tb....","...yo...........","..y............."],
	"crit":[
		"............r..r","...........prrr.","....iiiii..prr..","..iippppriiyprr.",
		".iiprwwpriy...r.",".ipwwrrwyyb.....","tprwrrwyywir....","tprwrwyyrrwit...",
		"tprwrrvvrrwit...","trrwvvrrrvwit...","btrrwiiiwrrtb...",".ttrrrrrrrtb....",
		"..btttrtttb.....","....bbbbb......."],
	"crit_bonus":[
		".......w........",".......w.....y..","..p...ywy...y...","...p..ywy..yo...",
		"...rooywyoyo....","....oywwwyo.....","..yyywwwwwyy....","wwwwwiwwiwwwwyyo",
		"..yyywwwwwyy....","....oywwwyoro...","...royywyyorro..","..rr..ywy...vr..",
		".r....oyo.....v.",".......o........",".......r........"],
	"max_hp":[
		"..pppp....pppp..",".pwwppp..ppprrr.","pwwppprp.pprrrrv","pwppprrpprrrrrrv",
		"pppprrrrrrrrrrrv","prrrrrrrrrrrrrrv","prrrrrrrrrrrrrrv",".rrrrrrrrrrrrvv.",
		"..rrrrrrrrrrvv..","...rrrrrrrrvv...","....rrrrrrvv....",".....rrrrvv.....",
		"......rrvv......",".......vv......."],
	"armor":[
		".......ii.......",".....iiwwii.....","..iiiwttttwiii..",".iibbttttttbbii.",
		".iibttbwwbbttbt.",".iitbbtwwtbbtbt.",".titbwwwwwwbbtb.",".tttbbtwwtbbbtb.",
		".bttbbtwwtddbtb.","..ittbbwtdbbtb..","..bittbbbbdtbb..","...bittbbdtbb...",
		"....bittbtbb....",".....bittbb.....","......bttb......",".......bb......."],
	"move":[
		"..........yyy...",".........ywyo...","....iiii.yroo...","...ittttiyrro...",
		"....btttbyyro...","..ii.bttbbbbo...","..ttibbbrrrro...","...bttiirrrooy..",
		"...bbttrrrrooyo.",".....brrrrrooyy.","...btrrrvvrvvyo.","...bvvvvvvoooo..",
		"....yyyyyoooo...",".....lllll......"],
	"cooldown":[
		".wyyyyyyyyyyyy..",".ooooooooooooo..","..itt......ttb..","..tit......tbb..",
		"...tbyyyyyybb...","....tboyyobb....",".....tboobb.....","......tybt......",
		"......tybt......",".....tb..bb.....","....tb.y..bb....","...tb.yyy..bb...",
		"..tt.yyyyy..tb..","..ityyyyyyyytb..",".wyyyyyyyyyyyy..",".ooooooooooooo.."],
	"speed":[
		"...............i",".............iwi","...........iwiyt",".........iiwyyot",
		"...t....tiyyool.","..it..ityyyoob..",".it..itwyyorb...","it..ityyyrvv....",
		"t..ityyrvv......","..ityrvv..t.....",".ittvv...ti.....","ttbv....ti......",
		".b.....ti.......","......tt........"],
	"size":[
		"......iiii......","....iiwwttii....","..iiwwttttttii..","..iwttttttttti..",
		".iwttiwwtttttti.",".iwtwwwwtttttti.","iwttwwwtttttttbb","iwttwwttttttttbb",
		"ittttttttttttbbb","ittttttttttttbbb",".itttttttttbbbd.",".btttttttbbbbbd.",
		"..bttttbbbbbbd..","..btbbbbbbbbdd..","....bbbbbbdd....","......dddd......"],
	"reach":[
		"..............y.","............wy..",".........wyyy...",".......ywotby...",
		"......yoot..y...",".....yot...ty...","....yot...t.o...","...yot...t..o...",
		"...oo...t...o...","..yo...t...o....","..yo..t...yo....",".yo..t...yo.....",
		".oo.t...yo......","yo.t...yo.......","o.t..o..........","ot.o............"],
	"pickup":[
		"..itt......itt..",".imttb....imttb.",".ttbbb....ttbbb.",".pprrv....tbbbd.",
		".pprrv....tbbbd.",".pprrv....tbbbd.",".pprrv....tbbbd.",".pprrv....tbbbd.",
		".prrrv....tbbbd.",".prrrv....tbbbd.",".vprrrwiiittbbd.","..vprrwwittbbd..",
		"..vprrttttbbbd..","...vrrvbbbbbdd..","....vvvdddddd..."],
	"knockback":[
		"........iit.....",".......iwwit....","......iwwtitb...",".....iwwtitbtb..",
		"....iwwtitbtbbt.","....wwtitbtbbbtb",".....iittbbbbtbb","....yyiibbbbtbb.",
		"...yoo.bbtbtbb..","..yoo...btbbb...","..oo.....bbb....",".yo.....ryy.....",
		"yo....rryo......","o...rrrr........"],
	"elite":[
		".......ww.......","......wyyw......",".......oo.......","w......yy......w",
		"wy....wyyw....yw","yyo...yyyy...oyy",".yyo.yyyyyy.oyy.",".yyoyyyrryyyoyy.",
		".oyyyyyppyyyyyo.",".oyyyyyrryyyyyo.","..oyyyyyyyyyyo..","..oooooooooooo..",
		"..wyyyyyyyyyyo..","..oooooooooooo.."],
	"execute":[
		"..............p.",".....iiiii...pr.","...iiwwwwii.pr..","..iiwwwwwiiprr..",
		"..iwwwwwwiprrb..",".iwwwwwwwprrib..",".iwwwwipprriib..",".iw###prr###ib..",
		".ii##prrr###ib..",".tibpr#rriiitt..","..bprr###ittb...","..prriiiiitb....",
		".prrvitititb....","prr..tbdbdb.....","rr.............."],
	"regen":[
		".....wyyyyy.....",".....llllll.....","....iiiiiiii....",".....it..tb.....",
		".....it..tb.....","....ii....tb....","...it......tb...","..itmggmmggmtb..",
		".itmgggwwgggmtb.",".itmgggwwggggtb.",".itmgwwwwwwggtb.",".itggwwwwwwggtb.",
		".itggggwwgggetb.","..tggggwwggeeb..","...tegggggeeb...","....tttttttb...."],
	"guard":[
		"......yyyy......",".......oo.......",".....iittii..y..","...iiitttttiyyo.",
		"..ittbgggggttb..",".itbgggwwgggbtb.",".itggggwwggggtb.","itbggggwwggggbtb",
		"itbggggwwggggbtb","itbgggggwwgggbtb",".itggggggwwggtb.",".itbggggggwgbtb.",
		"..tttggggggttb..","...btttttttbb...",".....bbbbbb....."],
	"dodge":[
		".............ii.","...........iitt.","....ii....iittb.","..iittt..iittb..",
		".ittbbb.itttb...","itbb...ittttb...","tb....ittttb....",".....itttbb...t.",
		"....ittttb..iit.","...ittttb..iitb.","..itttbb..iitb..",".itttb...iitb...",
		"ittbb...ttbb....","tbb...bbb......."],
	"twin":[
		".......ii.......","......iwwi......",".....itwwti.....","....ibtiitbi....",
		"yyy....tt....yyy","ywy....tt....ywy","yyy....tt....yyy","...yo..tt..oy...",
		"....yo.tt.oy....",".....yottoy.....","......yttya.....",".......tt.......",
		"......rttr......",".....rrttrr.....",".....rr..rr.....",".....v....v....."],
	"repeater":[
		".........i......",".pr......ti.....","..rbyyyyyiwi....",".rv......ti.....",
		".........i......",".............i..",".....pr......ti.","......rbyyyyyiwi",
		".....rv......ti.",".............i..",".........i......",".pr......ti.....",
		"..rbyyyyyiwi....",".rv......ti.....",".........i......"],
	"heavy":[
		"..............ww","...........iiiwt","........iiiiiitt",".....iiiiiittbtb",
		"....btttttibbtt.","......bbttbbttb.",".......iittbttb.","......iittb.ttb.",
		".....iittb..tt..","....iittb...tt..","...oyttb....tb..","..oyoyb.....b...",
		".ryoyo..........","rryo............","rrv.............","vv.............."],
	"rush":[
		".............iy.","...........iiy..","........iiiyy...",".....iiittby....",
		"..iiiitttby.....","...bbtttby......","..iiiiitby......",".iitttbbbyyyyyy.",
		"..bttbyyyyyyyo..","..iitb...yyoo...",".ittb...yyo.....","ttbb...yyo......",
		"bb....yyo.......",".....yo.........","....y..........."],
	"pierce":[
		".......itt......",".......itb......",".......itb...i..",".......itb...ti.",
		"pr.....itb...iti",".ryyyyyyywyywiwt","pr.....itb...iti",".......itb...ti.",
		".......itb...i..",".......itb......",".......bbb......"],
	"bounce":[
		"............iiii","............tiit","............itit","...........it..i",
		"..........it....","...ww....it.....","..iwwi..it......",".it..itit.......",
		"it....ww........","t....yyyy.......","....ooyyoo......","...o..yy..o.....",
		"......oo........"],
	"split":[
		".............iii",".......t....tiii",".........t.tiiti","....t.....titt..",
		".........ityi...","..py....iyyo....","..rryy.yyyo.....","...vvyyywwyyywww",
		"..rryy.yyyoooooo","..py....iyyo....",".........ityi...","....t.....titt..",
		".........t.tiiti",".......t....tiii",".............iii"],
	"clip":[
		".iii..iii..iii..",".ttt..ttt..ttt..","prrrvprrrvprrrv.","prrrvprrrvprrrv.",
		"prrrvprrrvprrrv.","prrrvprrrvprrrv.","prrrvprrrvprrrv.","prrrvprrrvprrrv.",
		"prrrvprrrvprrrv.","prrrvprrrvprrrv.","prrrvprrrvprrrv.","vrrrvvrrrvvrrrv.",
		"wyyyowyyyowyyyo.","oyyyloyyyloyyyl.","ollllollllollll."],
	"quick_reload":[
		".....iiiii......","...iiitttii.....","..iitb...bti..i.",".itbb.....tti.i.",
		".tt....iii.itiit","itb...ittt..titt","itb..prrrrv..ttt","itb..prrrrv.....",
		".....prrrrv..itb","iii..prrrrv..itb","itti.wyyyyo..itb","itttiollllo.itb.",
		".i.btt.....itt..",".i..btt...ittb..",".....bttttttb...",".......bbbb....."],
	"pellets":[
		"............wy..","............yo..","........yy......",".......wyy...wy.",
		"........oo...yo.","....yy..........","...wyy...yy...yy","ii..oo..wyy..wyy",
		"tb.......oo...oo","tb..yy..........","bb.wyy...yy...yy","....oo..wyy..wyy",
		".........oo...oo","............wy..","............yo.."],
	"choke":[
		"........y.......",".........y......","..........y.....","...........y....",
		".iiiiii....y....",".tbbbtb.....y...","bbbbbtb....wwww.","..dbbtb.....y...",
		"..dbbtb....y....","..dbbbb...y.....",".........y......","........y......."],
	"sawed":[
		".............yo.","...........yo...",".........yo.....",".......yo.......",
		"..iii......yyyy.",".itbtb..........","ttbbtb...wwwwwww","bbdbtb..........",
		"dbbbtb.....yyyy.","..dbbb.yo.......",".........yo.....","...........yo...",
		".............yo."],
	"last":[
		".......iii......","......itttb.....","...y..prrrv..y..","....y.prrrv.y...",
		"......prrrv.....",".yy...prrrv...yy","...yy.prrrv.yy..","......prrrv.....",
		"......prrrv.....","...yy.prrrv.yy..",".yy...prrrv...yy","......wyyyo.....",
		"....y.oyyyl.y...","...y..ollll..y.."],
	"shock":[
		".............yy.","..........yyyy..","........yyyo....",".....yyyy....oo.",
		"...yyyo....oo...","..yy....oooo....",".yyy.oooo.....yy","yyyyo....yyyyyy.",
		"yyyyo....yyyyyy.",".yyy.oooo.....yy","..yy....oooo....","...yyyo....oo...",
		".....yyyy....oo.","........yyyo....","..........yyyy..",".............yy."],
	"double":[
		"....y......y....",".i..w..i...w..i.","..ywywyy..ywywy.","..oyyyow..oyyyo.",
		"..ioooii..ioooi.","..tbbbtb..tbbbtb","..tbbbtb..tbbbtb","..tbbbtb..tbbbtb",
		"..tbbbtb..tbbbtb","..tbbbtb..tbbbtb","..tbbbtb..tbbbtb","..tyyytyyytyyytb",
		"..tyyyyyyyyyyytb","..bbbbbbbbbbbbbb"],
	"slug":[
		".............iii","...........iiwii",".........iiwwitb",".......iiwwwittb",
		"......yitwwittb.",".....yoyitittbb.","....iiyoyitbbb..","...iibiyoybbb...",
		"..iibbbbyoyb....",".yybbbdbbyy.....","yoyydddbbb......","byoyyddbb.......",
		".byoyydb........","..byoyy.........","...byy.........."],
	"blast":[
		".....r...v..y...","..y..pr..r..o...","...o.rrprp.or..y",".r.ropyyoyoo.oo.",
		"..rrywwwwyoyor..","..oywwwwwywoyrr.","roywwwwwwwwwyorr",".roywwwwwwwyorr.",
		"royooywywwyyor..","..rroyyyyyoorr..","..orroyyyoorrov.",".o.r.orrorrov...",
		".....ro.rr..r...","....o....r...r..",".........v......"]
}

var _stamps={}

func _stamp(key):
	if _stamps.has(key): return _stamps[key]
	var rows=ICONS.get(key,ICONS.damage)
	var side=rows[0].length()
	var img=Image.create(side+2,rows.size()+2,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var mark=rows[y][x]
			if mark==".": continue
			# Lay a one-pixel contour in transparent neighbours only.
			for dy in 3:
				for dx in 3:
					if img.get_pixel(x+dx,y+dy).a==0: img.set_pixel(x+dx,y+dy,INK)
			img.set_pixel(x+1,y+1,PAL[mark])
	_stamps[key]=ImageTexture.create_from_image(img)
	return _stamps[key]

func _plate(g,r,col):
	# Stepped corners shared by the select frame and keycaps.
	g.draw_rect(Rect2(r.position+Vector2(6,0),r.size-Vector2(12,0)),col)
	g.draw_rect(Rect2(r.position+Vector2(0,6),r.size-Vector2(0,12)),col)
	g.draw_rect(r.grow(-3),col)

func _flare(g,x,y,c):
	g.draw_rect(Rect2(x-6,y-1,12,2),c)
	g.draw_rect(Rect2(x-1,y-6,2,12),c)
	g.draw_rect(Rect2(x-2,y-2,4,4),c)

func _frame(g,x,r,hue,lit,live):
	var face=Color("142442") if lit else Color("101d38")
	var rim=hue if lit else Color("40547a")
	_plate(g,Rect2(r.position+Vector2(0,8),r.size),INK)
	_plate(g,r,rim)
	_plate(g,r.grow(-3),face)
	# A tinted night sky behind the icon. Keep the text area plain.
	for i in 8:
		var band=Rect2(x-166,194+i*20,332,20)
		g.draw_rect(band,face.lerp(hue,(8-i)*(0.021 if lit else 0.011)))
	if lit:
		g.diamond(Vector2(x,188),10,hue)
		g.diamond(Vector2(x,188),5,g.WHITE)
		g.draw_rect(Rect2(x-161,532,322,5),hue.darkened(0.32))
	if live: return
	for side in [-1,1]:
		g.draw_line(Vector2(x+side*78,287),Vector2(x+side*135,287),Color(hue,0.32),2)
		g.diamond(Vector2(x+side*78,287),4,hue)
		g.diamond(Vector2(x+side*96,259),2,hue)
		g.diamond(Vector2(x+side*126,313),2,hue)
		_flare(g,x+side*62,287+side*34,hue)
	var center=Vector2(x,287)
	g.diamond(center,67,face.lerp(hue,0.38))
	g.diamond(center,64,face)
	g.diamond(center,58,face.lerp(hue,0.09))

func _benefit(g,x,card,hue):
	var bar=Rect2(x-146,452,292,60)
	_plate(g,bar,Color("09132a"))
	g.mid(g.stat_value(card.id),x-72,491,24,g.PALE,true)
	g.mid(g.stat_value(card.id,1),x+72,492,28,g.MINT,true)
	g.draw_rect(Rect2(x-13,480,23,4),hue)
	for i in 3:
		g.draw_rect(Rect2(x+2+i*4,472+i*4,4,4),hue)
		g.draw_rect(Rect2(x+2+i*4,488-i*4,4,4),hue)

func _weapon(g,x,card,hue):
	var rank=g.build.rank(card.id)
	if card.limit>1:
		for i in card.limit:
			var p=Vector2(x+24*i-12*(card.limit-1),412)
			g.diamond(p,7,hue if i<=rank else g.BLUE)
			if i>=rank: g.diamond(p,4,g.WHITE if i==rank else INK)
	else:
		for side in [-1,1]:
			g.draw_line(Vector2(x+side*12,412),Vector2(x+side*48,412),g.BLUE,2)
		g.diamond(Vector2(x,412),5,hue)
	var tip=_mod_tip(g,card,card.tip)
	var split=tip.find("，")
	if split<0:
		g.mid(tip,x,474,19,g.WHITE)
	else:
		g.mid(tip.left(split),x,459,19,g.WHITE)
		g.mid(tip.substr(split+1),x,491,19,g.WHITE)

func _card(g,i):
	var card=g.options[i]
	var x=260+380*i
	var r=Rect2(x-172,188,344,352)
	g.click_area(r,"pick",i)
	var lit=g.night.focus==i
	var category=card.get("group",card.kind)
	var live=previews.has(card.id)
	var hue=COLORS.get(card.id,TONES.get(category,g.GOLD))
	_frame(g,x,r,hue,lit,live)
	_plate(g,Rect2(x-150,207,36,36),hue if lit else INK)
	g.mid(str(i+1),x-132,232,20,INK if lit else g.PALE,true)
	g.mid(category,x+125,233,18,hue,true)
	if live:
		previews[card.id].draw(g,x,hue)
	else:
		g.sprite(_stamp(card.id),Vector2(x,287),5)
	if live and card.id in COLORS:
		g.mid(card.name,x,388,30,hue,true)
		g.mid(card.tip,x,427,19,g.WHITE)
		g.mid(_mod_tip(g,card,card.trade),x,458,18,g.PALE)
		_plate(g,Rect2(x-146,476,292,40),INK)
		g.mid(card.skill,x,503,18,hue,true)
		return
	g.mid(card.name,x,388,30,g.WHITE,true)
	if card.has("step"):
		g.mid(card.tip,x,426,18,g.PALE)
		_benefit(g,x,card,hue)
	else:
		_weapon(g,x,card,hue)

func draw(g):
	var gold=g.night.gold>0
	var color=g.GOLD if gold else TONES["专精"]
	var title="改装"+g.firearm.profile.name if gold else "等级提升"
	var evolution=gold and g.options.all(func(c): return c.id in COLORS)
	if evolution: title="猎弩进化" if g.solo_id==0 else "猎枪进化"
	var edge=title.length()*19+38
	for side in [-1,1]:
		var start=Vector2(640+side*edge,117)
		g.draw_line(start,start+Vector2(side*115,0),Color(color,0.6),2)
		g.sprite(g.night_art.stamps[int(gold)],start,3)
	g.mid(title,640,131,38,g.WHITE,true)
	if evolution: g.mid("选择后 E 立即就绪",640,165,18,g.PALE)
	elif gold and g.build.evolution_pending():
		g.mid("第 %d 颗金星可进化"%g.build.path_rules().evolve_at,640,165,18,g.PALE)
	for i in g.options.size(): _card(g,i)
	g.mid("按 1 / 2 / 3 或点击选择",640,613,19,g.PALE)
