extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bridge_rigging.json"))
var notice=""
var notice_left=0.0
var fallen=0
var owner=-1
var partner=-1
var form=-1
var wind_owner=-1
var thrown=false
var held=[]
var _power=1.0
var _support=1.0
var _settled=false

func clear():
	notice=""
	notice_left=0.0
	fallen=0
	owner=-1
	partner=-1
	form=-1
	wind_owner=-1
	thrown=false
	_release()
	_settled=false

func _say(text):
	notice=text
	notice_left=rules.notice

func begin(g):
	clear()
	var center=g.rope_span.rect.get_center()
	var state=g.encounter_rng.state
	for side in [-1,1]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=center+Vector2(side*rules.approach,0)
		if g.hero.distance_to(at)<rules.safe: continue
		var guard=g.spawn(3,at)
		guard.hp=rules.guard_hp
		guard.maxhp=guard.hp
		g.fx("ring",at,g.GOLD,0.23,26)
	g.encounter_rng.state=state

func _release():
	for e in held:
		if e.has("bridge_hold"):
			e.bound_until=e.bridge_hold
			e.erase("bridge_hold")
	held.clear()

func tick(g,dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if held.is_empty(): return
	if g.rope_span.phase!="warn":
		_release()
		return
	# Hold only the actual targets of the gust. A second gust cannot add
	# the same body twice, and cutting the rope ends the restraint.
	var box=g.rope_span.rect.grow(-rules.inset)
	for e in held:
		if e.hp<=0: continue
		e.p=e.p.clamp(box.position,box.end)
		e.push=Vector2.ZERO

func _mob(g,e):
	return e.hp>0 and e.k<g.BOSS and not e.has("rope_cutter")

func eligible(g,e):
	return fallen<rules.limit and _mob(g,e) and g.rope_span.rect.has_point(e.p)

func count(g):
	var total=0
	for e in g.enemies:
		if eligible(g,e): total+=1
	return mini(total,int(rules.limit)-fallen)

func in_reach(g):
	return g.rope_span.phase=="warn" and g.hero.distance_to(g.rope_span.rect.get_center())<=g.WIND_REACH

func can_cast(g):
	if g.rope_span.phase!="warn" or g.card_cd>0: return false
	if g.next_card()==g.WIND: return in_reach(g)
	if g.next_card()!=g.THROW: return false
	var target=null if g.manual else g.auto_target(g.hero,g.current())
	return _can_drop(g,g.aimed_point(g.THROW,target))

func gather(g):
	var f=g.rope_span
	wind_owner=g.current()
	for e in g.enemies:
		if held.size()>=rules.limit: break
		if not _mob(g,e) or e.has("bridge_hold") or e.p.distance_to(f.rect.get_center())>rules.capture: continue
		e.bridge_hold=e.get("bound_until",0.0)
		e.bound_until=maxf(e.bridge_hold,g.elapsed+f.left)
		e.push=Vector2.ZERO
		held.append(e)
		g.fx("ring",e.p,g.MINT,0.22,e.r+6)
	_say("聚风困住 %d · 先撤出红框"%held.size() if not held.is_empty() else "桥上暂无追兵 · 先撤离")

func _can_drop(g,point):
	var f=g.rope_span
	# Auto targeting cannot tear out the floor from under the hunter.
	return f.phase=="warn" and f.rect.has_point(point) and (g.manual or not f.rect.has_point(g.hero))

func throw_at(g,point):
	if not _can_drop(g,point): return
	thrown=true
	g.rope_span.drop(g)

func _claim(g,mask):
	owner=mask
	partner=g.pair[1-g.pair.find(mask)]
	form=g.imprint_form(mask)
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power

func collapse(g):
	_claim(g,g.current() if thrown or wind_owner<0 else wind_owner)
	_release()

func _assist(g,foe):
	if foe==null or foe.hp<=0: return
	match partner:
		g.CROW: g.chill(foe,3,partner)
		g.WOLF: g.ignite(foe,0,partner)
		g.FOX:
			var edge=Vector2(29,29)
			g.fx("sever",foe.p-edge,g.HUES[partner],0.21,13,foe.p+edge)
			g.damage(foe,rules.slash*_support,false,partner)
		g.STAG:
			var target=g.nearest(foe.p,rules.reach,[foe])
			if target!=null:
				g.fx("bolt",foe.p,g.HUES[partner],0.22,1,target.p)
				g.damage(target,rules.arc*_support,false,partner)

func sink(g):
	if owner<0: return
	var f=g.rope_span
	var before=fallen
	for e in g.enemies:
		if not _mob(g,e) or not f.rect.has_point(e.p): continue
		if fallen>=rules.limit:
			e.p=f._shore(e.p)
			continue
		fallen+=1
		g.fx("bridge_splash",e.p,g.MINT,0.56,e.r)
		g.damage(e,e.hp,false,owner)
	if before==fallen: return
	g.play_fx("thud")
	g.impact_time=maxf(g.impact_time,0.045)
	g.shaken=maxf(g.shaken,0.09)
	var combo=thrown and wind_owner==partner
	_say(("换面断桥" if combo else "追兵落水")+" × %d"%fallen)
	# A single recoil through the cut rope, even for late arrivals.
	if _settled or f.foe==null: return
	_settled=true
	var cutter=f.foe
	g.fx("bolt",f.knot,g.HUES[partner],0.27,1,cutter.p)
	_assist(g,cutter)
	g.damage(cutter,(rules.snap+(rules.relay if combo else 0))*_power,false,owner)
	cutter.weak=maxf(cutter.weak,rules.weak)

func aim_knot(g):
	var f=g.rope_span
	if f.phase!="warn": return false
	# Aiming an E at the boards should not let a wide auto-swing save
	# the bridge instead. Direct aim at the gold knot always takes priority.
	if g.next_card()==g.THROW and g.card_cd<=0 and f.rect.has_point(g.cursor):
		return g.cursor.distance_to(f.knot)<=rules.knot
	return true

func preview(g):
	return g.manual and aim_knot(g) and g.sling.aim_at(g,g.rope_span.knot,rules.knot,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	var f=g.rope_span
	if not aim_knot(g) or not g.sling.aim_at(g,f.knot,rules.knot,mask,p,dir,w,index): return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.18,1,f.knot)
	_cut(g,mask)

func projectile(g,b,old):
	if g.sling.crosses(g.rope_span.knot,rules.knot,old,b.p,g.SHOT_RADIUS): _cut(g,b.mask)

func _cut(g,mask):
	var f=g.rope_span
	var cutter=f.foe
	if cutter==null or not f.save_bridge(g): return
	_claim(g,mask)
	_release()
	var hue=g.HUES[mask]
	var center=f.rect.get_center()
	var area=f.rect.grow(rules.wide if form==g.growth.WIDE else 0)
	g.fx("bolt",f.knot,hue,0.26,1,cutter.p)
	g.fx("ring",center,hue,0.28,area.size.y*0.5)
	g.impact_time=maxf(g.impact_time,0.045)
	g.shaken=maxf(g.shaken,0.085)
	var last=f.knot
	var hits=0
	for e in g.enemies:
		if hits>=rules.limit: break
		if not _mob(g,e) or not area.has_point(e.p): continue
		hits+=1
		match mask:
			g.CROW: g.chill(e,3,mask)
			g.WOLF: g.ignite(e,0,mask)
			g.STAG:
				g.fx("bolt",last,hue,0.2,1,e.p)
				last=e.p
			g.FOX:
				e.push+=e.p.direction_to(center)*rules.drag
				g.fx("sever",e.p-Vector2(24,0),hue,0.2,10,e.p+Vector2(24,0))
		g.damage(e,rules.sweep*_power,false,mask)
	match mask:
		g.CROW: g.chill(cutter,3,mask)
		g.WOLF:
			g.fx("beam",f.knot,g.FLAME,0.38,18,cutter.p)
			g.ignite(cutter,0,mask)
		g.STAG:
			g.fx("bolt",last,hue,0.24,1,cutter.p)
			g.play_fx("zap")
		g.FOX: g.fx("sever",f.knot,hue,0.25,23,cutter.p)
	_assist(g,cutter)
	var amount=rules.counter+(rules.focused if form==g.growth.FOCUSED else 0)
	if mask==g.STAG: amount+=rules.conduct*hits
	g.damage(cutter,amount*_power,false,mask)
	cutter.weak=maxf(cutter.weak,rules.weak)
	_say(rules.actions[mask]+"保桥 · "+g.MASKS[partner]+"援助")
