extends RefCounted

# Keep the pickups at world scale. Each stamp is built once even when hundreds drop.
const CRYSTAL=[
	"...##...",
	"..#ww#..",
	".#wcca#.",
	"#wccaa+#",
	"#wccaa+#",
	".#ca++#.",
	".#ca++#.",
	"..#a+#..",
	"...##..."
]
const STAR=[
	".....#.....",
	"....#w#....",
	".#..#w#..#.",
	".###wcw###.",
	"..#wcacw#..",
	"##wcawacw##",
	".#acaaaca#.",
	"..##aa+##..",
	".#a#ca+#a#.",
	"....#a#....",
	".....#....."
]
const HEART=[
	".###..###.",
	"#wwa##aca#",
	"#wcaaaaaa#",
	"#caaaaaa+#",
	".#aaaaa+#.",
	"..#aaa+#..",
	"...#a+#...",
	"....##...."
]
const CROWN=[
	"....#....",
	"#..#w#..#",
	"cw#aca#wc",
	".acwcwca.",
	".+aaaaa+.",
	".#######."
]
const EMBER=[
	"....#......",
	"...#a#.....",
	"...#aa#..#.",
	"..#aca#.#a#",
	".#aacca#a+#",
	"#aaaccaaa+#",
	"#+accwcca+#",
	"#+acwwwca+#",
	".#+cwcc++#.",
	"..#++a++#..",
	"...#####..."
]
const ICE=Color("60ceff")
const HONEY=Color("ffc452")
var stamps=[]
var _group=[]
var _ready_group=false
var _ember
var _marked_grass=0
var ember_prompt=false
var _arrow_cut=null
var _cut_dir=Vector2.ZERO
var _arrow_miss=false
var web_contact=null
var hammer_shell_ready=false

func _stamp(rows,main,highlight,shade):
	var image=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	var palette={"#":Color("081027"),"a":main,"c":highlight,"+":shade,"w":Color("fffce3")}
	for y in rows.size():
		for x in rows[y].length():
			var key=rows[y][x]
			if key!=".": image.set_pixel(x,y,palette[key])
	return ImageTexture.create_from_image(image)

func _init():
	_ember=_stamp(EMBER,Color("ff8035"),Color("ffda54"),Color("df3045"))
	stamps=[
		_stamp(CRYSTAL,ICE,Color("b7fbff"),Color("3878ea")),
		_stamp(STAR,HONEY,Color("ffe584"),Color("e07729")),
		_stamp(HEART,Color("ff455f"),Color("ff97a4"),Color("bf2455")),
		_stamp(CROWN,HONEY,Color("ffe584"),Color("e07729"))
	]

func _mask(g,i,x):
	var mask=g.pair[i]
	var lead=g.free_build.edit==i
	var tint=g.HUES[mask]
	var panel=Rect2(x,162,484,324)
	var hot=not lead and g.click_area(panel,"free_edit",i)
	g.box(panel,Color("101e39") if lead else Color("0b162c"),g.WHITE if hot else (tint if lead else g.BLUE))
	var center=Vector2(x+120,298)
	g.draw_circle(center,84,Color(tint,0.095))
	g.draw_circle(center+Vector2(17,-13),74,Color("101e39") if lead else Color("0b162c"))
	for j in 11:
		var angle=j*2.4
		var motes=center+Vector2.from_angle(angle)*(76+j%4*6)
		if not g.subtle: motes.y+=4*sin(g.clock_time+j)
		g.diamond(motes,2+j%2,Color(tint,0.52))
	g.sprite(g.players[mask],center,8,Color.WHITE,i==1)
	g.label(g.MASKS[mask],x+230,240,34,tint,true)
	g.label("首发" if lead else "后备",x+377,237,19,g.GOLD if lead else g.PALE,true)
	var weapon=g.night.rules.weapons[mask]
	g.label("普攻   "+weapon.name,x+230,296,20,g.WHITE,true)
	g.label(weapon.tip,x+230,327,17,g.PALE)
	g.label("E   "+weapon.skill,x+230,375,20,g.WHITE,true)
	g.draw_rect(Rect2(x+28,404,428,1),Color("304565"))
	var role="Q 切换面具，两副面具的 E 各自冷却"
	if not lead:
		role="普攻每命中 %d 轮，%s自动帮你%s"%[g.bond.rules.interval,g.MASKS[mask],g.bond.rules.night_reserve[mask].verb]
	elif mask in [g.CROW,g.WOLF]:
		role=("移动" if mask==g.CROW else "站稳")+"蓄满后，下一轮普攻伤害 +%d%%"%roundi((weapon.charged-1)*100)
	g.mid(role,x+242,451,18,tint,true)

func menu(g):
	g.buttons.clear()
	g.label("萤火林",138,105,41,g.WHITE,true)
	g.label("生存 %d 分钟"%roundi(g.night.rules.duration/60.0),317,101,23,g.GOLD,true)
	g.free_build_art._button(g,Rect2(548,62,184,51),"怪物图鉴   B","creatures")
	g.free_build_art._button(g,Rect2(755,62,211,51),"战斗练习   R","night_drill")
	g.free_build_art._button(g,Rect2(989,62,151,51),"返回   Esc","free_leave")
	_mask(g,0,138)
	_mask(g,1,658)
	g.sprite(stamps[0],Vector2(155,541),2)
	g.label("拾取蓝晶升级",178,548,18,g.PALE)
	g.sprite(stamps[1],Vector2(394,541),2)
	g.label("金星选强化或升级 E",419,548,18,g.PALE)
	g.sprite(stamps[2],Vector2(600,541),2)
	g.label("红心回血",625,548,18,g.PALE)
	g.label("普攻命中 %d 轮，下次空格冲刺触发%s"%[g.bond.rules.interval,g.bond.combo(g).name],742,548,17,g.MINT)
	g.button(Rect2(138,603,207,64),"换搭档   Tab","free_pair")
	g.button(Rect2(361,603,184,64),"换首发   Q","free_edit",1-g.free_build.edit)
	g.button(Rect2(561,603,200,64),"试武器   V","night_practice")
	g.button(Rect2(780,603,166,64),"首领战   T","night_king")
	g.button(Rect2(962,603,180,64),"出发    Enter","free_start",0,true)

func _clock(seconds):
	var t=ceili(maxf(0,seconds))
	return "%02d:%02d"%[floori(t/60.0),t%60]

func hud(g):
	var n=g.night
	var remaining=n.rules.duration-g.elapsed
	var need=maxi(1,n.need())
	g.mid(_clock(remaining),640,36,33,g.GOLD if remaining<=60 else g.WHITE,true)
	g.mid("等级  %d"%n.level,486,33,19,ICE,true)
	if n.gold+n.pending>0 and n.defer_choices(g):
		g.mid("稍后选 ×%d"%(n.gold+n.pending),767,33,17,g.GOLD,true)
	else:
		g.mid("%d / %d"%[n.xp,need],767,33,17,g.PALE)
	g.draw_rect(Rect2(444,46,376,9),Color("273d61"))
	var width=roundi(376*clampf(float(n.xp)/need,0,1))
	if width>0:
		g.draw_rect(Rect2(444,46,width,9),ICE)
		g.draw_rect(Rect2(444,46,width,2),Color("c5f5ff"))

# Collect the enemies already in reach of the primary action. No aim changes,
# predictions of later echoes or bonus damage for standing in a formation.
func skill_group(g):
	_group.clear()
	_ready_group=false
	if g.card_cd>0 or g.blade.phase!="idle": return
	var mask=g.current()
	var card=g.next_card()
	var near=g.auto_target(g.hero,mask) if not g.manual else null
	var focus=g.cursor if g.manual else (near.p if near!=null else g.hero)
	var axis=g.hero.direction_to(focus) if focus!=g.hero else g.aim
	var point=g.aimed_point(card,near) if card==g.THROW else g.hero
	var move=g.Book.technique(mask,card)
	var wall=g.fire_wall(point,axis,card,true) if mask==g.WOLF else null
	if mask==g.STAG and card!=g.WIND:
		var site=g.tower_cut_site()
		if site!=null: point=site
		else:
			var tower=g.night.thunder._near_tower(g,point,g.night.thunder.rules.tower.merge)
			if tower!=null: point=tower.p
	for e in g.enemies:
		if e.hp<=0: continue
		var inside=false
		if card==g.WIND:
			inside=e.p.distance_squared_to(g.hero)<g.WIND_REACH**2 and not g.fixed_caster(e) and not g.brute.anchored(e)
		elif mask==g.WOLF:
			var foot=Geometry2D.get_closest_point_to_segment(e.p,wall[0]-wall[1],wall[0]+wall[1])
			inside=foot.distance_to(e.p)<e.r+g.crossing.wall_half_width
		elif mask==g.STAG:
			inside=e.p.distance_squared_to(point)<g.night.thunder.range_of(g)**2
		else:
			inside=g.in_technique(move,point,axis,e.p,e.r if mask==g.FOX else 0)
		if inside: _group.append(e)
	_ready_group=_group.size()>=g.night.director.rules.pincer.skill_group

func pincer_marks(g):
	skill_group(g)
	if g.guide and _ready_group:
		var lift=0 if g.subtle else 2*sin(g.clock_time*7)
		for e in _group:
			g.night.forms.chevron(g,(e.p+Vector2(0,e.r+7+lift)).round(),Vector2.UP,6,g.MINT)
	_group.clear()

func pincer_tip(g):
	if g.swap_cue and g.current()==g.WOLF:
		return "E 接火墙 · 首枪打金框碎冰" if g.card_cd<=0 else "瞄准金框 · 第一枪碎冰"
	if _ready_group:
		if g.next_card()==g.WIND: return "E 聚风 · 把追兵拉到一起"
		match g.current():
			g.CROW: return "E "+g.Book.technique(g.CROW,g.next_card()).name+" · 减速追兵"
			g.FOX: return "E "+g.Book.technique(g.FOX,g.next_card()).name+" · 打开缺口"
			g.WOLF: return "E 火墙 · 点燃追兵"
			g.STAG: return "E 放塔 · 边打边走"
	if g.swap_cue and g.current()==g.CROW:
		return "Q 换烬狼 → E 接火墙 · 首枪碎冰" if g.other_card_cd<=0 else "Q 换烬狼 · 首枪打蓝框碎冰"
	if g.current()==g.WOLF and g.card_cd<=0 and g.elapsed-g.night.reactions.last_shatter<g.night.reactions.rules.shatter.notice:
		return "E 接火墙 · 趁现在脱身"
	return ""

func pincer_notice(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var cue=pincer_tip(g) if g.pincer_live() else ""
	var line=g.night.director.pincer_hint(g) if cue.is_empty() else cue
	if line.is_empty(): return false
	g.draw_encounter_label(line,g.GOLD if cue.is_empty() else g.MINT)
	return true

func _clash_hint(g,c) -> bool:
	if c.active():
		if c.phase=="track":
			var cue="假身引走了冲锋" if c.charger.lured else "引金线穿过重甲 · 等红线再侧移"
			g.draw_encounter_label("已对准重甲 · 等红线再侧移" if c.aligned else cue,g.GOLD)
		else:
			if c.in_path(g):
				g.draw_encounter_label("快侧移！躲开冲锋",g.RED)
			else:
				g.draw_encounter_label("留在线外 · 等冲锋撞破重甲" if c.aligned else "留在红线外",g.GOLD)
		return true
	if c.phase=="break" and c.left>0:
		if (c.guard!=null and c.guard.hp>0) or (c.charger!=null and c.charger.hp>0):
			g.draw_encounter_label("破甲 · 趁现在回身反击",g.MINT)
			return true
	return false

func wings_hint(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var c=g.night.creatures
	var w=c.wings
	var guard=g.night.fire_guard
	var recent=g.elapsed-guard.fired_at<guard.rules.notice
	if not recent and not g.feather_preview and not w.busy(g) and g.elapsed-w.returned>=c.by_id.moth.notice: return false
	var e=w.first if w.first!=null else w.second
	var fox=g.current()==g.FOX and g.card_cd<=0 and g.next_card()!=g.THROW
	if e!=null and e.windup>0:
		var tip="双蛾夹射 · 留在两线之间"
		if e.wing_order==2:
			tip="第二轮 · 走向青色缺口"
			if fox: tip+=" · 或用 E 弹反"
			elif g.current()==g.WOLF and g.card_cd<=0 and g.next_card()<0: tip+=" · 或用 E 火墙挡一发"
		if not g.creature_cues.has_gap(g,e,c.by_id.moth): tip="双蛾夹射 · 躲开红线"
		g.draw_encounter_label(tip,g.GOLD,e.lock.y<170)
		return true
	if recent and guard.fired_at>=w.returned:
		var text="火墙截弹" if guard.hits==0 else "火墙截弹 · 爆燃 × %d"%guard.hits
		g.draw_encounter_label(text,g.GOLD)
		return true
	if g.elapsed-w.returned<c.by_id.moth.notice:
		g.draw_encounter_label("弹反命中月蛾",g.MINT)
		return true
	if g.feather_preview:
		g.draw_encounter_label("金色交点 · 火墙只挡一发",g.GOLD)
		return true
	if g.elapsed<w.clear_at:
		if w.second!=null: g.draw_encounter_label("等弹丸飞过 · 看另一侧",g.MINT)
		elif fox: g.draw_encounter_label("弹丸亮金圈时按 E 弹反",g.MINT)
		return true
	return false

func chime_hint(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var chime=g.night.creatures.chime
	var e=chime.caster
	var r=g.night.creatures.by_id.oracle
	if e==null:
		if g.elapsed-chime.answered_at>=r.notice: return false
		g.draw_encounter_label("雷塔守环 · 反击命中" if chime.relayed else "守住环心 · 反击命中",g.MINT)
		return true
	var distance=g.hero.distance_squared_to(e.lock)
	var below=e.lock.y<170
	if distance>=r.inner*r.inner and distance<=r.radius*r.radius:
		g.draw_encounter_label("快离开红环",g.RED,below)
	elif chime.tower(g,e)!=null:
		g.draw_encounter_label("雷塔守环 · 避开红色",g.MINT,below)
	elif distance>=r.inner*r.inner:
		g.draw_encounter_label("环外安全",g.MINT,below)
	else:
		g.draw_encounter_label("留在环心直到铃响",g.GOLD,below)
	return true

func reaver_hint(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var reaver=g.night.creatures.reaver
	var b=reaver.blade
	if reaver.dangerous() and b.stage!="out":
		var tip="让飞刃打追兵" if b.cuts==0 else "借刃开路 × "+str(b.cuts)
		g.draw_encounter_label("躲开红线 · "+tip,g.GOLD,minf(b.p.y,b.home.y)<160)
		return true
	if g.elapsed-reaver.cut_at<g.night.creatures.by_id.reaver.cut_notice:
		var count=" × "+str(b.cuts) if b!=null and b.cuts>0 else ""
		g.draw_encounter_label("借刃开路"+count,g.MINT)
		return true
	return false

func heal_hint(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var c=g.night.creatures
	var cut=c.heal_cut
	if g.elapsed-cut.cut_at<c.by_id.lantern.notice:
		g.draw_encounter_label(cut.notice,g.GOLD if cut.by_arrow else (g.HUES[g.STAG] if cut.relayed else g.MINT))
		return true
	if not cut.open(g,cut.lamp): return false
	var below=minf(cut.lamp.p.y,cut.lamp.patient.p.y)<160
	if _arrow_cut!=null:
		g.draw_encounter_label("箭已对准绿线 · 侧移躲箭",g.GOLD,below)
		return true
	if _arrow_miss and cut.lamp.get("arrow_lamp",false):
		g.draw_encounter_label("先躲箭 · 再穿过绿线",g.GOLD,below)
		return true
	# A tower can be dropped while dodging a charge. Never ask the hunter
	# to walk into the beam during a hostile warning.
	var tower=g.tower_cut_site()!=null
	var waiting=false
	for e in g.enemies:
		if e.hp<=0 or is_same(e,cut.lamp): continue
		if e.get("arrow_archer",false) and e.pattern==0 and e.windup<=0: waiting=true
		if e.windup<=0 and e.charge<=0: continue
		if not tower or e.k!=1: return false
		g.draw_encounter_label("侧移躲冲锋 · 按 E 放雷塔",g.GOLD,below)
		return true
	if waiting and cut.lamp.get("arrow_lamp",false):
		var guide="站在绿线后 · 引箭断疗" if not tower else "引箭穿绿线 · 也可按 E 放塔"
		g.draw_encounter_label(guide,g.GOLD,below)
		return true
	if tower:
		g.draw_encounter_label("按 E 放雷塔 · 截断治疗",g.HUES[g.STAG],below)
		return true
	var tip="穿过绿线中段 · 截断治疗"
	if g.card_cd>0: tip+=" · E 冷却 -%.1f 秒"%c.by_id.lantern.refund
	g.draw_encounter_label(tip,g.MINT,below)
	return true

func spider_hint(g) -> bool:
	var snare=g.night.snare
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if snare.spider!=null:
		var kind=snare.kind(g,snare.spider)
		var text="跳蛛锁定 · 走出红圈"
		if kind.is_empty() and g.elapsed>=g.night.web.rules.start:
			text="走出红圈 · 引追兵踩网"
			var spider=snare.spider
			if g.elapsed<spider.get("web_lesson",0) and not spider.lured:
				text="往左退 · 引追兵踩网" if spider.launch.x>spider.lock.x else "往右退 · 引追兵踩网"
		match kind:
			"grass": text="萤草能截停跳蛛 · 准备反击"
			"ice": text="冰草能截停跳蛛 · 落地减速"
			"fire": text="火草能截停跳蛛 · 落地爆燃"
			"both": text="跳蛛落草 · 冰火齐发"
			"wire": text="雷网能截停跳蛛 · 落地放电"
		g.draw_encounter_label(text,g.MINT if kind!="" else g.GOLD,snare.spider.lock.y<180)
		return true
	if g.elapsed-snare.caught_at<g.night.creatures.by_id.spider.stun:
		g.draw_encounter_label("跳蛛已截停",g.MINT)
		return true
	return false

func web_ground(g):
	var web=g.night.web
	web_contact=null
	if g.elapsed-web.burn_at<web.rules.flash:
		g.creature_cues.web_burn(g,web)
	elif web.active(g):
		web_contact=g.web_cast_contact()
		if web_contact!=null: g.creature_cues.web_ready(g,web,web_contact)

func web_hint(g) -> bool:
	var web=g.night.web
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if g.elapsed-web.burn_at<web.rules.notice:
		var hits=web.embers.size()
		g.draw_encounter_label("火墙烧网 · 点燃追兵 × %d"%hits if hits else "火墙已烧掉蛛网",g.FLAME,web.burn_p.y<180)
		return true
	if not web.active(g): return false
	var below=web.p.y<180
	if web_contact!=null:
		var cue="按 E 烧网脱身" if web.contains(g.hero) else "按 E 烧网 · 点燃追兵"
		if g.current()!=g.WOLF: cue="Q 换烬狼 · E 烧网"
		g.draw_encounter_label(cue,g.GOLD,below)
	elif g.dash<=0 and web.contains(g.hero):
		g.draw_encounter_label("踩到蛛网 · 空格冲出" if g.dash_cd<=0 else "走出蛛网 · 追兵更慢",g.GOLD,below)
	elif web.count>0:
		g.draw_encounter_label("蛛网减速 · 追兵 × %d"%web.count,g.MINT,below)
	elif g.elapsed-web.born_at<web.rules.notice:
		g.draw_encounter_label("绕到网后 · 让追兵减速",g.GOLD,below)
	else: return false
	return true

func begin_arrows():
	_marked_grass=0
	ember_prompt=false
	_arrow_cut=null
	_arrow_miss=false

func draw_arrow_cut(g):
	if _arrow_cut!=null: g.creature_cues.arrow_cut(g,_arrow_cut,_cut_dir)

# Re-evaluate in flight so parrying the arrow or lighting the grass clears
# the cue. Keep the flame beside the lane, never over the red centre line.
func ember_arrow(g,source,flying):
	var dir=source.v.normalized() if flying else source.dir
	# A single arrow can sever a link, then hit a plant farther downrange.
	# Recheck both predictions each frame in case the patient moves.
	if g.night.creatures.heal_cut.lamp!=null and source.has("ember_owner"):
		var point=g.arrow_cut_target(source)
		if point!=null:
			if _arrow_cut==null:
				_arrow_cut=point
				_cut_dir=dir
		elif source.get("arrow_archer",false) and (not flying or (g.hero-source.p).dot(dir)>0):
			_arrow_miss=true
	var i=g.ember_target(source)
	if i<0: return
	if source.get("ember_intro",false):
		ember_prompt=(g.hero-source.p).dot(dir)>0 if flying else source.pattern==0
	if flying:
		var tail=source.p-dir*26
		g.draw_line(tail,source.p,g.INK,10)
		g.draw_line(tail,source.p,g.FLAME,6)
		g.draw_line(tail+dir*5,source.p,g.GOLD,3)
		if not g.subtle:
			g.diamond(tail-dir*6,4,g.FLAME)
			g.diamond(tail-dir*14,2,g.GOLD)
	if _marked_grass & (1<<i): return
	_marked_grass|=1<<i
	var patch=g.glade.patches[i]
	var side=dir.orthogonal()
	if (patch-source.p).dot(side)<-1: side=-side
	var reach=g.glade.rules.radius+32
	if (patch+side*reach).distance_squared_to(g.hero)<44*44: side=side.rotated(1.0)
	var lift=0 if g.subtle else roundi(2*sin(g.elapsed*14))
	g.sprite(_ember,patch+side*(reach+lift),3)
	g.night.forms.chevron(g,patch+side*(reach-28),-side,7,g.GOLD)

func mouse_hint(g):
	var c=g.night.creatures
	var e=c.runner
	if e==null or not e.mouse_turned or e.mouse_blocked or not c.mouse.available(g,e): return false
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if c.mouse.sealed(g,e):
		g.draw_encounter_label("火墙已封路 · 准备追击",g.GOLD)
		return true
	if g.current()!=g.WOLF or g.card_cd>0 or g.next_card()>=0: return false
	var wall=g.fire_wall(g.hero,g.aim,g.next_card(),true)
	if not g.grass.overlaps(g,e.lock,wall[0],wall[1]): return false
	g.draw_encounter_label("按 E 封住蓝晶 · 让它回头",g.MINT)
	return true

func creature_hint(g):
	var c=g.night.creatures
	var bomb=c.by_id.bomb
	if c.hint==bomb.name+" · "+bomb.tip:
		for e in g.enemies:
			if e.hp<=0 or e.get("species","")!="bomb" or e.windup>0: continue
			if e.ice>0 or e.get("bound_until",0)>g.elapsed: continue
			if e.has("tower_target"):
				g.draw_encounter_label("火囊兽转向雷塔 · 保持距离",g.HUES[g.STAG],e.p.y<200)
				return
			if g.current()==g.STAG and g.card_cd<=0 and g.next_card()<0 and g.live_decoy()==null:
				g.draw_encounter_label("火囊兽 · 按 E 放塔再退开",g.GOLD,e.p.y<200)
				return
	if c.hint==g.night.director.rules.bat_pair.hint:
		for e in g.enemies:
			if not e.get("bat_pair",false) or e.species!="bat" or (e.windup<=0 and e.charge<=0): continue
			var aligned=c.bat.preview(g,e)!=null
			g.draw_encounter_label("现在侧移 · 引蝠撞盾" if aligned else "侧移躲开扑击",g.GOLD)
			return
	g.draw_encounter_label(c.hint,g.GOLD)

func _bomb_hint(g,c,e):
	var shell=c.crack_target(g,e)!=null
	var below=e.p.y<200
	var r=c.by_id.bomb
	var inside=g.hero.distance_to(e.p)<=r.radius
	if inside and e.windup<=r.escape_warning:
		g.draw_encounter_label("快走出红圈",g.RED,below)
	elif e.has("fuse_delay"):
		var action="击杀反爆" if not shell else "击杀破盾"
		if not shell and g.current()==g.CROW and g.pair[1-g.hand]==g.WOLF and g.mask_cd<=0:
			action="Q 换烬狼近射"
		g.draw_encounter_label("霜环延时 %.1f 秒 · "%e.fuse_delay+action,g.HUES[g.CROW],below)
	elif shell:
		g.draw_encounter_label("击杀火囊兽破盾 · 或走出红圈",g.GOLD,below)
	elif g.current()==g.CROW and g.card_cd<=0 and g.next_card()<0 and c.fuse_time(g,e)>0 and g.hero.distance_to(e.p)<=g.Book.technique(g.CROW,-1).radius:
		var tip="按 E 延缓自爆 · 或走出红圈" if inside else "圈外安全 · 按 E 延时反击"
		g.draw_encounter_label(tip,g.GOLD,below)
	elif e.get("tower_fuse",false):
		var crow=g.pair[1-g.hand]==g.CROW and g.other_deck.is_empty() and g.mask_cd<=0 and g.other_card_cd<=0
		if inside:
			g.draw_encounter_label("雷塔诱爆 · 走出红圈",g.RED,below)
		elif crow and e.windup>r.escape_warning and c.fuse_time(g,e)>0 and g.hero.distance_to(e.p)<=g.Book.technique(g.CROW,-1).radius:
			g.draw_encounter_label("雷塔诱爆 · Q 换霜鸦 → E 延时",g.HUES[g.STAG],below)
		else:
			g.draw_encounter_label("雷塔诱爆 · 留在圈外或击杀反爆",g.HUES[g.STAG],below)
	else:
		g.draw_encounter_label("击杀火囊兽反爆 · 或走出红圈",g.GOLD,below)

func shell_hint(g) -> bool:
	var c=g.night.creatures
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if c.fuse!=null and c.fuse.hp>0 and c.fuse.windup>0:
		_bomb_hint(g,c,c.fuse)
		return true
	if g.elapsed-c.shell_at<c.by_id.beetle.notice:
		var message="引翼撞盾" if c.shell_source=="bat_shell" else "借火破盾"
		if c.shell_source=="hammer_shell": message="引锤破盾"
		for e in g.enemies:
			if e.hp<=0 or e.get("shell_until",0)<=g.elapsed: continue
			message+=" · 靠近出刀" if g.current()==g.FOX else " · 正面追击"
			break
		g.draw_encounter_label(message,g.MINT)
		return true
	if g.elapsed-c.frost_blast_at<c.by_id.bomb.fuse_notice:
		var combo=c.frost_blast_at==c.tower_blast_at
		g.draw_encounter_label("雷塔诱爆 · 霜环反击命中" if combo else "霜环压爆 · 反爆命中",g.MINT)
		return true
	if g.elapsed-c.tower_blast_at<c.by_id.bomb.fuse_notice:
		g.draw_encounter_label("雷塔诱爆 · 反爆命中" if c.tower_counter else "雷塔诱爆 · 成功避开自爆",g.MINT)
		return true
	return false

# The reserved lane can close before the hammer locks. Only point away
# from the centre, with enough time and room to clear the actual circle.
func _vertical_escape(g,offset):
	return sqrt(maxf(0,g.SLAM_RADIUS**2-offset.x**2))-absf(offset.y)+g.PLAYER_RADIUS

func hammer_exit(g,guard) -> int:
	var side=guard.get("shell_exit",0)
	if not guard.has("shell_guard") or side==0 or g.dash>0: return 0
	var offset=g.hero-guard.slam
	if offset.y*side<0 or not g.in_slam(guard.slam): return 0
	var distance=_vertical_escape(g,offset)
	var end=g.hero+Vector2(0,side*distance)
	if not g.FIELD.has_point(end): return 0
	var speed=g.hunter.walk_speed*g.free_build.speed()
	var web=g.night.web
	if web.active(g) and web.contains(Geometry2D.get_closest_point_to_segment(web.p,g.hero,end)):
		speed*=web.rules.hunter
	if speed*guard.windup<distance: return 0
	for e in g.enemies:
		if e.hp<=0: continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,g.hero,end)
		var approach=g.hero.distance_to(foot)/speed*e.speed
		var margin=maxf(g.night.director.rules.hammer_shell.clearance,g.PLAYER_RADIUS+approach)
		if foot.distance_squared_to(e.p)<(e.r+margin)**2: return 0
	return side

func _tower_hammer_hint(g,guard,inside) -> bool:
	if not g.night.active: return false
	var ready=g.night.hammer.tower(g,guard)!=null
	var side=hammer_exit(g,guard) if inside else 0
	if not ready:
		if g.dash>0 or g.night.thunder.hammer_site(g,guard)==null: return false
		if not inside and g.next_card()!=g.THROW: return false
		if guard.has("shell_guard") and inside and side==0: return false
		var speed=g.hunter.walk_speed*g.free_build.speed()
		if g.night.web.active(g): speed*=g.night.web.rules.hunter
		var distance=g.SLAM_RADIUS+g.PLAYER_RADIUS-g.hero.distance_to(guard.slam)
		if side!=0: distance=_vertical_escape(g,g.hero-guard.slam)
		if guard.windup<g.night.thunder.rules.hammer.react+maxf(0,distance)/speed: return false
	var cue="留在圈外 · 等雷塔反击" if ready else "留在圈外 · 按 E 远投雷塔"
	if inside:
		var escape="快走出红圈"
		if side!=0: escape="向上出圈" if side<0 else "向下出圈"
		cue=("雷塔就绪 · " if ready else "按 E 放塔 · ")+escape
	g.draw_encounter_label(cue,g.RED if inside else g.HUES[g.STAG],guard.slam.y<220)
	return true

func hammer_hint(g) -> bool:
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	var hammer=g.night.hammer
	var shot=g.night.crossfire
	var archer=shot.archer
	if archer!=null and (archer.hp<=0 or archer.windup<=0): archer=null
	var early=false
	var lesson=false
	# A locked hammer takes priority over advice about another approaching one.
	for guard in g.enemies:
		if not guard.has("slam") or not hammer.enabled(g,guard): continue
		if guard.windup<=0:
			if g.elapsed<guard.get("hammer_hint",0.0):
				early=true
				if guard.has("shell_guard"): lesson=true
			continue
		var inside=g.in_slam(guard.slam)
		if archer!=null and is_same(archer.get("volley_guard"),guard):
			if shot.crossing(g,archer)==null:
				g.draw_encounter_label("躲开红圈和箭线！射手还会放箭",g.RED)
			elif inside: g.draw_encounter_label("快走出红圈！重锤会反击射手",g.RED)
			else: g.draw_encounter_label("留在圈外 · 金箭会反击射手",g.GOLD)
		elif _tower_hammer_hint(g,guard,inside): return true
		elif hammer_shell_ready:
			var cue="快走出红圈 · 重锤能破盾" if inside else "留在圈外 · 等落锤破盾"
			if inside:
				var side=hammer_exit(g,guard)
				if side!=0: cue="向上走出红圈 · 引锤破盾" if side<0 else "向下走出红圈 · 引锤破盾"
			g.draw_encounter_label(cue,g.RED if inside else g.GOLD,guard.slam.y<220)
		elif inside: g.draw_encounter_label("快走出红圈！落锤会砸开追兵",g.RED)
		else: g.draw_encounter_label("留在圈外 · 带金箭头的追兵会被推开",g.GOLD)
		return true
	if archer!=null:
		var guard=archer.get("volley_guard")
		if guard!=null and hammer.enabled(g,guard) and archer.windup>maxf(guard.cd,0)+g.SLAM_WINDUP:
			g.draw_encounter_label("引重锤砸箭线 · 红圈亮起再侧移",g.GOLD)
		else:
			g.draw_encounter_label("箭还会射出 · 横移躲开红线",g.RED)
		return true
	if _clash_hint(g,g.night.clash): return true
	if g.elapsed-shot.last_return<shot.rules.notice:
		g.draw_encounter_label("重锤断箭 · 灯灵暂时无法治疗" if shot.stopped_heal else "重锤断箭 · 反击射手",g.MINT)
		return true
	if g.elapsed-hammer.shock_at<g.night.thunder.rules.hammer.notice:
		g.draw_encounter_label("雷塔借锤 · 跳电击中盾甲虫" if hammer.shock_shell!=null else "雷塔借锤 · 反击重甲",g.HUES[g.STAG])
		return true
	# The same hammer can push back runners and break a shell. Give the
	# short attack opening the label; the push arrows still show the exit.
	var c=g.night.creatures
	if c.shell_source=="hammer_shell" and g.elapsed-c.shell_at<c.by_id.beetle.notice: return false
	if hammer.scattered and not hammer.caught and g.elapsed-hammer.landed<g.night.director.rules.hammer.notice:
		g.draw_encounter_label("追兵被砸开了，趁现在脱身",g.MINT)
		return true
	if early:
		for e in g.enemies:
			if e.k==2 and e.hp>0 and e.has("volley_guard") and hammer.enabled(g,e.volley_guard):
				g.draw_encounter_label("射手跟着重甲 · 引锤砸箭线，红圈亮起再走",g.GOLD)
				return true
		if g.night.active and g.STAG in g.pair:
			if g.current()==g.STAG and g.card_cd<=0 and g.next_card()<0:
				g.draw_encounter_label("等红圈亮起 · 按 E 放塔后马上躲开",g.HUES[g.STAG])
				return true
			if g.current()!=g.STAG and g.mask_cd<=0 and g.other_card_cd<=0 and g.other_deck.is_empty():
				g.draw_encounter_label("Q 换鸣鹿 · 红圈亮起再放塔",g.HUES[g.STAG])
				return true
		if lesson:
			for e in g.enemies:
				if e.has("hammer_beetle") and c._armored(g,e):
					g.draw_encounter_label("引盾甲虫到锤下 · 等红圈再躲",g.GOLD)
					return true
		g.draw_encounter_label("金冠重甲来了 · 把追兵引到锤下，等红圈出现再躲开",g.GOLD)
		return true
	return false

func loot(g):
	for item in g.night.loot.active:
		var p=item.p
		if item.kind==0:
			if not g.subtle: g.draw_circle(p,10,Color(ICE,0.12))
			g.sprite(stamps[0],p,2.25 if item.value>1 else 1.6)
			continue
		var tint=HONEY if item.kind==1 else g.RED
		if not g.subtle:
			p.y+=2*sin(g.clock_time*4+p.x)
			g.draw_circle(p,16,Color(tint,0.15))
		g.sprite(stamps[item.kind],p,2.5 if item.kind==1 else 2)
	for e in g.enemies:
		if not e.get("night_elite",false) or e.has("king") or e.hp<=0: continue
		var c=g.night.clash
		if c.phase=="break" and c.left>0 and (is_same(e,c.guard) or is_same(e,c.charger)): continue
		var r=e.r+6
		for i in 4:
			var angle=PI*0.5*i
			g.draw_arc(e.p,r,angle-0.48,angle+0.48,7,HONEY,2)
		g.sprite(stamps[3],e.p+Vector2.UP*(r+9),2)

func _inspect(g,i,x):
	var f=g.free_build
	var mask=g.pair[i]
	var name=g.MASKS[mask]
	var area=Rect2(x+96,233,380,40)
	if area.has_point(g.hover):
		var main=f.mains[i]
		var link=f.links[i]
		var skill=g.night.skill_name(g,mask,main)
		var first=["减速身边的敌人","挥刀攻击周围敌人，弹开敌弹","在前方放一堵火墙","在脚下放一座自动攻击的雷塔"][mask]
		if main>=0: first=f.tip(main)
		if f.ranks[i]>=3: first=g.night.upgraded_tip(g,main,f.wind[i])
		var second="捡到金星时按 R 查看技能升级"
		if link>=0:
			second=g.CARDS[link]+"    ·    "+(g.night.upgraded_tip(g,link) if f.ranks[i]>=4 else f.tip(link))
		g.draw_rect(area,g.GOLD,false,2)
		g.mid(name+"  E  "+skill+"    ·    "+first,640,520,19,g.GOLD,true)
		g.mid(second,640,550,17,g.WHITE)
		return true
	var slot=0
	for id in g.growth.owned[mask]:
		if g.growth.is_shape(id): continue
		area=Rect2(x+114+slot*71,352,70,55)
		slot+=1
		if not area.has_point(g.hover): continue
		var card=g.growth.card(mask,id)
		var other=g.MASKS[g.pair[1-i]]
		var hint="让"+name+"上场时生效"
		if id==11: hint="让"+other+"上场，"+name+"留在后备时生效"
		elif id in [6,10]: hint="%s上场，普攻每命中 %d 轮，%s自动出手"%[name,g.bond.rules.interval,other]
		elif id==5: hint=name+"留在后备时，"+other+"放 E 后的首次普攻命中还会追加"+g.bond.rules.night_reserve[mask].verb
		g.draw_rect(area,g.GOLD,false,2)
		g.mid(name+"  ·  "+card.name+"    "+card.tip,640,520,19,g.GOLD,true)
		g.mid(hint,640,550,17,g.WHITE)
		return true
	return false

func pause(g):
	g.draw_rect(g.SCREEN,Color("030916af"))
	g.buttons.clear()
	g.box(Rect2(95,48,1090,623),Color("0b142b"),g.BLUE)
	g.label("战斗暂停",137,123,32,g.WHITE,true)
	g.label("生存   "+_clock(floorf(g.elapsed)),485,119,21,g.WHITE,true)
	g.label("等级   %d"%g.night.level,748,119,20,ICE,true)
	g.label("击杀   %d"%g.kills,970,119,20,g.GOLD,true)
	var ui=g.free_build_art
	for i in 2: ui._summary_mask(g,i,137+i*516)
	ui.night_stats(g)
	g.draw_rect(Rect2(137,488,1006,2),g.BLUE)
	if not _inspect(g,0,137) and not _inspect(g,1,653):
		var tip="鼠标移到 E 技能或已学的被动上，查看效果"
		if g.CROW in g.pair and g.WOLF in g.pair:
			tip="霜鸦减速后按 Q，烬狼近射第一枪能炸开追兵    ·    鼠标移到 E 或被动上看效果"
		g.mid(tip,640,520,19,g.WHITE,true)
		var combo=g.bond.combo(g)
		g.mid("普攻命中 %d 轮后，下次冲刺触发%s    ·    %s"%[g.bond.rules.interval,combo.name,combo.tip],640,550,17,g.PALE)
	g.button(Rect2(222,575,378,60),"返回标题   T","free_leave")
	g.button(Rect2(629,575,427,60),"继续战斗   Esc","resume",0,true)

func _report_mask(g,i,total,percent):
	# Credits follow the mask that caused each hit, including off-field damage.
	var mask=g.starting_pair[i]
	var amount=g.dealt[mask]
	var tint=g.HUES[mask]
	var x=137+i*516
	g.draw_rect(Rect2(x,221,490,170),Color(tint,0.075))
	g.draw_rect(Rect2(x,221,490,3),tint)
	var face=Vector2(x+78,307)
	g.draw_circle(face,60,Color(tint,0.09))
	g.sprite(g.players[mask],face,6,Color.WHITE,i==1)
	g.label(g.MASKS[mask],x+155,271,28,tint,true)
	var lead="续玩首发" if g.night.recap.partial else "首发"
	g.label(lead if i==0 else "搭档",x+230,269,17,g.PALE)
	g.label(g.free_build_art.night_weapon(g,mask).name,x+335,269,18,g.WHITE,true)
	var number=String.num(amount,1).trim_suffix(".0")
	if amount>0 and number=="0": number="< 0.1"
	g.label(number,x+155,325,35 if number.length()<=9 else 23,g.WHITE,true)
	g.draw_rect(Rect2(x+155,346,307,12),g.INK)
	if total<=0: return
	var share=amount/float(total)
	g.mid("%.1f%%"%percent,x+417,323,22,tint,true)
	if amount<=0: return
	var width=maxi(1,roundi(307*share))
	g.draw_rect(Rect2(x+155,346,width,12),tint)
	g.draw_rect(Rect2(x+155,346,width,3),tint.lightened(0.55))

func _report_line(g,y,title,text,tint):
	g.diamond(Vector2(153,y-7),6,tint)
	g.label(title,178,y,20,tint,true)
	g.label(text,306,y,21,g.WHITE,true)

func result(g):
	g.buttons.clear()
	g.box(Rect2(95,48,1090,623),Color("0b142b"),g.BLUE)
	var recap=g.night.recap
	var cause=not g.win and not g.last_hit.is_empty()
	g.label("守住萤火林" if g.win else "狩猎结束",137,111 if cause else 126,37,g.MINT if g.win else g.WHITE,true)
	if g.win: g.sprite(stamps[3],Vector2(360,111),4)
	elif cause: g.label("最后一击   ·   "+g.last_hit,140,144,18,g.RED.lightened(0.3),true)
	var time=g.night.rules.duration if g.win else floorf(g.elapsed)
	var stats=[_clock(time),str(g.night.level),str(g.kills)]
	for i in 3:
		var x=629+i*204
		g.mid(["生存","等级","击杀"][i],x,96,17,g.PALE)
		g.mid(stats[i],x,135,29,[g.WHITE,ICE,g.GOLD][i],true)
	g.draw_rect(Rect2(137,163,1006,2),g.BLUE)
	g.label("面具伤害",137,202,20,g.WHITE,true)
	g.label("上场与后备合计",246,201,17,g.PALE)
	if recap.partial: g.label("仅计续玩后的伤害与配合",924,201,17,g.GOLD,true)
	var lead=g.dealt[g.starting_pair[0]]
	var total=lead+g.dealt[g.starting_pair[1]]
	var percent=roundf(1000.0*lead/total)/10.0 if total>0 else 0.0
	_report_mask(g,0,total,percent)
	_report_mask(g,1,total,100.0-percent)
	var highlight=recap.highlight(g)
	if not highlight.is_empty():
		_report_line(g,453,"本局配合",highlight,g.MINT)
	_report_line(g,485 if highlight.is_empty() else 515,"下局试试",recap.tip(g),g.GOLD)
	g.button(Rect2(137,575,253,60),"返回标题   Esc","title")
	g.button(Rect2(410,575,292,60),"换搭档   Tab","night_repick")
	g.button(Rect2(722,575,421,60),"原搭档再战   R","night_retry",0,true)
