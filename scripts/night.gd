extends RefCounted

const PAIRS=[[0,2],[0,3],[2,3],[0,1],[1,2],[1,3]]
const Save=preload("res://scripts/night_save.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night.json"))
var forms=preload("res://scripts/night_forms.gd").new()
var reactions=preload("res://scripts/night_reactions.gd").new()
var paths=preload("res://scripts/night_paths.gd").new()
var draft=preload("res://scripts/night_draft.gd").new()
var stat_draft=preload("res://scripts/night_stats.gd").new()
var stat_offers=[]
var loot=preload("res://scripts/night_loot.gd").new()
var thunder=preload("res://scripts/night_thunder.gd").new()
var director=preload("res://scripts/night_director.gd").new()
var active=false
var level=1
var xp=0
var pending=0
var gold=0
var focus=0
var editing=0
var next_save=0.0
var _profiles=[null,null,null,null]

func weapon(g,mask):
	var w=g.growth.profile(g,mask,rules.weapons[mask])
	if mask==g.STAG: return thunder.profile(g,w)
	var scale=g.free_build.reach()
	# A full circle cannot gain more arc. Cache the resulting reach as
	# part of the usual weapon profile, including its targeting preview.
	if mask==g.FOX and w.arc==TAU:
		scale*=1.0+(g.free_build.projectile_size()-1.0)*g.growth.card(mask,g.growth.WIDE).size_to_reach
	if scale==1.0: return w
	var cached=_profiles[mask]
	if cached!=null and is_same(cached.base,w) and cached.scale==scale: return cached.weapon
	var changed=w.duplicate()
	changed.reach*=scale
	_profiles[mask]={"base":w,"scale":scale,"weapon":changed}
	return changed

func prepare(g,enabled):
	active=enabled
	level=1
	stat_offers.clear()
	xp=0
	pending=0
	gold=0
	focus=0
	editing=0
	next_save=rules.interval
	g.free_build.ranks=[0,0] if enabled else []
	g.growth.night_level=level if enabled else 0
	if enabled:
		g.free_build.stats.resize(g.free_build.rules.night_stats.size())
		g.free_build.stats.fill(0)
	loot.begin(g)

func begin(g):
	stat_draft.begin(g.hunt_seed)
	director.begin(g)
	loot.begin(g)

func need(at=-1) -> int:
	return int(rules.first)+floori(rules.slope*((level if at<0 else at)-1))

func add_xp(g,amount):
	xp+=int(amount)
	while xp>=need():
		xp-=need()
		level+=1
		g.growth.night_level=level
		pending+=1

func add_gold(_g):
	gold+=1

func skills_left(g):
	return g.free_build.ranks.min()<4

func choices(g):
	var f=g.free_build
	var main=f.mains[editing]
	var list=[]
	match f.ranks[editing]:
		0:
			for id in f.rules.mains:
				if id>=0: list.append([id,g.CARDS[id],f.tip(id)])
		1:
			for id in f.rules.links: list.append([id,g.CARDS[id],f.tip(id)])
		2:
			match main:
				g.WIND:
					list=[[1,"风盾","聚风随身移动，拦截并反击敌弹"],[2,"游龙","聚风向前移动，沿途卷起敌人"]]
				g.THROW: list=[[1,"回刃","飞刃停留后回到身边，切开沿途敌人"]]
				_: list=[[1,g.CARDS[main]+"觉醒","两秒后在原处再放一次面具技" if main==g.BAIT else g.Book.UP[main]]]
		3:
			var link=f.links[editing]
			list=[[1,g.CARDS[link]+"觉醒","连续追加两次面具技" if link==g.ECHO else g.Book.UP[link]]]
	return list

func open_skill(g):
	if not skills_left(g): return
	editing=g.hand if g.free_build.ranks[g.hand]<4 else 1-g.hand
	focus=0
	g.mode="night_skill"

func resolve(g):
	if g.mode!="fight": return
	var f=g.free_build
	if gold>0:
		f.offers=draft.choices(g)
		f.focus=0
		if not f.offers.is_empty():
			g.mode="growth"
		elif skills_left(g): open_skill(g)
		else:
			loot.magnet()
			g.card_cd=0
			g.other_card_cd=0
			g.play_fx("ready")
			add_xp(g,rules.full_bonus*gold)
			gold=0
			g.fx("ring",g.hero,g.GOLD,0.4,175)
			g.fx("note",g.hero,g.GOLD,0.85,0,Vector2.ZERO,0,0,"双面 E 就绪 · 吸取蓝晶")
	if g.mode=="fight" and pending>0:
		focus=0
		# Resolve stacked pickups one level at a time, including after a gold pick.
		stat_offers=stat_draft.choices(level-pending+1)
		g.mode="night_stat"
	if g.mode!="fight":
		g.queued_card=false
		g.play_fx("ready")

func done(g,caption):
	g.mode="fight"
	g.accumulator=0.0
	g.play_fx("split")
	g.fx("note",g.hero,g.GOLD,0.9,0,Vector2.ZERO,0,0,caption)
	resolve(g)

func take_skill(g,index):
	if g.mode!="night_skill" or gold<=0: return
	var list=choices(g)
	if index<0 or index>=list.size(): return
	var f=g.free_build
	var id=list[index][0]
	match f.ranks[editing]:
		0:
			f.mains[editing]=id
			# Rebuild the two fixed slots without resetting hand, combat or timers.
			f.equip(g)
		1: f.links[editing]=id
		2:
			if f.mains[editing]==g.WIND: f.wind[editing]=id
			if f.mains[editing]==g.THROW: f.returns[editing]=true
	f.ranks[editing]+=1
	gold-=1
	f.offers.clear()
	done(g,g.MASKS[g.pair[editing]]+" · "+list[index][1])

func take_stat(g,slot):
	if g.mode!="night_stat" or pending<=0 or slot<0 or slot>=stat_offers.size(): return
	var index=stat_offers[slot]
	stat_offers.clear()
	var f=g.free_build
	var old_cd=f.cooldown()
	var old_speed=f.haste()
	var old_dash=f.dash_haste()
	f.stats[index]+=1
	g.power=f.power()
	g.other_power=g.power
	g.card_cd*=f.cooldown()/old_cd
	g.other_card_cd*=f.cooldown()/old_cd
	g.attack_cd*=old_speed/f.haste()
	g.dash_cd*=old_dash/f.dash_haste()
	pending-=1
	done(g,f.stat(index).name+" +%d%%"%roundi(100*f.stat(index).step))

func finish(g):
	g.win=g.hp>0 and g.elapsed>=rules.duration-0.000001
	g.mode="free_result"
	g.play_fx("ready" if g.win else "boom")

func restore(g,s):
	g.pair=s.pair.duplicate()
	g.starting_pair=g.pair.duplicate()
	g.hunt_seed=s.hunt_seed
	var f=g.free_build
	for field in ["stats","mains","links","wind","returns","ranks"]: f.set(field,s[field].duplicate())
	# Pad pre-0.130 saves without reallocating their spent points.
	while f.stats.size()<f.rules.night_stats.size(): f.stats.append(0)
	f.crit_meter=s.get("crit_meter",0)
	g.growth.night_level=s.level
	g.growth.owned=s.owned.duplicate(true)
	f.edit=s.hand
	f.apply(g)
	g.start_wave()
	if s.hand==1: g.exchange_decks()
	for field in ["hp","kills","elapsed","hero","card_cd","other_card_cd","mask_cd","dash_cd"]:
		g.set(field,s[field])
	g.survived=g.elapsed
	level=s.level
	xp=s.xp
	if s.elapsed>0:
		g.enemies.clear()
		g.invul=rules.resume_grace
		director.resume(g)
	loot.restore(s.loot)
	next_save=(floori(g.elapsed/rules.interval)+1)*rules.interval
	g.accumulator=0
