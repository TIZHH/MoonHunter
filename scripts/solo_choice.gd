extends RefCounted

const Preview=preload("res://scripts/solo_preview.gd")
const Feedback=preload("res://scripts/solo_feedback.gd")
const ModValue=preload("res://scripts/solo_mod_value.gd")
const Build=preload("res://scripts/solo_build.gd")
const COLORS=Feedback.TINT
const BRANCH=Color("c7adff")
var previews={}
var changes={}

func offer_kind(options) -> String:
	var first=Build.tier(options[0])
	for card in options:
		if Build.tier(card)!=first: return "mixed"
	return first

func clear():
	previews.clear()
	changes.clear()

func prepare(g):
	clear()
	for card in g.options:
		var tier=Build.tier(card)
		if tier=="stat": continue
		var trial=tier=="form" or card.get("branch",false) or card.id in ["double","pierce","evade","compact","sunder"]
		if g.solo_id==0 or trial or card.id in g.build.rules.wolf.visible:
			var demo=Preview.new()
			if demo.setup(g,card): previews[card.id]=demo
		if tier=="mod":
			var after=previews[card.id].firearm.profile if previews.has(card.id) else null
			changes[card.id]=ModValue.describe(g,card,after)

func advance(dt):
	for key in previews: previews[key].advance(dt)

func _mod_tip(g,card,original):
	var w=g.firearm.profile
	var m=Build.Weapon.rules.mods
	if g.solo_id==0:
		match card.id:
			"twin":
				var pair=g.build.rank("twin")
				return original+"，新箭每支造成 %d%% 伤害"%roundi(100*m.twin.side_damage[pair])
			"pin":
				return original+"，间隔不超 %.2f 秒   重击 ×%.1f"%[m.pin.window,m.pin.damage]
			"relay":
				return original+"，转向后伤害 ×%.2f"%m.relay.damage
			"lance":
				return original+"，自动回程变宽   伤害 ×%.1f"%m.lance.damage
			"pierce":
				if w.moon: return "箭矢已经穿透，回程伤害提高 20%"
				if w.star: return "弹射时留下直行箭，向前再打 %d 名敌人"%(g.build.rank("pierce")+1)
			"repeater":
				if w.volley: return "每轮三连射，多射 1 次"
			"moon":
				if not previews.has(card.id): return original
				var after=previews[card.id].firearm.profile
				if after.return_damage>1:
					return "去程 %.1f   回程 %.1f"%[after.damage,after.damage*after.return_damage]
			"star":
				if g.build.rank("pierce")>0: return "穿甲箭继续直线飞行"
		return original
	match card.id:
		"breach":
			if w.cannon: return "首发重弹命中推开两侧敌人，额外穿透 %d 次"%m.breach.pierce
			return original+"，中心额外穿透 %d 次"%m.breach.pierce
		"focus":
			if w.cannon: return "连射提高弹速和射程，第 3 发起额外穿透 %d 次"%m.focus.pierce
		"evade":
			return "装弹时移速 +%d%%"%roundi(100*m.evade.move)
		"compact":
			return "装弹上限减少 %d 发，装弹时间 -%d%%"%[m.compact.cost,roundi(100*(1-m.compact.reload))]
		"sunder":
			if w.cannon: return "重弹击中首个敌人，追加 %d%% 伤害"%roundi(100*m.sunder.slug)
			return "一枪内 %d 枚打中同一目标，追加 %d 枚弹丸的伤害"%[m.sunder.hits,m.sunder.damage]
	if not w.cannon: return original
	match card.id:
		"choke": return "重弹射程 +30%"
		"sawed": return "重弹近距离伤害 +50%"
		"pellets": return "额外弹丸合入重弹"
		"storm":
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
const GROUPS={"进攻":Color("ff9c8c"),"专精":Color("7cdcff"),"生存":Color("7ce3bf")}

const ICONS={
	"pin":[
		"......oooooo....","....ooyyyyyyoo..","...oyyo....oyyo.","..oyy..oooo..oyo",
		"..oy..oyyyyo..yo",".oyo.oyowwoy.ooy","oryoooywwwiyo.oy",".rywwwiwwwiyo.oy",
		"oryoooywwwiyo.oy",".oyo.oyowwoy.ooy","..oy..oyyyyo..yo","..oyy..oooo..oyo",
		"...oyyo....oyyo.","....ooyyyyyyoo..","......oooooo...."],
	"relay":[
		"..........mmmmmm","...........miwmm","..........miiwwm","....i....miim.mm",
		"...imi..miim...m","..imimmiimm.....","...imiiimm......","....igmmm.......",
		"......gmm.......",".......gmmg.....",".......gimmg....","......gmiimm....",
		".....gmiimg.....","m...gmiimg......","mgggmiimg.......",".mmimgg........."],
	"crescent":[
		"..........ttii..",".......ttiii....",".....ttiwwt.....","....tiwwii......",
		"...tiwwit.......","..tiwwit...mm...",".tiwwit...mm....",".tiwwi...mmmmmmm",
		".tiwwi...mmmmmmm",".tiwwit...mm....","..tiwwit...mm...","...tiwwit.......",
		"....tiwwii......",".....ttiwwt.....",".......ttiii....","..........ttii.."],
	"lance":[
		"...............w",".........jjjjjwy","...........jjwiy",".......j..jjwiiy",
		"........jjjwiijy","......j.jjwiijj.",".......jjwiijjj.",".....jjjwiij.j..",
		"...j..jwiij.....",".....jwiijj.....","..j.jwiij..j....","...jwiij........",
		"..jwiij..j......",".jwiij..........",".iiij...........",".kj............."],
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
	"breach":[
		".....ll..ll.....","....oyl..lyo....","...oywl..lwyo...","...olll..lllo...",
		"..oo..y..y..oo..","..o..oy..yo..o..",".o..oyw..wyo..o.","lyyyyywwwwyyyyyl",
		"oywwwyyyyyywwwyo",".o..oyw..wyo..o.","..o..oy..yo..o..","..oo..y..y..oo..",
		"...olll..lllo...","...oywl..lwyo...","....oyl..lyo....",".....ll..ll....."],
	"focus":[
		".........p......","..pr......p.....","...prr.....p....","p....pr.....p...",
		".pp...ppr....r..","..rppr..ppp.....",".....rppppwwy...","rrpppppwwwwwwwwy",
		"rrpppppwwwwwwwwy",".....rppppwwy...","..rppr..ppp.....",".pp...ppr....r..",
		"p....pr.....p...","...prr.....p....","..pr......p.....",".........p......"],
	"crossfire":[
		"mmmmmm....mmmmmm","mwwim......miwwm","miwwm......mwwim","miiwwm....mwwiim",
		"mg.miim..miim.gm","m...miimmiim...m",".....miwiim.....","......miim......",
		"......giwm......",".....gimmim.....","....gim..mim....","...gim....mim...",
		"..gim......mim..",".gim........mim.","gm............mg","g..............g"],
	"evade":[
		"..........iitti.",".........iiitbb.","....tt....iittb.","..iit....iittb..",
		"........iitttb..","..iiit..iitttb..","iiitt..iitttb...",".......ittttb...",
		".bb...ittttttb..",".....ibbbtttttb.",".it..bb..bbbbttb","....ibbb...bbbbt",
		"....byyyo...bbbt",".....oyyyyyyyyo.",".......ooooooo..","................"],
	"compact":[
		"......yyyy......",".....ywwwwy.....",".....wyyyyw.....",".....yooooy.....",
		".....ollllo.....",".y...llllll...y.",".oy..yooool..yo.","..wy.yooool.yw..",
		"..wy.yooool.yw..",".oy..yooool..yo.",".y...yooool...y.",".....yooool.....",
		".....iyyyyo.....","....wyyyyyyo....","....oooooool....","................"],
	"sunder":[
		".......iit...ww.",".....iiwtt..wy..","...iiwwtt..yy.t.",".iwwwiitt.ww.ttb",
		".itwiitt.ww.ttbb",".itiiit.wy.tttbb",".itttt.yyyyiitbb",".ittt.yyyww.itbb",
		"..itt...yw.ittb.","..ittb.yy.ittbb.","...itb.w.itbbb..","....tb.y.ttbb...",
		".....by.ttbb....",".....y..bbb.....","....y...bb......","...y............"],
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

func _frame(g,r,tier,lit,branch):
	var hue=BRANCH if branch else Feedback.TIER_COLORS[tier]
	var gold=tier=="form"
	var x=r.get_center().x
	var y=r.position.y
	var bottom=r.end.y
	var face={"stat":Color("101e39"),"mod":Color("0c2534"),"form":Color("251d36")}[tier]
	if branch: face=Color("211d40")
	if lit: face=face.lightened(0.045)
	_plate(g,Rect2(r.position+Vector2(0,8),r.size),INK)
	_plate(g,r,hue if gold or branch or lit else hue.darkened(0.43))
	_plate(g,r.grow(-3),face)
	# The silhouette and badge stay the same whether the card has focus or
	# not. White brackets always denote the current keyboard choice.
	if gold:
		_plate(g,r.grow(-8),Color("a26b40"))
		_plate(g,r.grow(-10),face)
		for side in [-1,1]:
			for edge in [y+9,bottom-9]:
				g.diamond(Vector2(x+side*162,edge),7,hue)
				g.diamond(Vector2(x+side*162,edge),3,INK)
			for j in 3:
				var v=Vector2(x+side*(81+j*16),y+15-j*4)
				g.draw_rect(Rect2(v.x-6,v.y-2,12,4),hue)
				g.diamond(v+Vector2(side*5,-2),3,hue)
	elif branch:
		for side in [-1,1]:
			var at=Vector2(x+side*161,290)
			g.diamond(at,8,hue)
			g.diamond(at,4,face)
	elif tier=="mod":
		for side in [-1,1]:
			for j in 3:
				var mark=Vector2(x+side*164,280+j*11)
				g.draw_rect(Rect2(mark.x-4,mark.y,8,5),hue.darkened(0.18*j))
	if lit:
		for side in [-1,1]:
			for edge in [y,bottom]:
				var p=Vector2(x+side*172,edge)
				g.draw_line(p,p-Vector2(side*28,0),g.WHITE,4)
				g.draw_line(p,p+Vector2(0,22 if edge==y else -22),g.WHITE,4)
		for j in 3:
			g.draw_rect(Rect2(x-4-j*4,bottom+18-j*4,8+j*8,4),g.WHITE)

func _badge(g,x,card,tier,i,lit):
	var hue=Feedback.TIER_COLORS[tier]
	var label=Feedback.TIER_NAMES[tier]
	var y=201 if tier=="form" else 211
	var keycap=g.WHITE if lit else INK
	_plate(g,Rect2(x-150,y-17,34,34),keycap)
	g.mid(str(i+1),x-133,y+7,20,INK if lit else g.PALE,true)
	if card.get("branch",false):
		Feedback.badge(g,"branch",Vector2(x-30,y),BRANCH)
		g.mid("专精",x+12,y+7,20,BRANCH,true)
		g.mid(card.style,x+120,y+6,17,COLORS[card.id],true)
		return
	if tier=="stat":
		Feedback.badge(g,tier,Vector2(x-43,y),hue)
		g.mid(label,x+13,y+6,17,hue,true)
		g.mid(card.group,x+121,y+6,17,GROUPS[card.group],true)
		return
	if tier=="form":
		for side in [-1,1]:
			for j in 3:
				var p=Vector2(x+side*(73+j*8),y-8+j*4)
				g.draw_rect(Rect2(p.x-4,p.y-4,8,22-j*4),hue.darkened(0.25))
		_plate(g,Rect2(x-68,y-20,136,40),hue)
		Feedback.badge(g,tier,Vector2(x-39,y),INK)
		g.mid(label,x+15,y+8,22,INK,true)
	else:
		Feedback.badge(g,tier,Vector2(x-37,y),hue)
		g.mid(label,x+14,y+7,20,hue,true)
		if card.limit>1:
			g.mid("%d / %d"%[g.build.rank(card.id)+1,card.limit],x+119,y+6,16,g.PALE,true)

func _art(g,x,card,tier,hue):
	if previews.has(card.id):
		# Leave the whole shooting lane clear, including the returning bow.
		var panel=Rect2(x-151,237,302,106)
		_plate(g,panel,Color("080f23aa"))
		for j in 4:
			g.draw_rect(Rect2(x-145,241+24*j,290,24),Color(hue,0.012*(j+1)))
		previews[card.id].draw(g,x,hue)
		return
	for side in [-1,1]:
		g.draw_line(Vector2(x+side*76,291),Vector2(x+side*129,291),Color(hue,0.32),2)
		g.diamond(Vector2(x+side*78,291),4,hue)
		_flare(g,x+side*62,291+side*34,hue)
	var p=Vector2(x,291)
	if tier=="stat":
		g.diamond(p,61,Color(hue,0.43))
		g.diamond(p,58,INK)
		g.diamond(p,53,INK.lerp(hue,0.16))
	else:
		_plate(g,Rect2(x-53,238,106,106),Color(hue,0.3))
		_plate(g,Rect2(x-50,241,100,100),INK)
	g.sprite(_stamp(card.id),p,5)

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
	var tip=_mod_tip(g,card,card.tip)
	var split=tip.find("，")
	if split<0:
		g.mid(tip,x,441,19,g.WHITE)
	else:
		g.mid(tip.left(split),x,427,19,g.WHITE)
		g.mid(tip.substr(split+1),x,456,19,g.PALE)
	_plate(g,Rect2(x-148,478,296,50),INK)
	var change=changes.get(card.id,"")
	g.mid(change,x,510,18,hue,true)

func _card(g,i):
	var card=g.options[i]
	var x=260+380*i
	var tier=Build.tier(card)
	var r=Rect2(x-172,178,344,374)
	if tier=="form": r=Rect2(x-172,160,344,410)
	g.click_area(r,"pick",i)
	var lit=g.night.focus==i
	var branch=card.get("branch",false)
	var hue=BRANCH if branch else Feedback.TIER_COLORS[tier]
	var accent=COLORS.get(card.id,hue)
	_frame(g,r,tier,lit,branch)
	_badge(g,x,card,tier,i,lit)
	_art(g,x,card,tier,accent)
	if previews.has(card.id):
		var width=g.heavy.get_string_size(card.name,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x
		g.sprite(_stamp(card.id),Vector2(x-width/2-6,377),2)
		g.mid(card.name,x+24,388,29,accent if tier=="form" or branch else g.WHITE,true)
	else:
		g.mid(card.name,x,388,29,g.WHITE,true)
	match tier:
		"form":
			g.mid(card.tip,x,429,20,g.WHITE)
			g.mid(_mod_tip(g,card,card.trade),x,460,18,g.PALE)
			_plate(g,Rect2(x-147,483,294,52),INK)
			g.mid(card.skill,x,516,18,accent,true)
		"mod": _weapon(g,x,card,hue)
		"stat":
			g.mid(card.tip,x,426,18,g.PALE)
			_benefit(g,x,card,hue)

func _header(g):
	var kind=offer_kind(g.options)
	var hunter=g.run_rules.hunters[g.solo_id]
	var title=""
	var sub=""
	var tint=g.GOLD
	if kind!="mixed": tint=Feedback.TIER_COLORS[kind]
	match kind:
		"stat":
			title="属性提升"
			sub="等级  %d"%g.night.level if g.night.gold==0 else "武器改装已满   选择一项属性"
		"mod":
			title=hunter+" · 小强化"
			if g.build.evolution_pending():
				var at=int(g.build.path_rules().evolve_at)
				sub="第 %d 颗金星     第 %d 颗选大强化"%[g.build.gold_turn(),at]
			else:
				sub="改装"+g.ui._weapon_name(g)
		"form":
			title=hunter+" · 大强化"
			sub=("选择猎弩形态" if g.solo_id==0 else "选择猎枪形态")+"     E 立即就绪"
		"mixed":
			title=hunter+" · 选择强化"
			var has_form=g.options.any(func(c): return Build.tier(c)=="form")
			sub="选大强化可叠加形态并立即重置 E" if has_form else "选择武器改装或属性提升"
	if g.options.any(func(c): return c.get("branch",false)):
		title=g.ui._weapon_name(g)+" · 专精"
		sub="本局只能选一种专精    叠加其他形态时保留" if g.solo_id==1 else "本局只能选一种专精    先选其他强化，下次仍可选"
		tint=BRANCH
	var edge=g.heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,37).x*0.5+36
	for side in [-1,1]:
		var start=Vector2(640+side*edge,84)
		g.draw_line(start,start+Vector2(side*96,0),Color(tint,0.56),2)
		g.sprite(g.night_art.stamps[int(g.night.gold>0)],start,3)
	g.mid(title,640,97,37,tint,true)
	g.mid(sub,640,135,18,g.PALE)

func draw(g):
	_header(g)
	for i in g.options.size(): _card(g,i)
	g.mid("按 1 / 2 / 3 或点击选择",640,642,19,g.PALE)
