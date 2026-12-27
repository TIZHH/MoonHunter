extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/route_foes.json"))

func spawn(g,id,pos):
	var rule=rules[id]
	var e=g.spawn(int(rule.base),g.bound(pos))
	e.breed=id
	e.r=int(rule.body)
	e.hp=rule.hp
	e.maxhp=e.hp
	e.speed=rule.speed
	e.cd=rule.delay
	e.dir=e.p.direction_to(g.hero)
	e.launch=e.p
	e.lock=e.p
	e.spent=false
	if id=="warden":
		e.post=e.p
		e.breath=0.0
		e.shield_hit=false
	return e

# Combat already applies status timers, control, knockback and the CD tick.
# Only the advertised attack is dangerous. Crossing a jumping frog is safe.
func update(g,e,dt,target:Vector2,lured:bool):
	if e.hp<=0 or e.spent: return
	var rule=rules[e.breed]
	if e.charge>0:
		var old=e.p
		e.charge=maxf(0,e.charge-dt)
		e.p=e.launch.lerp(e.lock,1.0-e.charge/rule.duration)
		if e.breed=="warden":
			_shield(g,e,rule,old)
			return
		if e.charge<=0:
			g.fx("slam",e.lock,g.HUES[g.CROW],0.28,rule.radius)
			g.play_fx("thud")
			if e.lock.distance_to(g.hero)<=rule.radius: g.hurt(rule.name,e.lock-g.hero)
			_recover(e,rule)
		return
	if e.windup>0:
		e.windup=maxf(0,e.windup-dt)
		if e.windup>0: return
		match e.breed:
			"frog","warden":
				e.charge=rule.duration
				g.play_fx("dash")
				return
			"hook": _hook(g,e,rule)
			"smith": _gust(g,e,rule)
			"core":
				_blast(g,e,true,g.current())
				return
		_recover(e,rule)
		return
	var defending=false
	if e.breed=="warden":
		e.breath=maxf(0,e.breath-dt)
		if e.breath>0: return
		# A spent guard goes home instead of pursuing the hunter across the arena.
		defending=e.cd>0 or e.post.distance_to(target)>rule.patrol
		if defending: target=e.post
	var dist=e.p.distance_to(target)
	if dist>0: e.dir=e.p.direction_to(target)
	if not defending and e.cd<=0 and dist<=rule.reach:
		_warn(g,e,rule,target,lured)
		return
	var speed=e.speed*(0.72 if e.frost>0 else 1.0)
	var travel=minf(maxf(0,dist-rule.hold),speed*dt)
	e.p=g.bound(e.p+e.dir*travel)

func _warn(g,e,rule,target,lured):
	e.windup=rule.windup
	e.launch=e.p
	e.lured=lured
	e.push=Vector2.ZERO
	if e.dir==Vector2.ZERO: e.dir=Vector2.DOWN
	match e.breed:
		"frog": e.lock=g.bound(target)
		"core": e.lock=e.p
		"smith": e.lock=e.p+e.dir*rule.reach
		"hook","warden":
			if e.breed=="warden": e.shield_hit=false
			# Clip the ray without changing its angle near the arena edges.
			var length=rule.reach
			for axis in 2:
				if absf(e.dir[axis])<0.0001: continue
				var edge=g.FIELD.end[axis] if e.dir[axis]>0 else g.FIELD.position[axis]
				length=minf(length,(edge-e.p[axis])/e.dir[axis])
			e.lock=e.p+e.dir*maxf(0,length)
			if e.breed=="hook" and g.reversal.active and not lured:
				g.reversal.arm(g,e,target)
	g.play_fx("raise")

func _recover(e,rule):
	e.cd=rule.cooldown
	e.pattern+=1
	e.lured=false

func interrupt(g,e,color):
	if not e.has("breed"): return false
	if e.windup>0 or e.charge>0:
		g.fx("interrupt",e.p,color,0.34)
		e.windup=0.0
		e.charge=0.0
		e.lock=e.p
		e.lured=false
		e.cd=maxf(e.cd,rules[e.breed].recover)
		if e.breed=="warden": e.breath=rules.warden.pause
	else:
		e.cd=maxf(e.cd,0.45)
	return true

func _shield(g,e,rule,old):
	# Sweep the travelled segment, not the whole warning lane. A dodge consumes
	# the contact too, so the tail of the same charge cannot hit a second time.
	if not e.shield_hit:
		var foot=old if old==e.p else Geometry2D.get_closest_point_to_segment(g.hero,old,e.p)
		if foot.distance_squared_to(g.hero)<=rule.radius*rule.radius:
			e.shield_hit=true
			if g.invul<=0 and g.dash<=0:
				var start=g.hero
				g.hurt(rule.name,-e.dir)
				g.hero=g.bound(start+e.dir*rule.push)
				g.fx("sever",start,g.GOLD,0.21,8,g.hero)
				g.burst(start,g.GOLD,6)
	if e.charge<=0:
		_recover(e,rule)
		e.breath=rule.pause
		g.fx("ring",e.p,g.GOLD,0.22,rule.radius)
		g.play_fx("thud")

func _hook(g,e,rule):
	var foot=e.launch if e.launch==e.lock else Geometry2D.get_closest_point_to_segment(g.hero,e.launch,e.lock)
	var caught=foot.distance_to(g.hero)<=rule.radius
	var end=foot if caught else e.lock
	var bait=g.live_decoy()
	if g.intercept_decoy(bait,e.launch,end):
		g.fx("bolt",e.launch,g.MINT,0.21,1,bait.p)
		g.fx("note",bait.p,g.MINT,0.55,0,Vector2.ZERO,0,0,"假身收钩")
		return
	g.fx("bolt",e.launch,g.HUES[g.CROW],0.22,1,end)
	g.play_fx("pluck")
	if not caught or g.invul>0: return
	var old=g.hero
	g.hurt(rule.name,e.p-old)
	g.hero=g.bound(old.move_toward(e.p,minf(rule.drag,maxf(0,old.distance_to(e.p)-e.r-g.PLAYER_RADIUS))))
	g.fx("sever",old,g.MINT,0.22,8,g.hero)

func _inside(e,point,rule):
	var delta=point-e.launch
	return delta.length_squared()<=rule.reach*rule.reach and delta.dot(e.dir)>=delta.length()*cos(rule.half_angle)

func _gust(g,e,rule):
	g.fx("fan",e.launch,g.GOLD,0.25,rule.reach,Vector2.ZERO,e.dir.angle(),rule.half_angle*2)
	g.play_fx("dash")
	if g.invul<=0 and _inside(e,g.hero,rule):
		var old=g.hero
		g.hurt(rule.name,e.launch-old)
		g.hero=g.bound(old+e.dir*rule.push)
		g.fx("sever",old,g.GOLD,0.22,8,g.hero)
	for other in g.enemies:
		if is_same(e,other) or other.hp<=0 or other.k>=g.BOSS: continue
		if other.windup>0 or other.charge>0 or other.ice>0 or other.has("hare"): continue
		if _inside(e,other.p,rule): other.push=e.dir*rule.push

func on_death(g,e,owner=-1):
	if e.get("breed","")!="core" or e.spent or e.windup<=0: return
	_blast(g,e,false,owner if owner>=0 else g.current())

func _blast(g,e,dangerous,owner):
	# Mark spent before self-damage or fuse callbacks. A blast cannot chain cores.
	e.spent=true
	e.windup=0.0
	var rule=rules.core
	var center=e.lock
	var color=g.FLAME if dangerous else g.MINT
	g.fx("pulse",center,color,0.32,rule.radius)
	g.burst(center,color,12)
	g.play_fx("boom")
	if dangerous:
		if g.hero.distance_to(center)<=rule.radius: g.hurt(rule.name,center-g.hero)
		g.damage(e,e.hp+g.hunt.ward,false,owner)
	else:
		g.fx("note",center,color,0.61,0,Vector2.ZERO,0,0,"拆芯反爆")
	var hits=0
	for other in g.enemies:
		if other.hp<=0 or other.get("breed","")=="core" or other.has("hare"): continue
		if center.distance_to(other.p)>rule.radius: continue
		g.damage(other,rule.damage,false,owner)
		hits+=1
		if hits>=rule.limit: break
	if hits>0: g.impact_time=maxf(g.impact_time,0.05)
