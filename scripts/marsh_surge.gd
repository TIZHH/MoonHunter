extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/marsh_surge.json"))
var owner=-1
var partner=-1
var goal=Vector2.ZERO
var end=Vector2.ZERO
var width=0.0
var hits=0
var notice=""
var notice_left=0.0
var _power=1.0
var _support=1.0
var _armed=false
var _span=[Vector2.ZERO,0.0]

func clear():
	owner=-1
	partner=-1
	goal=Vector2.ZERO
	end=Vector2.ZERO
	width=0.0
	hits=0
	_armed=false
	notice=""
	notice_left=0.0

func tick(dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""

# A visible pair at the far bank replaces some of the ambient pack.
# Keep ordinary spawn rolls identical even when one approach is unsafe.
func lure(g):
	clear()
	var p=g.marsh.p
	var d=g.hero.direction_to(p)
	if d==Vector2.ZERO: d=Vector2.RIGHT
	var state=g.encounter_rng.state
	for sign in [-1,1]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=g.bound(p+d.rotated(sign*rules.flank)*rules.distance)
		if at.distance_to(g.hero)<rules.safe: continue
		g.spawn(0,at)
		g.fx("ring",at,g.GOLD,0.25,20)
	g.encounter_rng.state=state

func _shore(g,source,pull=false):
	var d=source.direction_to(g.marsh.p)
	if d==Vector2.ZERO: d=g.aim
	return g.bound(g.marsh.p+d*rules.shore*(-1 if pull else 1))

func span(g,landing,mask=-1):
	var form=g.imprint_form(g.current() if mask<0 else mask)
	_span[0]=landing
	if form==g.growth.FOCUSED:
		_span[0]+=g.marsh.p.direction_to(landing)*rules.extend
	_span[1]=rules.wide if form==g.growth.WIDE else rules.width
	return _span

func preview(g):
	var f=g.marsh
	if not g.manual or f.phase!="charge" or f.foe==null: return Vector2.ZERO
	var w=g.next_weapon()
	var mask=g.current()
	if mask==g.STAG:
		if not is_same(g.manual_arc(g.hero,g.aim,w.get("reach",g.ARC_REACH))[1],f.foe): return Vector2.ZERO
	elif mask==g.FOX:
		var offset=f.p-g.hero
		if offset.length()>=w.reach+f.foe.r: return Vector2.ZERO
		if offset.length()>=24 and absf(g.aim.angle_to(offset))>g.blade_arc(w,g.combo)*0.5: return Vector2.ZERO
	elif not g.sling.aim_at(g,f.p,f.foe.r,mask,g.hero,g.aim,w,g.combo): return Vector2.ZERO
	return _shore(g,g.hero)

func _skill(g,card,point):
	var f=g.marsh
	if f.phase!="charge" or f.foe==null: return Vector2.ZERO
	if card==g.WIND and g.hero.distance_to(f.p)<g.WIND_REACH: return _shore(g,g.hero,true)
	if card==g.THROW and point.distance_to(f.p)<=rules.throw_radius: return _shore(g,g.hero)
	return Vector2.ZERO

func skill_goal(g):
	if g.card_cd>0 or g.marsh.phase!="charge": return Vector2.ZERO
	var card=g.next_card()
	var target=g.auto_target(g.hero,g.current()) if card==g.THROW and not g.manual else null
	return _skill(g,card,g.aimed_point(card,target))

func cast(g,card,point):
	var landing=_skill(g,card,point)
	if landing!=Vector2.ZERO: _launch(g,g.current(),landing)

func strike(g,mask,origin):
	if g.marsh.phase=="charge": _launch(g,mask,_shore(g,origin))

func _launch(g,mask,landing):
	if mask not in g.pair or not g.marsh.launch(g,landing): return
	owner=mask
	partner=g.pair[1-g.pair.find(mask)]
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power
	goal=landing
	var path=span(g,goal,owner)
	end=path[0]
	width=path[1]
	_armed=true

func in_pool(g,e):
	return e.p.distance_squared_to(g.marsh.p)<=(g.marsh.rules.radius+e.r)**2

func _hit(g,e):
	e.bound_until=maxf(e.get("bound_until",0),g.elapsed+rules.stun)
	g.interrupt_attack(e,g.MINT)
	g.fx("bolt",g.marsh.p,g.MINT,0.22,1,e.p)
	match partner:
		g.CROW: g.chill(e,int(rules.frost),partner)
		g.FOX:
			var blade=g.marsh.p.direction_to(goal).orthogonal()*32
			g.fx("sever",e.p-blade,g.HUES[partner],0.23,12,e.p+blade)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.chain,[e,g.marsh.foe])
			if other!=null:
				g.fx("bolt",e.p,g.HUES[partner],0.24,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
	g.damage(e,rules.shock*_power,false,owner)

func resolve(g):
	if not _armed or not g.marsh.friendly: return
	# Disarm before chained kills. The water and launch path form one hit area.
	_armed=false
	for e in g.enemies:
		if e.hp<=0 or e.has("eel"): continue
		if not in_pool(g,e) and not g.sling.crosses(e.p,e.r,g.marsh.p,end,width): continue
		_hit(g,e)
		hits+=1
		if hits>=rules.limit: break
	notice="电晕 × %d · %s%s"%[hits,g.MASKS[partner],rules.tips[partner]] if hits else "水洼安全 · 雷鳗已离水"
	notice_left=rules.notice
	g.impact_time=maxf(g.impact_time,0.046)
	g.shaken=maxf(g.shaken,0.08)
	g.play_fx(["frost","slash","ember","zap"][partner])
