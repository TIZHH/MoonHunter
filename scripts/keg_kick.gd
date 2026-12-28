extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/keg_kick.json"))
var owner=-1
var partner=-1
var chilled=false
var notice=""
var card_id=-1
var radius=0.0
var hits=0
var pulled=0
var shattered=false
var detonated=false
var _power=1.0
var _support=1.0
var _focused=false
var _spent=false
var _held=false

func clear():
	owner=-1
	partner=-1
	chilled=false
	notice=""
	card_id=-1
	radius=rules.radius
	hits=0
	pulled=0
	shattered=false
	detonated=false
	_focused=false
	_spent=false
	_held=false

func ready(g):
	return g.bell_kind==g.POWDER and owner<0 and g.bell_powder.phase in ["burn","frozen"]

func preview(g):
	return g.manual and ready(g) and g.sling.aim_at(g,g.bell_powder.p,rules.barrel,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	if not ready(g) or not g.sling.aim_at(g,g.bell_powder.p,rules.barrel,mask,p,dir,w,index): return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.17,1,g.bell_powder.p)
	_send(g,mask,-1)

# Don't let a held mouse button spend the ice before the player can react.
# Releasing aim once allows a deliberate second shot immediately.
func hold_ice(g):
	if not g.manual or g.bell_powder.duration-g.bell_powder.left>=rules.swap_window:
		_held=false

func projectile(g,b,old):
	if not ready(g) or not g.sling.crosses(g.bell_powder.p,rules.barrel,old,b.p,g.SHOT_RADIUS): return
	# All arrows in a volley share a single contact, even across a swap.
	b.volley.erase("kick_event")
	if b.mask==g.CROW and not chilled and g.bell_powder.freeze(g):
		chilled=true
		_held=g.manual
		return
	if b.mask==g.CROW and g.bell_powder.phase=="frozen" and (_held or g.current()!=g.CROW):
		g.fx("ring",g.bell_powder.p,g.HUES[g.CROW],0.16,30)
		return
	_send(g,b.mask,-1)

func _valid(g,card,point):
	match card:
		g.WIND: return g.hero.distance_to(g.bell_powder.p)<=g.WIND_REACH
		g.THROW: return point.distance_to(g.bell_powder.p)<=rules.throw_range
		g.FUSE: return g.fuse_target()!=null
	return false

func can_cast(g):
	if not ready(g) or g.card_cd>0: return false
	var card=g.next_card()
	var target=g.auto_target(g.hero,g.current()) if card==g.THROW and not g.manual else null
	return _valid(g,card,g.aimed_point(card,target))

func cast(g,card,point):
	if ready(g) and _valid(g,card,point): _send(g,g.current(),card)

func _send(g,mask,source):
	var f=g.bell_powder
	var ice=f.phase=="frozen"
	if mask not in g.pair or not f.kick(g): return
	owner=mask
	partner=g.pair[1-g.pair.find(owner)]
	card_id=source
	var method=g.CARDS[card_id] if card_id>=0 else "普攻"
	shattered=ice and mask!=g.CROW
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power
	var form=g.imprint_form(owner)
	radius=rules.wide if form==g.growth.WIDE else rules.radius
	_focused=form==g.growth.FOCUSED
	notice=("换面碎冰" if shattered else method+"回击")+" · "+g.MASKS[partner]+"援助"
	g.fx("ring",f.p,g.HUES[owner],0.22,40)
	g.impact_time=maxf(g.impact_time,0.038)

func _hit(g,e,amount):
	var primed=e.mark>0
	g.damage(e,amount*_power,primed,owner)
	if primed:
		detonated=true
		if e.mark>0 and e.hp>0: g.explode(e)

func blast(g):
	if _spent or owner<0 or g.boss==null or g.boss.hp<=0: return
	_spent=true
	var boss=g.boss
	var p=boss.p
	var gust=card_id==g.WIND
	if gust: g.fx("pull",p,g.MINT,0.26,rules.gather,p)
	g.fx("pulse",p,g.FLAME,0.32,radius)
	g.fx("ring",p,g.MINT if shattered else g.GOLD,0.37,radius)
	g.burst(p,g.GOLD,14)
	if shattered and 1 not in g.growth.owned[g.CROW]:
		g.fx("frost_ring",p,g.HUES[g.CROW],0.4,radius)
		g.play_fx("crack")
	g.shaken=maxf(g.shaken,0.14)
	g.impact_time=maxf(g.impact_time,0.065)
	g.play_fx("boom")
	# Reserve the keeper's hit regardless of how many pursuers the gust brings.
	for e in g.enemies:
		if hits>=rules.limit: break
		if e.hp<=0 or is_same(e,boss): continue
		if gust and e.p.distance_to(p)<=rules.gather:
			g.interrupt_attack(e,g.MINT)
			e.p=g.bound(p+(e.p-p).limit_length(radius*0.56))
			e.push=Vector2.ZERO
			pulled+=1
		if e.p.distance_to(p)>radius+e.r: continue
		hits+=1
		if partner==g.CROW: g.chill(e,3,partner)
		if partner==g.WOLF: g.ignite(e,0,partner)
		_hit(g,e,rules.splash)
	var assist=g.MASKS[partner]+rules.tips[partner]
	match partner:
		g.CROW: g.chill(boss,3,partner)
		g.FOX:
			var edge=Vector2(45,35)
			g.fx("sever",p-edge,g.HUES[partner],0.23,13,p+edge)
			g.damage(boss,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(boss,0,partner)
		g.STAG:
			var other=g.nearest(p,rules.reach,[boss])
			if other!=null:
				g.fx("bolt",p,g.HUES[partner],0.24,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
			else: assist="破甲"
	_hit(g,boss,rules.hit+(rules.focused if _focused else 0)+(rules.shatter if shattered else 0))
	var result="换面碎冰" if shattered else ("集中重击" if _focused else "火药反击")
	if shattered and g.growth.ice_burst(g,p):
		assist=g.growth.card(g.CROW,2 if 2 in g.growth.owned[g.CROW] else 1).name
	if detonated: result="引信引爆"
	elif pulled>0: result="聚风卷入 × %d"%pulled
	elif not shattered and not _focused and hits>0: result="炸中追兵 × %d"%hits
	notice=result+" · "+assist
