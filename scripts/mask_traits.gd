extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mask_traits.json"))
var bow_distance=0.0
var guard_time=0.0
var guard_cd=0.0
var steady=0.0
var road=null
var road_pulse=0.0
var rounds=0
var window=0.0
var post=null

func tick(g,dt,distance):
	var mask=g.current()
	if mask==g.CROW:
		var full=rules.primary[mask].distance
		if bow_distance<full:
			bow_distance=minf(full,bow_distance+maxf(0.0,distance))
			if bow_distance>=full: g.fx("ring",g.hero,g.HUES[mask],0.25,38)
	guard_cd=maxf(0,guard_cd-dt)
	if guard_time>0:
		guard_time=maxf(0,guard_time-dt)
		if guard_time>0: _guard(g,dt)
	if road!=null:
		if road.t<=0 or road not in g.zones:
			road=null
		else:
			road_pulse-=dt
			if road_pulse<=0: _burn(g)
	if mask!=g.WOLF or road!=null:
		steady=0.0
	elif steady<rules.primary[mask].charge:
		# Once primed, moving while the shell travels must not cancel its fire lane.
		steady=minf(rules.primary[mask].charge,steady+dt) if distance<=0.001 else 0.0
	if post!=null and (post.t<=0 or post not in g.zones): post=null
	if rounds>0:
		window-=dt
		if window<=0: rounds=0

# Store the charge on the shot at launch. All pellets from a held
# shot get the same bonus even if the player moves or switches masks.
func release(g,mask) -> float:
	var r=rules.primary[mask]
	if mask==g.CROW and bow_distance>=r.distance:
		bow_distance=0
	elif mask==g.WOLF and steady>=r.charge:
		steady=0
	else: return 1.0
	g.fx("pulse",g.hero,g.HUES[mask],0.18,34)
	return g.night.rules.weapons[mask].charged

# Called once per real volley. The first victim may have died to that hit.
func strike(g,mask,e,origin,dir,reach=0.0):
	if mask!=g.current() or (not g.free_build.ranks.is_empty() and mask!=g.FOX): return
	var rule=rules.primary[mask]
	match mask:
		g.CROW:
			if bow_distance<rule.distance or dir==Vector2.ZERO: return
			bow_distance=0.0
			_frost(g,e,origin,dir.normalized(),rule)
		g.FOX:
			if guard_cd>0 or guard_time>0: return
			if reach<=0: reach=g.weapon(mask).reach
			if origin.distance_to(e.p)<=reach*g.BLADE_EDGE: return
			guard_time=rule.duration
			g.fx("ring",g.hero,g.HUES[mask],0.24,rule.radius)
		g.WOLF:
			if steady<rule.charge or road!=null or dir==Vector2.ZERO: return
			_fire_road(g,origin,dir.normalized(),rule)
		g.STAG:
			if post!=null and post.charged: return
			window=rule.window
			rounds=mini(rounds+1,int(rule.rounds))
			if rounds>=rule.rounds: _plant(g,e.p,rule)

func _end(g,origin,dir,length):
	for axis in 2:
		if dir[axis]>0: length=minf(length,(g.FIELD.end[axis]-origin[axis])/dir[axis])
		elif dir[axis]<0: length=minf(length,(g.FIELD.position[axis]-origin[axis])/dir[axis])
	return origin+dir*maxf(0,length)

func _frost(g,e,origin,dir,rule):
	var start=g.bound(origin+dir*maxf(0,(e.p-origin).dot(dir)))
	var finish=_end(g,start,dir,rule.reach)
	var left=int(rule.limit)
	if e.hp>0 and e.ice<=0 and e.immune<=0:
		g.chill(e,int(rule.layers),g.CROW)
		left-=1
	# Newly frozen targets become immune. Select by depth, not spawn order.
	for i in left:
		var best=INF
		var target=null
		for other in g.enemies:
			if other.hp<=0 or other.immune>0 or other.ice>0 or is_same(other,e): continue
			var delta=other.p-start
			var along=delta.dot(dir)
			if along<0 or along>=best or along>rule.reach: continue
			if absf(delta.cross(dir))>rule.width+other.r: continue
			best=along
			target=other
		if target==null: break
		g.chill(target,int(rule.layers),g.CROW)
	g.fx("beam",start,g.HUES[g.CROW],0.24,rule.width,finish)
	g.burst(start,g.HUES[g.CROW],5)
	g.play_fx("frost")

func _guard(g,dt):
	# Let a deliberately placed husk fill before using the automatic guard.
	var bait=g.live_decoy()
	if bait!=null and bait.caught<g.decoy.capacity and g.hero.distance_to(bait.p)<=g.decoy.catch_radius: return
	var rule=rules.primary[g.FOX]
	for i in g.shots.size():
		var b=g.shots[i]
		if b.mask!=-1 or b.t<=0: continue
		var finish=b.p+b.v*minf(b.t,dt)
		var contact=Geometry2D.get_closest_point_to_segment(g.hero,b.p,finish)
		if contact.distance_squared_to(g.hero)>rule.radius*rule.radius: continue
		b.t=0
		g.shots.remove_at(i)
		if b.get("gold_tail",false): g.reward_banner("护刃截弹")
		guard_time=0.0
		guard_cd=rule.cooldown
		g.parries+=1
		g.fx("cut",contact,g.GOLD,0.19,23,Vector2.ZERO,b.v.angle())
		g.burst(contact,g.HUES[g.FOX],6)
		g.impact_time=maxf(g.impact_time,0.035)
		g.play_fx("parry")
		return

# Let normal crossings, dash and relay logic see these zones. Keep their
# automatic hit callbacks asleep so they cannot consume a borrowed attack.
func _fire_road(g,origin,dir,rule):
	var finish=_end(g,origin,dir,rule.reach)
	var start=origin+dir*minf(rule.offset,origin.distance_to(finish)*0.5)
	if start.distance_squared_to(finish)<1: return
	steady=0.0
	road=g.zone("wall",start.lerp(finish,0.5),rule.duration)
	road.mask=g.WOLF
	road.axis=(finish-start)*0.5
	road.cd=road.t+1
	road.technique=g.Book.technique(g.WOLF,g.FUSE)
	road.mult=0.0
	_burn(g)
	g.fx("fireline",start,g.FLAME,0.28,g.crossing.wall_half_width,finish)
	g.play_fx("ember")

func _burn(g):
	road_pulse=rules.primary[g.WOLF].pulse
	var start=road.p-road.axis
	var finish=road.p+road.axis
	for e in g.enemies:
		if e.hp<=0 or e.burn>0: continue
		var contact=Geometry2D.get_closest_point_to_segment(e.p,start,finish)
		if contact.distance_to(e.p)<=e.r+g.crossing.wall_half_width: g.ignite(e,0,g.WOLF)

func _plant(g,point,rule):
	var count=0
	for z in g.zones:
		if z.k=="post" and not is_same(z,post): count+=1
	if count>=rule.post_limit: return
	if post!=null: g.zones.erase(post)
	rounds=0
	window=0.0
	post=g.zone("post",g.bound(point),rule.duration)
	post.mask=g.STAG
	post.charged=true
	post.pulse=false
	post.cd=post.t+1
	post.mult=0.0
	# The next active cast at the three-post cap discards this short post first.
	g.zones.push_front(g.zones.pop_back())
	g.fx("bolt",post.p-Vector2(0,135),g.HUES[g.STAG],0.25,1,post.p)
	g.fx("ring",post.p,g.GOLD,0.23,g.surge.trigger_radius)
	g.play_fx("zap")

func progress(g):
	var mask=g.current()
	var rule=rules.primary[mask]
	match mask:
		g.CROW: return bow_distance/rule.distance
		g.FOX: return guard_time/rule.duration
		g.WOLF: return road.t/rule.duration if road!=null and road.t>0 else steady/rule.charge
		g.STAG:
			if post!=null and post.charged and post.t>0: return post.t/rule.duration
			return rounds/rule.rounds
	return 0.0

func hint(g):
	var mask=g.current()
	var rule=rules.primary[mask]
	match mask:
		g.CROW: return "命中穿冻一列" if bow_distance>=rule.distance else "移动拉满弓弦"
		g.FOX:
			if guard_time>0: return "护刃可挡一弹"
			if guard_cd>0: return "护刃恢复中"
			return "用刀尖命中敌人"
		g.WOLF:
			if road!=null and road.t>0: return "朝火路穿射"
			return "命中铺火路" if steady>=rule.charge else "站稳蓄力"
		g.STAG:
			if post!=null and post.charged and post.t>0: return "冲刺穿过金顶柱"
			if rounds>=rule.rounds: return "雷柱已满"
			return "连中立柱 %d/%d"%[rounds,int(rule.rounds)]
	return ""
