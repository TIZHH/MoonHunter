extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/lamp_rescue.json"))
var owner=-1
var partner=-1
var method=""
var notice=""
var notice_left=0.0
var flying=false
var relay=false
var start=Vector2.ZERO
var goal=Vector2.ZERO
var p=Vector2.ZERO
var progress=0.0
var width=0.0
var hits=0
var links=0
var _other=Vector2.ZERO
var _carrier=null
var _seen=[]
var _power=1.0
var _support=1.0
var _impact=0.0

func clear():
	owner=-1
	partner=-1
	method=""
	notice=""
	notice_left=0.0
	flying=false
	relay=false
	start=Vector2.ZERO
	goal=Vector2.ZERO
	p=Vector2.ZERO
	_other=Vector2.ZERO
	progress=0.0
	width=rules.width
	hits=0
	links=0
	_carrier=null
	_seen.clear()

func begin(_g):
	clear()

func _say(text):
	notice=text
	notice_left=rules.notice

func preview(g):
	var f=g.market
	return f.phase=="run" and g.manual and g.sling.aim_at(g,f.p,f.foe.r,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func _valid(g,card,point):
	var f=g.market
	if card==g.BAIT and f.phase in ["warn","run"]:
		var at=point if g.current()==g.STAG else g.hero
		for i in range(f.leg,2):
			var a=f.p if i==f.leg else f.path[i]
			var b=f.path[i+1]
			var q=a if a==b else Geometry2D.get_closest_point_to_segment(at,a,b)
			if q.distance_to(at)<=g.decoy.catch_radius+f.foe.r: return true
	if f.phase!="run": return false
	if card==g.WIND: return f.p.distance_to(g.hero)<=g.WIND_REACH
	if card==g.THROW: return f.p.distance_to(point)<=rules.throw_reach
	return false

func can_cast(g):
	if g.card_cd>0: return false
	var target=null if g.manual else g.auto_target(g.hero,g.current())
	return _valid(g,g.next_card(),g.aimed_point(g.next_card(),target))

func cast(g,card,point):
	if card in [g.THROW,g.WIND] and _valid(g,card,point):
		_return_lamp(g,g.current(),g.CARDS[card])

func intercept(g,a,b):
	for z in g.zones:
		if z.k!="bait" or z.t<=0 or z.caught>=g.decoy.capacity: continue
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(z.p,a,b)
		if foot.distance_to(z.p)>g.decoy.catch_radius+g.market.foe.r: continue
		if _return_lamp(g,z.mask,g.CARDS[g.BAIT]):
			z.caught+=1
			g.fx("bolt",foot,g.MINT,0.18,1,z.p)
			g.burst_decoy(z)
		return

func strike(g,mask):
	_return_lamp(g,mask,"普攻")

func _return_lamp(g,mask,source):
	var f=g.market
	if owner>=0 or mask not in g.pair or not f.restore(g): return false
	owner=mask
	partner=g.pair[1-g.pair.find(mask)]
	method=source
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power
	var form=g.imprint_form(owner)
	width=rules.wide if form==g.growth.WIDE else rules.width
	_impact=rules.impact+(rules.focused if form==g.growth.FOCUSED else 0)
	start=f.p
	p=start
	goal=f.lamps[f.slot]
	_other=f.lamps[1-f.slot]
	_carrier=f.foe
	flying=true
	g.fx("ring",start,g.HUES[mask],0.26,48)
	g.burst(start,g.GOLD,8)
	g.impact_time=maxf(g.impact_time,0.041)
	g.shaken=maxf(g.shaken,0.08)
	g.play_fx("pluck")
	_say(method+"夺灯 · "+g.MASKS[partner]+rules.tips[partner])
	return true

func _assist(g,e):
	match partner:
		g.CROW: g.chill(e,3,partner)
		g.FOX:
			var edge=Vector2(22,22)
			g.fx("sever",e.p-edge,g.HUES[partner],0.22,11,e.p+edge)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.reach,[e,_carrier])
			if other!=null:
				g.fx("bolt",e.p,g.HUES[partner],0.21,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)

func _fire(g,a,b):
	if partner!=g.WOLF or a.distance_to(b)<1: return
	var z=g.zone("wall",a.lerp(b,0.5),rules.fire_life)
	z.axis=(b-a)*0.5
	z.mask=partner
	z.mult=rules.fire_share
	z.technique=g.Book.technique(g.WOLF,-1)
	g.fx("fireline",a,g.FLAME,0.33,20,b)

func _sweep(g,a,b,link):
	for e in g.enemies:
		if _seen.size()>=rules.limit: break
		if e.hp<=0 or is_same(e,_carrier) or e in _seen: continue
		var near=e.p.distance_to(a)<=e.r+width if a==b else g.sling.crosses(e.p,e.r,a,b,width)
		if not near: continue
		_seen.append(e)
		if link: links+=1
		else: hits+=1
		_assist(g,e)
		g.fx("ring",e.p,g.HUES[partner],0.18,e.r+7)
		g.damage(e,(rules.relay if link else rules.sweep)*_power,false,owner)

func tick(g,dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if not flying: return
	# Resolve after the triggering attack has finished. A killing hit still
	# frees the light, and its flight does not depend on the enemy's lifetime.
	if progress==0.0 and _carrier.hp>0:
		_assist(g,_carrier)
		g.damage(_carrier,_impact*_power,false,owner)
	var old=p
	progress=minf(1.0,progress+dt/rules.duration)
	p=start.lerp(goal,progress)
	_sweep(g,old,p,false)
	if progress<1: return
	flying=false
	_fire(g,start,goal)
	relay=g.hero.distance_to(_other)<=g.market.rules.radius
	g.fx("ring",goal,g.GOLD,0.36,g.market.rules.radius)
	g.play_fx("bell")
	if relay:
		# One contact per target on each of the two different paths.
		_seen.clear()
		g.fx("beam",goal,g.MINT,0.42,width*2,_other)
		g.fx("bolt",goal,g.GOLD,0.32,1,_other)
		g.fx("ring",_other,g.MINT,0.35,g.market.rules.radius)
		_sweep(g,goal,_other,true)
		_fire(g,goal,_other)
		g.impact_time=maxf(g.impact_time,0.045)
		g.shaken=maxf(g.shaken,0.09)
		var effect=g.MASKS[partner]+rules.tips[partner]
		if links>0:
			_say("双灯连线 · "+effect+" · 命中 %d"%links)
		elif _carrier.hp>0:
			# With no pursuers between the lamps, bend the beam back to the thief.
			g.fx("bolt",goal,g.HUES[partner],0.4,1,_carrier.p)
			_assist(g,_carrier)
			g.damage(_carrier,rules.relay*_power,false,owner)
			_say("双灯回击偷灯狸 · "+effect)
		else: _say("双灯连线 · 偷灯狸已击败")
	else: _say(method+"夺灯 · "+("光路扫中 %d"%hits if hits>0 else "灯火归位"))
	_seen.clear()
	_carrier=null
