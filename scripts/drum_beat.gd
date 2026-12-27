extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/drum_beat.json"))
var targets=[]
var struck=0

# Only a real weapon hit can claim the beat. This sight is advisory:
# moving enemies can still intercept an arrow before it reaches the drum.
func preview(g):
	var f=g.drum
	if f.phase not in ["raise","lock"] or f.foe==null or f.owner>=0: return false
	var mask=g.current()
	var w=g.next_weapon()
	var reach=w.get("reach",g.ARC_REACH)
	if mask==g.STAG:
		return is_same(g.manual_arc(g.hero,g.aim,reach)[1],f.foe)
	var delta=f.source-g.hero
	if mask==g.FOX:
		var arc=g.blade_arc(w,g.combo)
		return delta.length()<reach+f.foe.r and (arc==TAU or (delta.length()<24 and arc>=PI/2) or delta.normalized().dot(g.aim)>cos(arc/2))
	var half=int(w.count/2)
	for i in range(-half,half+1):
		var end=g.hero+g.aim.rotated(i*w.spread)*reach
		if Geometry2D.get_closest_point_to_segment(f.source,g.hero,end).distance_to(f.source)<=f.foe.r+g.SHOT_RADIUS: return true
	return false

func _blast_targets(g,n,rule):
	# All three rings share one allowance, including enemies in overlapping rings.
	for i in n:
		var at=targets[i].p
		g.fx("pulse",at,g.FLAME,0.34,rule.radius)
		g.burst(at,g.GOLD,7)
		for other in g.enemies:
			if targets.size()>=n+rule.extra: break
			if other.hp>0 and not other in targets and other.p.distance_to(at)<=rule.radius+other.r:
				targets.append(other)

func _relay(g,n,rule):
	var at=targets[n-1].p
	for i in int(rule.extra):
		var e=g.nearest(at,rule.reach,targets)
		if e==null: break
		targets.append(e)
		at=e.p

func fire(g,f):
	var owner=f.owner
	var rule=rules.masks[owner]
	var hue=g.HUES[owner]
	var power=g.power if owner==g.current() else g.other_power
	struck=0
	targets.clear()
	for e in f.members:
		if e.hp>0: targets.append(e)
	var n=targets.size()
	if n==0:
		f.notice="冲锋队已清空"
		return
	if owner==g.WOLF: _blast_targets(g,n,rule)
	if owner==g.STAG: _relay(g,n,rule)
	g.play_fx(rule.cue)
	g.fx("ring",f.source,hue,0.3,60)
	g.impact_time=maxf(g.impact_time,0.055)
	var at=f.source
	for e in targets:
		if e.hp<=0: continue
		var amount=rule.damage
		match owner:
			g.CROW:
				g.fx("ember",f.source,hue,0.2,0,e.p)
				g.fx("frost_ring",e.p,hue,0.35,48)
				g.chill(e,int(rule.layers),owner,false)
			g.FOX:
				var old=e.p
				e.p=g.bound(f.source+f.source.direction_to(old)*rule.gather)
				e.push=Vector2.ZERO
				g.fx("sever",old,hue,0.29,12,e.p)
				g.fx("cut",e.p,g.WHITE,0.22,28,Vector2.ZERO,old.direction_to(e.p).angle())
				if e.ice>0:
					e.ice=0
					amount+=rule.shatter
					g.combo_hits[owner]+=1
					g.fx("frost_ring",e.p,g.HUES[g.CROW],0.24,39)
			g.WOLF:
				g.ignite(e,0,owner,false)
				g.fx("ember",f.source,g.FLAME,0.28,0,e.p)
			g.STAG:
				g.fx("bolt",at,hue,0.33,1,e.p)
				at=e.p
				if e.has("drum_runner") or not g.fixed_caster(e):
					g.interrupt_attack(e,hue)
					e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+rule.stun)
				g.fx("interrupt",e.p,hue,0.32)
		struck+=1
		g.damage(e,amount*power,false,owner)
	targets.clear()
	f.notice=g.MASKS[owner]+" · "+rule.name+"  ×"+str(struck)
