extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_creatures.json"))
var by_id={}
var rows=[]
var hint=""
var until=-INF
var introduced={}

func _init():
	for row in rules.rows:
		var info=row.duplicate()
		info.at="%d:%02d"%[floori(row.start/60),int(row.start)%60]
		rows.append(info)
		by_id[row.id]=row

func reset():
	hint=""
	until=-INF
	introduced.clear()

# Reconstruct the role at any batch from the absolute timetable. No random
# rolls or persisted counters. A debut takes precedence over the rotation.
func choose(g,minute,batch,previous,due):
	var id=""
	for row in rules.rows:
		if row.has("hp") and previous<row.start and row.start<=due:
			id=row.id
			break
	if id.is_empty():
		var group=rules.rotation[0]
		for band in rules.rotation:
			if band.minute>minute: break
			group=band
		var stride=int(group.step)
		if batch%stride!=0: return ""
		id=group.ids[(floori(float(batch)/stride)+minute+g.hunt_seed)%group.ids.size()]
		if due<by_id[id].start: return ""
	var total=0
	var same=0
	for e in g.enemies:
		if not e.has("species") or e.hp<=0: continue
		total+=1
		if e.species==id: same+=1
	if total>=rules.limit or same>=by_id[id].cap: return ""
	return id

func assign(g,e,id,scale,speed):
	var r=by_id[id]
	e.species=id
	e.hp=r.hp*scale
	e.maxhp=e.hp
	e.speed=r.speed*speed
	e.r=r.body
	e.cd=r.get("delay",0.0)
	e.dir=e.p.direction_to(g.hero)
	if e.dir==Vector2.ZERO: e.dir=Vector2.RIGHT
	e.launch=e.p
	e.lock=e.p
	if not introduced.has(id):
		introduced[id]=true
		hint=r.name+" · "+r.tip
		until=g.elapsed+rules.hint_seconds

func shield(g,e,amount,origin):
	var r=by_id.beetle
	var to_source=e.p.direction_to(g.hero if origin==null else origin)
	if to_source.dot(e.dir)<cos(r.angle): return amount
	if e.hurt<=0: g.fx("ring",e.p+e.dir*e.r,g.GOLD,0.14,10)
	return amount*r.factor

func interrupt(g,e,color):
	if e.charge>0 or e.windup>0: g.fx("interrupt",e.p,color,0.34)
	e.windup=0.0
	e.charge=0.0
	e.lured=false
	e.erase("patient")
	e.cd=maxf(e.cd,rules.recovery)

# A player kill during the fuse can hurt four nearby enemies. Never ignite
# another bomb or re-enter a direct weapon hit. Normal expiry pays no loot.
func detonate(g,e,owner):
	var r=by_id.bomb
	var hostile=owner<0
	e.windup=0.0
	g.fx("ring",e.p,g.RED if hostile else g.MINT,0.24,r.radius)
	g.play_fx("thud")
	if hostile:
		e.hp=0.0
		if g.hero.distance_to(e.p)<=r.radius: g.hurt(r.name,e.p-g.hero)
		return
	var hit=[]
	for other in g.enemies:
		if other.hp<=0 or other.get("species","")=="bomb" or other.p.distance_to(e.p)>r.radius: continue
		hit.append(other)
	hit.sort_custom(func(a,b):return a.p.distance_squared_to(e.p)<b.p.distance_squared_to(e.p))
	for i in mini(hit.size(),int(r.targets)):
		var other=hit[i]
		g.fx("sever",e.p,g.MINT,0.18,4,other.p)
		g.damage(other,r.damage*g.power,false,owner)

func _patient(g,e,r):
	var best=null
	var missing=0.0
	for other in g.enemies:
		if other.hp<=0 or other.get("species","")=="lantern" or other.p.distance_squared_to(e.p)>r.reach*r.reach: continue
		if other.maxhp-other.hp>missing:
			missing=other.maxhp-other.hp
			best=other
	return best

func _can_warn(g,e,r):
	if g.night.king.hold_warnings() or g.night.director.king_lead(g): return false
	if e.species=="lantern":
		var patient=_patient(g,e,r)
		if patient==null: return false
		e.patient=patient
		return true
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if g.night.crossfire.archer!=null or g.night.clash.hold_warnings(): return false
	if g.night.director.next_panther-g.elapsed<=r.windup+r.get("duration",0.0): return false
	for other in g.enemies:
		if other.hp<=0 or (other.windup<=0 and other.charge<=0): continue
		if other.has("slam") or (other.has("species") and other.species!="lantern"): return false
	return true

func _resolve(g,e,r):
	e.lured=false
	e.cd=r.get("cooldown",0.0)
	var point=e.p
	var hit=false
	match e.species:
		"spider":
			e.charge=r.duration
			g.play_fx("dash")
			return
		"lantern":
			var friend=e.patient
			e.erase("patient")
			if friend.hp>0 and friend.p.distance_to(e.p)<=r.reach:
				friend.hp=minf(friend.maxhp,friend.hp+minf(r.maximum,r.heal*friend.maxhp))
				g.fx("ring",friend.p,g.MINT,0.24,friend.r+9)
			return
		"moth":
			for side in [-1,1]:
				g.projectile(e.p,e.dir.rotated(r.angle*side)*r.shot_speed)
				g.shots.back().night_source=r.name
			g.play_fx("arrow")
			return
		"bomb":
			detonate(g,e,-1)
			return
		"mantis":
			e.bound_until=g.elapsed+r.rest
			hit=point.distance_to(g.hero)<=r.reach and (point==g.hero or point.direction_to(g.hero).dot(e.dir)>=cos(r.angle))
			g.fx("night_slice",point,g.RED,0.18,r.reach,Vector2.ZERO,e.dir.angle(),r.angle)
			g.play_fx("slash")
		"oracle":
			point=e.lock
			var dist=point.distance_to(g.hero)
			hit=dist>=r.inner and dist<=r.radius
			g.fx("night_ring",point,g.RED,0.2,r.radius,Vector2.ZERO,0,r.inner)
			g.play_fx("thud")
	if hit: g.hurt(r.name,point-g.hero)

func update(g,e,dt,target:Vector2,lured,speed):
	var r=by_id[e.species]
	if e.charge>0:
		e.charge=maxf(0,e.charge-dt)
		e.p=e.launch.lerp(e.lock,1-e.charge/r.duration)
		if e.charge<=0:
			g.fx("ring",e.p,g.RED,0.22,r.radius)
			g.play_fx("thud")
			if g.hero.distance_to(e.p)<=r.radius: g.hurt(r.name,e.p-g.hero)
		return
	if e.windup>0:
		if e.has("patient"):
			if e.patient.hp<=0 or e.patient.p.distance_to(e.p)>r.reach:
				interrupt(g,e,g.MINT)
				return
			e.lock=e.patient.p
		e.windup=maxf(0,e.windup-dt)
		if e.windup<=0: _resolve(g,e,r)
		return
	var dist=e.p.distance_to(target)
	var aim=e.p.direction_to(target) if dist>0 else e.dir
	if e.species=="bat" or e.species=="beetle":
		if e.species=="beetle": e.dir=e.dir.rotated(clampf(e.dir.angle_to(aim),-r.turn*dt,r.turn*dt))
		else: e.dir=aim.rotated(r.turn*sin(g.elapsed*r.frequency+e.phase)) if dist>r.dive else aim
		e.p=g.bound(e.p+e.dir*speed*dt)
		if e.p.distance_to(g.hero)<e.r+g.PLAYER_RADIUS and g.elapsed>=e.get("contact_after",0):
			g.hurt(r.name,e.p-g.hero)
			e.p=g.bound(e.p+g.hero.direction_to(e.p)*14)
		return
	e.dir=aim
	if e.cd<=0 and (dist<=r.reach or e.species=="lantern") and _can_warn(g,e,r):
		e.windup=r.windup
		e.push=Vector2.ZERO
		e.lured=lured
		e.launch=e.p
		e.lock=e.patient.p if e.has("patient") else g.bound(target)
		if not e.has("patient"): g.play_fx("raise")
		return
	var hold=r.get("hold",r.reach*0.62)
	if dist>hold:
		e.p=g.bound(e.p+aim*minf(speed*dt,dist-hold))
	elif e.species=="moth" and dist<hold*0.8:
		e.p=g.bound(e.p-aim*speed*dt)
