extends "res://scripts/combat.gd"

const Pixels = preload("res://scripts/sprites.gd")
const MOON = preload("res://art/moon.png")
const FOREST = preload("res://art/forest.png")
const COURT = preload("res://art/cemetery.png")
var card_art=preload("res://scripts/card_art.gd").new()
var bell_art=preload("res://scripts/bell_art.gd").new()
var ferry_art=preload("res://scripts/ferry_art.gd").new()
var wisp_art=preload("res://scripts/wisp_art.gd").new()
var glade_art=preload("res://scripts/glade_art.gd").new()
var lamp_art=preload("res://scripts/lamp_art.gd").new()
var spark_warning=""
var mirror_art=null
var glint_art=preload("res://scripts/glint_art.gd").new()
var reed_art=preload("res://scripts/reed_art.gd").new()
var reed_parry_ready=false
var cave_parry_ready=false
var brute_art=preload("res://scripts/brute_art.gd").new()
var cave_art=preload("res://scripts/cave_art.gd").new()
var burrow_art=preload("res://scripts/burrow_art.gd").new()
var star_art=preload("res://scripts/star_art.gd").new()
var coil_art=preload("res://scripts/coil_art.gd").new()
var coil_warning=""
var blade_art=preload("res://scripts/return_blade_art.gd").new()
var wind_evo_art=preload("res://scripts/wind_evolution_art.gd").new()
var free_build_art=preload("res://scripts/free_build_art.gd").new()
var wire_art=preload("res://scripts/wire_art.gd").new()
const BELL_NAMES={32:"电索",16:"落星",8:"石窟",1:"涌潮",4:"月弩",2:"炉火"}
var post_art=preload("res://scripts/outpost_art.gd").new()
var route_art=preload("res://scripts/route_art.gd").new()
var valve_art=preload("res://scripts/valve_art.gd").new()
var thief_art=preload("res://scripts/thief_art.gd").new()
var crab_art=preload("res://scripts/crab_art.gd").new()
var resonance_art=preload("res://scripts/resonance_art.gd").new()
var pair_ui=preload("res://scripts/pair_ui.gd").new()
var queens=[]
const SCREEN = Rect2(0,0,1280,720)
const PALE = Color("b5c7e7")
const BLUE = Color("4a608b")
const PANEL = Color("0d162e")
var fire_hint=""
var relay_hint=""
var relay_color=MINT
var fire_aligned=false
var post_hint=""
var post_ready=false
const PIGMENT=Book.COLORS
const CARD_BEATS=["卷弹反击","投向远处","半秒重放","出圈夹击","回射穿火","挡弹反冻","冲刺引爆","普攻引爆","冲刺出招","拉线绊敌"]
const AWAKE_BEATS=["持续聚拢","两地齐发","两次重放","残影随行","两代传火","全员碎冰","假身补招","传爆强化","两端补招","收线聚拢"]
const PASSIVES = ["穿透整列，三次命中冻结","第三刀回旋，击碎冰壳","五弹齐发，三枚命中点燃","电弧在相邻目标间跳跃"]
const TIPS=Book.TIPS
const UP=Book.UP
var emblems=[]
var font = SystemFont.new()
var heavy = SystemFont.new()
var brush = SystemFont.new()
var icons = []
var players = []
var run_frames = []
var arms = []
var keepers=[]
var bell
var mobs = []
var moths=[]
var hare_frames=[]
var clock_time = 0.0
var sound_on = true
var shake_on = true
var guide=true
var trained=false
var buttons = []
var hover = Vector2(-1,-1)
var selected = -1
var best = 0
var title_index = 0
var checkpoint={}
var save_failed=false
var preview_slot = 3
var preview_choice = -1
var library_from = "help"
var library_first=-1
var best_win = false
var pending_day=0
var pending_ferry=true
var pending_glade=false
var rematch=false
var comparing=false
var route_focus=1
var copy_focus=-1
var elites=[]
var page=0
var invite={}
var code_text=""
var copied_until=0

func prepare_view():
	keepers=[Pixels.keeper(false),Pixels.keeper(true)]
	bell=Pixels.texture(Pixels.BELL,GOLD)
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	heavy.font_names=font.font_names
	heavy.font_weight=800
	brush.font_names=PackedStringArray(["STKaiti","KaiTi","SimSun"])
	brush.font_weight=800
	for i in 4:
		players.append(Pixels.texture(Pixels.PEOPLE[i],HUES[i]))
		run_frames.append(Pixels.strides(i,HUES[i]))
		arms.append(Pixels.weapons(i,HUES[i]))
	for rows in Pixels.MONSTERS: mobs.append(Pixels.texture(rows,RED))
	for rows in Pixels.MOTHS: moths.append(Pixels.texture(rows,GOLD))
	for rows in Pixels.HARE: hare_frames.append(Pixels.texture(rows,Color("db8038")))
	for i in 2: elites.append(Pixels.elite(i))
	for i in 2: queens.append(Pixels.queen(i==1))
	for rows in Book.GLYPHS: icons.append(Pixels.texture(rows,Color.WHITE))
	for rows in Pixels.SIGNS: emblems.append(Pixels.texture(rows,Color.WHITE))

func label(s,x,y,size=20,col=WHITE,bold=false,width=0):
	draw_string(heavy if bold else font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width if width>0 else -1,size,col)

func mid(s,x,y,size=20,col=WHITE,bold=false):
	label(s,x-495,y,size,col,bold,990)

func box(r,fill=PANEL,edge=BLUE):
	draw_rect(r,INK)
	draw_rect(r.grow(-2),edge)
	draw_rect(r.grow(-4),fill)
	for p in [r.position+Vector2(2,2),r.end-Vector2(7,7),Vector2(r.end.x-7,r.position.y+2),Vector2(r.position.x+2,r.end.y-7)]:
		draw_rect(Rect2(p,Vector2(5,5)),edge.lightened(0.38))

func sprite(tex,at,scale_factor,col=Color.WHITE,flip=false):
	var size=tex.get_size()*scale_factor
	draw_texture_rect(tex,Rect2((at-size*0.5).round(),size*Vector2(-1 if flip else 1,1)),false,col)

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func ornament(x,y,w):
	for side in [-1,1]:
		draw_line(Vector2(x+side*14,y),Vector2(x+side*w,y),BLUE,2)
		diamond(Vector2(x+side*(w+5),y),4,PALE)
	diamond(Vector2(x,y),7,RED)

func click_area(r,action,value=0):
	buttons.append([r,action,value])
	return r.has_point(hover)

func button(r,s,action,value=0,primary=false,icon=-1):
	var hot=click_area(r,action,value)
	var color=Color("c82b4b") if primary else PANEL
	var edge=Color("ff8c8e") if primary else BLUE
	if hot:
		color=color.lightened(0.12)
		edge=WHITE
	box(r,color,edge)
	var center=r.get_center()
	if icon>=0: sprite(emblems[icon],Vector2(r.position.x+41,center.y),3,WHITE if primary else PALE)
	mid(s,center.x+(9 if icon>=0 else 0),center.y+7,20,WHITE,true)
	if primary or hot:
		diamond(Vector2(r.end.x-20,center.y),4,WHITE)

func menu_back():
	draw_texture_rect(MOON,SCREEN,false)
	for i in 58:
		var t=clock_time*(0.35+i%4*0.13)+i*27.19
		var p=Vector2(fposmod(i*311+clock_time*(12+i%7),1280),710-fposmod(i*113+clock_time*(8+i%9)+9*sin(t),645))
		var c=Color(RED if i%3 else WHITE,0.43+sin(t)*0.36)
		draw_rect(Rect2(p,Vector2(2+i%3,2+i%3)),c)
	if mode!="title":
		draw_rect(SCREEN,Color("091025cf"))

func draw_title():
	var face=FontVariation.new()
	face.base_font=brush
	face.variation_embolden=0.85
	for i in 4:
		var at=Vector2(88+i*109,248+[0,7,-3,4][i])
		var s="月影猎手"[i]
		draw_string_outline(face,at+Vector2(2,6),s,0,-1,117,9,INK)
		draw_string(face,at,s,0,-1,117,WHITE if i<2 else Color("ff405e"))
	ornament(309,322,175)
	mid("M  O  O  N      H  U  N  T  E  R",309,304,17,WHITE,true)
	var saved=not checkpoint.is_empty()
	var start=1 if saved else 0
	if saved:
		var kind="继续试炼第 " if checkpoint.get("trial_day",0) else "继续第 "
		button(Rect2(163,345,292,57),kind+str(checkpoint.wave+1)+" 幕","restore",0,title_index==0,0)
		var place="本幕起点" if checkpoint.mode=="fight" else "波间整备"
		mid(MASKS[checkpoint.pair[0]]+" + "+MASKS[checkpoint.pair[1]]+"    /    "+place,309,427,16,GOLD)
	for i in 3:
		var r=Rect2(163,442+i*63 if saved else 371+i*76,292,54 if saved else 57)
		if i==2: draw_trial_button(title_index==start+2)
		button(r,["新 的 狩 猎" if saved else "开 始 狩 猎","猎 人 手 册","游 戏 设 置"][i],["pick","help","settings"][i],0,start+[0,1,6][i]==title_index,i)
	label("月影猎手    /    试玩版  "+str(ProjectSettings.get_setting("application/config/version")),36,690,15,PALE)
	if best>0: label("最佳猎杀   "+str(best)+("    ·    已通关" if best_win else ""),36,664,17,GOLD)
	for i in 2:
		var trophy=Rect2(868+i*182,662,172,46)
		var hot=click_area(trophy,"code" if i else "ledger") or title_index==start+3+i
		box(trophy,Color("293654") if hot else PANEL,WHITE if hot else BLUE)
		mid("好友同局   J" if i else "讨伐册  %d/12   B"%ledger.records.size(),954+i*182,692,17,GOLD,true)
	button(Rect2(635,662,220,46),"自由构筑    P","free_open",0,title_index==start+5)
	button(Rect2(1152,28,98,43),"退出","quit")

func mirror_available():
	return mode=="ledger" or (mode=="end" and win and not trial_day)

func draw_ledger():
	heading("讨 伐 册     %d / 12"%ledger.records.size(),"普通狩猎   /   每对面具分别挑战两位首领，保存最快通关牌序。方向键或点击选择。")
	button(Rect2(1032,31,214,46),"输入同局码   J","code")
	button(Rect2(167,31,213,46),"镜庭加战   H","mirror_arena")
	var r=ledger.records.get(page,{})
	var code=Ledger.encode(r)
	var p=Ledger.PAIRS[int(page/2)]
	var target="织夜女王" if page%2 else "守钟者"
	for j in 2:
		var x=380+168*j
		sprite(queens[0] if j else keepers[0],Vector2(x-54,201),1.7)
		mid("织夜女王" if j else "守钟者",x+15,207,19,PALE,true)
	for row in 6:
		var y=262+row*61
		for j in 2:
			var m=Ledger.PAIRS[row][j]
			sprite(players[m],Vector2(87+112*j,y),3)
			label(MASKS[m],114+112*j,y+7,19,HUES[m],true)
			var i=row*2+j
			var rect=Rect2(301+j*168,y-27,158,54)
			var hot=click_area(rect,"page",i)
			var done=ledger.records.has(i)
			var edge=GOLD if page==i else (WHITE if hot else BLUE)
			box(rect,Color("31304a") if page==i else PANEL,edge)
			if done:
				mid(Trial.time_text(ledger.records[i].time),rect.get_center().x,y+6,18,GOLD,true)
				if i in ledger.duo: diamond(Vector2(rect.position.x+15,y),5,MINT)
				if i in ledger.elite: diamond(Vector2(rect.end.x-15,y),5,RED)
			else: mid("待讨伐",rect.get_center().x,y+6,17,WHITE if page==i else PALE)
	box(Rect2(663,186,539,410),PANEL,BLUE)
	mid(MASKS[p[0]]+" × "+MASKS[p[1]]+"    /    "+target,932,236,25,WHITE,true)
	ornament(932,260,195)
	if r.is_empty():
		sprite(queens[0] if page%2 else keepers[0],Vector2(932,338),4)
		mid("使用这对面具，击败"+target,932,419,20,GOLD,true)
		mid("首胜后保留通关时间、牌序与觉醒位置",932,457,17,PALE)
	else:
		mid("首领战首发   "+MASKS[r.pair[0]]+"     /     剩余生命 %d     /     击杀 %d"%[r.hp,r.kills],932,302,18,PALE)
		for row in (2 if r.has("reserve") else 1):
			var m=r.pair[row]
			var cards=r.cards if row==0 else r.reserve
			var awakened=r.awake if row==0 else r.reserve_awake
			var y=345+row*56
			var form=r.get("forms",[0,0,0,0])[m]
			var spec=r.get("masteries",[0,0,0,0])[m]
			label(MASKS[m]+" · "+Armory.profiles[m][form].name,690,y,16,HUES[m],true)
			if spec: label(Armory.boosted(m,spec).title,690,y+19,14,GOLD)
			for j in cards.size():
				var c=cards[j]
				var x=860+j*87
				sprite(icons[c],Vector2(x-21,y),3,PIGMENT[c])
				label(CARDS[c]+("+" if j==awakened else ""),x,y+6,16,GOLD if j==awakened else WHITE,true)
		if not code.is_empty():
			button(Rect2(732,441,400,48),copy_caption(code),"copy_code")
		else: mid("早期记录    /    起手未知，重新开局",932,469,17,PALE)
	diamond(Vector2(705,527),6,MINT)
	diamond(Vector2(705,560),6,RED)
	label("双牌    两副面具各带两张牌击败首领",726,533,18,MINT if page in ledger.duo else PALE)
	label("斩将    同一局获得精英复制奖励并通关",726,566,18,RED if page in ledger.elite else PALE)
	mid(ledger.rank_name()+"      /      "+"八灯破晓"+("   已达成" if ledger.lanterns else "   未达成"),355,649,19,GOLD,true)
	mid("双牌  %d / 12      ·      斩将  %d / 12      ·      八灯需逐灯试炼满灯通关"%[ledger.duo.size(),ledger.elite.size()],355,687,16,PALE)
	button(Rect2(663,614,152,56),"首领练习 V","boss_practice")
	button(Rect2(825,614,152,56),"栈道短战 T","span_practice")
	button(Rect2(987,614,215,56),"再战原局  Enter" if code else "发起讨伐  Enter","replay",0,true)
	mid("练习与短战不计战绩。正式讨伐从第一幕开始。",932,699,16,PALE)

func copy_caption(code):
	return ("已复制   " if Time.get_ticks_msec()<copied_until else "同局码  C   ")+code

func draw_code():
	heading("好 友 同 局","输入朋友在普通狩猎结算页分享的同局码。只需相同版本，各自离线游玩。")
	box(Rect2(177,201,926,313),PANEL,GOLD)
	var info=Ledger.decode(code_text)
	var bad=code_text=="?" or (code_text.length()>=Ledger.MAX_LENGTH and info.is_empty())
	var slots=Ledger.MAX_LENGTH if info.is_empty() else code_text.length()
	for i in slots:
		var x=roundi(640-30.5*(slots-1)-14+61*i+14*mini(2,int(i/4)))
		box(Rect2(x-26,250,52,68),Color("162444"),RED if bad else (GOLD if i==code_text.length() else BLUE))
		if i<code_text.length(): mid(code_text[i],x,296,31,WHITE,true)
	if info.is_empty():
		mid("同局码有误，请重新输入" if bad else "直接键入，横线可省略。退格删除，Del 清空。",640,381,21,RED if bad else WHITE,true)
	else:
		var p=info.pair
		mid(MASKS[p[0]]+" → "+MASKS[p[1]]+"    /    "+("无牌开局" if info.variant==Book.BARE else BUILDS[p.min()*10+p.max()][info.variant][0])+"    /    "+("织夜女王" if info.queen else "守钟者"),640,381,23,GOLD,true)
	if info.is_empty(): mid("新码 14 位，旧版 9～13 位仍可使用。起手、分路、候选牌和首领会一同带入。",640,451,18,PALE)
	else:
		var first="萤火林" if info.glade else ("芦灯渡" if info.ferry else WAVE_NAMES[0])
		if info.ferry and info.lamp: first+="·吞灯蛾"
		if info.glade and info.wisp: first+="·草灵"
		var second=stage.title_for(1) if info.roads&1 else WAVE_NAMES[1]
		if info.reed: second="镜苇滩·镜影" if info.glint else "镜苇滩·苇弓手"
		if info.cave: second="回声石窟·晶甲" if info.brute else "回声石窟"
		if info.roads&1 and info.shell: second+="·冰蟹"
		var fourth=stage.title_for(2) if info.roads&2 else WAVE_NAMES[3]
		if info.wire: fourth="鸣雷栈道·甲卫" if info.coil else "鸣雷栈道"
		if info.roads&2 and info.valve: fourth+="·断火"
		var third=outpost.rules.name if info.roads&Outpost.FLAG else WAVE_NAMES[2]
		if info.star: third="落星荒原·沙潜兽" if info.burrow else "落星荒原"
		if info.roads&Outpost.FLAG and info.thief: third+="·弩贼"
		var last="钟声回响" if info.bells and (info.roads or info.cave or info.star or info.wire) and not info.queen else "整牌按 G 改道"
		mid(first+"   →   "+second+"   →   "+third+"   →   "+fourth+"      /      "+last,640,451,18,PALE)
	button(Rect2(256,560,332,58),"粘贴同局码   Ctrl + V","paste")
	if not info.is_empty(): button(Rect2(692,560,332,58),"选择面具   Enter","replay",0,true)
	else: button(Rect2(692,560,332,58),"讨伐册   Esc","ledger")

func lantern(p,scale_px):
	var palette={"a":Color("883b38"),"b":Trial.COLOR,"c":Color("fff8c4"),"d":Color("f47839"),"e":Color("46213a")}
	var rows=["....bbbbb....","...ba...ab...","...a..b..a...","..bbbbbbbbb..",".aaadddddaaa.","eeeeeeeeeeeee",".abddbbbddba.",".abdbbcbbdba.",".abdbcccbdba.",".abdbcccbdba.",".abdbbcbbdba.",".abddbbbddba.","..aaaaaaaaa..","..bbbbbbbbb..",".....ada.....","......b......",".....ddd.....",".....d.d....."]
	draw_circle(p,scale_px*11,Color(Trial.COLOR,0.09+sin(clock_time*5)*0.025))
	for y in rows.size():
		for x in rows[y].length():
			var key=rows[y][x]
			if key!=".": draw_rect(Rect2((p+Vector2(x-6.5,y-9)*scale_px).round(),Vector2.ONE*scale_px),palette[key])

func draw_trial_button(active):
	var r=Rect2(868,548,354,104)
	var hot=click_area(r,"daily") or active
	box(r,Color("402837") if hot else Color("18182e"),WHITE if hot else GOLD)
	lantern(Vector2(921,598+sin(clock_time*3)*3),4)
	label("逐 灯 试 炼",971,592,25,GOLD,true)
	box(Rect2(1159,569,39,34),PANEL,BLUE)
	mid("D",1178,593,18,WHITE,true)
	var line="每日同局    ·    收集八盏灯"
	if daily_best.get("day")==Trial.today() and daily_best.get("pool")==CARDS.size() and daily_best.get("weighted",false):
		line="今日最佳    %d / 8    %s"%[daily_best.lit,"破晓" if daily_best.win else "第 %d 幕"%(daily_best.wave+1)]
	label(line,971,626,17,WHITE)

func draw_daily():
	heading("逐 灯 试 炼",Trial.date_text(pending_day)+"      /      同一天的灯位、怪潮编排和候选牌固定，可反复挑战。")
	box(Rect2(204,178,872,218),PANEL,GOLD)
	lantern(Vector2(316,282+sin(clock_time*3)*4),8)
	label("前四幕各有两盏金灯，每盏最多停留 9 秒。",436,220,22,WHITE,true)
	label("圈内累计 0.8 秒，或施法立即点亮。",436,258,20,GOLD,true)
	label("点灯释放霜环，冻结附近敌人并消去敌弹。",436,291,18,PALE)
	sprite(moths[int(clock_time*7)%2],Vector2(407,318),2)
	label("第二幕起窃灯蛾会抢灯。击杀、冻结或用假身引开它。",436,325,18,Color("ff9c90"))
	label("守钟者增加 800 生命。每次施法烧一盏灯，追加 100 伤害。",436,361,18,PALE)
	if daily_best.get("day")==pending_day and daily_best.get("pool")==CARDS.size() and daily_best.get("weighted",false):
		result_row(daily_best,408,"今日最佳",GOLD)
	else:
		box(Rect2(204,408,872,128),PANEL,BLUE)
		mid("今日还没有挑战记录",640,461,23,WHITE,true)
		mid("先比通关，再比灯数。同灯数下，通关越快越好，未通关则比存活时间。",640,501,17,PALE)
	button(Rect2(460,577,360,62),"选择面具      Enter","trial_pick",0,true)
	mid("仅记录本机成绩    /    与普通狩猎共用一个续玩位置",640,682,16,PALE)

func draw_site():
	var p=trial.sites[trial.index]
	var remaining=Trial.STARTS[trial.index]+Trial.WINDOW-elapsed
	var inside=trial.contains_hero(self)
	var col=MINT if inside else (RED if remaining<2 else Trial.COLOR)
	draw_circle(p,Trial.RADIUS,Color(col,0.12+0.03*sin(elapsed*6)))
	draw_arc(p,Trial.RADIUS,0,TAU,48,INK,6)
	draw_arc(p,Trial.RADIUS,-PI/2,TAU*remaining/Trial.WINDOW-PI/2,48,col,4)
	for side in [Vector2.LEFT,Vector2.RIGHT]:
		diamond(p+side*Trial.RADIUS,6,WHITE)
	lantern(p+Vector2(0,-12+sin(elapsed*4)*3),3)
	draw_rect(Rect2(p+Vector2(-51,28),Vector2(102,32)),Color("090e20ec"))
	mid("E 点亮" if inside and card_cd<=0 else ("剩 %.1f 秒"%(ceilf(remaining*10)/10)),p.x,p.y+48,16,col,true)
	draw_rect(Rect2(p+Vector2(-46,52),Vector2(92,4)),BLUE)
	if trial.progress>0: draw_rect(Rect2(p+Vector2(-46,52),Vector2(92*trial.progress/Trial.HOLD,4)),MINT)

func result_row(r,y,caption,col):
	box(Rect2(204,y,872,128),PANEL,col)
	label(caption,231,y+40,19,PALE if col==BLUE else col,true)
	label("通关" if r.win else "第 %d 幕"%(r.wave+1),231,y+89,24,WHITE,true)
	for i in 2:
		var m=r.pair[i]
		sprite(players[m],Vector2(362+i*137,y+35),3)
		var form=r.get("forms",[0,0,0,0])[m]
		label(MASKS[m]+(" · "+Armory.profiles[m][form].name if form else ""),388+i*143,y+43,16,HUES[m],true)
	for row in (2 if r.has("reserve") else 1):
		var cards=r.cards if row==0 else r.reserve
		var awakened=r.awake if row==0 else r.reserve_awake
		var line=PackedStringArray()
		for i in cards.size(): line.append(CARDS[cards[i]]+("+" if i==awakened else ""))
		label(MASKS[r.pair[row]]+"    "+" → ".join(line),353,y+78+row*25,17,HUES[r.pair[row]],true)
	if r.day: label("%d / 8 灯"%r.lit,654,y+43,19,GOLD,true)
	elif r.wave==4: label("织夜女王" if r.get("queen",false) else "守钟者",654,y+43,17,PALE,true)
	label(Trial.time_text(r.time),851,y+47,27,WHITE,true)
	if r.get("route",0):
		var tag=["","祭司","猎手"][r.route]+(" ✓" if r.get("bonus",false) else "")
		label(tag,778,y+43,15,MINT if r.get("bonus",false) else PALE,true)
	label("生命 %d     击杀 %d"%[r.hp,r.kills],851,y+92,19,PALE)

func draw_compare():
	result_row(last_result,155,"本局",GOLD)
	result_row(prior_result,297,"此前最佳" if prior_best else "上局",BLUE)
	var delta=last_result.time-prior_result.time
	var timing=("用时" if win else "生存")+" %+.2f 秒"%(delta/100.0)
	if win!=prior_result.win: timing="本局通关" if win else "上局通关"
	var line=timing+"     /     生命 %+d     /     击杀 %+d"%[hp-prior_result.hp,kills-prior_result.kills]
	if trial_day: line="灯火 %+d     /     "%(lit-prior_result.lit)+line
	mid(line,640,468,19,WHITE,true)

func draw_replace():
	box(Rect2(275,191,730,339),PANEL,BLUE)
	mid("开始新的狩猎？",640,260,34,WHITE,true)
	mid("将替换第 "+str(checkpoint.wave+1)+" 幕的本地进度，原有记录无法继续。",640,325,20,PALE)
	mid("最高击杀与设置会保留。",640,362,17,PALE)
	button(Rect2(337,414,294,60),"保留进度  N","title",0,true)
	button(Rect2(651,414,294,60),"开始新局  Y","replace")

func heading(s,hint):
	mid(s,640,83,40,WHITE,true)
	ornament(640,109,165)
	mid(hint,640,151,19,PALE)
	button(Rect2(33,31,112,46),"返回","title")

func variant_count():
	return 2 if rematch and pool_size==Book.LEGACY else 4

func draw_picker():
	var title="逐灯试炼   /   "+Trial.date_text(pending_day) if pending_day else ("同局再战" if rematch else "选择面具")
	if not invite.is_empty(): title=("同局再战" if invite.has("seed") else "讨伐")+"    /    "+("织夜女王" if invite.queen else "守钟者")
	var hint="点击或按 1 – 4 选择两副面具，再按一次取消。Q 换面，E 打出当前面具的牌。"
	if WOLF in pair and pair.size()==2:
		hint="冻住着火的敌人能群冻，点燃冰封的敌人会射出飞焰。选「贴脸狙击」按 V 练两种顺序。" if CROW in pair else "用烬狼铺火，隔着火墙射击。霰弹命中会点燃目标和附近两名敌人。"
	if STAG in pair and pair.size()==2:
		var partner=pair[0] if pair[1]==STAG else pair[1]
		hint="冲过金顶雷柱可沿冲刺方向放电。鸣鹿能跳电，换"+MASKS[partner]+"再冲可"+["冻结一排敌人","弹反沿线敌弹","点燃沿线敌人"][partner]+"。"
		if partner==WOLF: hint="雷杖接力线穿过火墙或着火的敌人时，雷击也会点火。选「雷火阵地」按 V 练习。"
		elif partner==CROW: hint="雷杖接力线穿过带霜的敌人时，雷击能传霜。按住左键瞄准雷柱，移动改变连线。"
	if CROW in pair and FOX in pair and SHADE in starter():
		hint="留身后，朝怪群走出蓝圈或冲刺。两副面具从两端夹击，霜鸦先冰冻，赤狐再碎冰。"
	if pair.size()==2 and starter().slice(1)==[THROW,FUSE]:
		hint="先远投留下金环，再用引信锁住另一头的敌人。连线点火，引信爆炸时沿线炸回金环。"
	if pair.size()==2 and starter().slice(1)==[PURSUIT,SILK]:
		hint="逐影后冲刺留下青点，走远再用牵丝定第二点。横向移动围住敌人，下次出牌收网。"
	var bare=variant_index==Book.BARE
	if bare: hint="Q 交换主副面具，E 或右键放基础技。第一幕后选牌，改变 E 的用法。"
	var first_road="萤火林" if pending_glade else ("芦灯渡" if pending_ferry else "夜林")
	if pending_glade and not pending_day:
		hint="把萤草留在你和影豹之间，诱它扑入草丛。烬狼火墙或余火能点燃萤草。"
		if invite.get("wisp",wisp_enabled if rematch else true):
			hint="引影豹扑进萤草，再追猎窃光草灵。击落它或用聚风夺回萤光，触发面具反击。"
	heading(title,hint)
	if not pending_day:
		button(Rect2(165,31,229,46),"首幕  "+first_road+"    G 切换","first_road")
	if pair.size()==2:
		pair_ui.picker_combo(self)
	else:
		mid("首发决定普攻被动，后备每 %d 轮命中自动援助。"%int(bond.rules.interval),640,180,17,MINT,true)
	button(Rect2(1080,31,167,46),"卡牌图鉴  C","library")
	for i in 4:
		var r=Rect2(78+i*285,198,268,333)
		var hot=click_area(r,"mask",i)
		var active=pair.has(i)
		var col=HUES[i]
		box(r,Color("192749") if hot or active else PANEL,col if active or hot else BLUE)
		label(str(i+1),r.position.x+18,230,18,col if active else PALE,true)
		var x=r.get_center().x
		if active:
			draw_rect(Rect2(x-44,198,88,30),col)
			mid("首 发" if pair[0]==i else "后 备",x,220,16,INK,true)
		draw_circle(Vector2(x,285),53,Color(col,0.08))
		draw_arc(Vector2(x,285),53,0,TAU,52,Color(col,0.44),2)
		sprite(players[i],Vector2(x,283+sin(clock_time*3+i)*3),5)
		mid(MASKS[i]+"  ·  "+Armory.profiles[i][0].name,x,370,22,col,true)
		mid(PASSIVES[i],x,395,16,PALE)
		pair_ui.picker_role(self,i,x)
		var gift=MaskPass.rules.effects[i]
		var detail="E  "+Book.technique(i,-1).name+" · "+Book.techniques.base_tips[i] if bare else "普攻借出"+gift.name+"  ·  "+gift.tip
		mid(detail,x,508,15,col,true)
	if pair.size()==2:
		var opening=starter()
		if bare:
			mid("无牌开局     /     "+MASKS[pair[0]]+" · "+Book.technique(pair[0],-1).name+"      +      "+MASKS[pair[1]]+" · "+Book.technique(pair[1],-1).name,640,573,22,GOLD,true)
			mid("无需装牌也能触发援助与共鸣    /    首张牌可单独循环    /    Tab 切换带牌开局",640,693,17,PALE)
		else:
			var text=opening[0]
			for i in 2:
				var m=pair[0]
				var c=opening[i+1]
				text+=("     →     " if i else "      /      ")+MASKS[m]+" · "+CARDS[c]+" · "+Book.action_name(m,c)
			mid("%d / %d    "%[variant_index+1,variant_count()]+text,640,573,21,GOLD,true)
			var a=opening[1]
			var b=opening[2]
			mid("首次 E   "+CARDS[a]+" · "+TIPS[a]+"      →      再按 E   "+CARDS[b]+" · "+TIPS[b]+"  +  "+link_info(a,b).hint,640,693,16,PALE)
		button(Rect2(107,606,218,51),"换起手牌  Tab","variant")
		button(Rect2(347,606,205,51),"交换顺序  Q","reverse")
		button(Rect2(574,606,239,51),"试用面具  V" if bare else "练习连招  V","practice")
		button(Rect2(835,601,338,61),"进入试炼      Enter" if pending_day else "进入"+first_road+"      Enter","go",0,true)
	else:
		var first=MASKS[pair[0]] if pair.size()==1 else "待选"
		mid("首发    "+first+"        /        后备    待选",640,579,22,WHITE,true)
		mid("再选一副后备面具，即可查看起手牌" if pair.size()==1 else "先选择首发面具，再选择后备面具",640,637,20,GOLD)

func draw_help():
	heading("猎人手册","守住四波怪潮，每波 30 秒。普通狩猎最后整牌时，按 G 选择守钟者或织夜女王。")
	box(Rect2(183,186,914,408))
	var rows=[["W A S D","移动，敌人靠近时自动攻击。按住鼠标左键接管瞄准，松开恢复自动。"],["空 格","冲刺短暂无敌，可穿过弹幕和红线。普攻命中 %d 轮后，后备援助，下次冲刺触发共鸣。"%int(bond.rules.interval)],["E / 右键","无牌时放基础技，装牌后按牌面行动。普攻还可借搭档的招式。"],["Q 换面","切换武器和牌组，保留两边进度。两副面具共用施法冷却，可跨面具连招。"],["整   牌","按 E 换编辑对象。点击两张牌换位置，右键装卸。同一张牌可供两边使用。"],["Esc","暂停查看牌组、主手被动与共鸣。F11 切换全屏，M 开关音效。"]]
	for i in rows.size():
		label(rows[i][0],222,242+i*60,19,GOLD,true)
		label(rows[i][1],363,242+i*60,17,WHITE)
	mid("选牌按 V 试招，T 拆出单牌，Tab 对比无牌。环式和贯式决定强化普攻与连招的形状。",640,620,17,GOLD)
	button(Rect2(355,641,270,55),"卡牌图鉴  C","library")
	button(Rect2(655,641,270,55),"挑选面具  Enter","pick",0,true)

func library_status(card):
	if library_from=="pick":
		return "起手牌" if pair.size()==2 and starter().slice(1).has(card) else ""
	if library_from not in ["pause","reward","deck","awaken"]: return ""
	var active=0
	for id in deck:
		if collection[id]==card: active+=1
	var spare=collection.count(card)-active
	var upgraded=awake>=0 and collection[awake]==card
	var tags=PackedStringArray()
	if active: tags.append("出战 "+str(active)+(" +" if upgraded and deck.has(awake) else ""))
	if spare: tags.append("备用 "+str(spare)+(" +" if upgraded and not deck.has(awake) else ""))
	return "  ".join(tags)

func draw_library():
	mid("循环牌图鉴",640,71,36,WHITE,true)
	button(Rect2(33,31,168,46),"返回  Esc","library")
	button(Rect2(944,31,302,46),"单独试"+CARDS[library_first]+"    V" if library_first>=0 else "试远投与回响   V","demo")
	var tips="点一张牌后按 V 试单牌，或再点第二张试连招。无需先获得卡牌。"
	if library_first>=0: tips="已选「"+CARDS[library_first]+"」    /    按 V 单练，再点另一张试连招，点原牌取消"
	mid(tips,640,115,18,GOLD if library_first>=0 else PALE)
	if library_first<0:
		mid("聚风、远投、回响会直接出招。其余牌看动作提示，环式与贯式影响补招和锻造首击。",640,141,16,PALE)
	label("卡牌",177,175,18,GOLD,true)
	label("这次出牌",328,175,18,GOLD,true)
	label("下次出牌额外触发",589,175,17,MINT,true)
	label("觉醒后   ·   每局限一张",759,175,18,GOLD,true)
	for i in CARDS.size():
		var y=188+i*48
		var row=Rect2(89,y,1102,46)
		var hot=click_area(row,"sample",i)
		draw_rect(row,Color("29365a") if hot or library_first==i else (Color("152644dd") if i%2==0 else Color("0a132bdd")))
		if library_first==i: draw_rect(row,GOLD,false,2)
		if hot and library_first>=0 and i!=library_first:
			mid(CARDS[library_first]+" → "+CARDS[i]+"   "+link_info(library_first,i).hint+"      /      "+CARDS[i]+" → "+CARDS[library_first]+"   "+link_info(i,library_first).hint,640,141,16,MINT,true)
		sprite(icons[i],Vector2(133,y+23),3,PIGMENT[i])
		var status=library_status(i)
		label(Book.techniques.styles[i]+" · "+CARDS[i],166,y+(20 if status else 30),17,PIGMENT[i],true)
		if library_from=="reward" and choices.has(i):
			draw_rect(Rect2(253,y+6,53,24),Color("483625"))
			mid("候选",280,y+24,15,GOLD,true)
		if status:
			draw_rect(Rect2(89,y,4,46),PIGMENT[i])
			label(status,177,y+40,14,GOLD if "+" in status else PALE,true)
		label(TIPS[i],328,y+30,15,WHITE)
		if i==THROW:
			label(Book.link(i).hint,589,y+19,15,MINT)
			label("接引信回爆，回响夹攻",589,y+39,14,GOLD)
		elif i==ECHO:
			label(Book.link(i).hint,589,y+19,15,MINT)
			label("接远投拖回小怪",589,y+39,15,GOLD)
		elif i==BAIT:
			label("原地补招，留弹反击",589,y+19,15,MINT)
			label("环式散射，贯式穿射",589,y+39,15,GOLD)
		elif i==PURSUIT:
			label(Book.link(i).hint,589,y+19,15,MINT)
			label("冲刺接牵丝可结网",589,y+39,15,GOLD)
		elif i in [FIRE,ICE]:
			label(Book.link(i).hint,589,y+19,15,MINT)
			label("点燃冰敌射飞焰" if i==FIRE else "冻住火敌触发群冻",589,y+39,15,GOLD)
		else: label(Book.link(i).hint,589,y+30,16,MINT)
		label(UP[i],759,y+30,17,PALE)
	draw_line(Vector2(737,188),Vector2(737,666),BLUE,2)
	mid("两张同名牌升至Ⅱ级，效果按牌分别强化。+ 只标记已觉醒的那一张。",640,694,16,PALE)

func draw_settings():
	heading("游戏设置","设置将保存在本机")
	for i in 5:
		var state=[sound_on,shake_on,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN,subtle,guide and not trained][i]
		var text="开启" if state else "关闭"
		if i==4 and trained: text="已学会"
		button(Rect2(435,181+i*70,410,56),str(i+1)+"    "+["战斗音效","屏幕震动","全屏显示","精简特效","施法引导"][i]+"                  "+text,["sound","shake","fullscreen","subtle","guide"][i])
	mid("精简特效减少粒子、残影与闪屏，保留危险预警。",640,561,17,PALE)
	mid("普通狩猎中施法两次后，引导自动结束。按 5 可重新开启。",640,590,17,PALE)
	button(Rect2(510,620,260,58),"完成  Enter","title",0,true)

func wave_info():
	return "第 "+str(wave+1)+" 幕   /   "+wave_name()

func wave_name():
	if wave==0 and glade_selected and not trial_day: return "萤火林"
	if wave==0 and ferry_enabled and not trial_day: return "芦灯渡"
	if road_id()==WIRE: return "鸣雷栈道"
	if road_id()==STAR: return "落星荒原"
	if road_id()==REED: return "镜苇滩"
	if road_id()==CAVE: return "回声石窟"
	if road_id()==Outpost.FLAG: return outpost.rules.name
	if road_id(): return stage.title_for(road_id())
	return "织夜女王" if queen and wave==4 else WAVE_NAMES[wave]

func card_name(id):
	return CARDS[collection[id]]+("Ⅱ" if ranked(collection[id]) else "")+(" +" if id==awake else "")

func draft_slot():
	return mini(preview_slot,deck.size())

func order_with_card(id):
	var order=deck.duplicate()
	if order.size()==4: order[preview_slot]=id
	else: order.insert(draft_slot(),id)
	return order

func preview_chain(candidate=-1):
	# The placeholder distinguishes a new copy from an awakened card of the same type.
	var order=order_with_card(-1) if candidate>=0 else deck
	var turns=order.size()
	var result=[]
	for i in turns:
		var id=order[i%order.size()]
		var c=candidate if id<0 else collection[id]
		result.append([current(),c,id])
	return result

func draft_summary(candidate):
	if candidate<0 and deck.is_empty(): return "当前 E · "+Book.technique(current(),-1).name+"    /    悬停对比装牌效果，按 V 试招"
	if candidate<0: return "奖励牌和Ⅱ级牌出战时，每格攻击 +%d%%，打出后借招 %d 次"%[roundi(MaskPass.rules.slot_power*100),MaskPass.rules.enhanced]
	var bag=collection.duplicate()
	bag.append(candidate)
	var next_power=build_power(wave,order_with_card(collection.size()),bag)
	var gain="攻击 %d%% → %d%%    /    "%[roundi(power*100),roundi(next_power*100)]
	var source=pair[1-hand]
	var gift=MaskPass.rules.effects[source]
	var bonus="每次打出借"+MASKS[source]+gift.name+" × %d"%MaskPass.rules.enhanced
	if deck.is_empty(): return gain+bonus+"    /    "+gift.tip
	if deck.size()==4:
		var old=deck[preview_slot]
		var reserve="觉醒随旧牌保留在备用栏" if old==awake else "旧牌转入备用栏"
		return gain+card_name(old)+" → "+CARDS[candidate]+"    /    "+reserve+"    /    "+bonus
	return gain+bonus+"    /    出牌冷却 "+str(cooldown())+" → "+str(cooldown_for(deck.size()+1))+" 秒"

func draft_uses(turns,candidate):
	var by_mask=[0,0,0,0]
	for turn in turns:
		if turn[1]==candidate: by_mask[turn[0]]+=1
	var parts=PackedStringArray()
	for m in [pair[1],pair[0]]:
		if by_mask[m]>0: parts.append(MASKS[m]+" "+str(by_mask[m])+" 次")
	return CARDS[candidate]+"    /    每 "+str(turns.size())+" 次出牌中    "+"，".join(parts)

func draw_chain(y,candidate=-1,focus=-1):
	var turns=preview_chain(candidate)
	if turns.is_empty():
		mid(MASKS[current()]+" · 基础技 "+Book.technique(current(),-1).name+"    /    "+Book.techniques.base_tips[current()],640,y,19,HUES[current()],true)
		mid("空牌组也能使用 E    /    装入一张牌即可循环使用",640,y+31,16,PALE)
		return
	if candidate>=0 and turns.size()==1:
		mid("装入后每次 E    "+Book.action_name(current(),candidate)+"    /    "+CARDS[candidate]+" · "+card_tip(candidate),640,y-33,17,MINT,true)
	elif candidate>=0:
		var at=draft_slot()
		var before=turns[at-1][1]
		var following=turns[(at+1)%turns.size()][1]
		mid("按预览装入    "+CARDS[before]+" → "+CARDS[candidate]+"  "+link_info(before,candidate).hint+"      /      "+CARDS[candidate]+" → "+CARDS[following]+"  "+link_info(candidate,following).hint,640,y-33,17,MINT,true)
	else:
		var reserve=PackedStringArray()
		for id in other_deck: reserve.append(card_name(id))
		if reserve.is_empty(): reserve.append("无牌 · "+Book.technique(pair[1-hand],-1).name)
		mid("正在编辑 "+MASKS[current()]+"    /    首发 "+MASKS[pair[0]]+"    /    "+MASKS[pair[1-hand]]+" 的牌序   "+" → ".join(reserve),640,y-33,16,PALE,true)
	for i in turns.size():
		var x=640+(i-(turns.size()-1)*0.5)*190
		var m=turns[i][0]
		var c=turns[i][1]
		var id=turns[i][2]
		var highlighted=id<0 or id==focus
		var r=Rect2(x-86,y-23,172,46)
		draw_rect(r,Color("392c36") if highlighted else PANEL)
		draw_rect(Rect2(x-86,y-22,4,44),HUES[m])
		if highlighted: draw_rect(r,GOLD,false,2)
		var opener=opener_name(m,c)
		if not opener.is_empty():
			draw_rect(Rect2(x-86,y-23,172,3),GOLD)
			mid("★ "+opener,x+18,y+17,14,GOLD,true)
		sprite(players[m],Vector2(x-60,y),2)
		var name_text=CARDS[c] if id<0 else card_name(id)
		var baseline=y+6 if opener.is_empty() else y-2
		label(MASKS[m],x-37,baseline,17,HUES[m],true)
		label(name_text,x+6,baseline,17,GOLD if highlighted else WHITE,true)
		var tag=chain_hint(turns,i)
		if tag!="":
			mid(tag,x,y+39,14,PIGMENT[SILK] if tag.contains("线") else MINT,true)
		if i<turns.size()-1:
			var p=Vector2(x+95,y)
			draw_polyline(PackedVector2Array([p+Vector2(-3,-5),p+Vector2(2,0),p+Vector2(-3,5)]),PALE,2)

func chain_hint(turns,i):
	var prev=turns[i-1][1]
	var tag=link_info(prev,turns[i][1]).label
	if prev==SILK: tag="收线"+tag
	if turns.size()==1: return "再次施放 +"+tag
	if i==0: return "循环后 +"+tag
	return CARD_BEATS[turns[i][1]]+" +"+tag

func choice_rect(i):
	return Rect2(100+i*365,138,348,238)

func focused_choice():
	if preview_choice>=0: return preview_choice
	for i in choices.size():
		if choice_rect(i).has_point(hover): return i
	return -1

func road_tip(id):
	if id==WIRE: return "金线预警，变红后冲刺穿索反击，或绕过端点"
	if id==STAR: return "引金圈罩住星占者，变红后撤离反砸它"
	if id==REED and glint_enabled: return "冲刺穿镜，等镜影亮起再用普攻夹击"
	if id==REED: return "冲刺穿过水镜反射来箭，或等红线锁定再侧移"
	if id==CAVE: return "让石柱挡在你与鸣钟蝠之间，反射声波震晕它"
	if id==Outpost.FLAG and thief_enabled and not hunt.route: return "进金圈夺弩，碰到或击倒盗弩贼追回第二箭"
	if id==Outpost.FLAG: return "人或假身进金圈夺弩，离开红线躲盾冲"
	if id==2 and valve_enabled: return "横移躲火，击倒或冻住连炉芯兽可关掉一道炉排"
	if id==1 and shell_enabled: return "上下换道或进青框避潮，赤狐、烬狼能碎壳"
	if id==1: return "上下换道躲钩避扑，把怪留在潮水里冻住"
	return "避开亮起的炉排，绕过鼓风匠扇面，抢杀蓄爆的炉芯兽炸敌"

func bell_order():
	var names=PackedStringArray()
	for flag in bell_itinerary(): names.append(BELL_NAMES[flag])
	return " → ".join(names)

func scout_report():
	if wave==0 and glade_selected and not trial_day: return "引影豹扑入萤草，趁它失足追击"
	if wave==0 and ferry_enabled and not trial_day: return "引漂灯穿过怪群，迎灯冲刺夺灯反击"
	if wave==4 and not bell_itinerary().is_empty(): return "守钟者每第三招   "+bell_order()+"    /    整牌按 G 换首领"
	if road_id(): return road_tip(road_id())+"    /    整牌按 G 换路"
	if wave==4 and not trial_day: return "稍后整牌时按 G 可切换首领"
	if wave==4: return "少量随从，首领半血后弹幕加密"
	var names=PackedStringArray()
	for pattern in raid_order(): names.append(RAID_LABELS[pattern])
	return "  →  ".join(names)

func review_turn():
	var count=deck.size()
	for state in [ATTEMPTED,UNPLAYED]:
		for i in count:
			if link_results[hand*4+i]==state: return i
	return 0

func review_line(turn):
	var turns=preview_chain()
	var a=turns[turn]
	var b=turns[(turn+1)%turns.size()]
	var kind=drill_kind(a[1],b[1])
	var result=["未连用","未命中","已命中"][link_results[hand*4+turn]] if reviewed_wave else "可练习"
	return MASKS[a[0]]+"·"+CARDS[a[1]]+" → "+MASKS[b[0]]+"·"+CARDS[b[1]]+"    "+Book.links[kind].label+result

func draw_reward():
	if trial_day: label("灯火  %d / 8"%lit,100,94,18,GOLD,true)
	if wave==3 and hunt.route:
		var bounty=CARDS[collection[hunt.source]]+"  已复制至备用" if hunt.copy_id>=0 else "精英逃脱  ·  未获得复制牌"
		mid(bounty+"    /    继续选牌",640,39,26,MINT if hunt.copy_id>=0 else GOLD,true)
	else: mid("为"+MASKS[current()]+"挑选一张新牌",640,39,30,WHITE,true)
	label("生命 "+str(hp)+"/8  (+"+str(healed)+")",100,58,18,MINT,true)
	label("攻击力 "+str(roundi(power*100))+"%",1045,58,18,GOLD,true)
	mid("下一战   "+wave_name()+"    /    "+scout_report(),640,71,18,GOLD)
	if deck.is_empty():
		mid("当前基础技  "+Book.technique(current(),-1).name+"   →   装牌后 E 改用卡牌动作，普攻可借"+MASKS[pair[1-hand]]+MaskPass.rules.effects[pair[1-hand]].name,640,109,18,MINT,true)
	else:
		var recap=review_turn()
		var tint=MINT if link_results[hand*4+recap]==LANDED else GOLD
		var r_review=Rect2(260,82,760,41)
		var hover_review=click_area(r_review,"review",recap)
		box(r_review,Color("22305a") if hover_review else PANEL,WHITE if hover_review else BLUE)
		var total=deck.size()
		var score="上幕命中 %d/%d"%[link_results.slice(hand*4,hand*4+total).count(LANDED),total] if reviewed_wave else "连招练习"
		label(score,281,109,17,PALE,true)
		mid(review_line(recap),649,109,18,tint,true)
		label("复练   R",905,109,18,WHITE,true)
	var focus=focused_choice()
	var candidate=choices[focus] if focus>=0 else -1
	for i in 3:
		var c=choices[i]
		var r=choice_rect(i)
		if deck.size()<4: click_area(Rect2(r.end.x-95,r.position.y+10,84,34),"take",i)
		click_area(r,"pick_reward",i)
		var hot=focus==i
		box(r,Color("22305a") if hot else PANEL,PIGMENT[c] if hot else BLUE)
		var x=r.get_center().x
		var style=Book.techniques.styles[c]
		label(style+"式",x-151,171,17,PIGMENT[c],true)
		if deck.size()<4:
			var reserve=Rect2(r.end.x-95,r.position.y+10,84,34)
			box(reserve,BLUE if reserve.has_point(hover) else PANEL,BLUE)
			mid("存备用",reserve.get_center().x,171,15,WHITE)
		sprite(icons[c],Vector2(x,184),4,PIGMENT[c])
		label("借招 × %d"%MaskPass.rules.enhanced,x-151,198,15,MINT,true)
		mid(CARDS[c],x,236,26,PIGMENT[c],true)
		mid("这次   "+card_tip(c),x,265,16,WHITE)
		var move=Book.action_name(current(),c)
		var detail=MASKS[current()]+" · "+move
		if deck.is_empty():
			var base=Book.technique(current(),-1).name
			detail=(base if move==base else base+" → "+move)+"  +  "+CARDS[c]
		mid(detail,x,294,16,MINT,true)
		var copies=collection.count(c)
		var active_count=0
		for id in deck:
			if collection[id]==c: active_count+=1
		var hint="出战 "+str(active_count)+"    备用 "+str(copies-active_count) if copies else "尚未拥有"
		if copies==1: mid("升至Ⅱ级   ·   " + Book.rank_tip(c),x,321,16,GOLD,true)
		elif copies>1: mid("已达Ⅱ级   ·   可另排一格",x,321,15,GOLD)
		elif brute_enabled and road_id()==CAVE and c==SHADE: mid("石窟   ·   留身夹击晶甲兽的背面",x,321,16,GOLD,true)
		elif burrow_enabled and road_id()==STAR and c in [WIND,BAIT]:
			mid("荒原   ·   "+("把沙脊卷进落星红圈" if c==WIND else "假身把沙潜兽和落星引到一处"),x,321,16,GOLD,true)
		elif road_id()==STAR and c in [WIND,BAIT]:
			mid("荒原   ·   "+("红圈锁定后聚怪入圈" if c==WIND else "留假身引星，提前撤离"),x,321,16,GOLD,true)
		elif road_id()==REED and glint_enabled and c in [SHADE,FIRE]:
			mid("镜滩   ·   "+("留身固定镜影位置" if c==SHADE else "镜影穿过火路可点燃敌人"),x,321,16,GOLD,true)
		elif road_id()==REED and c==BAIT: mid("镜滩   ·   留假身引开折射箭",x,321,16,GOLD,true)
		elif road_id()==REED and c==PURSUIT: mid("镜滩   ·   穿镜夺箭，落地追击",x,321,16,GOLD,true)
		elif road_id()==CAVE and c==BAIT: mid("石窟   ·   留假身引导声波撞柱",x,321,16,GOLD,true)
		elif coil_enabled and road_id()==WIRE and c in [WIND,FIRE]:
			mid("栈道   ·   "+("把重弹卷到风眼引爆" if c==WIND else "火路可以截爆重弹"),x,321,16,GOLD,true)
		elif road_id()==WIRE and c==SILK: mid("栈道   ·   牵丝横跨电索可接地反击",x,321,16,GOLD,true)
		elif road_id()==WIRE and c==BAIT and STAG in pair: mid("栈道   ·   鸣鹿假身也能接力导电",x,321,16,GOLD,true)
		elif valve_enabled and road_id()==2 and c in [FUSE,ICE]:
			mid("工坊   ·   "+("标记连炉芯兽即断火" if c==FUSE else "冻结连炉芯兽可断火群冻"),x,321,16,GOLD,true)
		elif thief_enabled and road_id()==Outpost.FLAG and c in [THROW,SILK,ECHO]:
			var tip={THROW:"远投落点截获盗弩贼",SILK:"拉线封路，绊住弩贼夺箭",ECHO:"追击时施放，夺回后补射两箭"}
			mid("哨关   ·   "+tip[c],x,321,16,GOLD,true)
		elif shell_enabled and road_id()==1 and c==WIND: mid("栈桥   ·   移动冰壳，或打断冲撞",x,321,16,GOLD,true)
		elif shell_enabled and road_id()==1 and c==FIRE: mid("栈桥   ·   贴近炸壳点火，失去掩护",x,321,16,GOLD,true)
		elif shell_enabled and road_id()==1 and c==BAIT: mid("栈桥   ·   退潮前留假身引开冰蟹",x,321,16,GOLD,true)
		elif c==THROW and FUSE in collection: mid("放在引信前   ·   连线点火，沿线回爆",x,321,16,GOLD,true)
		elif c==FUSE and THROW in collection: mid("放在远投后   ·   连线点火，沿线回爆",x,321,16,GOLD,true)
		elif (c==ECHO and THROW in collection) or (c==THROW and ECHO in collection):
			mid("远投在前夹攻   ·   回响在前回收",x,321,16,GOLD,true)
		elif c==SILK and PURSUIT in collection: mid("放在逐影后   ·   冲刺留点，围怪收网",x,321,16,GOLD,true)
		elif c==PURSUIT and SILK in collection: mid("放在牵丝前   ·   冲刺留点，围怪收网",x,321,16,GOLD,true)
		elif c==BAIT: mid("留住吸来的弹   ·   环式散射，贯式穿射",x,321,16,GOLD,true)
		elif c==FIRE: mid("点燃冰封目标   ·   飞焰追击附近敌人",x,321,16,GOLD,true)
		elif c==ICE: mid("冻住着火目标   ·   冻结扩散到周围",x,321,16,GOLD,true)
		else: mid("下次出牌   "+Book.link(c).hint,x,321,16,GOLD,true)
		mid("按 "+str(i+1)+("  收入备用" if deck.size()==4 else "  装入")+"    /    "+hint,x,353,16,PALE)
	draw_rect(Rect2(56,393,1168,205),Color("081023db"))
	var full=deck.size()==4
	if deck.is_empty():
		mid("对比第一张牌     /     按 V 进入试招，Tab 切换装牌前后，按 E 施放",640,439,19,GOLD,true)
	else: draw_insert_slots(full)
	mid(draft_summary(candidate),640,485,18,GOLD if full and candidate>=0 and deck[preview_slot]==awake else WHITE,true)
	draw_chain(558,candidate)
	var instruction="左键或 Enter 存备用    /    右键或 Shift + Enter 按预览替换" if full else "左键或 Enter 直接装入    /    点击存备用或 Ctrl + 数字保留原牌序"
	mid("悬停或 ← → 预览    /    "+instruction,640,630,17,PALE)
	button(Rect2(789,649,215,50),"改配"+MASKS[pair[1-hand]]+"   E","edit_mask")
	button(Rect2(510,649,260,50),"跳过并整牌   0","skip")
	button(Rect2(80,649,225,50),"先试招   V","practice",0,true)
	button(Rect2(1024,649,176,50),"卡牌图鉴  C","library")

func draw_insert_slots(full):
	var width=185
	var count=mini(4,deck.size()+1)
	var start=640-count*width*0.5
	for i in count:
		var r=Rect2(start+i*width+4,412,width-8,40)
		var active=draft_slot()==i
		var hot=click_area(r,"preview_slot",i)
		draw_rect(r,Color("26365a") if hot else PANEL)
		if active: draw_rect(r,GOLD,false,2)
		if not full and active:
			mid("＋ 插入这里",r.get_center().x,439,17,GOLD,true)
			continue
		var id=deck[i-1 if not full and i>draft_slot() else i]
		var c=collection[id]
		sprite(icons[c],r.position+Vector2(28,20),2,PIGMENT[c])
		mid(card_name(id),r.get_center().x+11,439,17,PIGMENT[c],true)
	label("替换位置" if full else "插入位置",95,439,17,PALE,true)
	label("Tab 或点击换位",1051,439,16,PALE)

func reserve_cards():
	var spare=[]
	for i in collection.size():
		if not deck.has(i): spare.append(i)
	return spare

func elite_portrait(index,p,scale_px,tint=Color.WHITE):
	var swing=sin(clock_time*3.6)*scale_px
	sprite(elites[index],p,scale_px,tint)
	if index==0:
		var hand=p+Vector2(10*scale_px,-3*scale_px)
		draw_line(hand,hand+Vector2(scale_px*4,0),GOLD,scale_px)
		draw_line(hand+Vector2(scale_px*4,0),hand+Vector2(scale_px*4+swing,scale_px*5),GOLD,2)
		lantern(hand+Vector2(scale_px*4+swing,scale_px*6),maxi(1,int(scale_px*0.5)))
	else:
		for s in [-1,1]:
			var hand=p+Vector2(s*scale_px*8,scale_px*3+swing)
			var tip=hand+Vector2(s*scale_px*5,-scale_px*7)
			draw_line(hand,tip,INK,scale_px*2)
			draw_line(hand,tip,Hunt.ROSE,scale_px)
			draw_line(tip,tip+Vector2(-s*scale_px*4,scale_px*2),WHITE,scale_px)
			diamond(hand,scale_px*1.4,RED)

func draw_fork():
	button(Rect2(41,35,179,47),"返回整牌  Esc","back_deck")
	var title="月弩哨关  ·  精英" if road_id()==Outpost.FLAG else "林 间 岔 路"
	if road_id()==STAR: title="落星荒原  ·  精英替代星占者"
	mid(title,640,75,36,WHITE,true)
	mid("第三幕   /   30 秒内击杀精英立即回 1 格血，活到幕末再复制一张牌。原有选牌保留。",640,122,19,PALE)
	for i in 2:
		var x=106+i*546
		var r=Rect2(x,151,522,188)
		var hot=click_area(r,"choose_route",i+1)
		var focus=route_focus==i+1
		var col=Hunt.GOLD if i==0 else Hunt.ROSE
		box(r,Color("242842") if hot or focus else PANEL,col if focus else BLUE)
		var p=Vector2(x+90,245)
		draw_circle(p,69,Color(col,0.08))
		elite_portrait(i,p,5)
		label(Hunt.NAMES[i+1],x+190,201,26,col,true)
		if focus: diamond(Vector2(x+486,191),7,col)
		var lines=["金线护住三只小怪，分担七成伤害。","可强攻破盾，或用聚风、冻结断线。","留意祭司的五连扇射。"] if not i else ["锁定你的位置，铺设荆棘封路。","可冲刺越过，或留下假身引开它。","冻结、聚风能解除荆棘。"]
		for j in 3: label(lines[j],x+190,239+j*33,17,WHITE if j==0 else PALE)
	mid("←  →  选择对手      /      数字键选择复制目标      /      复制品为普通牌，不继承觉醒",640,384,18,GOLD,true)
	var order=deck+reserve_cards()
	for i in order.size():
		var id=order[i]
		var c=collection[id]
		var x=640+244*(i-(order.size()-1)/2.0)
		var rect=Rect2(x-114,409,228,100)
		var hot=click_area(rect,"choose_copy",id)
		box(rect,Color("1f2e4e") if hot or copy_focus==id else PANEL,GOLD if copy_focus==id else BLUE)
		sprite(icons[c],Vector2(x-72,459),4,PIGMENT[c])
		label(str(i+1)+"    "+card_name(id),x-34,455,20,PIGMENT[c],true)
		label("出战" if id in deck else "备用",x-34,485,16,PALE)
	var cost="付出 1 格生命    %d → %d      /      "%[hp,hp-1]
	mid(cost+"目标   "+Hunt.NAMES[route_focus]+"      /      奖励   "+CARDS[collection[copy_focus]],640,561,20,WHITE,true)
	button(Rect2(456,591,368,60),"挑战精英     Enter","challenge",0,true)
	mid("返回整牌后按 Enter 走普通路线，保留全部生命。",640,691,16,PALE)

func draw_forge(m):
	var hue=HUES[m]
	sprite(players[m],Vector2(67,65),4)
	var advanced=wave==3
	label(MASKS[m]+("专精" if advanced else "锻造"),105,60,23,hue,true)
	label("← → 选择",105,91,16,PALE)
	button(Rect2(1080,85,167,45),"试锻   V","practice")
	var turns=preview_chain()
	for choice in [1,2]:
		var w=Armory.profiles[m][choice]
		var x=246+(choice-1)*412
		var active=forge_choices()[m]==choice
		var r=Rect2(x,10,401,105)
		var hot=click_area(r,"forge",choice)
		box(r,Color("203455") if active else PANEL,GOLD if active else (WHITE if hot else BLUE))
		if advanced:
			var special=Armory.boosted(m,choice)
			label(("←  " if choice==1 else "→  ")+special.title,x+18,40,22,GOLD if active else hue,true)
			if active: label("已选",x+341,38,16,GOLD,true)
			label("每 %d 次普攻自动施放一次"%int(MaskPass.rules.mastery_interval),x+19,69,17,WHITE)
			label("其余普攻保留 "+weapon(m).name+"，无需出牌或换面",x+19,98,16,MINT)
			continue
		label(("←  " if choice==1 else "→  ")+w.name,x+18,40,22,GOLD if active else hue,true)
		var shots="×%d"%int(w.count) if m in [CROW,WOLF] and w.count>1 else ""
		label("基础 %d%s  ·  %.2f 秒"%[int(w.damage),shots,w.interval],x+135,38,16,PALE)
		if active: label("已选",x+341,38,16,GOLD,true)
		label(w.tip,x+19,69,16,WHITE)
		var style=Armory.styles[choice]
		var times=0
		for turn in turns:
			if turn[0]==m and Book.techniques.styles[turn[1]]==style: times+=1
		label(style+"式首击 · "+Armory.openers[m][style].title,x+19,98,17,GOLD,true)
		label("出%d张触发%d次"%[turns.size(),times] if times else "暂未匹配",x+270,98,16,MINT if times else PALE)
	mid("← → 选择强化    /    E 编辑另一副面具    /    同一张牌可同时装两边    /    Enter 同时锁定两边",640,139,16,PALE)

func draw_deck():
	var waking=mode=="awaken"
	button(Rect2(1080,31,167,46),"卡牌图鉴  C","library")
	if not waking and forge_mask()>=0:
		draw_forge(forge_mask())
	else:
		mid("觉醒一张牌" if waking else "编排连招",640,70,35,WHITE,true)
		mid("本局仅一次。点击或按牌面数字选择，按 Enter 确认。备用牌需装入后生效。" if waking else "点击或按数字装牌，依次选两张可交换。右键或 Shift + 数字收起，最多装 4 张。",640,115,18,PALE)
	var spare=reserve_cards()
	var focus = selected
	for row in 2:
		var cards = deck if row==0 else spare
		label(MASKS[current()] if row==0 else "备用",54,229+row*151,19,GOLD,true)
		if cards.is_empty():
			if row==1: label("暂无备用牌",154,379,18,BLUE)
			elif waking: label("当前没有装牌，可直接觉醒备用牌",154,229,18,PALE)
		if row==0 and not waking:
			for i in range(deck.size(),4):
				var empty=Rect2(147+i*266,155,251,130)
				draw_rect(empty,Color("0f1a3699"))
				draw_rect(empty,Color("5974a86f"),false,2)
				mid("空位  "+str(i+1),empty.get_center().x,226,17,PALE)
		for i in cards.size():
			var id=cards[i]
			var c=collection[id]
			var stride=212 if cards.size()==5 else 266
			var r=Rect2(147+i*stride,155+row*151,stride-15,130)
			var hot=click_area(r,"card",id)
			if hot and not (waking and selected>=0): focus=id
			box(r,Color("202e50") if hot else PANEL,GOLD if selected==id or id==awake else (PIGMENT[c] if hot else BLUE))
			label(str(1+i+(deck.size() if row==1 else 0)),r.position.x+17,r.position.y+29,16,PALE,true)
			var x=r.get_center().x
			sprite(icons[c],Vector2(x,190+row*151),4,PIGMENT[c])
			mid(card_name(id),x,237+row*151,21,PIGMENT[c],true)
			var note=Book.techniques.styles[c]+"式"
			if row==0:
				var m=current()
				note+= " · "+Book.action_name(m,c)
			mid(note,x,268+row*151,15,GOLD if ranked(c) else PALE)
			var badge=("复制 · " if id==hunt.copy_id else "")+"借招 × %d"%borrowed.count_for(self,id)
			label(badge,r.end.x-(108 if id==hunt.copy_id else 75),r.position.y+27,14,MINT if borrowed.enhanced(id,collection,bare_start()) else PALE,true)
	if focus>=0:
		var c=collection[focus]
		mid("这次   "+card_tip(c)+"      /      下次出牌   "+Book.link(c).hint,640,469,19,WHITE)
		if waking or awake==focus: mid("觉醒后   "+UP[c],640,498,18,GOLD)
		elif c==SHADE: mid("双向夹击    "+Book.technique(pair[0],c).name+" + "+Book.technique(pair[1],c).name+"    /    蓝圈决定起点，出圈位置决定方向",640,498,17,MINT)
		elif c==BAIT: mid("空格引爆假身，或等它消失留弹给下一张    /    环式向四周散射，贯式朝瞄准方向穿射",640,498,17,MINT)
		elif c in [ECHO,THROW] and ECHO in collection and THROW in collection:
			mid("远投 → 回响    从金环朝你夹攻    /    回响 → 远投    半秒后把落点小怪拖回紫环补招",640,498,17,GOLD)
		elif c in [THROW,FUSE] and THROW in collection and FUSE in collection:
			mid("远投 → 引信    /    先投出金环，下一次出牌点燃沿线敌人，爆炸时炸回金环",640,498,17,GOLD)
		elif c in [PURSUIT,SILK] and PURSUIT in collection and SILK in collection:
			mid("逐影 → 牵丝    /    冲刺留青点，走远出牌定粉点，再侧移围成三角",640,498,17,GOLD)
		elif c in [FIRE,ICE]:
			mid("火 → 冰    冻住着火的敌人，向周围扩散冻结    /    冰 → 火    点燃冰封的敌人，向周围射出飞焰",640,498,17,GOLD)
	elif hunt.copy_id>=0 and not deck.has(hunt.copy_id):
		var name_text=card_name(hunt.copy_id)
		mid("两副面具都可以装入"+name_text+"，同名牌共享Ⅱ级。觉醒只跟随带 + 的那一张。",640,483,17,MINT)
	else: mid("出战攻击 %d%%    /    奖励牌和Ⅱ级牌每格 +%d%%，普攻借招 %d 次    /    施法冷却 %.2f 秒"%[roundi(build_power(wave)*100),roundi(MaskPass.rules.slot_power*100),MaskPass.rules.enhanced,cooldown()],640,483,17,PALE)
	draw_chain(562,-1,focus)
	button(Rect2(1042,617,207,52),"改配"+MASKS[pair[1-hand]]+"   E","edit_mask")
	if waking:
		if selected>=0:
			var where="出战" if deck.has(selected) else "备用"
			button(Rect2(432,612,416,62),"确认觉醒   "+where+" · "+card_name(selected),"confirm_awake",0,true)
		else: mid("请选择要觉醒的牌",640,647,20,GOLD)
	else:
		if wave==2 and hp>=2 and not collection.is_empty():
			button(Rect2(158,617,264,52),"精英岔路   F","fork")
			mid("押 1 格生命，精英替代星占者" if star_selected else "押 1 格生命，击杀回血，过幕复制牌",290,695,15,GOLD)
		if road_option()==Outpost.FLAG:
			var alt=WAVE_NAMES[2] if road_id()==Outpost.FLAG else "落星荒原"
			if star_selected: alt=outpost.rules.name
			button(Rect2(44,31,230,46),"改走"+alt+"   G","destination")
			var guide=road_tip(road_id()) if road_id() else scout_report()
			if star_selected and burrow_enabled: guide="第三颗落星可震出沙潜兽，变红后离圈"
			mid(guide+"    /    G 轮换哨关、荆棘围城、荒原",780,702,16,GOLD)
		elif road_option():
			var alt=WAVE_NAMES[wave] if road_id() else stage.title_for(road_option())
			if wave==1 and not road_id(): alt="回声石窟"
			if cave_selected and wave==1: alt="镜苇滩"
			if reed_selected and wave==1: alt=stage.title_for(1)
			if wave==3 and not road_id(): alt="鸣雷栈道"
			if wire_selected and wave==3: alt=stage.title_for(2)
			button(Rect2(158,617,264,52),"改走"+alt+"   G","destination")
			var guide_text=road_tip(road_id()) if road_id() else scout_report()
			if wave==1: guide_text+="    /    G 轮换栈桥、林间、石窟、镜滩"
			if wave==3:
				if wire_selected and coil_enabled: guide_text="第三索通电时冲刺横穿，让甲卫倒戈"
				guide_text+="    /    G 轮换工坊、长夜、栈道"
			if wave==3 and bell_enabled and not queen:
				guide_text+="   ·   守钟者回响  "+(bell_order() if road_flags or cave_selected or star_selected or wire_selected else "无")
			mid(wave_name()+"    /    "+guide_text,640,699,17,GOLD)
		if wave==4 and not trial_day:
			button(Rect2(158,617,264,52),"换首领   G","destination")
			sprite(queens[0] if queen else keepers[0],Vector2(197,643),1.5)
			var advice="月下墓园   /   打破编号丝锚可反伤女王。沿青色缺口通行，或冲刺穿过红线。" if queen else "夜林   /   守钟者会冲锋与齐射。按 G 可改走月下墓园，挑战织夜女王。"
			if not bell_itinerary().is_empty():
				advice="每第三招   "+bell_order()+"    /    跟首领站同道，钟响后离开可反伤。金圈可夺弩。"
				if wire_selected: advice="每第三招   "+bell_order()+"    /    等电索变红，冲刺横穿反击守钟者。"
				elif star_selected: advice="每第三招   "+bell_order()+"    /    引星罩住守钟者，变红后离圈反击。"
				elif cave_selected: advice="每第三招   "+bell_order()+"    /    石窟钟响时，进柱后青圈反击或避开红线。"
				elif road_flags==Outpost.FLAG: advice="每第三招召出月弩    /    本人或假身进金圈夺弩，反击守钟者。"
				elif not (road_flags & Outpost.FLAG): advice="每第三招   "+bell_order()+"    /    跟首领站同道，钟响后离开可反伤。"
			mid(advice,640,699,16,GOLD)
		var heading_text=wave_name()+"   Enter" if wave==2 else "迎战  ·  "+wave_name()
		button(Rect2(476,612,328,62),heading_text,"continue",0,true)
		button(Rect2(834,617,196,52),"切换首发  Tab","reverse")

func draw_totals():
	var total=dealt[pair[0]]+dealt[pair[1]]
	var first=roundi(dealt[pair[0]]*100/total) if total>0 else 0
	for i in 2:
		var m=pair[i]
		var share=first if i==0 else (100-first if total>0 else 0)
		var hue=HUES[m]
		var x=230+i*420
		box(Rect2(x,205,400,139),PANEL,BLUE)
		sprite(players[m],Vector2(x+51,252),4)
		label(MASKS[m],x+100,247,23,hue,true)
		label(str(roundi(dealt[m]))+" 伤害",x+192,246,19,WHITE,true)
		label(str(share)+"%",x+320,246,18,hue,true)
		draw_rect(Rect2(x+100,265,266,6),BLUE)
		if share>0: draw_rect(Rect2(x+100,265,266*share/100.0,6),hue)
		var action=["冻结","碎冰","冲击波","跳电"][m]
		var detail="击杀 "+str(final_hits[m])+"      "+action+" "+str(combo_hits[m])+" 次"
		if m==FOX: detail+="      弹反 "+str(parries)+" 枚"
		mid(detail,x+200,302,17,PALE)
		var w=weapon(m)
		mid("%s   ·   基础威力 %d   ·   间隔 %.2f 秒"%[w.name,int(w.damage),w.interval/(1+wave*hunter.wave_haste)],x+200,329,16,hue)

func draw_outcome():
	draw_rect(SCREEN,Color("060b1bce"))
	var paused=mode=="pause"
	mid("狩猎暂停" if paused else ("破晓将至" if win else "长夜未尽"),640,109,43,GOLD if win else WHITE,true)
	ornament(640,133,170)
	if trial_day:
		label("逐灯试炼    %d / 8"%lit,55,60,22,GOLD,true)
		label("本日新纪录" if not paused and new_record else Trial.date_text(trial_day),55,91,17,PALE)
	if hunt.route:
		var line="挑战中" if wave==2 and paused else "未获复制"
		if hunt.copy_id>=0: line="复制 "+CARDS[collection[hunt.copy_id]]
		elif wave==2 and hunt.foe!=null and hunt.foe.hp<=0 and paused: line="存活至幕末领奖"
		label(Hunt.NAMES[hunt.route]+"   /   "+line,55,125,16,MINT)
	if paused and glade.active:
		label("萤火林   ·   萤草拦截 %d 次"%glade.traps,55,55,18,GOLD,true)
		label("让萤草挡在你和影豹之间，红线锁定后侧移。",55,84,16,MINT,true)
		if wisp.active:
			label("击落草灵或聚风夺光，触发反击并引爆火草。",55,112,16,GOLD,true)
		else: label("火墙和余火能点燃萤草，影豹扑入会引爆。",55,112,16,GOLD,true)
	elif paused and ferry.active:
		label("芦灯渡   ·   夺灯 %d 次"%ferry.captures,55,55,18,GOLD,true)
		label("锁定时冲刺撞灯改向，飞行时迎灯夺取",55,84,16,MINT,true)
		if lamp.active: label("第三灯跟青色脚印引灯破蛾甲，锁定后离开灯路。",55,112,16,GOLD,true)
	elif paused and not bell_roads.is_empty():
		label("钟声   "+bell_order(),55,53,17,GOLD,true)
		var hint="人或假身占金圈，夺弩反击" if (bell_kind if bell_kind else next_bell())==Outpost.FLAG else "钟响前与首领同道，锁定后离开"
		if (bell_kind if bell_kind else next_bell())==WIRE: hint="等电索变红，横穿冲刺或用牵丝接地"
		if (bell_kind if bell_kind else next_bell())==STAR: hint="金圈罩住守钟者，变红后离圈反击"
		if (bell_kind if bell_kind else next_bell())==CAVE: hint="横移躲红线，或进入柱后青圈反击"
		label(hint,55,83,16,MINT,true)
	elif wire.active:
		label("鸣雷栈道   ·   "+road_tip(WIRE),55,56,17,MINT,true)
		if paused:
			label("牵丝横跨电索可接地，每根丝限一次。鸣鹿雷柱或假身靠近电索，反击能多跳一敌。",55,84,16,GOLD,true)
			label("第三索穿索让甲卫倒戈，重弹可侧移、弹反或用火墙引爆。" if coil.active else "也可以击杀或冻结架线者断电。",55,112,16,MINT,true)
	elif star.active:
		label("落星荒原   ·   "+road_tip(STAR),55,56,17,MINT,true)
		if paused and burrow.active:
			label("沙潜兽  ·  等沙脊进入金圈，变红就离开。没引到落星时避开紫色裂地。",55,84,16,GOLD,true)
			label("霜鸦霜环能冰封裂地。蝉蜕引沙引星，聚风把附近沙脊拖进红圈。",55,112,16,MINT,true)
	elif reed.active:
		label("镜苇滩   ·   "+road_tip(REED),55,56,17,MINT,true)
		if paused:
			if glint.active:
				label("穿镜夺箭或赤狐弹反。普攻命中时，后备面具夹击。",55,84,16,GOLD,true)
				label("留身定镜，穿火点燃。反击 %d 次，镜影夹击 %d 次。"%[reed.counters,glint.uses],55,112,16,MINT,true)
			else:
				label("从中央向右冲刺穿镜。反击由冲刺时的面具决定。",55,84,16,GOLD,true)
				label("赤狐可弹反飞箭，蝉蜕可引箭。已夺镜 %d 次，反击 %d 次。"%[reed.captures,reed.counters],55,112,16,MINT,true)
	elif cave.active:
		label("回声石窟   ·   "+road_tip(CAVE),55,56,17,MINT,true)
		if paused: label("石柱可穿过   /   赤狐可弹反声波，蝉蜕可诱导锁定",55,84,16,GOLD,true)
		if paused and brute.active: label("晶甲兽  ·  打青色背弧、迎面冲刺穿身或引回声碎甲",55,112,16,MINT,true)
	elif outpost.active:
		label("弩台   %d / %d      本人或假身进圈 %.2f 秒"%[outpost.captured,outpost.rules.sites.size(),outpost.rules.capture],55,56,17,GOLD,true)
		if paused:
			var m=outpost.owner if outpost.phase=="held" else current()
			label(MASKS[m]+" · "+post_shot.rules[m].name+"    "+post_shot.rules[m].tip,55,84,15,HUES[m],true)
			if thief.active: label("盗弩贼  ·  拦路、击倒、远投或牵丝夺回第二箭，追击时用回响可多射一箭",55,114,15,GOLD,true)
	elif paused and stage.id:
		var breeds=["hook","frog"] if stage.id==1 else ["smith","core"]
		for i in 2:
			var rule=foes.rules[breeds[i]]
			label(rule.name+"  ·  "+rule.tip,55,58+i*28,16,MINT if stage.id==1 else GOLD,true)
		if valve.active: label("连炉芯兽  ·  喷火前击倒、冻结或挂引信，青框内本轮不喷火",55,114,15,MINT,true)
		if crab.active: label("冰壳寄居蟹  ·  借壳避潮，退潮后侧移躲冲撞",55,114,15,GOLD,true)
	if not paused and not prior_result.is_empty():
		button(Rect2(991,37,227,51),"伤害统计  V" if comparing else "两局对比  V","compare")
	if comparing and not paused: draw_compare()
	else: draw_stats(paused)
	if paused:
		button(Rect2(1080,31,167,46),"卡牌图鉴  C","library")
		button(Rect2(504,501,272,58),"继续狩猎  Esc","resume",0,true)
		if not save_failed: mid("返回标题或关闭游戏后，可从本幕起点继续。",640,668,16,PALE)
	else:
		button(Rect2(230,501,252,58),"原局重试  R","retry")
		button(Rect2(504,501,272,58),"今日试炼  Enter" if trial_day else "新一局  Enter","daily" if trial_day else "go",0,true)
		button(Rect2(798,501,252,58),"换装再战  Tab","redraft")
		var code=Ledger.encode(last_result)
		if code: button(Rect2(146,575,336,53),copy_caption(code),"copy_code")
		button(Rect2(798,575,252,53),"讨伐册   B","ledger")
		if mirror_available(): button(Rect2(53,40,282,52),"带构筑挑战镜庭   H","mirror_arena",0,true)
		if medals: mid(medals,640,36,18,GOLD,true)
		mid("R 沿用起手，Tab 可重选面具和起手牌。两者保留怪潮编排与候选牌，走位会影响战况。",640,668,16,PALE)
	button(Rect2(504,575,272,53),"返回标题  T","title")

func draw_stats(paused):
	mid(wave_info()+"     /     击杀 "+str(kills)+"     /     施法 "+str(swaps)+"     /     生存 "+str(int(survived))+" 秒",640,179,20,PALE)
	draw_totals()
	var names=[]
	for id in deck: names.append(card_name(id))
	mid("无牌 · 基础技" if names.is_empty() else "    →    ".join(names),640,389,22,GOLD)
	var advice={"敌方弹幕":"迎着弹幕冲刺，利用短暂无敌穿过它。","冲锋":"看到红线后，向侧面移动或冲刺。","触碰敌人":"试着留住技能，等包围圈缩小时再反击。","重甲落锤":"离开橙红圆圈，或用聚风、冻结打断举锤。"}
	if glade.active: advice[glade.rules.source]="引影豹扑进萤草，或等方向锁定后侧移。"
	if lamp.active: advice[lamp.rules.source]="把第三灯引向吞灯蛾，或从亮弹中央的空隙穿过。"
	if ferry.active: advice[ferry.rules.source]="灯路变红时侧移，或朝灯冲刺，撞回怪群。"
	if crab.active:
		advice["冰蟹冲撞"]="退潮后离开红线。冻结和聚风都能打断冲撞。"
		advice["冰蟹追击"]="趁它冲过头时反击，或在涨潮前主动碎壳。"
	if burrow.active: advice[burrow.rules.source]="沙脊停住就离开紫圈。把落星引到沙脊上能打断破土。"
	if coil.active: advice[coil.rules.burst.source]="横移躲开重弹，或用赤狐弹反、烬狼火墙引爆。"
	if wire.active: advice[wire.rules.source]=road_tip(WIRE)
	if star.active: advice[star.rules.source]=road_tip(STAR)
	if reed.active: advice[reed.rules.source]=road_tip(REED)
	if cave.active: advice[cave.rules.source]=road_tip(CAVE)
	if brute.active: advice[brute.rules.source]="等它锁定方向，侧移躲开再打背部，或迎面冲刺穿过它。"
	if not bell_roads.is_empty():
		advice[wire.rules.bell_source]=road_tip(WIRE)
		advice["落星回响"]="金圈罩住守钟者，锁定后离开红圈。"
		advice["石窟回响"]="横移离开红线，或进柱后青圈反击。"
		advice["月弩齐射"]="进入金圈可夺弩，红线出现后横移躲开。"
		for i in [1,2]: advice[bell_lanes.rules.routes[i].name]="钟响前与首领同道，锁定后离开所有危险带即可反伤。"
	elif outpost.active:
		advice["月弩齐射"]="夺下金圈，或在红线锁定后横移、弹反。"
		advice[foes.rules.warden.name]=foes.rules.warden.tip
	elif stage.id:
		for rule in foes.rules.values(): advice[rule.name]=rule.tip
		advice[stage.rules[stage.id].source]=road_tip(stage.id)
		if valve.active: advice["炉芯供火"]="预热时击倒、冻结或用引信断火，来不及就先离开爆圈。"
	var note="守钟者已倒下，黎明穿过了夜林。" if win else "最后一击 · "+last_hit+"     "+advice.get(last_hit,"")
	if queen and wave==4:
		if win: note="织夜女王已倒下，墓园重见月光。    击破丝锚 %d 枚"%loom.broken
		elif last_hit=="收网": note="最后一击 · 收网    击碎发亮的丝锚，或从青色缺口通过。"
		if paused: label("月下墓园   ·   已断丝 %d 次"%loom.broken,55,72,18,GOLD,true)
	if not win and last_hit=="荆棘封路": note="最后一击 · 荆棘封路     趁虚线时离开，或用冲刺穿过亮起的荆棘。"
	if paused and deck.is_empty():
		mid("E  "+MASKS[current()]+" · "+Book.technique(current(),-1).name+"    /    "+Book.techniques.base_tips[current()],640,439,19,WHITE)
		mid("Q  "+MASKS[pair[1-hand]]+" · "+(Book.technique(pair[1-hand],-1).name if other_deck.is_empty() else card_name(other_deck[other_slot])),640,470,17,MINT)
		if bond.enabled: pair_ui.pause(self,"装牌后 E 改用卡牌动作，普攻获得借招。")
	elif paused:
		var id=deck[slot]
		var c=collection[id]
		var move=Book.technique(current(),c)
		var damage=move.damage*(Book.techniques.duplicate_multiplier if ranked(c) else 1.0)
		var action=move.name+"   基础 %.1f"%damage if Book.instant(c) else Book.action_name(current(),c)
		mid("下一招    "+MASKS[current()]+" · "+action+"    /    "+card_name(id)+"   "+card_tip(c),640,439,18,WHITE)
		var extra="上张 "+CARDS[previous_card]+" 让本招"+link_info(previous_card,c).hint if previous_card>=0 else "本幕第一次出牌"
		mid(extra+"     /     再下一招会"+link_info(c,collection[deck[(slot+1)%deck.size()]]).hint+("     /     觉醒   "+UP[c] if id==awake else ""),640,470,16,MINT)
		var gift=MaskPass.rules.effects[pair[1-hand]]
		var loan="出牌后借"+MASKS[pair[1-hand]]+gift.name+" × %d  ·  "%borrowed.count_for(self,id)+gift.tip
		if bond.enabled: pair_ui.pause(self,loan)
		else: mid(loan,640,649,16,HUES[current()],true)
	else:
		mid(note,640,437,18,WHITE)
		var highlights=PackedStringArray()
		if pursuit_casts: highlights.append("逐影补招  %d 次"%pursuit_casts)
		if thread_hits: highlights.append("牵丝命中  %d 个目标"%thread_hits)
		if ember_bursts: highlights.append("燃爆追击  %d 次"%ember_bursts)
		if not highlights.is_empty(): mid("     /     ".join(highlights),640,470,17,MINT,true)

func blade_angle(stroke,progress):
	if stroke==0: return progress*TAU-1.25
	return (0.5-progress)*2.5*(-1 if stroke==2 else 1)

func actor(id,p,dir,tint=Color.WHITE,shade=null):
	var running=moving and (shade==null or shade.follow)
	var frame=int(stride_distance/17.0)%4
	var strike=clampf(attacking/SWING_TIME if shade==null else 1-(elapsed-shade.attack_at)/SWING_TIME,0,1)
	var count=combo if shade==null else shade.combo
	if shade==null and id==FOX and strike>0: dir=swing_dir
	draw_circle(p+Vector2(0,19),15,Color("0609199a"))
	if running:
		p.y-=3 if frame%2==0 else 0
		p.x+=look.x*2
	else: p.y+=roundf(sin(elapsed*4)*1.5)
	if id==WOLF: p-=dir*strike*4
	if id==FOX: p+=dir*strike*5
	var flow=Vector2(-1 if dir.x>=0 else 1,0)
	if running: flow=-look
	for i in 8:
		var tail=p+Vector2(0,6)+flow*(13+3*i)+Vector2(0,roundf(4*sin(elapsed*9-i*0.54)))
		draw_rect(Rect2(tail,Vector2(5,5 if i<6 else 3)),RED*tint)
	var body=run_frames[id][frame] if running else players[id]
	var left=dir.x<0
	if dir.y>=-0.48 or id==FOX: sprite(body,p,3,tint,left)
	var reach=30.0
	if id==FOX:
		var swing=-1.25 if count%3!=2 else 1.25
		if strike>0: swing=blade_angle(0 if forms[FOX]==1 else count%3,1-strike)
		dir=dir.rotated(swing)
		reach+=strike*7
	elif id==WOLF: reach-=strike*6
	else: reach+=strike*5
	var tip=p+dir*reach
	var angle_index=posmod(roundi(dir.angle()*Pixels.DIRECTIONS/TAU),Pixels.DIRECTIONS)
	draw_line(p+dir*12,tip,HUES[id]*tint,4)
	sprite(arms[id][angle_index],tip,2,tint)
	if id==CROW and strike<0.4:
		draw_line(tip-dir*9,tip+dir*12,WHITE*tint,2)
		diamond(tip+dir*12,3,HUES[id]*tint)
	if id==WOLF and strike>0.4:
		for i in range(-1,2): diamond(tip+dir.rotated(i*0.24)*(24-abs(i)*6),strike*(10-abs(i)*4),GOLD*tint)
	if id==STAG and strike>0:
		draw_arc(tip+dir*8,6+(1-strike)*14,0,TAU,16,Color(HUES[id],strike)*tint,2)
	if dir.y< -0.48 and id!=FOX: sprite(body,p,3,tint,left)

func draw_queen(e,p,tint):
	var phase=int(boss_enraged)
	var plum=Color("b59afc") if not phase else Color("ff6483")
	var beat=elapsed*(4.1 if phase else 3.0)
	var casting=e.windup>0 or (loom.left>0 and loom.left<0.4)
	var raised=12 if casting else 0
	var center=p.round()+Vector2(0,roundf(3*sin(beat)))
	var halo=center-Vector2(0,14)
	draw_circle(halo,50,Color(plum,0.07))
	for i in 10:
		var angle=i*TAU/10+beat*0.09
		draw_arc(halo,49,angle,angle+0.49,8,Color(plum,0.57),2)
		diamond(halo+Vector2.from_angle(angle)*49,3,GOLD)
	for side in [-1,1]:
		for i in 3:
			var hand=center+Vector2(side*(12+i*3),10*i-13)
			var joint=center+Vector2(side*(41+5*i),i*24-39+sin(beat+i)*5-raised)
			var tip=center+Vector2(side*(66+9*sin(beat+i)),i*32-21+cos(beat+i)*6-raised)
			var claw=tip+Vector2(side*5,11+i*3)
			for c in [INK,plum]:
				var width=8 if c==INK else 3
				draw_line(hand,joint,c,width)
				draw_line(joint,tip,c,width)
				draw_line(tip,claw,c,width)
			diamond(joint,5,GOLD)
			diamond(claw,4,WHITE if casting else plum)
			if i!=2: draw_line(claw,claw+Vector2(0,22),Color(WHITE,0.55),1)
	var cloth=Color("ffffff") if e.ice<=0 else Color(0.82,1.15,1.35)
	if e.hurt>0:
		cloth=Color(1.45,1.26,1.45)
		draw_arc(center,40,0,TAU,28,Color(WHITE,e.hurt*6),2)
	sprite(queens[phase],center,3,cloth)
	diamond(center+Vector2(0,12),7,INK)
	diamond(center+Vector2(0,12),5+sin(beat)*1.5,WHITE if casting else plum)

func draw_knot(e):
	var p=e.p
	var active=e==loom.current()
	var color=GOLD if active else HUES[STAG]
	var size=23+sin(elapsed*6)*2 if active else 19
	if e.hurt>0: color=WHITE
	draw_circle(p,size+7,Color(color,0.14))
	diamond(p,size+3,INK)
	diamond(p,size,color)
	diamond(p,size-4,Color("27183e"))
	for side in [-1,1]:
		diamond(p+Vector2(side*size,0),4,WHITE)
		if active: diamond(p+Vector2(side*(size+9),0),4,GOLD)
	mid(str(e.knot+1),p.x,p.y+6,18,WHITE,true)
	draw_rect(Rect2(p.x-18,p.y+26,36,6),INK)
	draw_rect(Rect2(p.x-17,p.y+27,34*e.hp/e.maxhp,4),color)

func draw_web():
	if loom.line.is_empty(): return
	var active=loom.taut>0
	var dir=loom.line[0].direction_to(loom.line[3])
	var normal=dir.orthogonal()
	var progress=loom.taut/1.45 if active else clampf(loom.left/loom.duration,0,1)
	var hue=Color("ff5267") if active else Color("ff9669")
	for i in [0,2]:
		var a=loom.line[i]
		var b=loom.line[i+1]
		draw_line(a,b,Color(RED,0.34 if active else 0.10),Loom.HALF_WIDTH*2)
		for side in [-1,1]:
			var offset=normal*side*Loom.HALF_WIDTH
			draw_line(a+offset,b+offset,INK,4)
			draw_line(a+offset,b+offset,hue,2)
		if active:
			draw_line(a,b,RED,7)
			draw_line(a,b,WHITE,2)
			var segments=maxi(1,int(a.distance_to(b)/24))
			for n in segments: diamond(a.lerp(b,(n+0.5)/segments),5,GOLD)
		else:
			draw_dashed_line(a,b,hue,2,8)
			diamond(a.lerp(b,progress),5,WHITE)
			diamond(a.lerp(b,1-progress),5,WHITE)
	var gap=loom.line[1].lerp(loom.line[2],0.5)
	for side in [-1,1]:
		var edge=gap+dir*side*(Loom.GAP-20)
		for s in [-1,1]:
			var tail=edge+dir*side*12+normal*11*s
			draw_line(edge,tail,INK,6)
			draw_line(edge,tail,MINT,3)
	if gap.distance_to(hero)>50 and gap.distance_to(boss.p)>64:
		draw_rect(Rect2(gap-Vector2(25,12),Vector2(50,24)),Color("071d29de"))
		mid("缺口",gap.x,gap.y+5,15,MINT,true)
	if loom.current()!=null: draw_knot(loom.current())

func draw_web_clock():
	var k=loom.current()
	if k==null:
		mid("断丝  %d"%loom.broken,895,39,17,MINT,true)
		return
	var live=loom.taut>0
	var label_text="收网" if not live else "绷紧"
	if not live and loom.locked_lure: label_text="诱导"
	if loom.line.is_empty(): label_text="落丝"
	var t=loom.taut if live else maxf(0,loom.left)
	var danger=loom.danger(self,hero)
	var hue=RED if danger else GOLD
	mid(label_text if loom.line.is_empty() else label_text+" %.1f"%(ceilf(t*10)/10),895,25,17,hue,true)
	var order=[]
	for i in range(loom.index,3):
		var id=loom.order[i]
		if loom.knots[id].hp>0: order.append(str(id+1))
	mid(" → ".join(order),895,50,16,WHITE,true)

func draw_keeper(e,p,tint):
	var charged=e.windup>0
	var rushing=e.charge>0
	var raised=clampf(1.0-e.windup/(bell_windup if bell_kind else 0.74),0,1) if charged else 0.0
	var red_phase=1 if boss_enraged else 0
	var light=Color("ff5167") if boss_enraged else Color("b593ff")
	var f=elapsed*(6 if boss_enraged else 4)
	var anchor=p.round()
	# Broken clock face and twelve ticks behind the hood.
	var halo=anchor-Vector2(0,16)
	var radius=46.0+raised*7
	for i in 12:
		var a=i*TAU/12.0
		var dir=Vector2.from_angle(a)
		var flare=5 if boss_enraged and i%2==1 else 0
		draw_arc(halo,radius+flare,a+0.055,a+0.46,5,Color(light,0.5),2)
		draw_line(halo+dir*(radius+flare-4),halo+dir*(radius+flare+3),GOLD if i%3==0 else light,2)
	for side in [-1,1]:
		var seam=anchor+Vector2(side*33,-5)
		for j in 8:
			var sway=sin(f-j*0.57)*5*side
			var at=seam+Vector2(sway+side*j*2,j*5)
			if rushing: at-=e.dir*j*5
			draw_rect(Rect2(at.round(),Vector2(8,6)),Color("9f2043") if boss_enraged else Color("553679"))
			draw_rect(Rect2(at.round(),Vector2(3,4)),light)
		if boss_enraged:
			for j in 4:
				var h=fposmod(54*elapsed+j*13,52)
				diamond(anchor+Vector2(side*(37+sin(f+j)*5),13-h),3,Color(RED,1.0-h/55))
	var lean=e.dir*5 if rushing else Vector2.ZERO
	sprite(keepers[red_phase],anchor+lean,4,tint)
	var swing=sin(f*1.4)*(2+raised*10)
	var center=anchor+Vector2(swing,14-raised*7).round()+lean
	if rushing: center+=e.dir*9
	draw_line(anchor+lean,center,INK,4)
	diamond(center+Vector2(swing*0.55,17),5,WHITE if charged else GOLD)
	sprite(bell,center,3,tint)
	if charged:
		draw_line(center+Vector2(-13,10),center+Vector2(13,10),Color(WHITE,raised),3)

func draw_hammer(e,p):
	var lifting=e.windup>0
	var side=1 if (e.dir.x if lifting else hero.x-e.p.x)>0 else -1
	var hand=p+Vector2(side*20,10)
	var lift=clampf((SLAM_WINDUP-e.windup)*3,0.0,1.0) if lifting else 0.0
	var head=(hand+Vector2(side*(18-12*lift),-17-33*lift)).round()
	if lifting and e.windup<0.2:
		var t=1-e.windup/0.2
		head=head.lerp(e.slam,t)-Vector2(0,sin(PI*t)*42)
		hand=head+Vector2(-side*16,32*(1-2*t))
	hammer_shape(hand,head,lifting)

func hammer_shape(hand,head,lifting):
	draw_line(hand,head,INK,9)
	draw_line(hand,head,Color("d67c45"),5)
	draw_rect(Rect2(head-Vector2(17,10),Vector2(34,20)),INK)
	draw_rect(Rect2(head-Vector2(15,8),Vector2(30,16)),Color("a24132"))
	for signum in [-1,1]:
		draw_rect(Rect2(head+Vector2(signum*12-3,-9),Vector2(6,18)),GOLD)
	diamond(head,6,WHITE if lifting else GOLD)

func draw_monster(e):
	var p=e.p+Vector2(0,2*sin(elapsed*7+e.phase))
	var size=[3,3,3,4,6,3,3][e.k]
	draw_circle(e.p+Vector2(0,e.r),e.r,Color("01061580"))
	if e.ice>0:
		diamond(p,e.r+16,Color("70e6ff80"))
		if e.burn>0:
			for side in [-1,1]: diamond(p+Vector2((e.r+14)*side,0),6,FLAME)
	elif e.burn>0:
		for i in 4:
			draw_rect(Rect2(p+Vector2(-17+i*9,-22+sin(clock_time*22+i)*6),Vector2(5,12)),HUES[2])
	var tint=Color(2,2,3) if e.ice>0 else Color(1.15,1.15,1.3)
	if e.hurt>0: tint=Color(5,5,5)
	if e.has("knot"):
		draw_knot(e)
		return
	if e.has("crystal"): brute_art.monster(self,e,p,tint)
	elif e.has("burrow"): burrow_art.monster(self,e,p,tint)
	elif e.has("coil"): coil_art.monster(self,e,p,tint)
	elif e.has("wirer"): wire_art.monster(self,e,p,tint)
	elif e.has("oracle"): star_art.monster(self,e,p,tint)
	elif e.has("reed_archer"): reed_art.monster(self,e,p,tint)
	elif e.has("chime"): cave_art.monster(self,e,p,tint)
	elif e.has("valve"): valve_art.monster(self,e,p,tint)
	elif e.has("thief"): thief_art.monster(self,e,p,tint)
	elif e.has("crab"): crab_art.monster(self,e,p,tint)
	elif e.has("panther"): glade_art.monster(self,e,p,tint)
	elif e.has("wisp"): wisp_art.monster(self,e)
	elif e.has("lamp_moth"): lamp_art.monster(self,e,p,tint)
	elif e.has("lamplighter"): ferry_art.monster(self,e,p,tint)
	elif e.get("breed","")=="warden": post_art.monster(self,e)
	elif e.has("breed"): route_art.monster(self,e)
	elif e.has("hare"):
		var phase=0.0 if e.ice>0 else absf(sin(elapsed*12))
		var face_left=hare.start.x>hare.exit_point.x
		var at=p-Vector2(0,phase*9)
		draw_circle(at,30,Color(GOLD,0.13))
		sprite(hare_frames[int(phase>0.55)],at,3,tint,face_left)
		diamond(at-Vector2(0,35),8,INK)
		diamond(at-Vector2(0,35),6,GOLD)
		draw_rect(Rect2(p.x-29,p.y+24,58,9),INK)
		draw_rect(Rect2(p.x-27,p.y+26,54*e.hp/e.maxhp,5),GOLD)
	elif e.k==BOSS and mirror!=null: mirror_art.archer(self,e,p,tint)
	elif e.k==BOSS and queen: draw_queen(e,p,tint)
	elif e.k==BOSS: draw_keeper(e,p,tint)
	elif e.k>BOSS: elite_portrait(e.k-Hunt.PRIEST,p,3,tint)
	elif e.has("moth"):
		if trial.seeking(e,elapsed):
			var point=trial.sites[trial.index]
			draw_dashed_line(p,point,Color(RED,0.75),2,7)
			if e.drain>0:
				draw_arc(point,Trial.RADIUS-9,-PI/2,TAU*e.drain/Trial.STEAL_TIME-PI/2,48,RED,6)
				mid("夺灯",point.x,point.y-44,17,RED,true)
		sprite(moths[0 if e.ice>0 else int(elapsed*10)%2],p,3,tint)
	else: sprite(mobs[e.k],p,size,tint,e.p.x>hero.x)
	if e.get("standard",false):
		draw_standard(p+Vector2(-14,-18),GOLD)
		draw_arc(p,31,-PI/2,TAU*e.windup/banner.windup-PI/2,44,GOLD,3)
	if e.has("slam") and e.pattern==0: draw_hammer(e,p)
	if e.mark>0:
		draw_arc(p,e.r+12,-PI/2,TAU*e.mark/fuse.duration-PI/2,32,GOLD,3)
		if e.burn>0:
			for dx in [-12,12]: diamond(p+Vector2(dx,-e.r-17),4,HUES[WOLF])
	if e.k!=BOSS and e.hp<e.maxhp and not e.has("hare"):
		draw_rect(Rect2(p.x-15,p.y-e.r-14,30,4),INK)
		draw_rect(Rect2(p.x-15,p.y-e.r-14,30*e.hp/e.maxhp,3),HUES[0] if e.frost else RED)
	if e.frost>0:
		for i in int(e.frost): diamond(p+Vector2(-9+i*9,e.r+6),4,HUES[CROW])

func draw_area(z):
	match z.k:
		"recall":
			draw_recall(z.p,z.home,z.cd)
		"blast":
			var radius=Book.links.blast.radius
			draw_circle(z.p,radius,Color(HUES[WOLF],0.12))
			preview_radius(z.p,radius,HUES[WOLF])
			draw_arc(z.p,maxf(1,radius*z.cd/Book.links.blast.delay),0,TAU,48,GOLD,3)
		"shade": actor(z.mask,z.p,z.facing,Color(0.45,0.87,1,0.65),z)
		"bait":
			var loaded=z.caught>=decoy.capacity
			var col=GOLD if loaded else MINT
			preview_radius(z.p,decoy_range(z),Color(col,0.72))
			draw_arc(z.p,decoy.catch_radius,0,TAU,36,Color(col,0.38),2)
			draw_arc(z.p,decoy.catch_radius,-PI/2,-PI/2+TAU*z.t/decoy.lifetime,36,col,4)
			sprite(players[z.mask],z.p,3,Color(0.3,1,0.7,0.65))
			if z.mask==STAG: diamond(z.p-Vector2(0,34),8,HUES[STAG])
		"post":
			if z.get("pulse",false):
				draw_arc(z.p,z.technique.radius,0,TAU,48,Color(HUES[STAG],0.31),2)
			draw_arc(z.p,32,0,TAU*z.t/8,30,HUES[3],3)
			draw_line(z.p,z.p-Vector2(0,47),HUES[3],5)
			if z.get("charged",false):
				diamond(z.p-Vector2(0,44),18,GOLD)
				draw_arc(z.p,surge.trigger_radius,0,TAU,36,Color(GOLD,0.45),1.5)
			diamond(z.p-Vector2(0,44),13,HUES[3])
			diamond(z.p-Vector2(0,44),7,WHITE)
		"wall":
			draw_line(z.p-z.axis,z.p+z.axis,Color("ff8c3455"),33)
			for i in 39:
				var phase=i*2.38+floor(elapsed*12)*0.82
				var side=z.axis.orthogonal().normalized()
				var at=(z.p+z.axis*(i/19.0-1)+side*5*sin(phase)).round()
				var h=12+4*roundf(2*sin(phase+1.2))
				var tip=at-Vector2(5,h)
				draw_rect(Rect2(tip,Vector2(11,h+6)),Color("fa6729d9"))
				draw_rect(Rect2(tip+Vector2(3,-4),Vector2(6,8)),Color("ff9e33"))
				draw_rect(Rect2(at-Vector2(3,h/2),Vector2(7,h/2+3)),GOLD)
				if i%3==0:
					draw_rect(Rect2(tip+Vector2(5*sin(phase),-8-fposmod(elapsed*44+i*7,18)),Vector2(3,3)),GOLD)
		"wind": draw_arc(z.p,60,0,TAU,32,MINT,3)

func draw_blade(f,t):
	var start=f.a-f.arc*0.5
	var end=f.a+f.arc*0.5
	var tip=f.a+blade_angle(f.stroke,t)
	var alpha=1-t
	# The damage is instantaneous. Keep the outside edge at the hit radius from frame one.
	draw_arc(f.p,f.r-5,start,end,56,Color(f.c,alpha*0.40),10)
	draw_arc(f.p,f.r,start,end,56,Color(WHITE,alpha*0.86),2)
	draw_arc(f.p,f.r*BLADE_EDGE,start,end,48,Color(f.c,alpha*0.35),2)
	if f.arc<PI and f.r>210:
		# Draw the full crescent on impact, even before the moving blade reaches it.
		for i in 20:
			var a=lerpf(start,end,i/20.0)
			var b=lerpf(start,end,(i+1)/20.0)
			var w=sin(PI*(i+0.5)/20)*22*alpha
			draw_arc(f.p,f.r-w*0.5,a,b,3,Color(f.c,alpha),maxf(1,w))
		if not subtle:
			for side in [-1,0,1]:
				var axis=Vector2.from_angle(f.a+side*f.arc*0.34)
				draw_line(f.p+axis*f.r*(0.23+t*0.6),f.p+axis*f.r*0.94,Color(WHITE,alpha*0.55),3)
	var signum=-1 if f.stroke==1 else 1
	for i in 10:
		var a=tip-signum*0.14*i
		var b=a-signum*0.14
		if f.stroke!=0:
			a=clampf(a,start,end)
			b=clampf(b,start,end)
		if is_equal_approx(a,b): continue
		var width=12-i
		draw_arc(f.p,f.r-0.5*width,minf(a,b),maxf(a,b),4,Color(f.c,alpha),width)
		draw_arc(f.p,f.r-width,minf(a,b),maxf(a,b),4,Color(WHITE,alpha*(1-i*0.095)),3)

func draw_effect(f):
	if subtle and f.k in ["trail","cut"]: return
	var t=1-f.t/f.life
	var c=Color(f.c,1-t)
	var p=f.p
	match f.k:
		"card_art": card_art.draw_fx(self,f)
		"resonance": resonance_art.draw_fx(self,f)
		"fork":
			var side=p.direction_to(f.to).orthogonal()*minf(39,p.distance_to(f.to)*0.23)*f.a
			var prior=p
			for i in range(1,9):
				var u=i/8.0
				var next=p.lerp(f.to,u)+side*sin(PI*u)
				draw_line(prior,next,Color(INK,c.a),8)
				draw_line(prior,next,Color(FLAME.lerp(f.c,u),c.a),5)
				if not subtle: draw_line(prior,next,Color(WHITE,c.a),1.5)
				prior=next
			diamond(f.to,9*(1-t),c)
		"web":
			draw_line(p,f.to,Color(WHITE,0.25*(1-t)),f.r*2)
			draw_line(p,f.to,c,8)
			draw_line(p,f.to,Color(WHITE,1-t),3)
		"sever":
			var side=p.direction_to(f.to).orthogonal()*f.r*sin(PI*t)
			draw_line(p,f.to,Color(c,0.4*(1-t)),12)
			for s in [-1,1]:
				var center=p.lerp(f.to,0.5)+side*s
				draw_line(p,center,c,3)
				draw_line(center,f.to,c,3)
				diamond(p.lerp(f.to,t if s==1 else 1-t),6,c)
			draw_line(p,f.to,Color(WHITE,c.a),2)
		"duet":
			var y=clampf(p.y-67-26*t,104,590)
			var x=clampf(p.x,85,1195)
			var gap=52+sin(PI*t)*16
			draw_rect(Rect2(x-44,y-16,88,31),Color(INK,c.a))
			sprite(players[int(f.r)],Vector2(x-gap,y),2,Color(WHITE,c.a))
			sprite(players[int(f.a)],Vector2(x+gap,y),2,Color(WHITE,c.a),true)
			mid("双面齐发",x,y+6,18,c,true)
		"assist":
			# Show which reserve answered without covering the target's silhouette.
			var alpha=clampf(f.t*5.0,0.0,1.0)
			var x=clampf(p.x,106,1174)
			var y=clampf(p.y-59-(0 if subtle else 21*t),103,600)
			if y<141 and absf(x-640)<306: y=clampf(p.y+60,164,600)
			draw_rect(Rect2(x-92,y-18,184,36),Color(INK,0.88*alpha))
			draw_rect(Rect2(x-92,y-18,3,36),Color(f.c,alpha))
			sprite(players[int(f.r)],Vector2(x-68,y),2,Color(WHITE,alpha))
			mid("援助  "+f.text,x+17,y+6,16,Color(f.c,alpha),true)
		"note","reaction":
			var x=clampf(p.x,86,1194)
			var y=clampf(p.y-46-33*t,98,605)
			if f.k=="reaction":
				if y<155 and absf(x-640)<295: y=clampf(p.y+70,168,605)
				draw_rect(Rect2(x-80,y-22,160,30),Color(INK,0.92*c.a))
			mid(f.text,x,y+2,18,Color(INK,c.a),true)
			mid(f.text,x,y,18,c,true)
		"ring": draw_arc(p,maxf(f.r*t,1),0,TAU,44,c,4)
		"pulse","frost_ring":
			draw_arc(p,f.r,0,TAU,64,c,3)
			draw_arc(p,maxf(1,f.r*(1-pow(1-t,3))),0,TAU,64,Color(WHITE,c.a),4)
			if not subtle:
				for i in 16:
					var axis=Vector2.from_angle(i*TAU/16)
					var tip=p+axis*f.r
					var root=tip-axis*(45 if f.k=="frost_ring" else 17)*(1-t)
					var wing=axis.orthogonal()*7
					draw_colored_polygon(PackedVector2Array([tip,root+wing,root-axis*6,root-wing]),c)
					draw_line(root,tip,Color(WHITE,c.a),2)
		"fireline":
			draw_line(p,f.to,Color(c,c.a*0.4),f.r*2)
			draw_line(p,f.to,Color(WHITE,c.a),5)
		"slam":
			draw_arc(p,f.r,0,TAU,48,c,5)
			for i in 12:
				var dir=Vector2.from_angle(i*TAU/12)
				var end=p+dir*f.r*(0.65+0.25*t if i%2 else 0.5+0.4*t)
				var crack=PackedVector2Array([p+dir*9,end.lerp(p,0.6)+dir.orthogonal()*10,end.lerp(p,0.4),end])
				draw_polyline(crack,c,4)
				diamond(end,4,c)
			if t<0.4: hammer_shape(p-Vector2(0,32),p,true)
		"interrupt":
			for i in 4:
				var dir=Vector2.from_angle(PI/4+i*PI/2)
				var a=p+dir*(2+t*16)
				var b=p+dir*(16+t*11)
				draw_line(a,b,Color(INK,1-t),7)
				draw_line(a,b,c,4)
		"pull": draw_arc(p.lerp(f.to,t),maxf(f.r*(1-t),1),0,TAU,44,c,4)
		"trail": sprite(players[f.mask],p,3,Color(c,0.36*(1-t)),f.flip)
		"spark": draw_rect(Rect2(p+f.to*t,Vector2.ONE*f.r),c)
		"beam":
			draw_line(p,f.to,Color(c,0.19*c.a),f.r*2)
			draw_line(p,f.to,c,7*c.a)
			draw_line(p,f.to,Color(WHITE,c.a),3*c.a)
			for i in 4: diamond(p.lerp(f.to,(i+t)/4.0),6*c.a,Color(WHITE,c.a))
		"ember":
			var tail=p.lerp(f.to,t*t)
			draw_line(tail,f.to,Color(INK,c.a),6 if subtle else 10)
			draw_line(tail,f.to,c,3 if subtle else 7)
			if not subtle: draw_line(tail,f.to,Color(WHITE,c.a),2)
			var axis=p.direction_to(f.to)
			for side in [-1,1]:
				var wing=f.to-axis*(17+t*10)+side*axis.orthogonal()*10
				draw_line(wing,f.to,Color(GOLD,c.a),4)
			diamond(f.to,8*(1-t),Color(WHITE,c.a))
		"bolt":
			var path=PackedVector2Array()
			for i in 9:
				var offset=Vector2(7*sin(i*13+int(clock_time*22)),9*cos(i*18)) if f.r>0 and i>0 and i<8 else Vector2.ZERO
				path.append(p.lerp(f.to,i/8.0)+offset)
			draw_polyline(path,Color(c,0.24*(1-t)),9)
			draw_polyline(path,c,3)
		"blade": draw_blade(f,t)
		"cut":
			var axis=Vector2.from_angle(f.a+0.55)*f.r*(1-t)
			draw_line(p-axis,p+axis,c,3)
			draw_line(p-axis.orthogonal()*0.7,p+axis.orthogonal()*0.7,c,3)
			diamond(p,5*(1-t),Color(WHITE,1-t))
		"fan":
			var points=PackedVector2Array([p])
			for i in 41:
				points.append(p+Vector2.from_angle(f.a-f.arc/2+i*f.arc/40)*f.r)
			draw_colored_polygon(points,Color(c,0.13*(1-t)))
			draw_arc(p,f.r-3,f.a-f.arc/2,f.a+f.arc/2,40,c,6)
			draw_arc(p,f.r,f.a-f.arc/2,f.a+f.arc/2,40,Color(WHITE,1-t),2)

func draw_standard(p,col):
	draw_line(p,p+Vector2(0,-40),INK,7)
	draw_line(p,p+Vector2(0,-40),col,3)
	diamond(p+Vector2(0,-40),5,col)
	for i in 6:
		var shift=roundf(2*sin(elapsed*9+i*0.8))
		draw_rect(Rect2(p+Vector2(i*5,-33+shift),Vector2(5,18 if i<4 else 8)),col)
		if i>=4: draw_rect(Rect2(p+Vector2(i*5,-21+shift),Vector2(5,6)),col)
	diamond(p+Vector2(11,-24),5,INK)

func draw_hare_route():
	if not hare.announced or (hare.dispatched and hare.foe==null) or elapsed>=hare.config.end: return
	var start=hare.start if hare.foe==null else hare.foe.p
	var end=hare.exit_point
	var dir=start.direction_to(end)
	if hare.foe==null:
		sprite(hare_frames[0],start,3,WHITE,end.x<start.x)
		draw_arc(start,36,0,TAU,28,GOLD,3)
	draw_dashed_line(start,end,Color(GOLD,0.45 if hare.foe==null else 0.23),2,11)
	var count=maxi(1,int(start.distance_to(end)/150))
	for i in count:
		var tip=start.lerp(end,(i+fposmod(elapsed,1))/count)
		for side in [-1,1]: draw_line(tip,tip-dir.rotated(side*0.6)*11,GOLD,3)
	diamond(end,13,GOLD)
	diamond(end,8,INK)

func draw_raid():
	var progress=1.0-raid.time/TELEGRAPH
	if raid.style==BANNER:
		var flag=raid.entries[0][0]
		var col=MINT if hero.distance_to(flag)<160 else GOLD
		draw_circle(flag,160,Color(col,0.065))
		preview_radius(flag,160,col)
		draw_standard(flag+Vector2(-12,-25),col)
	for mark in raid.entries:
		var p=mark[0]
		if hero.distance_to(p)<160:
			draw_arc(p,12,0,TAU,18,Color("8294bc69"),2)
			continue
		var radius=16 if mark[1]==0 else 22
		var col=RED if mark[1]==0 else Color("ff9969")
		draw_circle(p,radius,Color("1a0e21d9"))
		draw_arc(p,radius,-PI/2,TAU*progress-PI/2,28,col,3)
		var dir=p.direction_to(hero)
		for s in [-1,1]:
			draw_line(p+dir*5,p-dir.rotated(0.88*s)*9,col,3)
	if raid.opening!=Vector2.ZERO:
		var p=raid.opening
		draw_rect(Rect2(p-Vector2(46,16),Vector2(92,32)),Color("07181df0"))
		mid("缺 口",p.x,p.y+6,16,MINT,true)
		for s in [-1,1]: diamond(p+Vector2(s*36,0),4,MINT)

func pending_pincer():
	for z in zones:
		if z.k=="shade" and z.armed and z.t>0: return z
	return null

func pincer_skills(z):
	return Book.technique(z.mask,SHADE).name+" + "+Book.technique(z.partner,SHADE).name

func draw_pincer(z):
	var p=z.anchor
	var r=shade_rules.radius
	var hue=PIGMENT[SHADE]
	if not subtle: draw_circle(p,r,Color(hue,0.07))
	preview_radius(p,r,hue)
	draw_arc(p,r-6,-PI/2,-PI/2+TAU*z.t/shade_rules.lifetime,64,Color(hue,0.64),3)
	for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var tip=p+dir*(r+9)
		var flank=dir.orthogonal()*8
		draw_polyline(PackedVector2Array([tip-dir*9+flank,tip,tip-dir*9-flank]),hue,3)
	if hero.distance_to(p)>32:
		var dir=p.direction_to(hero)
		var end=p+dir*r
		if not subtle and end.is_equal_approx(bound(end)):
			preview_at(z.mask,p,end,Color(HUES[z.mask],0.46),SHADE,dir)
			preview_at(z.partner,end,p,Color(HUES[z.partner],0.46),SHADE,-dir)
		draw_dashed_line(p,end,Color(GOLD,0.85),3,8)
		diamond(end,7,GOLD)

func draw_wire(landing,victim,lit):
	var color=FLAME if lit else GOLD
	var r=Book.links.wire.radius
	preview_radius(landing,r,Color(color,0.78))
	draw_arc(landing,25,0,TAU,24,color,2)
	sprite(icons[THROW],landing,3,color)
	if victim==null or victim.p.is_equal_approx(landing): return
	var p=victim.p
	var width=Book.links.wire.width
	if not subtle:
		draw_line(p,landing,Color(color,0.11),width*2)
		var side=p.direction_to(landing).orthogonal()*width
		for s in [-1,1]: draw_line(p+side*s,landing+side*s,Color(color,0.36),1.5)
	draw_dashed_line(p,landing,Color(INK,0.85),6,10)
	draw_dashed_line(p,landing,color,2,10)
	for i in 3:
		var spark=p.lerp(landing,(i+fposmod(elapsed*(3.0 if lit else 1.5),1.0))/3.0)
		diamond(spark,5,color)
		diamond(spark,2,WHITE)

func next_wire():
	return previous_card==THROW and next_card()==FUSE

func next_bonus_kind():
	if deck.is_empty(): return ""
	var card=next_card()
	if previous_card<0: return ""
	var kind=drill_kind(previous_card,card)
	return Book.links.by_card[previous_card] if kind in ["net","wire","counter"] else kind

func waiting_for_recall():
	if card_cd<=0: return false
	for z in zones:
		if z.k=="recall": return true
	return false

func echo_path(start,end,color):
	draw_arc(start,24,0,TAU,28,color,3)
	if start.distance_to(end)<45: return
	var dir=start.direction_to(end)
	draw_dashed_line(start,end,Color(color,0.72),2,9)
	var p=start.lerp(end,0.5 if subtle else 0.18+fposmod(elapsed,1.0)*0.64)
	for side in [-1,1]: draw_line(p,p-dir.rotated(side*0.62)*14,color,3)

func draw_recall(point,home,delay):
	var hue=PIGMENT[ECHO]
	var rules=Book.links.recall
	echo_path(point,home,hue)
	draw_arc(home,28,0,TAU,32,hue,3)
	sprite(icons[ECHO],home,3,hue)
	preview_radius(point,rules.radius,hue)
	if delay>0:
		draw_arc(point,rules.radius*delay/rules.delay,0,TAU,42,hue,3)
	for e in enemies:
		if recallable(e,point): diamond(e.p-Vector2(0,e.r+9),6,hue)

func draw_return_guide():
	var card=next_card()
	var finish=aim_return(card,saved_rounds())
	var ray=Book.techniques.styles[card]=="贯"
	var hue=PIGMENT[BAIT]
	if ray:
		draw_dashed_line(previous_site,finish,hue,2,9)
		if not subtle: draw_line(previous_site,finish,Color(hue,0.09),decoy.return_fire.half_width*2)
	for foe in return_targets:
		if not ray: draw_dashed_line(previous_site,foe.p,hue,2,9)
		diamond(foe.p-Vector2(0,foe.r+8),6,GOLD)
	return_targets.clear()
	if live_decoy()==null:
		for i in saved_rounds(): diamond(previous_site+Vector2((i-(saved_rounds()-1)*0.5)*16,-40),6,GOLD)

func draw_movement_cards():
	if not deck.is_empty() and saved_rounds()>0: draw_return_guide()
	if next_wire(): draw_wire(throw_site,fuse_target(),false)
	var kind=next_bonus_kind()
	if kind=="crossfire" and not waiting_for_recall():
		var cast=extra_cast(kind)
		echo_path(throw_site,hero,GOLD)
		sprite(icons[THROW],throw_site,3,GOLD)
		preview_at(current(),throw_site,throw_site,Color(GOLD,0.72),ECHO,cast[1])
	elif kind=="recall":
		var target=auto_target(hero,current())
		var mark=cursor if manual else (target.p if target!=null else hero+aim*140)
		draw_recall(cast_point(current(),THROW,mark),previous_site,0)
	for foe in enemies:
		if foe.hp>0 and foe.has("wire"): draw_wire(foe.wire,foe,true)
	var pending=pending_pincer()
	if pending!=null: draw_pincer(pending)
	if not deck.is_empty() and previous_card>=0 and Book.links.by_card[previous_card]=="shadow" and live_decoy()==null:
		draw_arc(previous_site,27,0,TAU,28,GOLD,2)
		if pending==null and hero.distance_to(previous_site)>64:
			sprite(icons[previous_card],previous_site,3,GOLD)
			if not subtle: draw_dashed_line(previous_site,hero,Color(GOLD,0.46),2,10)
			if card_cd<=0 and saved_rounds()==0: mid("E 补招",previous_site.x,previous_site.y-33,15,GOLD,true)
	if dash_primed and dash_cd<=0:
		var dir=dash_heading()
		var end=dash_end(dir)
		draw_dashed_line(hero,end,Color(MINT,0.6),2,6)
		for i in 2:
			var tip=end-dir*i*9
			for s in [-1,1]: draw_line(tip,tip-dir.rotated(s*0.74)*12,MINT,3)
		if dash_plus: draw_arc(hero,31,0,TAU,24,MINT,2)
	if thread_corner!=null:
		var a=thread_corner
		diamond(a,15,INK)
		diamond(a,11,MINT)
		diamond(a,6,INK)
		if thread_anchor==null:
			draw_dashed_line(a,hero,Color(MINT,0.65),2,9)
			return
		if absf((thread_anchor-a).cross(hero-a))>1:
			draw_colored_polygon(PackedVector2Array([a,thread_anchor,hero]),Color(PIGMENT[SILK],0.16 if card_cd<=0 else 0.085))
		for endpoint in [thread_anchor,hero]:
			draw_line(a,endpoint,Color(MINT,0.065),2*silk.width)
			draw_dashed_line(a,endpoint,MINT,2,10)
	if thread_anchor==null: return
	var col=PIGMENT[SILK]
	var p=thread_anchor
	var ready=card_cd<=0
	if p.distance_squared_to(hero)>1.0:
		draw_line(p,hero,Color(col,0.12 if ready else 0.055),2*silk.width)
		draw_dashed_line(p,hero,Color(col,0.95 if ready else 0.53),2,9)
		for i in 3:
			diamond(p.lerp(hero,fposmod(elapsed*0.46+i/3.0,1.0)),4,col)
		if thread_plus:
			var center=silk_center()
			draw_arc(center,15,0,TAU,16,col,2)
			diamond(center,6,WHITE)
	draw_arc(p,16+2*sin(elapsed*6),0,TAU,24,col,2)

func draw_elite_field():
	if not hunt.active(): return
	if hunt.route==1:
		var p=hunt.foe.p
		for ally in hunt.links:
			if ally.hp<=0 or p.distance_to(ally.p)>Hunt.WARD_RADIUS: continue
			draw_line(p,ally.p,INK,5)
			draw_line(p,ally.p,Color(Hunt.GOLD,0.84),2)
			diamond(p.lerp(ally.p,fposmod(elapsed,1.0)),5,Hunt.GOLD)
			draw_arc(ally.p,ally.r+7,0,TAU,12,Color(Hunt.GOLD,0.9),2)
			diamond(ally.p-Vector2(0,ally.r+7),4,Hunt.GOLD)
	elif hunt.snare>0: draw_thorns(true)

func draw_thorns(live):
	var a=hunt.ends[0]
	var b=hunt.ends[1]
	var normal=a.direction_to(b).orthogonal()
	var col=RED if live or not hunt.foe.lured else MINT
	var size=Hunt.WIDTH
	var remaining=hunt.snare/Hunt.THORNS if live else hunt.foe.windup/Hunt.CAST
	draw_line(a,b,Color(col,0.26 if live else 0.12),size*2)
	if not live:
		draw_dashed_line(hunt.foe.p,a.lerp(b,0.5),Color(col,0.75),2,8)
		draw_dashed_line(a,b,col,3,10)
	for s in [-1,1]:
		var shift=normal*size*s
		draw_line(a+shift,b+shift,INK,4)
		draw_line(a+shift,b+shift,col,2)
		var start=a if s==1 else b
		draw_line(start+shift,start.lerp(a.lerp(b,0.5),remaining)+shift,WHITE,3)
		if live:
			var count=maxi(2,int(a.distance_to(b)/22))
			for i in count:
				var frac=(0.5+i)/count
				var root=a.lerp(b,frac)
				var tip=root+shift*(0.89+0.1*sin(elapsed*13+i))
				draw_colored_polygon(PackedVector2Array([root+normal.orthogonal()*7,root-normal.orthogonal()*7,tip]),RED)
				diamond(tip,2,GOLD)
	for p in [a,b]:
		diamond(p,15,INK)
		diamond(p,11,col)
		diamond(p,5,WHITE)
	if live: draw_line(a,b,Color("ffcf92"),3)

func draw_post_guide(post,dir):
	post_hint=""
	post_ready=post!=null
	if not STAG in pair: return
	if post==null:
		for z in zones:
			if z.k=="post" and z.get("charged",false):
				post_hint="向金顶雷柱冲刺放电"
				break
		return
	var finish=surge_end(post.p,dir)
	# Keep red danger lanes distinct from a friendly parry preview.
	var col=GOLD if current()==FOX else HUES[current()]
	post_hint="穿柱 · "+SURGE_NAMES[current()]
	draw_dashed_line(hero,post.p,GOLD,3,6)
	draw_arc(post.p,surge.trigger_radius,0,TAU,36,GOLD,3)
	draw_line(post.p,finish,Color(col,0.16),surge.half_width*2)
	for signum in [-1,1]:
		var side=dir.orthogonal()*signum
		draw_dashed_line(post.p+side*surge.half_width,finish+side*surge.half_width,Color(col,0.83),2,9)
		draw_line(finish,finish-dir*17+side*12,GOLD,3)

func draw_relay(post):
	var feed=sample_relay(hero,post)
	relay_hint="接力 · 可截弹"
	relay_color=MINT
	draw_dashed_line(hero,post,Color(MINT,0.68),2,7)
	if feed!=null:
		var cold=feed.element==ICE
		relay_color=HUES[CROW] if cold else FLAME
		relay_hint=("接力传霜" if cold else "接力传火")+" · 可截弹"
		draw_dashed_line(feed.point,post,relay_color,4,8)
		diamond(feed.point,10,INK)
		diamond(feed.point,7,relay_color)
		if not subtle:
			for i in 3:
				diamond(feed.point.lerp(post,fposmod(elapsed*1.15+i/3.0,1)),4,WHITE)
	diamond(post-Vector2(0,44),8,relay_color)

func draw_fire_guide():
	fire_hint=""
	fire_aligned=false
	if current() not in [WOLF,CROW]: return
	var left=elements_tool.fire_time
	for z in zones:
		if z.k=="wall": left=maxf(left,z.t)
	if left<=0: return
	var w=next_weapon()
	var half=int(w.count/2)
	for i in range(-half,half+1):
		var dir=aim.rotated(i*w.spread)
		var point=fire_crossing(hero,hero+dir*w.reach)
		if point==null: continue
		fire_aligned=true
		if not manual or i!=0: continue
		var start=point if point.distance_to(hero)>40 else hero+dir*40
		var end=hero+dir*minf(w.reach,hero.distance_to(start)+172)
		draw_dashed_line(start,end,Color(GOLD,0.82),3,7)
		diamond(start,8,GOLD)
		diamond(start,4,INK)
	var hint="回射穿过火路" if elements_tool.fire_time>0 else "穿过火墙可点燃"
	if fire_aligned: hint="穿火分叉叠霜" if current()==CROW else "穿火跳弹点燃"
	fire_hint=hint+"  %.1f 秒"%left

func draw_fight():
	draw_texture_rect(COURT if queen and boss!=null else FOREST,SCREEN,false)
	if mirror!=null: mirror_art.ground(self)
	elif glade.active:
		glade_art.floor_art(self)
		if wisp.active: wisp_art.ground(self)
	elif ferry.active: ferry_art.floor_art(self)
	elif not bell_roads.is_empty(): bell_art.floor_art(self)
	elif outpost.active: post_art.floor_art(self)
	elif wire.active: wire_art.floor_art(self)
	elif road_id()==STAR: star_art.floor_art(self)
	elif reed.active:
		reed_art.ground(self)
		if glint.active: glint_art.ground(self)
	elif cave.active: cave_art.floor_art(self)
	elif stage.id: route_art.floor_art(self)
	if bell_kind==CAVE: bell_echo.draw(self)
	if valve.active: valve_art.floor_art(self)
	if shaken>0 and shake_on: draw_set_transform(Vector2(3*sin(elapsed*187),3*cos(elapsed*129)))
	if wire.phase!="idle": wire_art.ground(self)
	if burrow.active: burrow_art.ground(self)
	if crab.shelled: crab_art.shelter(self)
	if bell_post.active: post_art.machine(self,bell_post)
	elif outpost.active: post_art.machine(self)
	if preparing_lane():
		var lane=bell_lanes.preview(self,next_bell(),boss.p)
		draw_rect(lane,Color(MINT,0.08))
		draw_rect(lane,Color(MINT,0.65),false,2)
	for p in drops:
		diamond(p,8,Color("1f7ebc66"))
		diamond(p,4,Color("68e1ff"))
	draw_hare_route()
	for z in zones: draw_area(z)
	elements_tool.draw(self)
	if wind_evo.kind!=0: wind_evo_art.draw(self)
	if free_build.active and free_build.stage>0 and card_cd<=0 and next_card()==WIND:
		draw_wind_path()
	var heading_dir=dash_heading()
	var charged_post=dash_post(heading_dir)
	draw_post_guide(charged_post,heading_dir)
	draw_fire_guide()
	if bond.enabled and bond.ready and dash_cd<=0: resonance_art.preview(self,heading_dir)
	draw_movement_cards()
	draw_elite_field()
	if trial_day and trial.open(elapsed): draw_site()
	var route=[hero,null]
	relay_hint=""
	if current()==STAG:
		var reach=next_weapon().get("reach",ARC_REACH)
		if manual: route=manual_arc(hero,aim,reach)
		else:
			var target=auto_target(hero,current())
			if target!=null:
				var source=auto_relay(hero,target)
				if source.distance_to(target.p)<reach: route=[source,target]
		if route[0]!=hero: draw_relay(route[0])
	if glint.active: glint_art.fire_guide(self,route[1])
	if not raid.is_empty(): draw_raid()
	# A lethal switch can freeze the frame before the next simulation cleanup.
	for e in enemies:
		if e.hp>0: draw_monster(e)
	if thread_anchor!=null and (card_cd<=0 or thread_corner!=null):
		for e in enemies:
			if e.hp<=0 or not on_thread(e): continue
			var hue=PIGMENT[SILK]
			draw_arc(e.p,e.r+6,0,TAU,24,Color(hue,0.75),2)
			if thread_corner!=null:
				var tip=e.p-Vector2(0,e.r+13)
				diamond(tip,8,INK)
				diamond(tip,5,hue)
	var has_reaction=false
	for f in effects:
		if f.k=="reaction": has_reaction=true
		else: draw_effect(f)
	if has_reaction:
		for f in effects:
			if f.k=="reaction": draw_effect(f)
	if wind_evo.kind==wind_evo.DRAGON: wind_evo_art.head(self)
	if blade.phase!="idle": blade_art.draw(self)
	elif card_cd<=0 and free_build.blade_ready(self): draw_blade_aim()
	# Keep the player's volley beneath enemy warnings and incoming shots.
	for b in shots:
		if b.mask>=0:
			var heavy_shot=b.mask in [CROW,WOLF] and forms[b.mask]==2
			if b.heated:
				var tail=b.p-b.v*0.068
				draw_line(b.p,tail,FLAME,8 if not subtle else 5)
				draw_line(b.p,tail.lerp(b.p,0.2),GOLD,4)
				diamond(b.p,10,FLAME)
			draw_line(b.p,b.p-b.v*(0.06 if heavy_shot else 0.035),HUES[b.mask],9 if heavy_shot else 5)
			if heavy_shot: draw_line(b.p,b.p-b.v*0.046,WHITE,3)
			diamond(b.p,5,WHITE)
	if card_cd<=0 and next_card()==FUSE:
		var victim=fuse_target()
		if victim!=null: draw_fuse_lock(victim)
	if manual:
		if hero.distance_to(cursor)>40 and route[0]==hero:
			draw_dashed_line(hero+aim*40,cursor,Color("fff7d988"),1,7)
		var w=next_weapon()
		if current() in [WOLF,CROW] and w.get("radial",false):
			for i in int(w.count):
				var ray=aim.rotated(i*w.spread)
				draw_line(hero+ray*45,hero+ray*110,Color(GOLD,0.5),2)
		elif current()==WOLF or (current()==CROW and w.count>1):
			for s in [-1,1]:
				var side=aim.rotated(s*int(w.count/2)*w.spread)
				draw_dashed_line(hero+side*44,hero+side*w.reach,Color(GOLD,0.39),2,9)
		if current()==STAG and w.beam and route[1]!=null:
			var path=Armory.beam_path(enemies,route[0],route[1],w.get("reach",ARC_REACH),w)
			draw_dashed_line(route[0],path.end,HUES[STAG],2,9)
		if card_cd<=0: draw_preview()
		if route[1]!=null:
			var enemy=route[1]
			draw_arc(enemy.p,enemy.r+6,0,TAU,22,HUES[STAG],2)
			if route[0]!=hero: draw_dashed_line(route[0],enemy.p,HUES[STAG],2,5)
	card_art.draw(self)
	if brute.foe!=null: brute_art.overlay(self)
	if burrow.active: burrow_art.overlay(self)
	if wire.phase!="idle": wire_art.overlay(self)
	if coil.foe!=null: coil_art.overlay(self)
	if star.active: star_art.overlay(self)
	if bell_kind==STAR: star_art.meteor(self,bell_star.p,bell_star.radius,bell_star.progress,bell_star.locked)
	if glint.active: glint_art.overlay(self)
	if reed.active: reed_art.overlay(self)
	if cave.active: cave_art.overlay(self)
	if thief.active: thief_art.overlay(self)
	if valve.foe!=null: valve_art.overlay(self)
	if traits.guard_time>0: pair_ui.fox_guard(self)
	if queen and boss!=null: draw_web()
	if mirror!=null: mirror_art.overlay(self)
	if glade.active: glade_art.overlay(self)
	if ferry.active: ferry_art.overlay(self)
	if lamp.foe!=null: lamp_art.overlay(self)
	var guard=null
	for e in enemies:
		if e.hp>0 and e.has("crab") and e.crab_phase!="chase": crab_art.warning(self,e)
		if e.hp<=0 or (e.windup<=0 and e.charge<=0): continue
		if e.has("slam"): guard=e
		else: draw_warning(e)
	if guard!=null: draw_warning(guard)
	var fox_ready=card_cd<=0 and current()==FOX
	var guard_move=Book.technique(FOX,next_card()) if fox_ready else null
	var aid=[]
	if fox_ready and next_bonus_kind() in ["shadow","rear","crossfire"]:
		aid=extra_cast(next_bonus_kind())
	var protect=hero
	var slash_ready=fox_ready and (free_build.active or Book.instant(next_card()) or hare.charges>0)
	var dual_guard=fox_ready and next_card()==THROW and deck[slot]==awake
	if fox_ready and next_card()==THROW:
		var near=auto_target(hero,current())
		protect=cast_point(FOX,THROW,cursor if manual else (near.p if near!=null else hero+aim*140))
	coil_warning=""
	spark_warning=""
	cave_parry_ready=false
	reed_parry_ready=false
	var mirror_arrow=reed.phase=="fly" and not reed.claimed
	if fox_ready and (cave.phase=="fly" or mirror_arrow):
		var site=reed.p if mirror_arrow else cave.p
		var ready_here=slash_ready and in_technique(guard_move,protect,aim,site)
		if dual_guard: ready_here=ready_here or in_technique(guard_move,hero,aim,site)
		if not aid.is_empty(): ready_here=ready_here or in_technique(guard_move,aid[0],aid[1],site)
		if ready_here:
			reed_parry_ready=mirror_arrow
			cave_parry_ready=not mirror_arrow
			draw_arc(site,28,0,TAU,20,INK,6)
			draw_arc(site,28,0,TAU,20,GOLD,3)
	for b in shots:
		if b.mask<0:
			if b.get("gold_tail",false):
				draw_line(b.p,b.p-b.v*0.13,GOLD,6)
				draw_line(b.p,b.p-b.v*0.1,WHITE,2)
			var can_counter=current()==FOX and charged_post!=null and on_surge(charged_post.p,surge_end(charged_post.p,heading_dir),b.p)
			var parry=slash_ready and in_technique(guard_move,protect,aim,b.p)
			if dual_guard: parry=parry or in_technique(guard_move,hero,aim,b.p)
			if not aid.is_empty(): parry=parry or in_technique(guard_move,aid[0],aid[1],b.p)
			if can_counter or parry:
				draw_arc(b.p,14,0,TAU,12,INK,4)
				draw_arc(b.p,14,0,TAU,12,GOLD,2)
			if b.has("lamp_spark"):
				lamp_art.spark(self,b)
				if next_card()==WIND and card_cd<=0 and b in wind_counter.preview(self):
					spark_warning="按 E 聚风卷回亮弹"
				elif parry and spark_warning.is_empty(): spark_warning="按 E 弹反亮弹"
				continue
			if b.has("heavy_coil"):
				coil_art.shot(self,b)
				if next_card()==WIND and card_cd<=0 and b in wind_counter.preview(self):
					coil_warning="现在按 E · 卷回重弹引爆"
				elif parry: coil_warning="现在按 E · 弹回重弹"
				elif can_counter: coil_warning="空格穿柱 · 弹回重弹"
				elif (hero-b.p).dot(b.v)>0:
					coil_warning="重弹袭来 · 横移躲开"
					if current()==WOLF and card_cd<=0 and deck.is_empty(): coil_warning="朝来弹按 E 立火墙 · 或横移躲开"
				continue
			draw_circle(b.p,12,Color("ff11365e"))
			draw_circle(b.p,10,INK)
			draw_circle(b.p,8,RED)
			diamond(b.p,5,WHITE)
	actor(current(),hero,aim,Color(1,1,1,0.52 if invul>0 and not subtle and int(elapsed*16)%2 else 1.0))
	if borrowed.left>0:
		for i in borrowed.left:
			var dot=hero+Vector2((i-(borrowed.left-1)*0.5)*13,30)
			diamond(dot,7,INK)
			diamond(dot,5,HUES[borrowed.source])
	# Keep stored bullets visible when a charging foe overlaps the decoy.
	var trap=live_decoy()
	if trap!=null:
		var row=51 if trap.p.y<126 else -51
		for i in int(decoy.capacity):
			var pip=trap.p+Vector2((i-(decoy.capacity-1)*0.5)*18,row)
			diamond(pip,9,INK)
			diamond(pip,6,GOLD if i<trap.caught else BLUE)
	if hit_left>0 and hit_dir!=Vector2.ZERO:
		var angle=hit_dir.angle()
		var fade=minf(hit_left*5,1)
		draw_arc(hero,41,angle-0.5,angle+0.5,14,Color(INK,fade),9)
		draw_arc(hero,41,angle-0.5,angle+0.5,14,Color(RED,fade),5)
		var edge=hero+hit_dir*44
		var wing=hit_dir.orthogonal()*8
		draw_colored_polygon(PackedVector2Array([edge-wing,edge+hit_dir*11,edge+wing]),Color(WHITE,fade))
	if invul>0.27:
		draw_arc(hero,30,-PI/2,TAU*invul/1.05-PI/2,38,WHITE,2)
	if current()==FOX:
		for i in 3:
			diamond(hero+Vector2((i-1)*11,32),4,GOLD if combo%3==2 else (HUES[FOX] if i<combo%3 else BLUE))
	if card_cd<=0: diamond(hero-Vector2(0,36),6,HUES[current()])
	if manual:
		draw_arc(cursor,12,0,TAU,16,WHITE,2)
	draw_set_transform(Vector2.ZERO)
	if flash>0 and not subtle: draw_rect(SCREEN,Color(RED,flash*0.76))
	if mode=="fight": draw_hud(guard.windup if guard!=null and in_slam(guard.slam) else 0.0)

func draw_warning(e):
	if e.has("lamplighter") or e.has("valve") or fixed_caster(e): return
	if e.k==BOSS and bell_kind:
		bell_art.warning(self)
		return
	if e.has("breed"):
		if e.breed=="warden": post_art.warning(self,e)
		else: route_art.warning(self,e)
		return
	if e.k==Hunt.TRAPPER:
		draw_thorns(false)
		return
	if e.has("slam"):
		var p=e.slam
		var r=SLAM_RADIUS
		var inside=in_slam(p)
		var edge=WHITE if inside and e.windup<=0.24 else Color("ffae52")
		var countdown=maxf(1,r*e.windup/SLAM_WINDUP)
		draw_circle(p,r,Color(RED,0.15 if inside else 0.08))
		draw_arc(p,r,0,TAU,48,INK,8)
		draw_arc(p,r,0,TAU,48,RED,4)
		draw_arc(p,countdown,0,TAU,48,INK,5)
		draw_arc(p,countdown,0,TAU,48,edge,2)
		for i in 8:
			var dir=Vector2.from_angle(i*TAU/8)
			for side in [-1,1]:
				draw_line(p+dir*(r-15),p+dir*(r-5)+dir.orthogonal()*side*7,edge,3)
		draw_dashed_line(e.p,p,edge,2,7)
		return
	var urgent=e.windup<0.2
	var edge=Color("ff937c") if urgent else RED
	if e.rays.is_empty():
		var length=e.charge if e.charge>0 else charge_length(e.p,e.dir)
		var dest=e.p+e.dir*length
		var r=e.r+PLAYER_RADIUS
		var perp=e.dir.orthogonal()*r
		var tint=Color(RED,0.29 if urgent else 0.15)
		draw_line(e.p,dest,tint,2*r)
		for signum in [-1,1]:
			draw_line(e.p+perp*signum,dest+perp*signum,Color(INK,0.9),5)
			draw_line(e.p+perp*signum,dest+perp*signum,edge,2)
		var angle=e.dir.angle()
		draw_arc(dest,r,angle-PI/2,angle+PI/2,20,edge,2)
		if length>0:
			draw_dashed_line(e.p,dest,edge,2,10)
			var arrow=e.p.lerp(dest,clampf(1-e.windup/0.74,0.1,1.0))
			for s in [-1,1]: draw_line(arrow-e.dir*10+perp*s*0.27,arrow,WHITE,3)
	else:
		var ring=e.rays.size()>7
		for ray in e.rays:
			var dir=ray.normalized()
			var extent=194 if ring else (405 if e.k==BOSS else 620)
			var start=e.p+dir*e.r
			var end=e.p+dir*extent
			if e.k==2 and not e.has("salvo"): draw_line(start,end,Color(RED,0.10),SHOT_HIT_RADIUS*2)
			draw_dashed_line(start,end,Color(INK,0.9),5,9)
			draw_dashed_line(start,end,Color(edge,1.0 if urgent else 0.85),2,9)
			diamond(e.p+dir*(e.r+18),5,edge)
		if ring:
			var gap=TAU/(e.rays.size()+1)
			for side in [-1,1]:
				draw_line(e.p+e.dir*88,e.p+e.dir*88-e.dir.rotated(side*0.67)*15,MINT,4)
			draw_arc(e.p,122,e.dir.angle()-gap*0.5,e.dir.angle()+gap*0.5,14,MINT,3)

func preview_radius(center,radius,color):
	for i in 32:
		var a=i*TAU/32
		draw_arc(center,radius,a,a+0.105,4,color,2)

func draw_fuse_lock(victim):
	var p=victim.p
	var radius=victim.r+13
	var col=GOLD if victim.mark<=0 else WHITE
	if manual:
		preview_radius(p,fuse.radius,Color(GOLD,0.55))
		if victim.burn>0:
			for enemy in ember_targets(p):
				var tip=enemy.p-Vector2(0,enemy.r+15)
				var chevron=PackedVector2Array([tip+Vector2(-9,-7),tip,tip+Vector2(9,-7)])
				draw_polyline(chevron,INK,8)
				draw_polyline(chevron,HUES[WOLF],4)
				diamond(tip-Vector2(0,10),4,WHITE)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner=p+Vector2(x,y)*radius
			var bracket=PackedVector2Array([corner-Vector2(0,10*y),corner,corner-Vector2(10*x,0)])
			draw_polyline(bracket,INK,5)
			draw_polyline(bracket,col,3)

func blade_destination():
	var target=auto_target(hero,current())
	var mark=cursor if manual else (target.p if target!=null else hero+aim*140)
	return cast_point(current(),THROW,mark)

func draw_blade_aim():
	var mark=blade_destination()
	if not manual and not reed.claimable(): return
	var contact=blade.mirror_crossing(self,mark,hero)
	if not blade.in_time(self,mark,hero,contact,blade.rules.aim): contact=null
	var color=MINT if contact!=null else GOLD
	if manual or contact!=null:
		draw_dashed_line(hero,mark,Color(color,0.7),2,9)
		if contact!=null:
			diamond(contact,12,INK)
			diamond(contact,9,MINT)
			diamond(contact,4,WHITE)
	if hero.distance_to(mark)<24: return
	var dir=mark.direction_to(hero)
	var tip=mark+dir*22
	for s in [-1,1]:
		draw_line(tip,tip-dir.rotated(0.63*s)*13,INK,6)
		draw_line(tip,tip-dir.rotated(0.63*s)*13,color,3)

func draw_wind_path():
	var form=free_build.wind[hand]
	if form==1:
		if manual: preview_radius(hero,wind_evo.rules.shield.radius,Color(MINT,0.75))
		return
	if form!=2: return
	var origin=wind_center()
	var end=wind_evo.landing(self,origin,aim)
	var color=FLAME if free_build.links[hand]==FIRE else MINT
	var axis=origin.direction_to(end)
	if axis!=Vector2.ZERO:
		draw_dashed_line(origin,end,Color(color,0.60 if manual else 0.31),2,10)
		for s in [-1,1]:
			draw_line(end-axis.rotated(s*0.52)*17,end,color,3)
	diamond(end,8,INK)
	diamond(end,5,color)
	if manual: preview_radius(end,wind_evo.rules.dragon.radius,Color(color,0.45))

func draw_preview():
	var next=current()
	var card=next_card()
	var point=cast_point(next,card,cursor)
	var p=point if card==THROW else hero
	var color=Color(HUES[next],0.72)
	if card>=0 and previous_card>=0 and next_bonus_kind() not in ["crossfire","recall"]:
		var effect=Book.link(previous_card)
		var kind=Book.links.by_card[previous_card]
		if effect.has("radius"):
			preview_radius(link_site(next,card,point),effect.radius,Color(GOLD,0.72))
		else:
			var cast=extra_cast(kind)
			preview_at(next,cast[0],cast[0],Color(GOLD,0.68),card,cast[1])
	if card==WIND:
		preview_radius(hero,WIND_REACH,Color(MINT,0.57))
		var center=wind_center()
		for i in 4:
			var dir=Vector2.from_angle(i*PI/2)
			for s in [-1,1]:
				draw_line(center+dir*9,center+dir.rotated(s*0.31)*18,MINT,3)
	elif next==STAG and card==BAIT:
		draw_dashed_line(hero,point,MINT,2,9)
		diamond(point,9,HUES[STAG])
		preview_radius(point,decoy.catch_radius,MINT)
	elif next==STAG and card==THROW and not free_build.blade_ready(self):
		draw_dashed_line(hero,point,color,3,9)
	if card==THROW and deck[slot]==awake:
		preview_at(next,hero,hero,Color(HUES[next],0.4),card)
	if free_build.active or Book.instant(card) or hare.charges>0: preview_at(next,p,point,color,card)

func preview_at(next,p,point,color,card,facing=aim):
	var move=Book.technique(next,card)
	match next:
		CROW,FOX:
			var angle=move.get("half_angle",PI)
			if angle<PI:
				for side in [-1,1]: draw_dashed_line(p,p+facing.rotated(side*angle)*move.radius,color,2,8)
			draw_arc(p,move.radius,facing.angle()-angle,facing.angle()+angle,52,color,2)
		WOLF:
			var wall=fire_wall(p,facing,card)
			var center=wall[0]
			var axis=wall[1]
			draw_dashed_line(center-axis,center+axis,color,4,9)
			for signum in [-1,1]: diamond(center+axis*signum,6,color)
			if glade.active and manual and current()==WOLF and card_cd<=0:
				for i in glade.patches.size():
					var patch=glade.patches[i]
					if grass_fire[i]>0 or grass.touching[i] or not grass.overlaps(self,patch,center,axis): continue
					preview_radius(patch,glade.rules.radius+8,GOLD)
					mid("可点燃",patch.x,patch.y-glade.rules.radius-15,16,GOLD,true)
		STAG:
			diamond(point,10,color)
			preview_radius(point,move.radius,color)

func opening_tip():
	if wave!=0 or trial_day or not guide or trained or swaps>=2: return ""
	if swaps==0 and elapsed<2.6: return "WASD 移动    /    空格冲刺    /    Q 换面    /    E 施法"
	if dash_primed and dash_cd<=0: return "逐影已就绪    /    按空格冲刺，终点再出一招"
	if deck.is_empty(): return "按 E 释放 "+Book.technique(current(),-1).name+"    /    "+Book.techniques.base_tips[current()]
	var name_text=MASKS[current()]+" · "+card_name(deck[slot])
	if queued_card: return "已预备    /    "+name_text
	if card_cd>0: return "用过的牌排到队尾    /    接下来是 "+name_text
	return "按 E 或鼠标右键    →    "+name_text+"    /    "+card_tip(next_card())

func draw_wave_progress():
	mid(wave_info()+"      00:%02d"%ceili(30-elapsed),640,42,24,WHITE,true)
	draw_rect(Rect2(0,62,1280*elapsed/30,3),HUES[current()])

func draw_score():
	if mirror!=null: label("反照  "+str(mirror.reflections),970,41,19,MINT,true)
	else: label("击杀  "+str(kills),970,41,19,WHITE,true)
	if mirror!=null: button(Rect2(1110,11,147,43),"退出  Esc","leave")
	else: button(Rect2(1110,11,147,43),"暂停  Esc","pause")

func draw_hud(slam_left=0.0):
	draw_rect(Rect2(0,0,1280,65),Color("080e20d6"))
	for i in 8: sprite(emblems[3],Vector2(38+i*31,32),3,RED if hp>i else Color("394362"))
	label("攻击 "+str(roundi(power*100))+"%",300,25 if trial_day else 40,18,GOLD,true)
	if trial_day:
		label("灯火  %d / 8"%lit if not boss else "剩余  %d 灯"%(lit-trial.spent),300,51,17,Trial.COLOR,true)
	if boss!=null:
		var title="守钟者   ·   碎钟" if boss_enraged else "守钟者   ·   初鸣"
		if mirror!=null: title="照夜弓主   ·   追月" if boss_enraged else "照夜弓主   ·   引弦"
		if queen: title="织夜女王   ·   逆织" if boss_enraged else "织夜女王   ·   落丝"
		mid(title,640,27,19,GOLD if boss_enraged else WHITE,true)
		draw_rect(Rect2(444,39,392,11),BLUE)
		draw_rect(Rect2(444,39,392*maxf(0,boss.hp)/boss.maxhp,11),RED)
		diamond(Vector2(640,44),6,GOLD)
		if boss.weak>0: mid("易伤 %.1f 秒"%(ceilf(boss.weak*10)/10),490,26,16,MINT,true)
		if boss.mark>0: mid("引信 %.1f 秒"%(ceilf(boss.mark*10)/10),790,26,16,GOLD,true)
		if mirror!=null: mirror_art.hud(self)
		elif queen: draw_web_clock()
		elif bell_kind==WIRE: wire_art.clock(self)
		elif bell_kind:
			var hue=bell_art.TINT[bell_kind]
			mid(BELL_NAMES[bell_kind]+"回响",892,39,18,hue,true)
			draw_rect(Rect2(844,48,94*boss.windup/bell_windup,3),hue)
		elif boss.windup>0:
			var move=["冲锋","扇形齐射","环形弹幕"][boss.pattern%3]
			if boss.lured: move="诱导冲锋" if boss.pattern%3==0 else "诱导齐射"
			mid(move,891,39,18,MINT if boss.lured else WHITE,true)
			draw_rect(Rect2(844,48,94*boss.windup/0.74,3),RED)
		elif next_bell() and boss.pattern%3==2:
			mid("将至 · "+BELL_NAMES[next_bell()],892,40,16,GOLD,true)
		elif boss.charge<=0 and boss.cd<=1.9 and can_lure(boss) and card_cd<=0 and next_card()==BAIT:
			mid("可诱冲锋" if boss.pattern%3==0 else "可诱齐射",891,39,18,MINT,true)
	elif hunt.active():
		var foe=hunt.foe
		var state="金盾 %d"%ceili(hunt.ward) if hunt.ward>0 else "盾已破"
		if hunt.silence>0 and hunt.ward>0: state="断线 %.1f 秒"%hunt.silence
		if hunt.route==2:
			state="追猎中"
			if foe.windup>0: state="封路 %.1f 秒"%foe.windup
			elif hunt.snare>0: state="荆棘 %.1f 秒"%hunt.snare
		mid(Hunt.NAMES[hunt.route]+"    /    "+state+"    /    00:%02d"%ceili(30-elapsed),640,27,18,GOLD,true)
		draw_rect(Rect2(464,39,352,10),BLUE)
		draw_rect(Rect2(464,39,352*foe.hp/foe.maxhp,10),RED)
		if hunt.ward>0 and hunt.silence<=0: draw_rect(Rect2(464,51,352*hunt.ward/Hunt.SHIELD,4),Hunt.GOLD)
	else: draw_wave_progress()
	var show_wisp=wisp.active and not wisp.hint.is_empty() and glade.phase not in ["flank","track","lock","rush"]
	if glade.active and not show_wisp and glade.phase in ["track","lock","stun"] and slam_left<=0:
		var tag={"track":"追踪","lock":"飞扑","stun":"易伤"}[glade.phase]
		mid(tag,896,25,17,RED if glade.phase=="lock" else GOLD,true)
		mid("%.1f 秒"%(ceilf(glade.left*10)/10),896,48,16,WHITE,true)
	if ferry.active and ferry.phase!="idle": ferry_art.clock(self)
	if wire.active and raid.is_empty() and slam_left<=0: wire_art.clock(self)
	if star.active and raid.is_empty() and slam_left<=0: star_art.clock(self)
	if cave.active and raid.is_empty() and slam_left<=0: cave_art.clock(self)
	if thief.active and raid.is_empty() and slam_left<=0: thief_art.clock(self)
	if valve.foe!=null: valve_art.clock(self,raid.is_empty() and slam_left<=0)
	if crab.shelled:
		var safe=crab.protects(hero)
		var seconds=stage.rules[stage.id].warning if stage.warning else stage.rules[stage.id].duration
		mid("壳后避潮" if safe else ("即将涨潮" if stage.warning else "涌潮"),888,26,17,MINT if safe else GOLD,true)
		mid("%.1f 秒"%(ceilf((1-stage.progress)*seconds*10)/10),888,49,16,WHITE,true)
	if slam_left>0:
		var y=39 if raid.is_empty() else 21
		mid("落锤 %.1f 秒"%(ceilf(slam_left*10)/10),891,y,18,GOLD,true)
		draw_rect(Rect2(844,y+7,94,3),BLUE)
		draw_rect(Rect2(844,y+7,94*slam_left/SLAM_WINDUP,3),GOLD)
	if not raid.is_empty():
		var y=39 if slam_left<=0 else 50
		mid(RAID_LABELS[raid.style],891,y,18,RED,true)
		draw_rect(Rect2(844,y+7,94*raid.time/TELEGRAPH,3),RED)
	draw_score()
	draw_rect(Rect2(0,646,1280,74),Color("080e20e6"))
	if free_build.active: free_build_art.hud(self)
	else: draw_deck_hud()
	if hit_left>0:
		var x=1065 if hero.x<275 and hero.y<166 else 38
		box(Rect2(x,74,177,37),PANEL,RED)
		mid("−1    "+last_hit,x+88,99,17,WHITE,true)
	if show_wisp: wisp_art.hud(self)
	elif glade.active and not glade.hint.is_empty():
		var message=glade.hint
		var color=MINT if glade.aligned or glade.phase=="stun" else GOLD
		if glade.aligned and glade.phase in ["track","lock"] and grass_fire[glade.patch_index]>0:
			message="萤草已点燃 · 等影豹撞草引爆"
		if glade.phase in ["track","lock","rush"]:
			var foot=Geometry2D.get_closest_point_to_segment(hero,glade.p,glade.end) if glade.p!=glade.end else glade.p
			if foot.distance_to(hero)<=glade.width and not glade.hit:
				if glade.phase=="track" and glade.aligned:
					message="你在萤草前面 · 退到草后"
					color=GOLD
				if glade.phase!="track":
					message="扑击锁定 · 侧移避开红线"
					color=RED
		draw_encounter_label(message,color)
	elif glade.active and elapsed<2.6:
		draw_encounter_label("让影豹扑进萤草 · 火墙能点燃草丛" if WOLF in pair else "让萤草挡在你和影豹之间",MINT)
	elif lamp.active and lamp.phase=="rest" and lamp.stopped:
		draw_encounter_label(lamp.hint,MINT)
	elif lamp.active and not lamp.hint.is_empty() and lamp.phase in ["approach","guard","aim","stun"]:
		draw_encounter_label(lamp.hint,MINT if lamp.aligned or lamp.broken else (RED if lamp.phase=="aim" else GOLD))
	elif ferry.active and not ferry.hint.is_empty() and announcement<=0:
		ferry_art.hud(self)
	elif lamp.active and not spark_warning.is_empty():
		draw_encounter_label(spark_warning,GOLD)
	elif coil.active and not coil_warning.is_empty():
		draw_encounter_label(coil_warning,GOLD)
	elif coil.active and coil.phase in ["friendly","aim","rest"] and not coil.hint.is_empty():
		draw_encounter_label(coil.hint,RED if coil.phase=="aim" else MINT)
	elif wire.phase!="idle" and not wire.hint.is_empty():
		draw_wire_hint()
	elif star.active and (not star.hint.is_empty() or not burrow.hint.is_empty()):
		draw_star_hint()
	elif reed.active and not reed.hint.is_empty():
		reed_art.hud(self,raid.is_empty() and slam_left<=0)
	elif glint.active and not glint.hint.is_empty(): glint_art.hud(self)
	elif cave.active and (not cave.hint.is_empty() or not brute.hint.is_empty()):
		draw_cave_hint()
	elif bell_kind or preparing_lane():
		draw_bell_hint()
	elif thief.active and not thief.hint.is_empty():
		draw_outpost_hint()
	elif outpost.active and outpost.phase!="idle" and hunt.victory_time<=0 and (outpost.phase!="held" or outpost.fired==1 or announcement<=0):
		draw_outpost_hint()
	elif stage.id and (stage.hint!="" or elapsed<2.75):
		var msg=stage.hint if stage.hint!="" else road_tip(stage.id)
		var color=MINT if stage.id==1 else GOLD
		if valve.active and not valve.hint.is_empty():
			msg=valve.hint
			color=MINT if valve.safe else GOLD
		if crab.active and not crab.hint.is_empty():
			msg=crab.hint
			if not crab.shelled:
				color=GOLD
			elif live_decoy()!=null:
				msg="退潮时假身仍在，就能引开冲撞"
			elif crab.protects(hero):
				msg="冰壳只挡潮水    /    退潮后侧移躲开冲撞"
			else:
				msg="站进青框避潮，或离开亮起的水道"
		var y=593 if hero.y<162 else 105
		var width=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
		mid(msg,640,y,18,color,true)
	elif stage_notice>0 and mirror==null: mid("逆织   ·   下一轮改变收网顺序" if queen else "钟声再起   ·   守钟者狂暴",640,118,22,RED,true)
	elif queen and boss!=null and elapsed<2.4: mid("月下墓园    /    击破发光丝锚，或走青色缺口",640,111,18,WHITE,true)
	elif hunt.victory_time>0: mid("精英已击败   ·   活到幕末复制"+CARDS[collection[hunt.source]],640,118,21,GOLD,true)
	elif trial_day and trial.notice_time>0: mid(trial.notice,640,118,23,GOLD,true)
	elif (not raid.is_empty() and raid.style==BANNER) or elapsed<banner_until:
		var text=banner_notice
		if not raid.is_empty() and raid.style==BANNER:
			text=("留在圈内" if hero.distance_to(raid.entries[0][0])<160 else "进入金圈并停留")+"   %.1f 秒后夺旗    /    刷新技能"%raid.time
		var y=593 if hero.y<160 else 103
		draw_rect(Rect2(380,y-25,520,37),Color("080e20ef"))
		mid(text,640,y,18,MINT if banner_won else GOLD,true)
	elif elapsed<hare.until or (hare.announced and not hare.dispatched and elapsed<hare.config.end):
		var y=598 if hero.y<164 else 103
		var msg=hare.notice if elapsed<hare.until else "站上金线迎击月兔    /    击败它可让两副面具一起出招"
		draw_rect(Rect2(356,y-26,568,38),Color("080e20ea"))
		mid(msg,640,y,18,GOLD,true)
	elif announcement>0 and free_build.active:
		var y=597 if hero.y<168 else 109
		draw_rect(Rect2(415,y-27,450,39),Color("080e20ef"))
		mid(last_card,640,y,21,GOLD,true)
	elif announcement>0 and deck.is_empty():
		var y=597 if hero.y<168 else 109
		mid(last_card+"    /    "+Book.techniques.base_tips[current()],640,y,20,HUES[current()],true)
	elif announcement>0:
		var id=deck[posmod(slot-1,deck.size())]
		var card=collection[id]
		var beat=AWAKE_BEATS[card] if id==awake else CARD_BEATS[card]
		if card==WIND and boss!=null: beat="首领易伤"
		if card==FUSE: beat="普攻 %d 次早爆"%int(Book.actions.ranked_fuse_hits if ranked(FUSE) else Book.actions.fuse_hits)
		if card==SHADE: beat="走出蓝圈夹击" if pending_pincer()!=null else "已夹击"
		var y=597 if hero.y<168 else 109
		draw_rect(Rect2(429,y-28,422,40 if link_notice.is_empty() else 64),Color("080e20df"))
		if not link_notice.is_empty():
			if fresh_link>=0:
				var origin=deck if int(fresh_link/4)==hand else other_deck
				var first=collection[origin[fresh_link%4]]
				var second=card
				var label_text=Book.links[drill_kind(first,second)].label
				mid(CARDS[first]+" → "+CARDS[second]+"    "+label_text+"命中！",640,y+25,17,MINT,true)
			else: mid(link_notice,640,y+25,17,GOLD,true)
		sprite(icons[card],Vector2(458,y-8),3,PIGMENT[card])
		mid(last_card+"    /    "+beat,655,y,18 if hare.joint_cast else 21,GOLD if id==awake or hare.joint_cast else HUES[current()],true)
	elif hare.foe!=null:
		var y=598 if hero.y<164 else 103
		draw_rect(Rect2(373,y-26,534,38),Color("080e20e6"))
		mid("站上金线，攻击或冻结月兔    /    双面齐发 × %d"%int(hare.config.charges),640,y,17,GOLD,true)
	elif hunt.active() and elapsed<2.6:
		mid("金线分担伤害   /   冻结祭司或用聚风断线" if hunt.route==1 else "虚线预警   /   避开荆棘或冲刺穿越",640,118,18,GOLD,true)
	elif trial_day and elapsed<3:
		var tip="靠近金灯，累计停留 0.8 秒或施法点亮" if wave==0 else "抢在窃灯蛾之前点灯，或用假身引开它"
		mid("每次施法消耗一盏灯，雷击守钟者" if boss else tip,640,118,19,GOLD,true)
	elif not free_build.active and not opening_tip().is_empty():
		var msg=opening_tip()
		var w=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		var y=601 if hero.y<165 else 74
		draw_rect(Rect2(640-w/2,y,w,38),Color("080e20db"))
		mid(msg,640,y+26,18,HUES[current()],true)

func draw_deck_hud():
	if bond.enabled: pair_ui.hud(self)
	else:
		sprite(players[current()],Vector2(55,682),3)
		label(MASKS[current()]+"  /  "+weapon(current()).name,96,681,19,HUES[current()],true)
		if borrowed.left>0:
			label("借"+MASKS[borrowed.source]+" · "+MaskPass.rules.effects[borrowed.source].name+" × %d"%borrowed.left,96,659,14,HUES[borrowed.source],true)
	var pending=next_weapon().get("title","")
	var text_x=73 if bond.enabled else 97
	if not pending.is_empty(): label("★ "+pending,text_x,709,15,GOLD,true)
	elif masteries[current()]: label("专精  %d / %d"%[strikes[current()],int(MaskPass.rules.mastery_interval)],text_x,709,15,GOLD)
	elif not relay_hint.is_empty(): label(relay_hint,text_x,709,15,relay_color,true)
	elif fire_hint.is_empty(): label("手动瞄准" if manual else "自动攻击",text_x,709,15,PALE)
	else: label(fire_hint,text_x,709,15,GOLD if fire_aligned else PALE,true)
	if deck.is_empty():
		var m=current()
		sprite(players[m],Vector2(465,682),3)
		label("基础技  ·  无牌",497,670,15,PALE)
		label(Book.technique(m,-1).name,497,697,21,HUES[m],true)
		label(Book.techniques.base_tips[m],675,678,17,WHITE,true)
		label("装牌后可借"+MASKS[pair[1-hand]]+MaskPass.rules.effects[pair[1-hand]].name,675,701,15,PALE)
	elif deck.size()==1:
		label("单牌循环",675,676,17,MINT,true)
		label("再次施放  + "+link_info(next_card(),next_card()).label,675,702,16,GOLD)
	for i in mini(2,deck.size()):
		var x=501+i*226
		var id=deck[(slot+i)%deck.size()]
		var next=current()
		var caption=("下一招" if i==0 else "随后")+" · "+Book.action_name(next,collection[id])
		var opener=opener_name(next,collection[id])
		if hare.charges>i: caption+=" + "+Book.technique(pair[1-hand],collection[id]).name
		elif i==0 and thread_anchor!=null: caption+=" / 收线"
		elif collection[id]==SILK: caption+=" / 留线"
		elif collection[id]==PURSUIT: caption+=" / 补招"
		if not opener.is_empty(): caption+=" ★"
		if deck.size()>1 and hare.charges<=i and not caption.contains("/"):
			var giver=pair[1-hand]
			caption+="  "+MaskPass.rules.effects[giver].name+"×%d"%borrowed.count_for(self,id)
		label(caption,x,667,14,GOLD if hare.charges>i or not opener.is_empty() else (PIGMENT[SILK] if i==0 and thread_anchor!=null else PALE))
		sprite(icons[collection[id]],Vector2(x-35,682),4,PIGMENT[collection[id]])
		label(MASKS[next]+" · "+card_name(id),x,689,18,HUES[next],true)
		var prior=previous_card if i==0 else next_card()
		var bonus=" + "+link_info(prior,collection[id]).label if prior>=0 else ""
		label((AWAKE_BEATS[collection[id]] if id==awake else CARD_BEATS[collection[id]])+bonus,x,709,15,GOLD if prior>=0 else WHITE)
	var ready=card_cd<=BUFFER
	var state="已预备" if queued_card else ("就绪" if card_cd<=0 else ("可预按" if ready else "%.1f"%card_cd))
	if free_card: state="连出 ×2"
	label(("E 技能   " if deck.is_empty() else "E 出牌   ")+state,290,691,18,GOLD if queued_card or free_card else (MINT if ready else PALE),true)
	if ready:
		draw_rect(Rect2(432,651,221,64),GOLD if queued_card else HUES[current()],false,2)
	if thread_anchor!=null:
		var targets=0
		for foe in enemies:
			if foe.hp>0 and on_thread(foe): targets+=1
		var area="网内" if thread_corner!=null else "沿线"
		label(area+"  %d 个目标"%targets,290,667,15,PIGMENT[SILK] if targets else PALE,true)
	elif hare.charges>0: label("双面齐发 × %d"%hare.charges,290,667,15,GOLD,true)
	else:
		var standby=pair[1-hand]
		var reserve_skill=Book.technique(standby,-1).name if other_deck.is_empty() else card_name(other_deck[other_slot])
		label("Q "+MASKS[standby]+" · "+(reserve_skill if mask_cd<=0 else "%.1f 秒"%mask_cd),290,667,15,HUES[standby] if mask_cd<=0 else PALE,true)
	var bait=live_decoy()
	var shadow=pending_pincer()
	if bait!=null:
		var prompt="空格引爆" if dash_cd<=0 else "等冲刺"
		if post_ready: prompt="引爆 + "+SURGE_NAMES[current()]
		if dash_cd>bait.t: prompt="冲刺冷却中"
		label("吸弹 %d/%d   ·   %s   %.1f 秒"%[bait.caught,int(decoy.capacity),prompt,ceilf(bait.t*10)/10],974,667,16,GOLD,true)
		if not deck.is_empty() and saved_rounds()>0: label("或留弹"+return_title(next_card()),1147,691,15,MINT,true)
	elif not deck.is_empty() and saved_rounds()>0:
		var c=next_card()
		label("存弹 × %d    E "%saved_rounds()+("瞄准穿射" if Book.techniques.styles[c]=="贯" else "自动散射"),975,668,16,MINT,true)
	elif shadow!=null:
		label("出圈夹击  %.1f 秒   "%[ceilf(shadow.t*10)/10]+pincer_skills(shadow),975,668,16,PIGMENT[SHADE],true)
	elif waiting_for_recall():
		label("紫圈收拢中   离开紫环",975,668,16,PIGMENT[ECHO],true)
	elif next_bonus_kind()=="crossfire":
		label("瞄准金环   E 从两端夹攻",975,668,16,GOLD,true)
	elif next_bonus_kind()=="recall":
		label("离开紫环   E 把小怪拖回来",975,668,16,PIGMENT[ECHO],true)
	elif next_wire():
		var victim=fuse_target()
		var hint="等敌人出现再按 E 连线"
		if victim!=null:
			var count=0
			for target in enemies:
				if target.hp>0 and on_wire(target,throw_site,victim.p): count+=1
			hint="按住左键选敌    E 点燃 %d 敌"%count
		label(hint,975,668,16,GOLD,true)
	elif thread_corner!=null:
		var tip="走远，再按 E 定粉点" if thread_anchor==null else ("按 E 收网" if card_cd<=0 else "横向走位，围住敌人")
		label(tip,975,668,16,MINT,true)
	elif dash_primed and next_card()==SILK:
		label("先按空格冲刺，留下青点" if dash_cd<=0 else "等冲刺就绪，再留青点",975,668,16,MINT,true)
	elif dash_primed:
		var extra=" + "+post_hint if post_ready else (" · 起点与终点补招" if dash_plus else " · 终点补招")
		label("逐影"+extra,975,668,15,MINT,true)
	elif elements_tool.ice_left>0:
		label("冰晶 × %d   挡弹反冻   %.1f 秒"%[elements_tool.ice_left,elements_tool.ice_time],975,668,16,MINT,true)
	elif elements_tool.fire_time>0:
		label(("沿火路回射" if current() in [WOLF,CROW] else "走位留火") + "   %.1f 秒"%elements_tool.fire_time,975,668,16,FLAME,true)
	elif not post_hint.is_empty():
		label(post_hint,975,668,16,GOLD if post_ready else PALE,true)
	elif bond.enabled and bond.ready:
		label(bond.combo(self).tip,975,668,16,GOLD,true)
	elif bond.enabled and deck.is_empty():
		label("普攻命中 %d 轮，援助点亮共鸣"%int(bond.rules.interval),975,668,16,PALE)
	label("空格 冲刺  "+("%.1f"%dash_cd if dash_cd>0 else "就绪"),975,693,19,MINT if dash_cd<=0 else PALE,true)
	if bond.enabled: pair_ui.dash_label(self,bait!=null and not deck.is_empty() and saved_rounds()>0)
	draw_rect(Rect2(290,696,110*(1-clampf(card_cd/cooldown(),0,1)),3),MINT)
	draw_rect(Rect2(975,701,148*(1-clampf(dash_cd/hunter.dash_cooldown,0,1)),3),MINT)

func preparing_lane():
	return bell_kind==0 and next_bell() in [1,2] and boss!=null and boss.pattern%3==2 and boss.windup<=0

func draw_wire_hint():
	var msg=wire.hint
	if msg.is_empty(): return
	var color=GOLD if wire.phase=="warning" else MINT
	if wire.phase=="live":
		color=PALE if wire.hit else RED
		var foot=Geometry2D.get_closest_point_to_segment(hero,wire.a,wire.b)
		if dash>0: msg="冲刺穿到电索另一侧"
		elif dash_cd>0: msg="冲刺冷却 · 绕过端点或击破架线者" if wire.foe!=null else "冲刺冷却 · 绕过端点"
		elif hero.distance_to(foot)<wire.width: msg="先离开电索，再冲刺穿回去"
		elif wire_art.crossing(self,wire)!=null: msg="空格 · 现在穿索反击"
		else: msg="对准电索，出现青色箭头时冲刺"
	if wire.phase in ["warning","live"]:
		if coil.phase=="march": msg=coil.hint
		if coil.phase=="charge" and dash_cd<=0 and dash<=0: msg="横穿电索让甲卫倒戈 · "+("现在按空格" if wire_art.crossing(self,wire)!=null else "找青色箭头")
		if wire_thread_ready(): msg="牵丝已横跨电索 · 甲卫将倒戈" if coil.phase=="march" else "牵丝已横跨电索 · 通电时自动反击"
		elif thread_anchor!=null and not thread_conducted: msg+="   /   拉丝横跨电索"
		elif wire_post(wire.a,wire.b)!=null: msg+="   /   鸣鹿接力就绪"
	draw_encounter_label(msg,color,wire.a.y<205 and hero.y<547)

func draw_star_hint():
	var msg=star.hint
	var color=RED if star.phase=="lock" else GOLD
	if not burrow.hint.is_empty():
		msg=burrow.hint
		if burrow.phase=="lock": color=RED
		elif burrow.phase in ["rest","stun"]:
			if star.phase=="lock": msg=star.hint
			else: color=MINT
		elif burrow.phase=="track" and star.phase=="track" and not burrow.lured and next_card()==BAIT and card_cd<=0:
			msg="E 留假身引沙引星 · 远离假身"
	if burrow.phase=="lock" and not burrow.aligned:
		if burrow.sealed and star.phase!="lock": color=HUES[CROW]
		elif not burrow.sealed and current()==CROW and deck.is_empty() and card_cd<=0 and in_technique(Book.technique(CROW,-1),hero,aim,burrow.p):
			msg="E 霜环封住破土 · "+("仍要躲红圈" if star.phase=="lock" else "或走出紫圈")
	if wind_on_star() and next_card()==WIND and card_cd<=0:
		if can_drag_burrow(): msg="E 卷沙入红圈 · 立即离圈"
		elif free_build.active and free_build.wind[hand]==2: msg+="   /   E 游龙锁星"
		else: msg+="   /   E 聚怪入圈"
	draw_encounter_label(msg,color)

func draw_cave_hint():
	var y=593 if hero.y<162 else 105
	var msg=cave.hint
	var response=cave.phase in ["return","stun"]
	if brute.phase=="stun":
		msg=brute.hint
		response=true
	elif brute.phase=="guard" and cave.phase=="track":
		if not cave.lured and not cave.aligned: msg="往青圈移动 · 引回声碎甲"
		elif cave.aligned: msg="已对准石柱 · 回声可碎甲"
	elif brute.phase=="guard" and cave.phase=="return":
		msg="回声穿敌 · 击碎晶甲"
	elif brute.phase in ["lock","rush"] or msg.is_empty():
		msg=brute.hint
		response=false
	if cave_parry_ready: msg="赤狐   ·   现在按 E 弹回声波"
	elif cave.aligned and cave.phase in ["lock","fly"] and (hero-cave.end).dot(cave.dir)<=cave.width:
		msg="柱前仍有危险 · 离开红线"
	var width=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
	draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
	mid(msg,640,y,18,MINT if response else GOLD,true)

func draw_bell_hint():
	var msg=""
	var hue=MINT
	if bell_kind==WIRE:
		draw_wire_hint()
		return
	if bell_kind==STAR:
		msg=bell_star.hint
		hue=RED if bell_star.locked else GOLD
	elif bell_kind==CAVE:
		msg="已就位 · 留在青圈反击" if bell_echo.ready(self) else "进入柱后青圈反击，或横移躲开红线"
	elif bell_kind==Outpost.FLAG:
		msg=bell_post.hint
		hue=RED if bell_post.phase=="hostile" else GOLD
		if bell_post.phase=="open": msg+="    %.1f 秒    /    %s  %d%%"%[bell_post.left,post_shot.rules[current()].name,int(bell_post.progress*100)]
	elif bell_kind:
		msg=bell_lanes.hint
		hue=GOLD if bell_lanes.resonant else WHITE
	else:
		var bait=live_decoy()
		var lane=bell_lanes.preview(self,next_bell(),boss.p)
		var aligned=lane==bell_lanes.preview(self,next_bell(),bait.p if bait!=null else hero)
		msg="已对准守钟者，变橙后离开" if aligned else "走进青色区域，变橙后离开"
		if bait!=null: msg="假身已对准守钟者，远离假身" if aligned else "钟声会锁定假身所在的区域"
		msg+="   %.1f 秒"%maxf(0,boss.cd)
	draw_encounter_label(msg,hue)

func draw_encounter_label(msg,hue,below=false):
	var y=614 if below else (593 if hero.y<162 else 105)
	var width=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
	draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
	mid(msg,640,y,18,hue,true)

func draw_outpost_hint():
	var hue=GOLD
	var msg=""
	match outpost.phase:
		"open":
			var tip="占领中  %d%%"%int(outpost.progress*100) if outpost.occupied else "本人或假身进金圈"
			var shot=post_shot.rules[current()]
			msg="%s   ·   %s %s   /   %.1f 秒"%[tip,shot.name,shot.tip,outpost.left]
		"held":
			hue=HUES[outpost.owner]
			msg="援射   "+post_shot.rules[outpost.owner].name+"   ·   "+post_shot.rules[outpost.owner].tip
		"hostile":
			hue=RED
			msg="敌弩锁定    /    侧移躲开红线或弹反"
	if thief.active and not thief.hint.is_empty():
		msg=thief.hint
		hue=MINT if thief.recovered or thief.echo else GOLD
	var y=594 if hero.y<164 else 105
	var width=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
	draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
	mid(msg,640,y,18,hue,true)

func _draw():
	buttons.clear()
	if mode in ["fight","pause","end"]:
		draw_fight()
		if mode!="fight":
			buttons.clear()
			if free_build.active: free_build_art.pause(self)
			else: draw_outcome()
	else:
		menu_back()
		match mode:
			"free_menu": free_build_art.menu(self)
			"free_result": free_build_art.result(self)
			"title": draw_title()
			"ledger": draw_ledger()
			"code": draw_code()
			"daily": draw_daily()
			"fork": draw_fork()
			"replace": draw_replace()
			"pick": draw_picker()
			"help": draw_help()
			"library": draw_library()
			"settings": draw_settings()
			"reward": draw_reward()
			"deck","awaken": draw_deck()
	if save_failed: mid("本地进度写入失败",640,701,16,RED,true)

