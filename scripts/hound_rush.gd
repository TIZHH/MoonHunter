extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/hound_rush.json"))
var owner=-1
var partner=-1
var form=-1
var width=0.0
var hits=0
var blasts=0
var notice=""
var notice_left=0.0
var _bait=null
var _landed=false
var _seen=[]
var _power=1.0
var _support=1.0

func clear():
	owner=-1
	partner=-1
	form=-1
	width=rules.width
	hits=0
	blasts=0
	notice=""
	notice_left=0.0
	_bait=null
	_landed=false
	_seen.clear()

func tick(dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""

func _say(message):
	notice=message
	notice_left=rules.notice

func begin(g):
	clear()
	# The two flankers replace part of the ambient pack, without
	# perturbing the next spawn roll when a wall blocks one of them.
	var state=g.encounter_rng.state
	var dir=g.hero.direction_to(g.silent.start)
	for side in [-1,1]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=g.hero+dir*rules.pack_offset+dir.orthogonal()*side*rules.pack_width
		if not g.FIELD.has_point(at) or at.distance_to(g.hero)<rules.safe: continue
		g.spawn(0,at)
		g.fx("ring",at,g.GOLD,0.18,19)
	g.encounter_rng.state=state

func _sound(g,card,point):
	match card:
		g.WIND: return g.wind_center()
		g.THROW: return point
		g.BAIT: return point if g.current()==g.STAG else g.hero
		g.FUSE:
			var victim=g.fuse_target()
			return victim.p if victim!=null else null
	return g.hero

func preview(g):
	if g.silent.phase!="listen" or g.card_cd>0: return null
	var card=g.next_card()
	var target=null if g.manual else g.auto_target(g.hero,g.current())
	return _sound(g,card,g.aimed_point(card,target))

func cast(g,card,point):
	if g.silent.phase!="listen": return
	var at=_sound(g,card,point)
	if at==null: return
	if g.silent.lure(g,at,g.CARDS[card] if card>=0 else "面具技"):
		owner=g.current()
		g.fx("ring",at,g.MINT,0.28,36)
		g.play_fx("pluck")

func lock(g):
	if not g.silent.skill or owner not in g.pair: owner=g.current()
	partner=g.pair[1-g.pair.find(owner)]
	form=g.imprint_form(owner)
	width=rules.wide if form==g.growth.WIDE else rules.width
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power

func keep_bait(g,bait):
	var f=g.silent
	if f.phase=="listen" and f.method==g.CARDS[g.BAIT]:
		bait.t=maxf(bait.t,f.left+f.rules.lock+f.rules.pounce)

func endpoint(g):
	var f=g.silent
	var stop=trap(g,f.p,f.goal,false)
	return f.goal if stop==null else stop

func trap(g,a,b,commit=true):
	# The real husk must survive until contact. Dashing bursts it early.
	var first=INF
	var stop=null
	for z in g.zones:
		if z.k!="bait" or z.t<=0: continue
		var r=g.decoy.catch_radius+g.silent.foe.r
		var u=0.0
		if a.distance_squared_to(z.p)>r*r:
			if a==b: continue
			u=Geometry2D.segment_intersects_circle(a,b,z.p,r)
			if u<0: continue
		if u>=first: continue
		first=u
		stop=a.lerp(b,u)
		if commit: _bait=z
	return stop

func _strike(g,e,damage):
	var primed=e.mark>0
	g.damage(e,damage*_power,primed,owner)
	if primed:
		blasts+=1
		if e.mark>0 and e.hp>0: g.explode(e)
		g.fx("note",e.p,g.GOLD,0.65,0,Vector2.ZERO,0,0,"扑击引爆")

func sweep(g,a,b):
	if _landed or owner<0: return
	for e in g.enemies:
		if hits>=rules.limit or g.silent.foe==null: break
		if is_same(e,g.silent.foe) or e.hp<=0 or e in _seen: continue
		if not g.sling.crosses(e.p,e.r,a,b,width): continue
		_seen.append(e)
		hits+=1
		g.fx("cut",e.p,g.GOLD,0.2,18,Vector2.ZERO,a.direction_to(b).angle())
		g.burst(e.p,g.HUES[owner],5)
		_strike(g,e,rules.damage)
		if hits==1:
			g.impact_time=maxf(g.impact_time,0.03)
			g.play_fx("thud")

func land(g):
	if _landed or owner<0: return
	_landed=true
	var f=g.silent
	var dog=f.foe
	if dog==null or dog.hp<=0: return
	if _bait!=null:
		g.burst_decoy(_bait)
		_bait=null
	if dog.hp<=0: return
	if f.phase!="stun":
		if hits>0: _say("扑倒追兵 × %d"%hits+(" · 引爆" if blasts else ""))
		return
	var hue=g.HUES[partner]
	var at=dog.p
	match partner:
		g.CROW: g.chill(dog,int(rules.frost),partner)
		g.FOX:
			var edge=Vector2(26,26)
			g.fx("sever",at-edge,hue,0.28,15,at+edge)
			g.damage(dog,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(dog,0,partner)
		g.STAG:
			var other=g.nearest(at,rules.reach,[dog])
			if other!=null:
				g.fx("bolt",at,hue,0.24,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)
	_strike(g,dog,rules.impact+(rules.focused if form==g.growth.FOCUSED else 0))
	dog.weak=maxf(dog.weak,rules.weak)
	g.fx("ring",at,g.GOLD,0.25,66)
	g.burst(at,hue,9)
	g.impact_time=maxf(g.impact_time,0.06)
	g.shaken=maxf(g.shaken,0.12)
	g.play_fx("crack")
	_say(("假身截扑" if f.trapped else "撞墙")+" · "+g.MASKS[partner]+rules.tips[partner]+(" · 扫中 %d"%hits if hits else ""))
