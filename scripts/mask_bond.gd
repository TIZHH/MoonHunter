extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mask_bond.json"))
var enabled=true
var count=0
var ready=false
var chain_seen=[]
var field_rule=null
var field_start=Vector2.ZERO
var field_end=Vector2.ZERO
var field_left=0.0
var field_hits=0
var field_seen=[]
var pulse_left=0.0

func _key(g):
	if g.pair.size()!=2: return ""
	return "%d%d"%[g.pair.min(),g.pair.max()]

func combo(g):
	var key=_key(g)
	if not g.free_build.ranks.is_empty() and rules.night_combos.has(key): return rules.night_combos[key]
	if not rules.combos.has(key): return {"name":"","tip":""}
	return rules.combos[key]

# The caller gates the first hit of each real swing/volley. Select the
# partner by the attacker's mask, independent of the order on the pick screen.
func strike(g,mask,e,origin,dir,bonus=false):
	if not enabled or g.pair.size()!=2 or mask not in g.pair: return false
	count+=1
	var regular=count>=rules.interval
	if regular:
		count=0
		ready=true
	# A manual E can call the trained reserve once, independently of
	# the four-hit rhythm. The extra aid never primes a dash on its own.
	if not (regular or bonus): return false
	var times=int(regular)+int(bonus)
	for i in times:
		_assist(g,mask,e,origin,dir,times if i==0 else 0,bonus)
		if not g.free_build.ranks.is_empty(): g.night.paths.aided(g,mask,e,origin,dir)
	return regular

func _assist(g,mask,e,origin,dir,notice,bonus):
	var partner=g.pair[1] if g.pair[0]==mask else g.pair[0]
	var rule=rules.reserve[partner] if g.free_build.ranks.is_empty() else rules.night_reserve[partner]
	var color=g.HUES[partner]
	var target=e if e.hp>0 else g.nearest(e.p,rules.retarget)
	var point=target.p if target!=null else e.p
	var before=g.dealt[partner]
	if notice>0:
		var tag=("E · " if bonus else "")+g.MASKS[partner]+" · "+rule.name
		if notice>1: tag+=" ×2"
		g.fx("assist",point,color,rules.notice,partner,Vector2.ZERO,0,0,tag)
		g.play_fx(rule.cue)
	match partner:
		g.CROW:
			g.fx("frost_ring",point,color,0.24,34)
			if target!=null: g.chill(target,int(rule.layers),partner)
		g.FOX:
			g.fx("cut",point,color,0.21,36,Vector2.ZERO,dir.angle())
			_intercept(g,g.hero,rule,0.0,false)
		g.WOLF:
			g.fx("ember",origin,color,0.22,0,point)
			if target!=null: g.ignite(target,0,partner)
		g.STAG:
			g.fx("bolt",origin,color,0.22,1,point)
			if target!=null: _chain(g,target,rule,false)
	if target!=null and partner!=g.STAG:
		g.damage(target,rule.damage*g.power,false,partner)
	# An empty assist still plays its cue. Credit actual damage, including
	# lethal hits and lightning that retargets an enemy behind the first.
	if g.night.active and g.dealt[partner]>before:
		g.night.recap.record(g,"aid_%d"%partner)

func dash(g,start,finish):
	if not enabled or not ready or start.is_equal_approx(finish): return false
	var key=_key(g)
	if not rules.combos.has(key): return false
	ready=false
	var rule=combo(g)
	g.play_fx(rule.cue)
	match key:
		"01": _shatter(g,start,finish,rule)
		"02": _vortex(g,finish,rule)
		"03":
			var first=g.nearest(finish,rule.radius)
			if first!=null:
				g.fx("bolt",finish,g.HUES[g.STAG],0.23,1,first.p)
				_chain(g,first,rule,true)
				g.night.recap.record(g,"dash_03")
		"12": _flame_arc(g,finish,start.direction_to(finish),rule)
		"13","23":
			# A single field belongs to this pair, never to the active hand.
			field_rule=rule
			field_start=start
			field_end=finish
			field_left=rule.duration
			field_hits=0
			field_seen.clear()
			pulse_left=0
			tick(g,0.0)
	return true

func _chain(g,target,rule,cold):
	chain_seen.clear()
	for i in int(rule.limit):
		if target==null: break
		chain_seen.append(target)
		if cold: g.chill(target,int(rule.layers if i==0 else rule.spread),g.CROW)
		g.damage(target,rule.damage*g.power,false,g.STAG)
		if chain_seen.size()>=rule.limit: break
		var source=target.p
		var hot=target.burn>0
		target=g.nearest(source,rule.reach,chain_seen)
		g.night.reactions.conduct(g,source,target,hot)
		if target!=null: g.fx("bolt",source,g.HUES[g.STAG],0.24,1,target.p)
	chain_seen.clear()

func _shatter(g,start,finish,rule):
	g.fx("sever",start,g.HUES[g.CROW],0.28,rule.width,finish)
	var hits=0
	for e in g.enemies:
		if e.hp<=0: continue
		var point=Geometry2D.get_closest_point_to_segment(e.p,start,finish)
		if e.p.distance_to(point)>rule.width+e.r: continue
		g.chill(e,int(rule.layers),g.CROW)
		var amount=rule.damage
		if e.ice>0:
			e.ice=0
			amount+=rule.shatter
			g.combo_hits[g.FOX]+=1
			g.burst(e.p,g.WHITE,6)
			g.fx("cut",e.p,g.HUES[g.FOX],0.22,34)
		g.damage(e,amount*g.power,false,g.FOX)
		hits+=1
		if hits>=rule.limit: break
	if hits>0:
		g.night.recap.record(g,"dash_01")
		g.impact_time=maxf(g.impact_time,0.035)

func _vortex(g,center,rule):
	g.fx("pull",center,g.HUES[g.CROW],0.33,rule.radius,center)
	g.fx("pulse",center,g.FLAME,0.32,rule.core)
	var hits=0
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(center)>rule.radius+e.r: continue
		if e.k<g.BOSS and not e.has("knot"):
			e.p=g.bound(center+(e.p-center).limit_length(rule.core))
		# Existing burns can propagate frost. Our own freeze + ignite does
		# not generate a separate full flare volley for each vortex victim.
		g.chill(e,int(rule.layers),g.CROW)
		g.ignite(e,0,g.WOLF,false)
		g.damage(e,rule.damage*g.power,false,g.WOLF)
		hits+=1
		if hits>=rule.limit: break
	if hits>0: g.night.recap.record(g,"dash_02")

func _flame_arc(g,center,dir,rule):
	var arc=deg_to_rad(rule.degrees)
	g.fx("fan",center,g.FLAME,0.25,rule.radius,Vector2.ZERO,dir.angle(),arc)
	var hits=0
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(center)>rule.radius+e.r: continue
		if center.distance_to(e.p)>e.r and center.direction_to(e.p).dot(dir)<cos(arc*0.5): continue
		var amount=rule.damage+(rule.bonus if e.burn>0 else 0)
		g.ignite(e,0,g.WOLF)
		g.fx("cut",e.p,g.HUES[g.FOX],0.19,32,Vector2.ZERO,dir.angle())
		g.damage(e,amount*g.power,false,g.FOX)
		hits+=1
		if hits>=rule.limit: break
	if hits>0:
		g.night.recap.record(g,"dash_12")
		g.impact_time=maxf(g.impact_time,0.035)

# Mark the shot spent before removing it. update_shots may be iterating a
# snapshot when a ranged attack triggers the reserve fox.
func _intercept(g,center,rule,dt,reflect):
	var bait=g.live_decoy()
	if not reflect and bait!=null and bait.caught<g.decoy.capacity and center.distance_to(bait.p)<=g.decoy.catch_radius: return 0
	var left=int(rule.limit)-field_hits if reflect else int(rule.limit)
	var stopped=0
	while stopped<left:
		var chosen=null
		var best=rule.radius*rule.radius
		for b in g.shots:
			if b.mask!=-1 or b.t<=0: continue
			var end=b.p+b.v*minf(dt,b.t)
			var contact=Geometry2D.get_closest_point_to_segment(center,b.p,end) if dt>0 else b.p
			var d=center.distance_squared_to(contact)
			if d>=best: continue
			chosen=b
			best=d
		if chosen==null: break
		chosen.t=0
		g.shots.erase(chosen)
		if chosen.get("gold_tail",false): g.reward_banner("截弹破阵")
		stopped+=1
		g.parries+=1
		g.fx("cut",chosen.p,g.HUES[g.FOX],0.2,28)
		if reflect:
			var target=g.nearest(chosen.p,rule.reach)
			if target!=null:
				g.fx("bolt",chosen.p,g.HUES[g.STAG],0.23,1,target.p)
				g.damage(target,rule.damage*g.power,false,g.STAG)
	if stopped>0:
		g.impact_time=maxf(g.impact_time,0.035)
		g.play_fx("parry")
	return stopped

func _web(g,rule):
	for e in g.enemies:
		if e.hp<=0 or e in field_seen: continue
		var endpoint=minf(e.p.distance_to(field_start),e.p.distance_to(field_end))<=rule.radius+e.r
		var contact=Geometry2D.get_closest_point_to_segment(e.p,field_start,field_end)
		if not endpoint and e.p.distance_to(contact)>rule.width+e.r: continue
		field_seen.append(e)
		if endpoint: g.ignite(e,0,g.WOLF)
		g.fx("bolt",field_start if e.p.distance_to(field_end)<e.p.distance_to(field_start) else field_end,g.HUES[g.STAG],0.2,1,e.p)
		g.damage(e,rule.damage*g.power,false,g.STAG)
		field_hits+=1
		if field_hits>=rule.limit: break

func tick(g,dt):
	if not enabled or field_left<=0: return
	var rule=field_rule
	var guard=g.FOX in g.pair
	var previous_hits=field_hits
	pulse_left-=dt
	if pulse_left<=0:
		pulse_left=minf(field_left,0.32)
		if guard: g.fx("pulse",field_end,g.HUES[g.FOX],pulse_left,rule.radius)
		else:
			g.fx("web",field_start,g.HUES[g.STAG],pulse_left,rule.width,field_end)
			g.fx("pulse",field_start,g.FLAME,pulse_left,rule.radius)
			g.fx("pulse",field_end,g.FLAME,pulse_left,rule.radius)
	if guard:
		field_hits+=_intercept(g,field_end,rule,minf(dt,field_left),true)
		# Ordinary rushes and enemy bullets consume the same counter budget.
		for e in g.enemies:
			if field_hits>=rule.limit: break
			if e.hp<=0 or e.k!=1 or e.charge<=0: continue
			if field_end.distance_to(e.p)>rule.radius+e.r: continue
			g.interrupt_attack(e,g.HUES[g.FOX])
			g.fx("bolt",field_end,g.HUES[g.STAG],0.21,1,e.p)
			g.damage(e,rule.damage*g.power,false,g.STAG)
			g.play_fx("parry")
			field_hits+=1
	else: _web(g,rule)
	if previous_hits==0 and field_hits>0:
		g.night.recap.record(g,"dash_13" if guard else "dash_23")
	field_left-=dt
	if field_hits>=rule.limit or field_left<=0:
		field_left=0
		field_seen.clear()
