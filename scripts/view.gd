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
var king_art=preload("res://scripts/night_king_art.gd").new()
var spider_art=preload("res://scripts/loom_spiders_art.gd").new()
var tomb_art=preload("res://scripts/twin_tomb_art.gd").new()
var bell_tomb_art=preload("res://scripts/bell_tomb_art.gd").new()
var bell_powder_art=preload("res://scripts/bell_powder_art.gd").new()
var resin_art=preload("res://scripts/resin_slope_art.gd").new()
var mist_art=preload("res://scripts/mist_grove_art.gd").new()
var dock_art=preload("res://scripts/sunken_dock_art.gd").new()
var maw_art=preload("res://scripts/moon_maw_art.gd").new()
var drum_art=preload("res://scripts/drum_art.gd").new()
var eclipse_art=preload("res://scripts/eclipse_court_art.gd").new()
var plume_art=preload("res://scripts/feather_hill_art.gd").new()
var bamboo_art=preload("res://scripts/bamboo_art.gd").new()
var mill_art=preload("res://scripts/windmill_art.gd").new()
var lamp_art=preload("res://scripts/lamp_art.gd").new()
var spark_warning=""
var feather_preview=false
var mirror_art=null
var glint_art=preload("res://scripts/glint_art.gd").new()
var reed_art=preload("res://scripts/reed_art.gd").new()
var reed_parry_ready=false
var cave_parry_ready=false
var brute_art=preload("res://scripts/brute_art.gd").new()
var relic_art=preload("res://scripts/star_relic_art.gd").new()
var puppet_art=preload("res://scripts/puppeteer_art.gd").new()
var twin_art=preload("res://scripts/twin_scythe_art.gd").new()
var imprint_art=preload("res://scripts/imprint_art.gd").new()
var alley_art=preload("res://scripts/breach_alley_art.gd").new()
var roller_art=preload("res://scripts/roller_art.gd").new()
var gale_art=preload("res://scripts/gale_pass_art.gd").new()
var marsh_art=preload("res://scripts/storm_marsh_art.gd").new()
var silent_art=preload("res://scripts/silent_hall_art.gd").new()
var market_art=preload("res://scripts/wind_market_art.gd").new()
var river_art=preload("res://scripts/lantern_river_art.gd").new()
var shoal_art=preload("res://scripts/moon_shoal_art.gd").new()
var honey_art=preload("res://scripts/honey_art.gd").new()
var sail_art=preload("res://scripts/tide_sail_art.gd").new()
var cave_art=preload("res://scripts/cave_art.gd").new()
var burrow_art=preload("res://scripts/burrow_art.gd").new()
var star_art=preload("res://scripts/star_art.gd").new()
var coil_art=preload("res://scripts/coil_art.gd").new()
var coil_warning=""
var blade_art=preload("res://scripts/return_blade_art.gd").new()
var wind_evo_art=preload("res://scripts/wind_evolution_art.gd").new()
var growth_art=preload("res://scripts/growth_art.gd").new()
var creature_art=preload("res://scripts/night_creature_art.gd").new()
var creature_cues=preload("res://scripts/night_creature_cues.gd").new()
var bestiary=preload("res://scripts/night_bestiary.gd").new()
var creature_index=5
var night_art=preload("res://scripts/night_art.gd").new()
var night_choice=preload("res://scripts/night_choice.gd").new()
var free_build_art=preload("res://scripts/free_build_art.gd").new()
var stag_art=preload("res://scripts/stag_link_art.gd").new()
var wolf_art=preload("res://scripts/wolf_link_art.gd").new()
var fox_art=preload("res://scripts/fox_link_art.gd").new()
var crow_art=preload("res://scripts/crow_link_art.gd").new()
var guard_art=preload("res://scripts/mirror_guard_art.gd").new()
var saw_art=preload("res://scripts/saw_hall_art.gd").new()
var bridge_art=preload("res://scripts/rope_bridge_art.gd").new()
var ward_art=preload("res://scripts/ward_lantern_art.gd").new()
var briar_art=preload("res://scripts/briar_art.gd").new()
var well_art=preload("res://scripts/gravity_well_art.gd").new()
var lake_art=preload("res://scripts/thin_ice_art.gd").new()
var quarry_art=preload("res://scripts/quarry_art.gd").new()
var pendulum_art=preload("res://scripts/pendulum_art.gd").new()
var lance_art=preload("res://scripts/lance_art.gd").new()
var cart_art=preload("res://scripts/fire_cart_art.gd").new()
var powder_art=preload("res://scripts/powder_store_art.gd").new()
var wire_art=preload("res://scripts/wire_art.gd").new()
var bell_river_art=preload("res://scripts/bell_river_art.gd").new()
var bell_well_art=preload("res://scripts/bell_well_art.gd").new()
var bell_roller_art=preload("res://scripts/bell_roller_art.gd").new()
var bell_alley_art=preload("res://scripts/bell_alley_art.gd").new()
var bell_gale_art=preload("res://scripts/bell_gale_art.gd").new()
var bell_dock_art=preload("res://scripts/bell_dock_art.gd").new()
const BELL_NAMES={262144:"火药",131072:"旋刃",65536:"双生",32768:"沉钟",16384:"逆风",8192:"断垣",4096:"浮灯",2048:"回岩",1024:"引星",512:"照影",256:"矿场",128:"潮帆",64:"铁骑",32:"电索",16:"落星",8:"石窟",1:"涌潮",4:"月弩",2:"炉火"}
var post_art=preload("res://scripts/outpost_art.gd").new()
var tow_art=preload("res://scripts/tide_tow_art.gd").new()
var route_art=preload("res://scripts/route_art.gd").new()
var valve_art=preload("res://scripts/valve_art.gd").new()
var kiln_art=preload("res://scripts/forge_shift_art.gd").new()
var bell_forge_art=preload("res://scripts/bell_forge_art.gd").new()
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
var swap_cue=false
var wire_cue=false
var return_cue=false
var wait_return=false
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
	if OS.has_feature("linux"):
		font=load("res://art/linux_fonts/body.otf")
		heavy=load("res://art/linux_fonts/bold.otf")
		brush=load("res://art/linux_fonts/title.otf")
		var star=load("res://art/linux_fonts/star.ttf")
		font.fallbacks=[star]
		heavy.fallbacks=[star]
	else:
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

func saved_wave():
	if checkpoint.has("night_version"): return "萤火林  "+night_art._clock(checkpoint.elapsed)
	var index=checkpoint.wave*free_build.rules.legs_per_stage+checkpoint.get("leg",0)
	var cycle=checkpoint.get("cycle",0)
	return ("第 %d 轮  "%(cycle+1) if cycle else "")+"第 %d 波"%(index+1)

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
		button(Rect2(163,345,292,57),"继续  "+saved_wave(),"restore",0,title_index==0,0)
		var place="等级 %d"%checkpoint.level if checkpoint.has("night_version") else "本波起点"
		mid(MASKS[checkpoint.pair[0]]+" + "+MASKS[checkpoint.pair[1]]+"    /    "+place,309,427,16,GOLD)
	for i in 3:
		var r=Rect2(163,442+i*63 if saved else 371+i*76,292,54 if saved else 57)
		button(r,["新 的 狩 猎" if saved else "开 始 狩 猎","猎 人 手 册","游 戏 设 置"][i],["free_open","help","settings"][i],0,start+i==title_index,i)
	label("月影猎手    /    试玩版  "+str(ProjectSettings.get_setting("application/config/version")),36,690,15,PALE)
	if best>0: label("最佳猎杀   "+str(best)+("    ·    已通关" if best_win else ""),36,664,17,GOLD)
	button(Rect2(1152,28,98,43),"退出","quit")

func draw_lantern(p,scale_px):
	var palette={"a":Color("883b38"),"b":Trial.COLOR,"c":Color("fff8c4"),"d":Color("f47839"),"e":Color("46213a")}
	var rows=["....bbbbb....","...ba...ab...","...a..b..a...","..bbbbbbbbb..",".aaadddddaaa.","eeeeeeeeeeeee",".abddbbbddba.",".abdbbcbbdba.",".abdbcccbdba.",".abdbcccbdba.",".abdbbcbbdba.",".abddbbbddba.","..aaaaaaaaa..","..bbbbbbbbb..",".....ada.....","......b......",".....ddd.....",".....d.d....."]
	draw_circle(p,scale_px*11,Color(Trial.COLOR,0.09+sin(clock_time*5)*0.025))
	for y in rows.size():
		for x in rows[y].length():
			var key=rows[y][x]
			if key!=".": draw_rect(Rect2((p+Vector2(x-6.5,y-9)*scale_px).round(),Vector2.ONE*scale_px),palette[key])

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
	draw_lantern(p+Vector2(0,-12+sin(elapsed*4)*3),3)
	draw_rect(Rect2(p+Vector2(-51,28),Vector2(102,32)),Color("090e20ec"))
	mid("E 点亮" if inside and card_cd<=0 else ("剩 %.1f 秒"%(ceilf(remaining*10)/10)),p.x,p.y+48,16,col,true)
	draw_rect(Rect2(p+Vector2(-46,52),Vector2(92,4)),BLUE)
	if trial.progress>0: draw_rect(Rect2(p+Vector2(-46,52),Vector2(92*trial.progress/Trial.HOLD,4)),MINT)

func draw_replace():
	box(Rect2(275,191,730,339),PANEL,BLUE)
	mid("开始新的狩猎？",640,260,34,WHITE,true)
	mid("将替换"+saved_wave()+"的本地进度。",640,325,20,PALE)
	mid("最高击杀与设置会保留。",640,362,17,PALE)
	button(Rect2(337,414,294,60),"保留进度  N","title",0,true)
	button(Rect2(651,414,294,60),"开始新局  Y","replace")

func heading(s,hint):
	mid(s,640,83,40,WHITE,true)
	ornament(640,109,165)
	mid(hint,640,151,19,PALE)
	button(Rect2(33,31,112,46),"返回","title")

func draw_help():
	heading("猎人手册","萤火林   ·   守到天亮，生存 20 分钟")
	var rows=[
		["准备","Tab 换搭档，Q 选首发。V 试武器，R 练战斗，T 挑战月角王。"],
		["战斗","WASD 移动，自动普攻。按住左键瞄准，按空格冲刺。"],
		["放技能","按 E 或右键释放上场面具的技能。换面后可用另一副面具的 E。"],
		["搭档出手","普攻每命中 %d 轮，后备自动帮忙，下次冲刺有额外效果。一轮多箭只算一次。"%bond.rules.interval],
		["蓄力箭","霜鸦边走边蓄力，蓄满后下一轮箭的伤害提高 %d%%，自动射出。"%roundi((night.rules.weapons[CROW].charged-1)*100)],
		["蓝晶与红心","捡蓝晶升级，选一项属性，两副面具一起变强。捡红心回血。"],
		["金星","一颗金星选一项面具强化，或按 R 查看 E 技能升级。选定才花费金星。"],
		["试打与续玩","选强化时按 V 试打，Esc 返回。战斗时 Esc 暂停，T 回标题，每分钟自动保存。"]
	]
	for i in rows.size():
		var y=207+i*51
		label(rows[i][0],156,y,20,GOLD,true)
		label(rows[i][1],324,y,19,WHITE)
	button(Rect2(482,611,316,59),"开始狩猎    Enter","free_open",0,true)

func draw_settings():
	heading("游戏设置","设置将保存在本机")
	for i in 5:
		var state=[sound_on,shake_on,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN,subtle,guide][i]
		var text="开启" if state else "关闭"
		button(Rect2(435,181+i*70,410,56),str(i+1)+"    "+["战斗音效","屏幕震动","全屏显示","精简特效","瞄准预览"][i]+"                  "+text,["sound","shake","fullscreen","subtle","guide"][i])
	mid("精简特效减少粒子、残影与闪屏，保留危险预警。",640,561,17,PALE)
	mid("按住鼠标左键瞄准时，显示当前可用的 E 招式范围。",640,590,17,PALE)
	button(Rect2(510,620,260,58),"完成  Enter","title",0,true)

func wave_info():
	if free_build.active: return "第 %d 波   /   "%(free_build.round_index()+1)+wave_name()
	return "第 "+str(wave+1)+" 幕   /   "+wave_name()

func wave_name():
	if wave==2 and hunt.route: return Hunt.NAMES[hunt.route]
	if wave==2 and lance_selected: return "断锋隘"
	if wave==2 and alley_selected: return "断垣巷"
	if wave==2 and roller_selected: return "回岩峡"
	if wave==2 and imprint_selected: return "照影台"
	if wave==2 and cart_selected: return "烽火驿"
	if wave==2 and powder_selected and not trial_day: return "火药库"
	if wave==0 and glade_selected and not trial_day: return "萤火林"
	if wave==0 and tomb_selected and not trial_day: return "双生冢"
	if wave==0 and resin_selected and not trial_day: return "松脂坡"
	if wave==0 and mist_selected and not trial_day: return "雾菇林"
	if wave==0 and drum_selected and not trial_day: return "战鼓岭"
	if wave==0 and eclipse_selected and not trial_day: return "月蚀庭"
	if wave==0 and plumes_selected and not trial_day: return "落羽坡"
	if wave==0 and bamboo_selected and not trial_day: return "听风竹林"
	if wave==0 and mill_selected and not trial_day: return "风车岭"
	if wave==0 and ferry_enabled and not trial_day: return "芦灯渡"
	if wave==3 and dock_selected and not trial_day: return "沉钟渡"
	if wave==3 and maw_selected: return "吞月兽巢"
	if wave==3 and well_selected: return "引星井"
	if wave==3 and lake_selected: return "薄冰湖"
	if wave==3 and quarry_selected: return "碎月矿场"
	if wave==3 and guard_selected: return "藏锋庭"
	if wave==3 and saw_selected and not trial_day: return "旋刃长廊"
	if wave==3 and span_selected and not trial_day: return "悬桥渡口"
	if wave==3 and pendulum_selected: return "悬灯长廊"
	if road_id()==WIRE: return "鸣雷栈道"
	if road_id()==STAR: return "落星荒原"
	if road_id()==REED: return "镜苇滩"
	if road_id()==CAVE: return "回声石窟"
	if wave==1 and sail_selected: return "潮帆港"
	if wave==1 and twin_selected: return "双镰庭"
	if wave==1 and gale_selected and not trial_day: return "逆风峡"
	if wave==1 and marsh_selected and not trial_day: return "雷雨泽"
	if wave==1 and silent_selected and not trial_day: return "静音回廊"
	if wave==1 and market_selected and not trial_day: return "风灯集"
	if wave==1 and river_selected: return "浮灯河"
	if wave==1 and shoal_selected: return "月下浅滩"
	if wave==1 and honey_selected: return "夜蜜花谷"
	if road_id()==Outpost.FLAG: return outpost.rules.name
	if road_id(): return stage.title_for(road_id())
	return "织夜女王" if queen and wave==4 else WAVE_NAMES[wave]

func variant_count():
	return 2 if rematch and pool_size==Book.LEGACY else 4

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

func card_name(id):
	return CARDS[collection[id]]+("Ⅱ" if ranked(collection[id]) else "")+(" +" if id==awake else "")

func road_tip(id):
	if id==WIRE: return "金线预警，变红后冲刺穿索反击，或绕过端点"
	if id==STAR: return "引金圈罩住星占者，变红后撤离反砸它"
	if id==REED and glint_enabled: return "冲刺穿镜，等镜影亮起再用普攻夹击"
	if id==REED: return "冲刺穿过水镜反射来箭，或等红线锁定再侧移"
	if id==CAVE: return "引声撞柱 · 靠近亮柱按 E 让后备面具一起出招"
	if id==Outpost.FLAG and thief_enabled and not hunt.route: return "进金圈夺弩，碰到或击倒盗弩贼追回第二箭"
	if id==Outpost.FLAG: return "人或假身进金圈夺弩，离开红线躲盾冲"
	if id==2 and valve_enabled: return "击倒、冻结或引信断火  ·  双炉亮铜闸时，手瞄关一侧"
	if id==1 and reversal.active: return "左键打金结，移动拖敌入水 · 进青框或离开潮道"
	if id==1 and shell_enabled: return "上下换道或进青框避潮，赤狐、烬狼能碎壳"
	if id==1: return "上下换道躲钩避扑，把怪留在潮水里冻住"
	return "避开亮起的炉排，绕过鼓风匠扇面，抢杀蓄爆的炉芯兽炸敌"

func elite_portrait(index,p,scale_px,tint=Color.WHITE):
	var swing=sin(clock_time*3.6)*scale_px
	sprite(elites[index],p,scale_px,tint)
	if index==0:
		var hand=p+Vector2(10*scale_px,-3*scale_px)
		draw_line(hand,hand+Vector2(scale_px*4,0),GOLD,scale_px)
		draw_line(hand+Vector2(scale_px*4,0),hand+Vector2(scale_px*4+swing,scale_px*5),GOLD,2)
		draw_lantern(hand+Vector2(scale_px*4+swing,scale_px*6),maxi(1,int(scale_px*0.5)))
	else:
		for s in [-1,1]:
			var hand=p+Vector2(s*scale_px*8,scale_px*3+swing)
			var tip=hand+Vector2(s*scale_px*5,-scale_px*7)
			draw_line(hand,tip,INK,scale_px*2)
			draw_line(hand,tip,Hunt.ROSE,scale_px)
			draw_line(tip,tip+Vector2(-s*scale_px*4,scale_px*2),WHITE,scale_px)
			diamond(hand,scale_px*1.4,RED)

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
		if strike>0:
			var w=weapon(FOX)
			swing=blade_angle(0 if w.arc==TAU else count%3,1-strike)
			if w.get("focused",false):
				swing=0.0
				reach+=strike*20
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
	elif e.burn>0 and free_build.ranks.is_empty():
		for i in 4:
			draw_rect(Rect2(p+Vector2(-17+i*9,-22+sin(clock_time*22+i)*6),Vector2(5,12)),HUES[2])
	var tint=Color(2,2,3) if e.ice>0 else Color(1.15,1.15,1.3)
	if e.hurt>0: tint=Color(5,5,5)
	if e.has("knot"):
		draw_knot(e)
		return
	if e.has("king"): king_art.monster(self,e)
	elif e.has("species"):
		var pose=0 if e.ice>0 else int(elapsed*(10 if e.windup>0 else 5)+e.phase)%2
		if e.species=="spider" and e.charge>0:
			var flight=e.charge/night.creatures.by_id.spider.duration
			p.y-=4*creature_cues.jump_lift(self,e)*flight*(1-flight)
		if e.get("snared_until",0)>elapsed: pose=0
		var skin="beetle_open" if e.get("shell_until",0)>elapsed else e.species
		if skin=="reaver":
			if e.windup>0: pose=2
			elif night.creatures.reaver.active() and is_same(night.creatures.reaver.blade.reaver,e): pose=3
		if skin=="bat": creature_art.bat(self,e,p,tint,pose)
		elif skin=="mouse": creature_art.mouse(self,e,p,tint,pose)
		else: creature_art.draw(self,skin,p,3,tint,e.dir.x<0,pose)
		if e.get("wing_order",0)>0: creature_cues.wing_order(self,e)
		if skin=="beetle":
			var face=e.dir.angle()
			var angle=night.creatures.by_id.beetle.angle
			draw_arc(p,e.r+5,face-angle,face+angle,12,INK,6)
			draw_arc(p,e.r+5,face-angle,face+angle,12,GOLD,3)
			if e.get("shell_pair",false) or e.get("brace_until",0)>elapsed:
				draw_arc(p,e.r+10,face-angle*0.75,face+angle*0.75,10,INK,5)
				draw_arc(p,e.r+10,face-angle*0.75,face+angle*0.75,10,GOLD,2)
	elif e.has("crystal"): brute_art.monster(self,e,p,tint)
	elif e.has("burrow"): burrow_art.monster(self,e,p,tint)
	elif e.has("tomb_slot"): tomb_art.enemy(self,e,p,tint)
	elif e.has("bell_striker"): dock_art.enemy(self,e,p,tint)
	elif e.has("maw_beast"): maw_art.enemy(self,e,p,tint)
	elif e.has("astrologer"): well_art.enemy(self,e,p,tint)
	elif e.has("ice_beast"): lake_art.enemy(self,e,p,tint)
	elif e.has("quarry"): quarry_art.enemy(self,e,p,tint)
	elif e.has("mirror_guard"): guard_art.enemy(self,e,p,tint)
	elif e.has("sawyer") and e.k!=BOSS: saw_art.enemy(self,e,p,tint)
	elif e.has("rope_cutter"): bridge_art.enemy(self,e,p,tint)
	elif e.has("pendulum"): pendulum_art.enemy(self,e,p,tint)
	elif e.has("lancer"): lance_art.enemy(self,e,p,tint)
	elif e.has("fire_cart"): cart_art.enemy(self,e,p,tint)
	elif e.has("fire_rat"): powder_art.enemy(self,e,p,tint)
	elif e.has("dismounted"): lance_art.footman(self,e,p,tint)
	elif e.has("coil"): coil_art.monster(self,e,p,tint)
	elif e.has("wirer"): wire_art.monster(self,e,p,tint)
	elif e.has("oracle"): star_art.monster(self,e,p,tint)
	elif e.has("reed_escort"): reed_art.escort(self,e,p,tint)
	elif e.has("reed_archer"): reed_art.monster(self,e,p,tint)
	elif e.has("chime"): cave_art.monster(self,e,p,tint)
	elif e.has("tide_archer"): sail_art.monster(self,e,p,tint)
	elif e.has("twin_scythe"): twin_art.monster(self,e,p,tint)
	elif e.has("scribe"): imprint_art.enemy(self,e,p,tint)
	elif e.has("ram_beast"): alley_art.enemy(self,e,p,tint)
	elif e.has("river_archer"): river_art.enemy(self,e,p,tint)
	elif e.has("eel"): marsh_art.enemy(self,e,p,tint)
	elif e.has("blind_hound"): silent_art.enemy(self,e,p,tint)
	elif e.has("lamp_bandit"): market_art.enemy(self,e,p,tint)
	elif e.has("finfish"): shoal_art.enemy(self,e,p,tint)
	elif e.has("beekeeper"): honey_art.enemy(self,e,p,tint)
	elif e.has("paper_actor"): puppet_art.monster(self,e,p,tint)
	elif e.has("valve"): valve_art.monster(self,e,p,tint)
	elif e.has("thief"): thief_art.monster(self,e,p,tint)
	elif e.has("crab"): crab_art.monster(self,e,p,tint)
	elif e.has("panther"): glade_art.monster(self,e,p,tint)
	elif e.has("loom_spider"): spider_art.monster(self,e,p,tint)
	elif e.has("kite"): mill_art.enemy(self,e,p,tint)
	elif e.has("drummer"): drum_art.enemy(self,e,p,tint)
	elif e.has("moonlit"): eclipse_art.enemy(self,e,p,tint)
	elif e.has("plume_hawk"): plume_art.enemy(self,e,p,tint)
	elif e.has("bamboo_foe"): bamboo_art.enemy(self,e,p,tint)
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
	if marsh.active and not e.has("eel"): marsh_art.contact(self,e,p)
	if e.has("thorn_run"): briar_art.runner(self,e,p)
	if e.has("rank_until") and elapsed<e.rank_until:
		var towards=p.direction_to(hero)
		if towards!=Vector2.ZERO: night.forms.chevron(self,p+towards*(e.r+12),towards,5,FLAME if e.wing else GOLD)
	if e.get("standard",false):
		draw_standard(p+Vector2(-14,-18),GOLD)
		draw_arc(p,31,-PI/2,TAU*e.windup/banner.windup-PI/2,44,GOLD,3)
	if e.has("slam") and e.pattern==0: draw_hammer(e,p)
	if e.mark>0:
		draw_arc(p,e.r+12,-PI/2,TAU*e.mark/fuse.duration-PI/2,32,GOLD,3)
		if e.burn>0:
			for dx in [-12,12]: diamond(p+Vector2(dx,-e.r-17),4,HUES[WOLF])
	if e.k!=BOSS and e.hp<e.maxhp and not e.has("king") and not e.has("hare") and not e.has("astrologer") and not e.has("tomb_slot") and not e.has("bell_striker") and not e.has("maw_beast"):
		draw_rect(Rect2(p.x-15,p.y-e.r-14,30,4),INK)
		draw_rect(Rect2(p.x-15,p.y-e.r-14,30*e.hp/e.maxhp,3),HUES[0] if e.frost else RED)
	if e.burn>0 and not free_build.ranks.is_empty():
		# Keep the flame outside the hurt flash, below the health bar.
		var fire=(p+Vector2(e.r+2,2)).round()
		for i in 3:
			var h=7+(5 if i==1 else 0)
			if not subtle: h+=int(clock_time*21+e.phase+i*2)%5
			var base=fire+Vector2((i-1)*4,0)
			draw_rect(Rect2(base.x-3,base.y-h-1,6,h+2),INK)
			draw_rect(Rect2(base.x-2,base.y-h,4,h),FLAME)
			draw_rect(Rect2(base.x-2,base.y-h*0.45,4,h*0.45),GOLD)
	if e.frost>0 and not free_build.ranks.is_empty():
		var feet=p+Vector2(0,e.r+6)
		for x in [-6,0,6]:
			draw_line(feet+Vector2(x-3,-3),feet+Vector2(x,0),HUES[CROW],2)
			draw_line(feet+Vector2(x,0),feet+Vector2(x+3,-3),HUES[CROW],2)
	elif e.frost>0:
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
			if z.has("night_tower"):
				night.thunder.draw(self,z)
				return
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
			if night.active and z.get("feather_guard",false): creature_cues.feather_guard(self,z)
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
	if f.arc<PI/2:
		# Point and side rails follow the entire narrow hit sector, even with reduced FX.
		var axis=Vector2.from_angle(f.a)
		var point=f.p+axis*f.r
		var root_pos=f.p+axis*(36+t*100)
		draw_line(root_pos,point,Color(f.c,alpha),10)
		draw_line(root_pos,point,Color(WHITE,alpha),3)
		for side in [-1,1]:
			var flank=f.p+Vector2.from_angle(f.a+side*f.arc*0.5)*f.r
			draw_line(f.p.lerp(flank,0.27),flank,Color(f.c,alpha*0.55),2)
			draw_line(point-axis*30+axis.orthogonal()*side*13,point,Color(WHITE,alpha),4)
		return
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

var impact_art=preload("res://scripts/night_impact_art.gd").new()

func draw_effect(f):
	if subtle and f.k in ["trail","cut"]: return
	var t=1-f.t/f.life
	var c=Color(f.c,1-t)
	var p=f.p
	match f.k:
		"critical","carry_fire","grass_ember","arc_fire","flare","chain_label": impact_art.draw(self,f)
		"shell_break": creature_cues.shell_break(self,f,t)
		"frost_fuse": creature_cues.frost_fuse(self,f,t)
		"web_catch": creature_cues.web_catch(self,f,t)
		"heal_cut": creature_cues.heal_cut(self,f,t)
		"tower_cut": creature_cues.tower_cut(self,f,t)
		"reaver_cut": creature_cues.reaver_cut(self,f,t)
		"feather_burst": creature_cues.feather_burst(self,f,t)
		"charge_ember": creature_cues.charge_ember(self,f,t)
		"fox_return_hit": creature_cues.fox_return_hit(self,f,t)
		"sweep_aside": creature_cues.sweep_aside(self,f,t)
		"sweep_grass": creature_cues.sweep_grass(self,f,t)
		"chime_return": creature_cues.chime_return(self,f,t)
		"shatter": impact_art.draw_shatter(self,f,t)
		"grass_shatter": impact_art.draw_grass_shatter(self,f,t)
		"arrow_hit","arrow_turn","arrow_bend": impact_art.draw_arrow(self,f,t)
		"bridge_splash": bridge_art.splash(self,p,t,f.r)
		"keg_burst": kegs.draw_burst(self,f,t)
		"keg_fire": kegs.draw_fire(self,f,t)
		"wall_return": bell_alley_art.counter(self,f,t)
		"river_return": river_art.counter(self,f,t)
		"crow_link": crow_art.feedback(self,f)
		"wolf_link": wolf_art.badge(self,f)
		"stag_link": stag_art.badge(self,f)
		"stag_node": stag_art.node(self,f)
		"wolf_step": wolf_art.ignite(self,f)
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
			if sail.active and sail.foe!=null and absf(x-sail.gate.x)<130 and absf(y-sail.gate.y)<80:
				x=sail.gate.x-sail.dir.x*142
			if y<141 and absf(x-640)<306: y=clampf(p.y+60,164,600)
			# Leave the blast count above a trapped spider readable.
			if uses_night_web() and elapsed-night.snare.caught_at<0.8:
				for patch in glade.patches:
					if absf(x-patch.x)<170 and absf(y-patch.y+66)<62:
						x=clampf(patch.x+190*signf(patch.x-CENTER.x),106,1174)
						break
			if night.active and elapsed-night.creatures.shell_at<night.creatures.by_id.beetle.opening:
				for beetle in enemies:
					if beetle.get("shell_until",0)<=elapsed: continue
					if absf(x-beetle.p.x)<116 and absf(y-beetle.p.y)<90:
						y=beetle.p.y-106 if beetle.p.y>210 else beetle.p.y+103
						break
			if night.king.active:
				# The raised maul reaches higher than ordinary enemy markers.
				y=p.y-114-(0 if subtle else 14*t)
				if y<100 or (absf(x-hero.x)<128 and absf(y-hero.y)<48 and p.y<514):
					y=p.y+82
				if night.king.phase=="hammer":
					var center=night.king.slam
					var margin=night.king.rules.radius+32
					if absf(x-center.x)<margin+92 and absf(y-center.y)<margin:
						y=center.y+margin if center.y<hero.y or center.y<250 else center.y-margin
						if y>610 or absf(y-hero.y)<48: y=center.y-margin if y>center.y else center.y+margin
				y=clampf(y,100,610)
			if plumes.active and plumes.phase in ["warn","sweep"] and not plumes.spots.is_empty():
				var row=plumes.spots[1]
				if absf(y-row.y)<plumes.rules.spacing+45 and absf(x-row.x)<144:
					x=clampf(row.x-plumes.dir.x*150,106,1174)
			if rope_span.active and rope_span.phase in ["warn","gap"] and rope_span.rect.grow_individual(104,24,104,24).has_point(Vector2(x,y)):
				var panel=rope_span.rect
				x=panel.position.x-110 if x<panel.get_center().x else panel.end.x+110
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
		"night_slice": draw_arc(p,f.r*(0.7+0.3*t),f.a-f.arc,f.a+f.arc,24,c,6)
		"night_ring": draw_arc(p,(f.r+f.arc)*0.5,0,TAU,60,Color(c,c.a*0.4),f.r-f.arc)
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
		"hammer_wave": impact_art.draw_hammer_wave(self,f,t)
		"rebound": impact_art.draw_rebound(self,f,t)
		"armor_crash": impact_art.draw_armor_crash(self,f,t)
		"king_star":
			# Already awarded on impact. Follow the hunter even during a dash.
			var u=smoothstep(0.0,1.0,t)
			var sparkle=p.lerp(hero,u)
			sparkle.y-=sin(PI*u)*clampf(minf(p.y,hero.y)-80,0,66)
			if not subtle:
				draw_circle(sparkle,21,Color(GOLD,0.22))
				diamond(sparkle,10+14*sin(PI*u),Color(GOLD,0.3))
			sprite(night_art.stamps[1],sparkle,2.5)
		"king_slam","slam":
			draw_arc(p,f.r,0,TAU,48,c,5)
			for i in 12:
				var dir=Vector2.from_angle(i*TAU/12)
				var end=p+dir*f.r*(0.65+0.25*t if i%2 else 0.5+0.4*t)
				var crack=PackedVector2Array([p+dir*9,end.lerp(p,0.6)+dir.orthogonal()*10,end.lerp(p,0.4),end])
				draw_polyline(crack,c,4)
				diamond(end,4,c)
			if f.k=="king_slam": king_art.impact(self,p,t)
			elif t<0.4: hammer_shape(p-Vector2(0,32),p,true)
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
			var fill=Color(c,0.13*(1-t))
			if is_equal_approx(f.arc,TAU):
				# The full moon has no radial seam. Do not triangulate two coincident edges.
				draw_circle(p,f.r,fill)
			else:
				var points=PackedVector2Array([p])
				for i in 41:
					points.append(p+Vector2.from_angle(f.a-f.arc/2+i*f.arc/40)*f.r)
				draw_colored_polygon(points,fill)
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
	if hunt.route==1: ward_art.draw(self)
	elif hunt.snare>0: draw_thorns(true)

func draw_thorns(live):
	briar_art.draw(self,live)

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
	post_hint="穿柱 · "+surge_name(current())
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
	var web_live=night.web.active(self)
	draw_texture_rect(COURT if queen and boss!=null else FOREST,SCREEN,false)
	if mirror!=null: mirror_art.ground(self)
	elif glade.active:
		if web_live: creature_cues.web_floor(self,night.web)
		glade_art.floor_art(self)
		if uses_night_web(): night_art.web_ground(self)
		if night.king.active: king_art.ground(self)
		if wisp.active: wisp_art.ground(self)
	elif ferry.active: ferry_art.floor_art(self)
	elif mill.active: mill_art.floor_art(self)
	elif tomb.active and bell_kind!=TOMB: tomb_art.floor_art(self)
	elif resin.active: resin_art.floor_art(self)
	elif mist.active: mist_art.floor_art(self)
	elif drum.active: drum_art.floor_art(self)
	elif eclipse.active: eclipse_art.floor_art(self)
	elif plumes.active: plume_art.floor_art(self)
	elif bamboo.active: bamboo_art.floor_art(self)
	elif not bell_roads.is_empty(): bell_art.floor_art(self)
	elif outpost.active: post_art.floor_art(self)
	elif dock.active and bell_kind!=DOCK: dock_art.floor_art(self)
	elif maw.active: maw_art.floor_art(self)
	elif well.active: well_art.floor_art(self)
	elif lake.active: lake_art.floor_art(self)
	elif quarry.active: quarry_art.floor_art(self)
	elif guard.active: guard_art.floor_art(self)
	elif saw.active and bell_kind!=SAW: saw_art.floor_art(self)
	elif rope_span.active: bridge_art.floor_art(self)
	elif pendulum.active: pendulum_art.floor_art(self)
	elif lance.active: lance_art.floor_art(self)
	elif imprint.active: imprint_art.floor_art(self)
	elif cart.active: cart_art.floor_art(self)
	elif powder.active: powder_art.floor_art(self)
	elif wire.active: wire_art.floor_art(self)
	elif road_id()==STAR: star_art.floor_art(self)
	elif reed.active:
		reed_art.ground(self)
		if glint.active: glint_art.ground(self)
	elif cave.active: cave_art.floor_art(self)
	elif sail.active: sail_art.floor_art(self)
	elif twin.active: twin_art.floor_art(self)
	elif alley.active and bell_kind!=ALLEY: alley_art.floor_art(self)
	elif roller.active: roller_art.floor_art(self)
	elif gale.active and bell_kind!=GALE: gale_art.floor_art(self)
	elif marsh.active: marsh_art.floor_art(self)
	elif silent.active: silent_art.floor_art(self)
	elif market.active: market_art.floor_art(self)
	elif river.active: river_art.floor_art(self)
	elif shoal.active: shoal_art.floor_art(self)
	elif honey.active: honey_art.floor_art(self)
	elif stage.id: route_art.floor_art(self)
	if bell_kind==CAVE: bell_echo.draw(self)
	if valve.active: valve_art.floor_art(self)
	if kiln.active: kiln_art.floor_art(self)
	if bell_forge.active: bell_forge_art.floor_art(self)
	if shaken>0 and shake_on: draw_set_transform(Vector2(3*sin(elapsed*187),3*cos(elapsed*129)))
	if wire.phase!="idle": wire_art.ground(self)
	if burrow.active: burrow_art.ground(self)
	if crab.shelled: crab_art.shelter(self)
	# The wolf's persistent walls belong below the tower, its crew and ammo.
	var raised_post=outpost.active and outpost.phase!="idle"
	if raised_post:
		for z in zones:
			if z.k=="wall": draw_area(z)
	if bell_post.active: post_art.machine(self,bell_post)
	elif outpost.active: post_art.machine(self)
	if preparing_lane():
		var lane=bell_lanes.preview(self,next_bell(),boss.p)
		if free_build.active and next_bell()==bell_lanes.FORGE:
			bell_forge_art.preview(self,lane)
		else:
			draw_rect(lane,Color(MINT,0.08))
			draw_rect(lane,Color(MINT,0.65),false,2)
	if night.active: night_art.loot(self)
	for p in drops:
		diamond(p,8,Color("1f7ebc66"))
		diamond(p,4,Color("68e1ff"))
	draw_hare_route()
	if not free_build.ranks.is_empty():
		night.forms.draw(self)
		night.thunder.draw_wire(self)
	for z in zones:
		if not raised_post or z.k!="wall": draw_area(z)
	elements_tool.draw(self)
	if free_build.active:
		partner_attack.draw(self)
		crow_art.fuse(self)
		if wolf_links.pending: wolf_art.fuses(self)
		if fox_links.armed: fox_art.path(self)
		growth.draw(self)
		if not free_build.ranks.is_empty(): night.paths.draw(self)
	if wind_evo.kind!=0: wind_evo_art.draw(self)
	if free_build.active and free_build.tier(hand)>=3 and card_cd<=0 and next_card()==WIND:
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
	if bell_kind==RIVER: bell_river_art.world(self)
	if bell_kind==WELL:
		bell_well_art.draw(self)
		return_stars.draw(self)
	if bell_kind==SAIL or bell_sail.flash>0: sail_art.echo_draw(self)
	if bell_kind==DOCK: bell_dock_art.world(self)
	elif dock.active: dock_art.world(self)
	if maw.active: maw_art.world(self)
	if well.active:
		well_art.draw(self)
		sling.draw(self)
	if lake.active: lake_art.draw(self)
	if quarry.active: quarry_art.draw(self)
	if bell_kind==QUARRY or bell_quarry.flash>0 or bell_quarry.impact_left>0: quarry_art.echo_draw(self)
	if guard.active: guard_art.draw(self)
	if saw.active: saw_art.world(self)
	if rope_span.active: bridge_art.world(self)
	if sail.active: sail_art.draw(self)
	if twin.active: twin_art.draw(self)
	if bell_kind==ROLLER: bell_roller_art.world(self)
	elif roller.active: roller_art.world(self)
	if alley.active:
		if bell_kind==ALLEY: bell_alley_art.world(self)
		else: alley_art.world(self)
		rubble.draw(self)
	if bell_kind==GALE: bell_gale_art.world(self)
	elif gale.active: gale_art.world(self)
	if marsh.active: marsh_art.world(self)
	if silent.active: silent_art.world(self)
	if market.active: market_art.world(self)
	if river.active: river_art.world(self)
	if shoal.active: shoal_art.draw(self)
	if honey.active: honey_art.draw(self)
	if puppet.active: puppet_art.draw(self)
	if relic.active: relic_art.draw(self)
	if lance.active: lance_art.draw(self)
	if imprint.active: imprint_art.draw(self)
	if cart.active: cart_art.draw(self)
	if powder.active: powder_art.world(self)
	if bell_kind==POWDER: bell_powder_art.world(self)
	if spiders.active and spiders.phase!="idle": spider_art.draw(self)
	if mill.active: mill_art.draw(self)
	if tow.active: tow_art.draw(self)
	if bell_kind==TOMB: bell_tomb_art.world(self)
	elif tomb.active: tomb_art.world(self)
	if resin.active: resin_art.world(self)
	if mist.active: mist_art.world(self)
	if drum.active: drum_art.draw(self)
	if eclipse.active: eclipse_art.world(self)
	if plumes.active: plume_art.world(self)
	if bamboo.active: bamboo_art.draw(self)
	# A lethal switch can freeze the frame before the next simulation cleanup.
	var healer=null
	for e in enemies:
		if e.hp<=0: continue
		if e.has("fire_origin"): creature_cues.fire_charge(self,e)
		draw_monster(e)
		if web_live and night.web.catches(self,e): creature_cues.web_feet(self,e.p,e.r,false)
		if e.windup>0 and e.has("patient"): healer=e
	# Draw above the ground shadows but below attacks and warnings.
	if pincer_live(): night_art.pincer_marks(self)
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
		if f.k in ["reaction","critical","chain_label"]: has_reaction=true
		else: draw_effect(f)
	if night.active and elapsed-night.hammer.shock_at<night.thunder.rules.hammer.flash:
		impact_art.draw_hammer_shock(self,night.hammer)
	if has_reaction:
		for f in effects:
			if f.k in ["reaction","chain_label"]: draw_effect(f)
		for f in effects:
			if f.k=="critical": draw_effect(f)
	var marked=night.reactions.opportunity(self)
	swap_cue=marked!=null
	if swap_cue: impact_art.draw_frost_mark(self,marked,night.reactions.armed)
	if wind_evo.kind==wind_evo.DRAGON: wind_evo_art.head(self)
	if fox_links.armed: fox_art.marks(self)
	if blade.phase!="idle": blade_art.draw(self)
	elif card_cd<=0 and free_build.blade_ready(self): draw_blade_aim()
	# Keep the player's volley beneath enemy warnings and incoming shots.
	feather_preview=false
	night_art.begin_arrows()
	if uses_night_arrows():
		for arrow in night.fox_return.active: creature_cues.fox_return(self,arrow)
	for b in shots:
		if b.mask>=0:
			var scale_shot=b.volley.get("scale",1.0)
			var heavy_shot=b.mask in [CROW,WOLF] and (forms[b.mask]==2 or b.weapon.get("focused",false))
			if b.heated:
				var tail=b.p-b.v*0.068
				draw_line(b.p,tail,FLAME,8 if not subtle else 5)
				draw_line(b.p,tail.lerp(b.p,0.2),GOLD,4)
				diamond(b.p,10,FLAME)
			if b.volley.has("arrow_form"):
				night.forms.round_art(self,b)
				continue
			var tail_size=minf(b.v.length()*(0.06 if heavy_shot else 0.035),70.0)
			draw_line(b.p,b.p-b.v.normalized()*tail_size,HUES[b.mask],(9 if heavy_shot else 5)*scale_shot)
			if heavy_shot: draw_line(b.p,b.p-b.v*0.046,WHITE,3)
			if b.mask==CROW and b.volley.has("form"): crow_art.feather(self,b)
			diamond(b.p,5*scale_shot,WHITE)
			if b.weapon.has("shape") or b.has("ember_source") or b.has("grass_ember"): night.forms.round_art(self,b)
			if b.has("grass_frost"): impact_art.draw_frost_pellet(self,b)
		elif uses_night_arrows() and b.has("ember_owner"):
			night_art.ember_arrow(self,b,true)
		elif night.active and b.has("moth_shot"):
			# Draw the predicted impact below hostile telegraphs and red cores.
			var contact=night.fire_guard.preview(self,b)
			if contact!=null:
				feather_preview=true
				creature_cues.feather_target(self,b,contact)
	if card_cd<=0 and next_card()==FUSE:
		var victim=fuse_target()
		if victim!=null: draw_fuse_lock(victim)
	if manual:
		var bent=gale.active and gale.phase not in ["idle","step"] and current() in [WOLF,CROW]
		if not bent and hero.distance_to(cursor)>40 and route[0]==hero:
			draw_dashed_line(hero+aim*40,cursor,Color("fff7d988"),1,7)
		var w=next_weapon()
		if not bent and w.get("focused",false) and current() in [WOLF,CROW]:
			draw_dashed_line(hero+aim*44,hero+aim*w.reach,Color(HUES[current()],0.65),2,9)
		elif w.get("focused",false) and current()==FOX:
			for side in [-1,1]:
				var edge=aim.rotated(side*blade_arc(w,combo)*0.5)
				draw_dashed_line(hero+edge*44,hero+edge*w.reach,Color(GOLD,0.5),2,9)
		elif not bent and current() in [WOLF,CROW] and w.get("radial",false):
			for i in int(w.count):
				var ray=aim.rotated(i*w.spread)
				draw_line(hero+ray*45,hero+ray*110,Color(GOLD,0.5),2)
		elif not bent and (current()==WOLF or (current()==CROW and w.count>1)):
			for s in [-1,1]:
				var side=aim.rotated(s*int(w.count/2)*w.spread)
				draw_dashed_line(hero+side*44,hero+side*w.reach,Color(GOLD,0.39),2,9)
		if current()==STAG and w.beam and route[1]!=null:
			var path=Armory.beam_path(enemies,route[0],route[1],w.get("reach",ARC_REACH),w)
			draw_dashed_line(route[0],path.end,HUES[STAG],2,9)
			if guide and stag_links.form_for(self)==growth.FOCUSED: stag_art.beam(self,route[0],path.hits)
		elif guide and current()==STAG and route[1]!=null and stag_links.form_for(self)==growth.WIDE:
			stag_art.triangle(self,route[0],route[1])
		if guide and current()==FOX and not fox_links.armed: fox_art.sight(self,w)
		if guide and current()==CROW and crow_links.form_for(self)>=0: crow_art.sight(self,w)
		if guide and current()==WOLF and wolf_links.pending==0 and wolf_links.form_for(self)>=0: wolf_art.sight(self,w)
		if guide and card_cd<=0: draw_preview()
		if route[1]!=null:
			var enemy=route[1]
			draw_arc(enemy.p,enemy.r+6,0,TAU,22,HUES[STAG],2)
			if route[0]!=hero: draw_dashed_line(route[0],enemy.p,HUES[STAG],2,5)
	card_art.draw(self)
	# Keep the one live healing link underneath all incoming danger cues.
	if healer!=null: draw_warning(healer)
	if brute.foe!=null: brute_art.overlay(self)
	if burrow.active: burrow_art.overlay(self)
	if hunt.route==1 and hunt.active(): ward_art.overlay(self)
	if bell_kind==RIVER: bell_river_art.overlay(self)
	if bell_kind==WELL:
		bell_well_art.overlay(self)
	if return_stars.flash>0: return_stars.overlay(self)
	if bell_kind==DOCK: bell_dock_art.overlay(self)
	elif dock.active: dock_art.overlay(self)
	if maw.active: maw_art.overlay(self)
	if well.active:
		well_art.overlay(self)
		sling.overlay(self)
	if lake.active: lake_art.overlay(self)
	if quarry.active: quarry_art.overlay(self)
	if bell_kind==QUARRY or bell_quarry.flash>0: quarry_art.echo_overlay(self)
	if pendulum.active: pendulum_art.draw(self)
	if wire.phase!="idle": wire_art.overlay(self)
	if coil.foe!=null: coil_art.overlay(self)
	if relic.active: relic_art.overlay(self)
	if star.active: star_art.overlay(self)
	if bell_kind==STAR: star_art.meteor(self,bell_star.p,bell_star.radius,bell_star.progress,bell_star.locked)
	if glint.active: glint_art.overlay(self)
	if reed.active: reed_art.overlay(self)
	if cave.active: cave_art.overlay(self)
	if bell_kind==SAIL or bell_sail.flash>0: sail_art.echo_overlay(self)
	if sail.active: sail_art.overlay(self)
	if twin.active: twin_art.overlay(self)
	if bell_kind==ROLLER: bell_roller_art.overlay(self)
	elif roller.phase=="stun": roller_art.overlay(self)
	if bell_kind==ALLEY: bell_alley_art.overlay(self)
	elif alley.active: alley_art.overlay(self)
	if gale.active:
		if bell_kind==GALE: bell_gale_art.overlay(self)
		else: gale_art.overlay(self)
		drift.draw(self)
	if marsh.active: marsh_art.overlay(self)
	if silent.active: silent_art.overlay(self)
	if market.active: market_art.overlay(self)
	if saw.active: saw_art.overlay(self)
	if rope_span.active: bridge_art.overlay(self)
	if river.active: river_art.overlay(self)
	if shoal.active: shoal_art.overlay(self)
	if honey.active:
		honey_sting.overlay(self)
		honey_art.overlay(self)
	if puppet.active: puppet_art.overlay(self)
	if imprint.active: imprint_art.overlay(self)
	if cart.active: cart_art.overlay(self)
	if powder.active: powder_art.overlay(self)
	if bell_kind==POWDER: bell_powder_art.overlay(self)
	if spiders.active and spiders.phase!="idle": spider_art.overlay(self)
	if mill.active: mill_art.overlay(self)
	if tow.active: tow_art.overlay(self)
	if bell_kind==TOMB: bell_tomb_art.overlay(self)
	elif tomb.active: tomb_art.overlay(self)
	if resin.active: resin_art.overlay(self)
	if mist.active: mist_art.overlay(self)
	if drum.active: drum_art.overlay(self)
	if eclipse.active: eclipse_art.overlay(self)
	if plumes.active: plume_art.overlay(self)
	if bamboo.active: bamboo_art.overlay(self)
	if thief.active: thief_art.overlay(self)
	if valve.foe!=null: valve_art.overlay(self)
	if kiln.active: kiln_art.overlay(self)
	if bell_forge.active: bell_forge_art.overlay(self)
	if traits.guard_time>0: pair_ui.fox_guard(self)
	if queen and boss!=null: draw_web()
	if mirror!=null: mirror_art.overlay(self)
	if glade.active:
		glade_art.overlay(self)
		if night.active: glade_art.fox_counter(self)
		if grass_wire.active: glade_art.wire_burst(self)
	if night.king.active: king_art.warning(self)
	if ferry.active: ferry_art.overlay(self)
	if lamp.foe!=null: lamp_art.overlay(self)
	# Show the tracking path before windup. Other live warnings stay on top.
	if night.clash.active(): impact_art.draw_clash(self,night.clash)
	elif night.clash.phase=="break" and night.clash.left>0: impact_art.broken_armor(self,night.clash)
	var slam_guard=null
	night_art.hammer_shell_ready=false
	wire_cue=false
	wait_return=false
	for e in enemies:
		if e.k==2 and e.has("fox_lane") and e.hp>0 and e.windup>0 and e.pattern==0 and not e.lured: wait_return=true
		if e.hp>0 and e.windup<=0 and e.has("tower_target"): creature_cues.tower_lure(self,e)
		if e.hp>0 and e.get("shell_until",0)>elapsed: creature_cues.open_shell(self,e)
		if e.hp>0 and e.get("snared_until",0)>elapsed: creature_cues.snared(self,e)
		if e.hp>0 and e.has("duo_order"): creature_cues.double_charge(self,e)
		if e.hp>0 and e.has("crab") and e.crab_phase!="chase": crab_art.warning(self,e)
		if e.hp<=0 or (e.windup<=0 and e.charge<=0) or is_same(e,healer): continue
		if e.has("slam"): slam_guard=e
		else: draw_warning(e)
	if slam_guard!=null: draw_warning(slam_guard)
	if uses_night_arrows(): night_art.draw_arrow_cut(self)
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
		protect=aimed_point(THROW,near)
	coil_warning=""
	spark_warning=""
	return_cue=false
	cave_parry_ready=false
	reed_parry_ready=false
	var mirror_arrow=reed.phase=="fly" and not reed.claimed
	if mirror_arrow and fox_ready and reed.can_route(self,next_card(),reed_cast_point()):
		mirror_arrow=false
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
			if b.has("wing_source"): creature_cues.wing_tail(self,b)
			if b.get("gold_tail",false):
				draw_line(b.p,b.p-b.v*0.13,GOLD,6)
				draw_line(b.p,b.p-b.v*0.1,WHITE,2)
			var can_counter=current()==FOX and charged_post!=null and on_surge(charged_post.p,surge_end(charged_post.p,heading_dir),b.p)
			var parry=slash_ready and in_technique(guard_move,protect,aim,b.p)
			if b.has("fox_lane") and b.t>0 and (hero-b.p).dot(b.v)>0: wait_return=true
			if parry and returnable_arrow(b) and night.fox_return.active.size()<night.fox_return.rules.cap and (next_card()!=WIND or b not in wind_counter.preview(self)):
				return_cue=true
				creature_cues.fox_return_ready(self,b)
			if dual_guard: parry=parry or in_technique(guard_move,hero,aim,b.p)
			if not aid.is_empty(): parry=parry or in_technique(guard_move,aid[0],aid[1],b.p)
			if b.has("reaver"):
				creature_cues.reaver_blade(self,b)
				if not b.spent and (can_counter or parry):
					draw_arc(b.p,18,0,TAU,16,INK,5)
					draw_arc(b.p,18,0,TAU,16,GOLD,3)
				continue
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
			if b.has("river_event") or b.has("alley_event") or b.has("gale_event"):
				var tail=b.p-b.v.normalized()*22
				draw_line(tail,b.p,INK,9)
				draw_line(tail,b.p,Color("ff7a64"),4)
				diamond(tail,5,INK)
				diamond(tail,3,GOLD)
			if b.has("maw_spit"):
				var tail=b.p-b.v.normalized()*23
				draw_line(b.p,tail,INK,10)
				draw_line(b.p,tail,Color("bf476b"),6)
				diamond(tail,4,GOLD)
			if b.has("mist_spore"):
				var dir=b.v.normalized()
				for side in [-1,1]:
					var tail=b.p-dir*15+dir.orthogonal()*side*6
					diamond(tail,5,INK)
					diamond(tail,3,RED)
				draw_line(b.p-dir*23,b.p,Color("ec508998"),4)
			draw_circle(b.p,12,Color("ff11365e"))
			draw_circle(b.p,10,INK)
			draw_circle(b.p,8,RED)
			diamond(b.p,5,WHITE)
	actor(current(),hero,aim,Color(1,1,1,0.52 if invul>0 and not subtle and int(elapsed*16)%2 else 1.0))
	if web_live and dash<=0 and night.web.contains(hero): creature_cues.web_feet(self,hero,PLAYER_RADIUS,true)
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
	if current()==FOX and not weapon(FOX).get("focused",false) and weapon(FOX).arc!=TAU:
		for i in 3:
			diamond(hero+Vector2((i-1)*11,32),4,GOLD if combo%3==2 else (HUES[FOX] if i<combo%3 else BLUE))
	if card_cd<=0: diamond(hero-Vector2(0,36),6,HUES[current()])
	if manual:
		draw_arc(cursor,12,0,TAU,16,WHITE,2)
	draw_set_transform(Vector2.ZERO)
	if flash>0 and not subtle:
		if night.active and night.king.active: draw_rect(SCREEN.grow(-6),Color(RED,flash),false,12)
		else: draw_rect(SCREEN,Color(RED,flash*0.76))
	if mode=="fight": draw_hud(slam_guard.windup if slam_guard!=null and in_slam(slam_guard.slam) else 0.0)

func draw_warning(e):
	if is_same(e,night.clash.charger) and night.clash.active(): return
	if is_same(e,night.crossfire.archer):
		impact_art.draw_crossfire(self,e)
		return
	if e.has("species"):
		creature_cues.warning(self,e,night.creatures.by_id[e.species])
		return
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
		var counter=night.hammer.enabled(self,e)
		var countdown=maxf(1,r*e.windup/SLAM_WINDUP)
		if counter: countdown=minf(r-6,countdown)
		draw_circle(p,r,Color(RED,0.15 if inside else 0.08))
		# Keep the hammer's full danger boundary above the break preview.
		if counter and night.active and e.windup>0:
			impact_art.draw_hammer_charge(self,e)
			night_art.hammer_shell_ready=creature_cues.hammer_shields(self,e)
		draw_arc(p,r,0,TAU,48,INK,8)
		draw_arc(p,r,0,TAU,48,RED,4)
		draw_arc(p,countdown,0,TAU,48,INK,5)
		draw_arc(p,countdown,0,TAU,48,edge,2)
		for i in 8:
			var dir=Vector2.from_angle(i*TAU/8)
			if counter:
				# Reserve arrows for the push direction. Keep the red edge clear.
				draw_line(p+dir*(r+2),p+dir*(r+8),RED,4)
			else:
				for side in [-1,1]:
					draw_line(p+dir*(r-15),p+dir*(r-5)+dir.orthogonal()*side*7,edge,3)
		draw_dashed_line(e.p,p,edge,2,7)
		if counter:
			for runner in enemies:
				if night.hammer.in_blast(self,p,runner):
					impact_art.draw_hammer_target(self,runner,night.hammer.direction(self,e,runner))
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
		# Another enemy can spend the wire. Preserve the full warning.
		if e.k==1 and grass_wire.left>0:
			var point=grass_wire.charge_preview(self,e)
			if point!=null:
				wire_cue=true
				glade_art.wire_charge(self,e,point)
	else:
		var ring=e.rays.size()>7
		if uses_night_arrows() and e.k==2: night_art.ember_arrow(self,e,false)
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
	return aimed_point(THROW,auto_target(hero,current()))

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
			var wall=fire_wall(p,facing,card,true)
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
			if not free_build.ranks.is_empty():
				var site=tower_cut_site()
				if site!=null and card<0: p=site
				diamond(p,10,color)
				preview_radius(p,night.thunder.range_of(self),color)
			else:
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
	if night.active:
		night_art.hud(self)
		return
	mid(wave_info()+"      00:%02d"%ceili(30-elapsed),640,42,24,WHITE,true)
	draw_rect(Rect2(0,62,1280*elapsed/30,3),HUES[current()])

func draw_score():
	if mirror!=null: label("反照  "+str(mirror.reflections),970,41,19,MINT,true)
	else: label("击杀  "+str(kills),970,41,19,WHITE,true)
	if mirror!=null: button(Rect2(1110,11,147,43),"退出  Esc","leave")
	else: button(Rect2(1110,11,147,43),"暂停  Esc","pause")

func draw_action_bar():
	draw_rect(Rect2(0,646,1280,74),Color("080e20e6"))
	if free_build.active: free_build_art.hud(self)
	else: draw_deck_hud()

func draw_hud(slam_left=0.0):
	draw_rect(Rect2(0,0,1280,65),Color("080e20d6"))
	for i in 8: sprite(emblems[3],Vector2(38+i*31,32),3,RED if hp>i else Color("394362"))
	# The king owns the same top strip as the normal wave and pounce clocks.
	# Keep notices off the battlefield and leave all skill controls in place.
	if night.active and night.king.active:
		king_art.hud(self)
		button(Rect2(1110,11,147,43),"暂停  Esc","pause")
		draw_action_bar()
		return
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
		elif bell_kind==LANCE: lance_art.clock(self)
		elif bell_kind==QUARRY: quarry_art.echo_clock(self)
		elif bell_kind==SAIL: sail_art.echo_clock(self)
		elif bell_forge.active: bell_forge_art.clock(self)
		elif bell_kind:
			# The shared imprint HUD owns both the form clock and its warning.
			if bell_kind not in [IMPRINT,WELL,ROLLER,RIVER,ALLEY,GALE,DOCK,TOMB,SAW,POWDER]:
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
		if hunt.route==1 and hunt.lantern.count>0:
			state="持灯 %d · %.1f 秒"%[hunt.lantern.count,hunt.lantern.left]
		if hunt.route==2:
			state="追猎中"
			if foe.windup>0: state="封路 %.1f 秒"%foe.windup
			elif hunt.snare>0: state="荆棘 %.1f 秒"%hunt.snare
		mid(Hunt.NAMES[hunt.route]+"    /    "+state+"    /    00:%02d"%ceili(30-elapsed),640,27,18,GOLD,true)
		draw_rect(Rect2(464,39,352,10),BLUE)
		draw_rect(Rect2(464,39,352*foe.hp/foe.maxhp,10),RED)
		if hunt.ward>0 and hunt.silence<=0: draw_rect(Rect2(464,51,352*hunt.ward/Hunt.SHIELD,4),Hunt.GOLD)
	else: draw_wave_progress()
	var wire_notice=grass_wire.active and (wire_cue or elapsed-grass_wire.charge_at<grass_wire.rules.charge_stun)
	var show_wisp=wisp.active and not wire_notice and not wisp.hint.is_empty() and glade.phase not in ["flank","track","lock","rush"]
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
	draw_action_bar()
	if hit_left>0:
		var x=1065 if hero.x<275 and hero.y<166 else 38
		box(Rect2(x,74,177,37),PANEL,RED)
		mid("−1    "+last_hit,x+88,99,17,WHITE,true)
	var duo=night.double_order(self) if night.active else 0
	if duo>0 and glade.phase not in ["lock","rush"] and slam_left<=0:
		var note="一星先冲 · 侧移躲开" if duo==1 else ("二星锁定 · 再次侧移" if duo==2 else "二星待命 · 等红线")
		if wire_cue: note="雷盾就位 · 只能挡一冲"
		draw_encounter_label(note,MINT if wire_cue else GOLD)
	elif return_cue and glade.phase not in ["lock","rush"] and slam_left<=0:
		draw_encounter_label("按 E 折箭 · 沿原路打回",GOLD)
	elif wait_return and current()==FOX and card_cd<=0 and next_card()<0 and glade.phase not in ["flank","track","lock","rush"] and slam_left<=0:
		draw_encounter_label("等箭进金圈 · 按 E 打回",GOLD)
	elif night.active and not wire_notice and glade.phase not in ["flank","track","lock","rush"] and slam_left<=0 and elapsed-night.fire_charge.fired_at<night.fire_charge.rules.notice:
		draw_encounter_label("冲锋传火 · 追兵着火",FLAME)
	elif night.active and not wire_notice and slam_left<=0 and glade.phase not in ["flank","track","lock","rush"] and night.fire_charge.prompt(self):
		draw_encounter_label("按 E 放火墙 · 侧移躲开",GOLD)
	elif show_wisp: wisp_art.hud(self)
	elif spiders.active and spider_art.visible(self): spider_art.hud(self,raid.is_empty() and slam_left<=0)
	elif mill.active: mill_art.hud(self,raid.is_empty() and slam_left<=0)
	elif bell_kind==TOMB: bell_tomb_art.hud(self)
	elif bell_kind==POWDER: bell_powder_art.hud(self)
	elif tomb.active: tomb_art.hud(self,raid.is_empty() and slam_left<=0)
	elif resin.active and (resin.phase!="idle" or resin.index==0 or sap.notice_left>0):
		resin_art.hud(self,raid.is_empty() and slam_left<=0)
	elif mist.active and (mist.phase!="idle" or mist.index==0 or bloom.notice_left>0):
		mist_art.hud(self,raid.is_empty() and slam_left<=0)
	elif drum.active and (drum.phase!="idle" or drum.index==0 or drum.notice_left>0):
		drum_art.hud(self,raid.is_empty() and slam_left<=0)
	elif eclipse.active and (eclipse.phase!="idle" or eclipse.index==0 or eclipse_reply.notice_left>0):
		eclipse_art.hud(self,raid.is_empty() and slam_left<=0)
	elif plumes.active and (plumes.phase!="idle" or plumes.index==0 or pluck.notice_left>0):
		plume_art.hud(self,raid.is_empty() and slam_left<=0)
	elif bamboo.active and (bamboo.phase!="idle" or bamboo.index==0 or bamboo.notice_left>0):
		bamboo_art.hud(self,raid.is_empty() and slam_left<=0)
	elif night.active and night_art.hammer_hint(self): pass
	elif night.active and night_art.shell_hint(self): pass
	elif night.active and night_art.spider_hint(self): pass
	elif night.active and night_art.wings_hint(self): pass
	elif night.active and elapsed<night.king.notice_until and not night.king.notice.is_empty():
		draw_encounter_label(night.king.notice,MINT)
	elif night.active and night_art.pincer_notice(self): pass
	elif night.active and night_art.chime_hint(self): pass
	elif night.active and night_art.reaver_hint(self): pass
	elif night.active and night_art.heal_hint(self): pass
	elif night.active and night_art.mouse_hint(self): pass
	elif night.active and night_art.ember_prompt and glade.phase not in ["flank","track","lock","rush"]:
		draw_encounter_label("侧移躲箭 · 让它点燃萤草",GOLD)
	elif night.active and slam_left<=0 and not wire_notice and night_art.web_hint(self): pass
	elif night.active and elapsed-night.creatures.sweep.trap.caught_at<night.creatures.by_id.mantis.grass_notice and glade.phase not in ["flank","track","lock","rush"]:
		draw_encounter_label("横扫入草",MINT)
	elif night.active and elapsed<night.creatures.until and glade.phase not in ["flank","track","lock","rush"]:
		night_art.creature_hint(self)
	elif glade.active and not glade.hint.is_empty():
		var message=glade.hint
		var color=MINT if glade.aligned or glade.phase=="stun" else GOLD
		if glade.aligned and glade.patch_index>=0 and glade.phase in ["track","lock"]:
			var i=glade.patch_index
			var ice=glade.frozen_trip if glade.phase=="lock" else grass.frost[i]>0
			if grass_fire[i]>0 and ice: message="冰火萤草 · 撞草减速并爆燃" if night.active else "冰火萤草 · 撞草群冻后爆燃"
			elif grass_fire[i]>0:
				message="火草诱扑 · 等红线锁定再离开" if glade.fire_target==i and glade.phase=="track" else "影豹将撞火草 · 等待爆燃"
			elif ice: message="冰草拦截 · 撞草减速周围敌人" if night.active else "冰草拦截 · 影豹撞草会群冻"
		var opening=night.active and glade_art.has_lane_targets and glade.phase in ["lock","rush"]
		if opening and not glade.aligned:
			message="留在红线外 · 影豹会撞开追兵"
		if night.active and not glade.hit and glade.lane.count>0 and elapsed-glade.lane.last_at<glade.rules.lane.notice:
			if glade.phase=="rush" and not glade.aligned:
				message="留在红线外 · 等影豹扑过"
			elif glade.phase=="rest":
				message="豹扑开路 · 追兵已分开" if glade.lane.count>1 else "豹扑开路 · 追兵被撞开"
				color=MINT
		if glade.phase in ["track","lock","rush"]:
			var foot=Geometry2D.get_closest_point_to_segment(hero,glade.p,glade.end) if glade.p!=glade.end else glade.p
			if foot.distance_to(hero)<=glade.width and not glade.hit:
				if glade.phase=="track" and glade.aligned:
					message="退到雷网后方 · 避开爪痕" if glade.wire_trip else "你在萤草前面 · 退到草后"
					color=GOLD
				if glade.phase!="track":
					message="侧移躲红线 · 影豹会撞开追兵" if opening else "扑击锁定 · 侧移避开红线"
					color=RED
		if glade.fox_armed:
			message="留在刀光后 · 准备追击"
			color=MINT
		elif glade.fox_ready(self):
			message="按 E 截扑 · 或侧移躲开"
			color=GOLD
		elif glade.fox_waiting(self):
			message="等金光按 E · 或侧移躲开"
			color=RED
		elif glade.phase=="rest" and elapsed-glade.fox_at<glade.duration:
			message="赤狐截扑 · 趁机追击"
			color=MINT
		draw_encounter_label(message,color)
	elif grass_wire.active and (grass_wire.left>0 or grass_wire.rest>0 or current()==STAG or (current()==FOX and elapsed<4.0)):
		draw_grass_wire_hint()
	elif glade.active and (elapsed<2.6 or grass.lure_reminder(self)):
		var tip="让萤草挡在你和影豹之间"
		if current()==CROW: tip="冰箭射过萤草或按 E 冻草 · 扩大拦截范围"
		elif current()==WOLF: tip="左键瞄准萤草点火 · 留在附近诱导影豹"
		elif current()==FOX:
			if CROW in pair: tip="冰刀扫过萤草 · 扩大拦截范围"
			elif WOLF in pair: tip="火刀扫过萤草 · 留在附近诱导影豹"
		if CROW in pair and WOLF in pair:
			var dual=false
			for i in glade.patches.size():
				if grass.frost[i]>0 and grass_fire[i]>0:
					if hero.distance_to(glade.patches[i])<=glade.rules.fire_reach:
						tip="冰火萤草已就绪 · 留在附近等影豹"
						break
					tip="冰火萤草已就绪 · 靠近这片草才能诱扑"
					dual=true
				if dual: continue
				if grass.frost[i]>0:
					if not night.active: tip="用烬狼射击冰草 · 撞草时群冻再爆燃"
					elif current()==CROW and mask_cd<=0: tip="走到冰草旁 · 看蓝框按 Q 碎冰"
					else: tip="用烬狼射击冰草 · 撞草时减速并爆燃"
				elif grass_fire[i]>0:
					if not night.active: tip="用霜鸦射击火草 · 撞草时群冻再爆燃"
					elif current()==WOLF and mask_cd<=0: tip="Q 换霜鸦 · 射穿火草点燃后排"
					else: tip="冰箭射穿火草 · 减速并点燃敌人"
		if swap_cue and night.reactions.grass_cue:
			if current()==WOLF: tip="首枪穿过冰草 · 击退追兵"
			else: tip="松开左键按 Q · 穿草碎冰" if manual else "Q 换烬狼 · 穿草碎冰"
		draw_encounter_label(tip,MINT)
	elif lamp.active and lamp.phase=="rest" and lamp.stopped:
		draw_encounter_label(lamp.hint,MINT)
	elif lamp.active and not lamp.hint.is_empty() and lamp.phase in ["approach","guard","aim","stun"]:
		draw_encounter_label(lamp.hint,MINT if lamp.aligned or lamp.broken else (RED if lamp.phase=="aim" else GOLD))
	elif ferry.active and not ferry.hint.is_empty() and announcement<=0:
		ferry_art.hud(self)
	elif lamp.active and not spark_warning.is_empty():
		draw_encounter_label(spark_warning,GOLD)
	elif bell_kind==DOCK: bell_dock_art.hud(self)
	elif dock.active: dock_art.hud(self,raid.is_empty() and slam_left<=0)
	elif maw.active and (maw.phase!="idle" or maw.index==0 or maw.notice_left>0 or feast.notice_left>0):
		maw_art.hud(self,raid.is_empty() and slam_left<=0)
	elif well.active and (well.phase!="idle" or well.index==0 or well.notice_left>0 or sling.notice_left>0):
		well_art.hud(self,raid.is_empty() and slam_left<=0 and sling.notice_left<=0)
		if sling.notice_left>0 and slam_left<=0: draw_encounter_label(sling.notice,MINT,well.p.y<172 and hero.y<516)
	elif lake.active and (lake.phase!="idle" or lake.index==0): lake_art.hud(self,raid.is_empty() and slam_left<=0)
	elif quarry.active and (quarry.phase!="idle" or quarry.index==0 or quarry.notice_left>0):
		quarry_art.hud(self,raid.is_empty() and slam_left<=0)
	elif guard.active and (guard.phase!="idle" or guard.notice_left>0 or guard.index==0): guard_art.hud(self)
	elif saw.active and (saw.phase!="idle" or saw.index==0 or saw_counter.notice_left>0):
		saw_art.hud(self,raid.is_empty() and slam_left<=0)
	elif rope_span.active and (rope_span.phase!="idle" or rope_span.index==0 or rigging.notice_left>0):
		bridge_art.hud(self,raid.is_empty() and slam_left<=0)
	elif bell_kind==GALE: bell_gale_art.hud(self)
	elif bell_kind==ALLEY: bell_alley_art.hud(self)
	elif bell_kind==ROLLER or (bell_kind==0 and bell_roller.notice_left>0): bell_roller_art.hud(self)
	elif bell_kind==RIVER or (bell_kind==0 and bell_river.notice_left>0): bell_river_art.hud(self)
	elif bell_kind==WELL or (bell_kind==0 and bell_well.notice_left>0): bell_well_art.hud(self)
	elif bell_kind==IMPRINT or (bell_kind==0 and imprint.echo and imprint.notice_left>0):
		imprint_art.hud(self,bell_kind==IMPRINT or (boss.cd>0 and next_card()!=BAIT))
	elif bell_kind==QUARRY or (bell_kind==0 and bell_quarry.notice_left>0): quarry_art.echo_hud(self)
	elif bell_kind==SAIL or (bell_kind==0 and bell_sail.notice_left>0): sail_art.echo_hud(self)
	elif sail.active and (sail.phase!="idle" or sail.notice_left>0 or sail.index==0): sail_art.hud(self)
	elif twin.active and (twin.phase!="idle" or twin.index==0): twin_art.hud(self,raid.is_empty() and slam_left<=0)
	elif imprint.active and not imprint.echo and (imprint.phase!="idle" or imprint.index==0 or imprint.notice_left>0): imprint_art.hud(self,raid.is_empty() and slam_left<=0)
	elif alley.active and (alley.phase!="idle" or alley.index==0 or alley.notice_left>0 or rubble.notice_left>0): alley_art.hud(self,raid.is_empty() and slam_left<=0)
	elif roller.active and (roller.phase!="idle" or roller.index==0 or bank.notice_left>0): roller_art.hud(self,raid.is_empty() and slam_left<=0)
	elif gale.active and (gale.phase!="idle" or gale.index==0 or drift.notice_left>0):
		gale_art.hud(self,raid.is_empty() and slam_left<=0)
	elif marsh.active and (marsh.phase!="idle" or marsh.index==0 or marsh_surge.notice_left>0):
		marsh_art.hud(self,raid.is_empty() and slam_left<=0)
	elif silent.active and (silent.phase!="idle" or silent.index==0 or howl.notice_left>0):
		silent_art.hud(self,raid.is_empty() and slam_left<=0)
	elif market.active and (market.phase!="idle" or market.index==0 or lamplight.flying or lamplight.notice_left>0):
		market_art.hud(self,raid.is_empty() and slam_left<=0)
	elif river.active and (river.phase!="idle" or river.index==0 or river.notice_left>0 or lantern.notice_left>0): river_art.hud(self,raid.is_empty() and slam_left<=0)
	elif shoal.active and (shoal.phase!="idle" or shoal.index==0 or shoal.notice_left>0 or ripple.notice_left>0): shoal_art.hud(self,raid.is_empty() and slam_left<=0)
	elif honey.active and (honey.phase!="idle" or honey.index==0 or honey.notice_left>0): honey_art.hud(self,raid.is_empty() and slam_left<=0)
	elif lance.active or lance.notice_left>0: lance_art.hud(self)
	elif cart.active and (cart.phase!="idle" or cart.notice_left>0 or cart.index==0):
		cart_art.hud(self,raid.is_empty() and slam_left<=0)
	elif powder.active and (powder.phase!="idle" or powder.index==0 or kegs.notice_left>0):
		powder_art.hud(self,raid.is_empty() and slam_left<=0)
	elif pendulum.active and (pendulum.phase!="idle" or pendulum.notice_left>0 or elapsed<2.0):
		pendulum_art.hud(self,raid.is_empty() and slam_left<=0)
	elif coil.active and not coil_warning.is_empty():
		draw_encounter_label(coil_warning,GOLD)
	elif coil.active and coil.phase in ["friendly","aim","rest"] and not coil.hint.is_empty():
		draw_encounter_label(coil.hint,RED if coil.phase=="aim" else MINT)
	elif wire.phase!="idle" and not wire.hint.is_empty():
		draw_wire_hint()
	elif relic.active and relic_art.show_hint(self):
		relic_art.hud(self)
	elif star.active and (not star.hint.is_empty() or not burrow.hint.is_empty()):
		draw_star_hint()
	elif reed.active and not reed.hint.is_empty():
		reed_art.hud(self,raid.is_empty() and slam_left<=0)
	elif glint.active and not glint.hint.is_empty(): glint_art.hud(self)
	elif cave.active and (not cave.hint.is_empty() or not brute.hint.is_empty() or cave.charge_left>0 or cave.notice_left>0):
		draw_cave_hint()
	elif bell_kind or preparing_lane():
		draw_bell_hint()
	elif thief.active and not thief.hint.is_empty():
		draw_outpost_hint()
	elif outpost.active and outpost.phase!="idle" and hunt.victory_time<=0 and (outpost.phase!="held" or outpost.fired==1 or announcement<=0):
		draw_outpost_hint()
	elif tow.active: tow_art.hud(self)
	elif tow_assist.notice_left>0:
		draw_encounter_label(tow_assist.notice,MINT if tow_assist.partner>=0 else GOLD)
	elif reversal.valid() or reversal.notice_left>0:
		route_art.reversal_hud(self)
	elif stage.id and (stage.hint!="" or elapsed<2.75):
		var msg=stage.hint if stage.hint!="" else road_tip(stage.id)
		var color=MINT if stage.id==1 else GOLD
		if valve.active and not valve.hint.is_empty():
			msg=valve.hint
			color=MINT if valve.safe else GOLD
		if kiln.active and not kiln.hint.is_empty():
			msg=kiln.prompt(self)
			color=MINT if kiln.safe else GOLD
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
	elif hunt.route==1 and hunt.active() and (hunt.ward>0 or hunt.lantern.count>0 or hunt.lantern.notice_left>0):
		ward_art.hud(self)
	elif hunt.route==2 and hunt.active(): briar_art.hud(self)
	elif hunt.victory_time>0: mid("精英已击败   ·   坚持到本波结束",640,118,21,GOLD,true)
	elif trial_day and trial.notice_time>0: mid(trial.notice,640,118,23,GOLD,true)
	elif (not raid.is_empty() and raid.style==BANNER) or elapsed<banner_until:
		var text=banner_notice
		if not raid.is_empty() and raid.style==BANNER:
			text=("留在圈内" if hero.distance_to(raid.entries[0][0])<160 else "进入金圈并停留")+"   %.1f 秒后夺旗    /    刷新技能"%raid.time
		var y=593 if hero.y<160 else 103
		draw_rect(Rect2(380,y-25,520,37),Color("080e20ef"))
		mid(text,640,y,18,MINT if banner_won else GOLD,true)
	elif puppet.active and (puppet.phase!="idle" or puppet.index==0 or puppet.notice_left>0):
		puppet_art.hud(self,raid.is_empty() and slam_left<=0)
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
		if post_ready: prompt="引爆 + "+surge_name(current())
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
	# Never cover a live attack warning with the secondary action prompt.
	if cave.phase not in ["track","lock","fly"] and brute.phase not in ["lock","rush"]:
		if cave.notice_left>0 and cave.last_mask>=0:
			msg="石柱回声  ·  "+MASKS[cave.last_mask]+"施放"+Book.technique(cave.last_mask,-1).name
			response=true
		elif cave.charge_left>0:
			var mask=pair[1-hand]
			var cue="储声就绪 · 按 E 联手" if card_cd<=0 else "E 冷却 %.1f 秒"%(ceilf(card_cd*10)/10)
			if not cave.in_range(self): cue="靠近亮柱"
			elif card_cd>=cave.charge_left and mask_cd<=0 and other_card_cd<=0:
				cue="Q 换面再按 E"
				mask=current()
			var aid=MASKS[mask]+" · "+Book.technique(mask,-1).name
			msg="%s    /    %s    /    余 %.1f 秒"%[cue,aid,ceilf(cave.charge_left*10)/10]
			if current()==STAG and card_cd<=0: msg+="    ·    借柱导雷"
			response=cave.in_range(self)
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
	elif bell_forge.active:
		msg=bell_forge.prompt(self)
		hue=MINT if bell_forge.safe else GOLD
		if bell_lanes.warning and bell_forge.safe and bell_lanes.danger(self,hero): hue=RED
		draw_encounter_label_at(msg,hue,bell_forge_art.label_y(self))
		return
	elif bell_kind:
		msg=bell_lanes.hint
		hue=GOLD if bell_lanes.resonant else WHITE
	else:
		var bait=live_decoy()
		var lane=bell_lanes.preview(self,next_bell(),boss.p)
		var aligned=lane==bell_lanes.preview(self,next_bell(),bait.p if bait!=null else hero)
		msg="已对准守钟者，变橙后离开" if aligned else "走进青色区域，变橙后离开"
		if bait!=null: msg="假身已对准守钟者，远离假身" if aligned else "钟声会锁定假身所在的区域"
		if free_build.active and next_bell()==bell_lanes.FORGE:
			hue=GOLD
			msg="进金框引火，变橙后离开  ·  或左键关闸，青道按 E"
			if aligned: msg="已对准守钟者，变橙后离开  ·  或左键关闸，青道按 E"
			if bait!=null: msg="假身已对准守钟者，远离假身" if aligned else "炉火将锁定假身  ·  打铜闸后在青道按 E"
		msg+="   %.1f 秒"%maxf(0,boss.cd)
	draw_encounter_label(msg,hue)

func draw_grass_wire_hint():
	var msg="瞄准草心借雷 · 在草上放塔也能架网" if night.active else "按住左键瞄准草心借雷 · 雷柱落草也能架网"
	var hue=HUES[STAG]
	if wire_cue:
		msg="雷盾能挡冲锋 · 继续躲追兵"
		hue=MINT
	elif elapsed-grass_wire.charge_at<grass_wire.rules.charge_stun:
		msg="雷网截冲 · 沿线放电"
		hue=MINT
	elif grass_wire.rest>0:
		msg="雷网恢复中  %.1f 秒"%(ceilf(grass_wire.rest*10)/10)
		hue=PALE
	elif grass_wire.left>0:
		var effect="沿线放电"
		if grass_wire.form==growth.WIDE: effect="分岔雷 · 向网外跳雷"
		elif grass_wire.form==growth.FOCUSED: effect="贯雷束 · 两端延长"
		msg="雷网 %.1f 秒 · "%(ceilf(grass_wire.left*10)/10)+effect+(" · 能挡飞扑和冲锋" if night.active else " · 引影豹穿网")
		hue=MINT
	elif current()==FOX: msg="刀刃扫过萤草 · 后备鸣鹿架起雷网"
	draw_encounter_label(msg,hue)

func pincer_live() -> bool:
	return night.active and night.director.pincer_active(self)

func draw_encounter_label(msg,hue,below=false):
	draw_encounter_label_at(msg,hue,614 if below else (593 if hero.y<162 else 105))

func draw_encounter_label_at(msg,hue,y):
	var width=heavy.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
	draw_rect(Rect2(640-width/2,y-25,width,37),Color("080e20ef"))
	mid(msg,640,y,18,hue,true)

func draw_outpost_hint():
	var o=outpost
	var ready=free_build.active and free_build.links[hand]==SHADE and card_cd<=0
	var close=hero.distance_to(o.p)<=o.radius
	if o.phase=="hostile":
		draw_encounter_label("敌弩锁定    /    侧移躲开红线或弹反",RED)
		return
	if thief.active and not thief.hint.is_empty():
		var tip=thief.hint
		if o.sentry>=0 and (not thief.attempted or thief.guarded):
			var m=o.shooter(2)
			var shot=post_shot.rules[m]
			var status="守住第二箭" if thief.guarded else "第二箭已设防"
			draw_encounter_label("%s · %s%s · %s"%[status,MASKS[m],shot.name,shot.tip],MINT)
			return
		if not thief.attempted and ready:
			tip=("按 E 留身守住第二箭" if close else "赶回弩台按 E 留身守箭")+"   ·   %.1f 秒"%maxf(0,o.next_shot-elapsed)
		elif thief.foe!=null:
			if pending_pincer()!=null:
				tip="横穿金线跑出留身圈 · 夹击截断退路"
			elif ready:
				tip="在贼前方按 E · 让留身夹击横穿金线"
		draw_encounter_label(tip,MINT if thief.recovered or thief.echo or thief.guarded else GOLD)
		return
	if o.phase=="open":
		var percent=int(o.progress*100)
		var left="   /   %.1f 秒"%o.left
		if o.sentry>=0:
			var tip="可以离圈迎敌" if close else "离圈仍在占领"
			draw_encounter_label("%s驻弩 %d%% · %s"%[MASKS[o.sentry],percent,tip]+left,MINT)
		elif ready:
			var action="按 E" if close else "进金圈按 E"
			draw_encounter_label(action+"留身 · "+MASKS[pair[1-hand]]+"代占弩台并轮射"+left,MINT if close else GOLD)
		else:
			var tip="占领中  %d%%"%percent if o.occupied else "本人或假身进金圈"
			var shot=post_shot.rules[current()]
			draw_encounter_label("%s   ·   %s %s"%[tip,shot.name,shot.tip]+left,GOLD)
	elif o.phase=="held":
		if o.sentry>=0:
			var index=mini(o.fired+1,int(o.rules.shots))
			var m=o.shooter(index)
			var action="下一箭" if o.fired<o.rules.shots else "末箭"
			var shot=post_shot.rules[m]
			draw_encounter_label("双面轮射  ·  %s %s%s  ·  %s"%[action,MASKS[m],shot.name,shot.tip],HUES[m])
		elif ready and close and o.fired<o.rules.shots:
			draw_encounter_label("按 E 留身 · 双面具轮射剩余弩箭",MINT)
		else:
			var shot=post_shot.rules[o.owner]
			draw_encounter_label("援射   "+shot.name+"   ·   "+shot.tip,HUES[o.owner])

func _draw():
	buttons.clear()
	if mode in ["fight","pause","end"]:
		draw_fight()
		if mode!="fight":
			buttons.clear()
			if night.active: night_art.pause(self)
			elif free_build.active: free_build_art.pause(self)
	else:
		if night.active and mode in ["growth","night_stat","night_skill"]:
			draw_fight()
			buttons.clear()
		else: menu_back()
		match mode:
			"growth": growth_art.draw(self)
			"night_stat","night_skill": night_choice.draw(self)
			"creatures": bestiary.draw(self,night.creatures.rows,creature_index)
			"free_menu":
				if night.active: night_art.menu(self)
				else: free_build_art.menu(self)
			"free_result":
				if night.active: night_art.result(self)
				else: free_build_art.result(self)
			"title": draw_title()
			"replace": draw_replace()
			"help": draw_help()
			"settings": draw_settings()
	if save_failed: mid("本地进度写入失败",640,701,16,RED,true)

