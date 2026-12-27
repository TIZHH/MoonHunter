extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/saw_counter.json"))
var owner=-1
var partner=-1
var width=0.0
var hits=0
var notice=""
var notice_left=0.0
var method=""
var form=-1
var _power=1.0
var _support=1.0
var _seen=[]

func clear():
	owner=-1
	partner=-1
	form=-1
	width=rules.width
	hits=0
	method=""
	notice=""
	notice_left=0.0
	_seen.clear()

func reset_wave(g):
	clear()
	# Let the rear pack approach across the saw's flight. Keep the main
	# spawn RNG independent of which wall has room for escorts.
	var f=g.saw
	var state=g.encounter_rng.state
	for side in [-1,1]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=f.start+Vector2(side*rules.flank,0)
		if not g.FIELD.has_point(at) or at.distance_to(g.hero)<rules.safe: continue
		g.spawn(0,at)
		g.fx("ring",at,g.GOLD,0.22,20)
	g.encounter_rng.state=state

func _say(text):
	notice=text
	notice_left=rules.notice

func _aim(g,mask,p,dir,w,combo):
	var f=g.saw
	if f.phase!="stick": return false
	if mask in [g.CROW,g.WOLF] and p.distance_to(f.p)-f.rules.radius-g.SHOT_RADIUS>w.speed*f.left: return false
	return g.sling.aim_at(g,f.p,f.rules.radius,mask,p,dir,w,combo)

func preview(g):
	return g.manual and _aim(g,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	if not _aim(g,mask,p,dir,w,index): return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.22,1,g.saw.p)
	_turn(g,mask,"普攻")

func projectile(g,b,old):
	var f=g.saw
	if f.phase!="stick": return
	if g.sling.crosses(f.p,f.rules.radius,old,b.p,g.SHOT_RADIUS):
		_turn(g,b.mask,"普攻")

func _direct(g,card,p):
	var f=g.saw
	if f.phase!="stick": return false
	if card==g.WIND:
		return g.free_build.wind[g.hand]==0 and g.hero.distance_to(f.p)<=g.WIND_REACH
	return card==g.THROW and not g.free_build.returns[g.hand] and p.distance_to(f.p)<=rules.throw_range

func can_cast(g):
	if g.saw.phase!="stick" or g.card_cd>0: return false
	var card=g.next_card()
	var target=g.auto_target(g.hero,g.current()) if card==g.THROW and not g.manual else null
	return _direct(g,card,g.aimed_point(card,target))

func cast(g,card,p):
	if not _direct(g,card,p): return
	if card==g.WIND: _turn(g,g.current(),"聚风",g.wind_center())
	else: _turn(g,g.current(),"远投")

# Use the real moving ability, not its predicted line or the currently
# worn mask. A Q during blade windup must preserve the original pair.
func blade(g,a,b):
	var f=g.saw
	if f.phase not in ["out","stick","back"]: return
	if g.sling.crosses(f.p,f.rules.radius,a,b,g.blade.rules.width):
		_turn(g,g.blade.owner,"回刃",g.blade.dest)

func dragon(g,a,b):
	var f=g.saw
	if f.phase not in ["out","stick","back"]: return
	if g.sling.crosses(f.p,f.rules.radius,a,b,g.wind_evo.radius):
		_turn(g,g.wind_evo.owner,"游龙",g.wind_evo.dest)

func tick(g,dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""
	var w=g.wind_evo
	if w.kind!=w.SHIELD or w.remaining<=0 or g.saw.phase not in ["out","stick","back"]: return
	if g.hero.distance_to(g.saw.p)<=w.radius+g.saw.rules.radius:
		if _turn(g,w.owner,"风盾"): w.consume(g,1)

func _turn(g,mask,source,via=null):
	var f=g.saw
	if via!=null and via.distance_to(f.p)<rules.min_detour: via=null
	if owner>=0 or mask not in g.pair or not f.turn(g,via): return false
	method=source
	owner=mask
	partner=g.pair[1-g.pair.find(mask)]
	_power=g.power if g.current()==owner else g.other_power
	_support=g.power if g.current()==partner else g.other_power
	form=g.imprint_form(owner)
	width=rules.wide if form==g.growth.WIDE else rules.width
	g.fx("ring",f.p,g.MINT,0.26,width+12)
	g.burst(f.p,g.GOLD,9)
	g.impact_time=maxf(g.impact_time,0.042)
	g.shaken=maxf(g.shaken,0.075)
	g.play_fx("crack")
	_say(source+"夺刃 · "+g.MASKS[partner]+rules.tips[partner])
	return true

func _strike(g,e,d):
	var target=e.has("sawyer")
	var damage=rules.damage
	if target:
		damage+=rules.direct
		if form==g.growth.FOCUSED: damage+=rules.focused
	g.fx("cut",e.p,g.MINT,0.17,18,Vector2.ZERO,d.angle())
	g.burst(e.p,g.HUES[partner],4)
	match partner:
		g.CROW: g.chill(e,3,partner)
		g.FOX:
			var edge=d.orthogonal()*32
			g.fx("sever",e.p-edge,g.HUES[partner],0.23,11,e.p+edge)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.chain,[e])
			if other!=null:
				g.fx("bolt",e.p,g.HUES[partner],0.22,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
	g.damage(e,damage*_power,false,owner)
	g.impact_time=maxf(g.impact_time,0.043 if target else 0.018)
	if target:
		g.shaken=maxf(g.shaken,0.12)
		g.fx("ring",e.p,g.GOLD,0.24,58)
		g.play_fx("thud")
		_say(method+"反击 · "+("集中重击" if form==g.growth.FOCUSED else "命中投刃手"))
	elif hits==1: g.play_fx("slash")

func sweep(g,a,b):
	if owner<0: return
	var d=a.direction_to(b)
	if d==Vector2.ZERO: d=Vector2.RIGHT
	# The owner is a separate slot. Crowds cannot absorb the hit meant
	# for the thrower, and a bend never damages the same body twice.
	for e in g.enemies:
		if e.hp<=0 or e in _seen: continue
		if hits>=rules.limit and not e.has("sawyer"): continue
		if not g.sling.crosses(e.p,e.r,a,b,width): continue
		_seen.append(e)
		if not e.has("sawyer"): hits+=1
		_strike(g,e,d)
