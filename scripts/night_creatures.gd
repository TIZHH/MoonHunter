extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_creatures.json"))
var by_id={}
var rows=[]
var hint=""
var until=-INF
var introduced={}
var bat=preload("res://scripts/night_bat.gd").new()
var reaver=preload("res://scripts/night_reaver.gd").new()
var mouse=preload("res://scripts/night_mouse.gd").new()
var runner=null
var heal_cut=preload("res://scripts/night_heal_cut.gd").new()
var wings=preload("res://scripts/night_wings.gd").new()
var sweep=preload("res://scripts/night_sweep.gd").new()
var chime=preload("res://scripts/night_chime.gd").new()
var fuse=null
var frost_blast_at=-INF
var tower_blast_at=-INF
var tower_counter=false
var shell_at=-INF
var shell_source=""
var _preview=[]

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
	runner=null
	reaver.reset()
	heal_cut.reset()
	wings.reset()
	sweep.reset()
	chime.reset()
	fuse=null
	frost_blast_at=-INF
	tower_blast_at=-INF
	tower_counter=false
	shell_at=-INF
	shell_source=""
	_preview.clear()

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
	if id=="mouse":
		runner=e
		var patches=g.glade.patches
		mouse.begin(g,e,r,0 if e.p.distance_squared_to(patches[0])<=e.p.distance_squared_to(patches[1]) else 1)
	if not introduced.has(id):
		introduced[id]=true
		hint=r.name+" · "+r.tip
		until=g.elapsed+rules.hint_seconds

func shield(g,e,amount,origin):
	if e.get("shell_until",0)>g.elapsed: return amount
	var r=by_id.beetle
	var to_source=e.p.direction_to(g.hero if origin==null else origin)
	if to_source.dot(e.dir)<cos(r.angle): return amount
	if e.hurt<=0: g.fx("ring",e.p+e.dir*e.r,g.GOLD,0.14,10)
	return amount*r.factor

func interrupt(g,e,color):
	if e.species=="bomb":
		e.erase("tower_target")
		e.erase("tower_fuse")
	if is_same(fuse,e):
		fuse=null
		e.erase("fuse_delay")
		e.erase("fuse_span")
	if e.species=="bat":
		e.erase("bat_hit")
		end_pair_hint(g,e)
		if e.windup>0 or e.charge>0:
			e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+by_id.bat.rest)
			e.cd=maxf(e.cd,by_id.bat.cooldown)
	if e.species=="spider": g.night.snare.cancel(e)
	if e.species=="lantern": heal_cut.cancel(e)
	if e.species=="oracle": chime.cancel(e)
	if e.species=="mantis": sweep.trap.clear_preview()
	if e.has("wing_order"):
		wings.release(e)
		e.cd=maxf(e.cd,by_id.moth.cooldown)
	if e.charge>0 or e.windup>0: g.fx("interrupt",e.p,color,0.34)
	e.windup=0.0
	e.charge=0.0
	e.lured=false
	e.erase("patient")
	e.cd=maxf(e.cd,rules.recovery)

# The preview and the explosion use the same four closest targets. Keep
# spawn order on ties, even when a second beetle reaches the blast edge.
func _targets(g,bomb,hit):
	hit.clear()
	var r=by_id.bomb
	for other in g.enemies:
		if other.hp<=0 or other.get("species","")=="bomb": continue
		var distance=other.p.distance_squared_to(bomb.p)
		if distance>r.radius*r.radius: continue
		var index=hit.size()
		while index>0 and hit[index-1].p.distance_squared_to(bomb.p)>distance: index-=1
		if index>=r.targets: continue
		if hit.size()>=r.targets: hit.pop_back()
		hit.insert(index,other)

func _armored(g,e):
	return e.get("species","")=="beetle" and e.hp>0 and e.get("shell_until",0)<=g.elapsed

func crack_target(g,bomb):
	if bomb==null or bomb.hp<=0 or bomb.windup<=0: return null
	_targets(g,bomb,_preview)
	var first=null
	for other in _preview:
		if _armored(g,other):
			first=other
			break
	_preview.clear()
	return first

func prefer(g,p,mask,nearest):
	if nearest==null or fuse==null or is_same(nearest,fuse): return nearest
	if p.distance_to(nearest.p)<=nearest.r+by_id.bomb.protect: return nearest
	if not fuse.has("fuse_delay") and crack_target(g,fuse)==null: return nearest
	var w=g.night.paths.profile(g,mask,g.weapon(mask))
	var reach=w.get("reach",g.ARC_REACH)
	if mask!=g.STAG: reach+=fuse.r-2
	return fuse if p.distance_to(fuse.p)<reach else nearest

func defer_choices(g):
	if reaver.dangerous() or g.elapsed-reaver.cut_at<by_id.reaver.cut_flash: return true
	if fuse!=null and fuse.hp>0 and fuse.windup>0: return true
	if g.elapsed-shell_at<by_id.beetle.stagger or g.elapsed-maxf(frost_blast_at,tower_blast_at)<by_id.bomb.fuse_flash: return true
	for e in g.enemies:
		if e.hp>0 and e.windup>0 and e.has("slam") and (e.has("shell_guard") or g.STAG in g.pair) and g.night.hammer.enabled(g,e): return true
		if e.hp>0 and (e.windup>0 or e.charge>0) and e.get("species","") in ["bat","reaver"]: return true
	return heal_cut.defer_choices(g) or wings.busy(g) or sweep.defer_choices(g) or chime.defer_choices(g)

# Leave the panther on its absolute schedule. The prompt and actual cast
# share this check so the last few frames never promise a useless delay.
func fuse_time(g,e):
	if e==null or e.hp<=0 or e.windup<=0 or e.has("fuse_spent"): return 0.0
	if g.glade.phase in ["flank","track","lock","rush"]: return 0.0
	var r=by_id.bomb
	var room=g.night.director.next_panther-g.elapsed-e.windup-r.fuse_margin
	return minf(r.fuse_delay,room) if room>=r.fuse_min else 0.0

func delay_fuse(g,e):
	if g.current()!=g.CROW: return
	var extra=fuse_time(g,e)
	if extra<=0: return
	e.fuse_spent=true
	e.fuse_delay=extra
	e.windup+=extra
	e.fuse_span=e.windup
	g.fx("frost_fuse",e.p,g.HUES[g.CROW],by_id.bomb.fuse_flash,e.r)
	g.play_fx("frost")

func _break_shell(g,e,source="shell"):
	var r=by_id.beetle
	e.erase("brace_by")
	e.erase("brace_until")
	e.shell_until=g.elapsed+r.opening
	e.bound_until=maxf(e.get("bound_until",0),g.elapsed+r.stagger)
	g.fx("shell_break",e.p,g.MINT,0.36,e.r,Vector2.ZERO,e.dir.angle())
	if g.elapsed!=shell_at:
		g.play_fx("crack")
		if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)
	shell_at=g.elapsed
	shell_source=source
	g.night.recap.record(g,source)

func end_pair_hint(g,e):
	if e.get("bat_pair",false) and hint==g.night.director.rules.bat_pair.hint:
		until=-INF
	if e.get("shell_pair",false) and hint==g.night.director.rules.shell_pair.hint:
		until=-INF

# Keep only a position after lock, so neither a recast nor expiry can move it.
# A decoy wins outright and ties with a tower favor the hunter.
func _tower_target(g,e,r,lured):
	if lured: return null
	var closest=e.p.distance_squared_to(g.hero)
	var site=null
	for z in g.zones:
		if z.k!="post" or not z.get("night_tower",false) or z.t<=0: continue
		var distance=e.p.distance_squared_to(z.p)
		if distance>=closest or distance>r.tower_reach*r.tower_reach: continue
		closest=distance
		site=z.p
	return site

func _tower_success(g,counter):
	tower_blast_at=g.elapsed
	tower_counter=counter
	g.night.recap.record(g,"tower_fuse")

# A player kill during the fuse can hurt four nearby enemies. Never ignite
# another bomb or re-enter a direct weapon hit. Normal expiry pays no loot.
func detonate(g,e,owner):
	if is_same(fuse,e): fuse=null
	var r=by_id.bomb
	var hostile=owner<0
	var delayed=e.has("fuse_delay")
	var diverted=e.get("tower_fuse",false)
	e.erase("tower_target")
	e.erase("tower_fuse")
	e.erase("fuse_delay")
	e.erase("fuse_span")
	e.windup=0.0
	g.fx("ring",e.p,g.RED if hostile else g.MINT,0.24,r.radius)
	g.play_fx("thud")
	if hostile:
		end_pair_hint(g,e)
		e.hp=0.0
		if g.hero.distance_to(e.p)<=r.radius: g.hurt(r.name,e.p-g.hero)
		elif diverted: _tower_success(g,false)
		return
	# A kill callback may request another target preview. Freeze this blast's
	# short victim list before applying damage or triggering any such calls.
	var hit=[]
	_targets(g,e,hit)
	if diverted and not hit.is_empty(): _tower_success(g,true)
	if delayed and not hit.is_empty():
		frost_blast_at=g.elapsed
		g.night.recap.record(g,"frost_fuse")
	for other in hit:
		if other.hp<=0: continue
		if _armored(g,other): _break_shell(g,other)
		g.fx("sever",e.p,g.MINT,0.18,4,other.p)
		g.damage(other,r.damage*g.power,false,owner)

func _patient(g,e,r):
	var best=null
	var missing=0.0
	for other in g.enemies:
		if other.hp<=0 or other.get("species","")=="lantern" or other.p.distance_squared_to(e.p)>r.reach*r.reach: continue
		if e.has("arrow_lamp") and other.has("arrow_patient") and other.hp<other.maxhp: return other
		if other.maxhp-other.hp>missing:
			missing=other.maxhp-other.hp
			best=other
	e.erase("arrow_lamp")
	return best

func _can_warn(g,e,r):
	if g.night.king.hold_warnings() or g.night.director.king_lead(g): return false
	if e.species=="lantern":
		var patient=_patient(g,e,r)
		if patient==null: return false
		e.patient=patient
		return true
	if heal_cut.teaching(g): return false
	if not e.has("wing_order") and wings.busy(g): return false
	if reaver.dangerous(): return false
	if g.glade.phase in ["flank","track","lock","rush"]: return false
	if g.night.crossfire.archer!=null or g.night.clash.hold_warnings(): return false
	# Leave room for a frost arrow landing after the attack locks.
	var duration=r.get("duration",0.0)
	if e.species=="bat": duration=duration/r.min_dive_speed+r.warning_gap
	if e.species=="reaver": duration=reaver.duration(r)
	if g.night.director.next_panther-g.elapsed<=r.windup+duration: return false
	for other in g.enemies:
		if other.hp<=0 or (other.windup<=0 and other.charge<=0): continue
		if e.has("wing_order") and other.k in [1,2,3]: return false
		if other.has("slam") or (other.has("species") and other.species!="lantern"): return false
	return true

func _resolve(g,e,r):
	if e.has("practice_cast"): e.practice_cast=true
	e.lured=false
	e.cd=r.get("cooldown",0.0)
	var point=e.p
	var hit=false
	match e.species:
		"reaver":
			reaver.launch(g,e,r)
			return
		"spider":
			e.charge=r.duration
			g.play_fx("dash")
			return
		"lantern":
			heal_cut.cancel(e)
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
				g.shots.back().moth_shot=true
				if e.has("wing_order"): g.shots.back().wing_source=e
			if e.has("wing_order"): wings.fired(g,e,r)
			g.play_fx("arrow")
			return
		"bomb":
			detonate(g,e,-1)
			return
		"mantis":
			e.bound_until=g.elapsed+r.rest
			hit=sweep.contains(e,g.hero,r)
			sweep.trap.clear_preview()
			g.fx("night_slice",point,g.RED,0.18,r.reach,Vector2.ZERO,e.dir.angle(),r.angle)
			g.play_fx("slash")
			if not hit: sweep.open_lane(g,e,r)
		"oracle":
			point=e.lock
			var distance=point.distance_squared_to(g.hero)
			hit=distance>=r.inner*r.inner and distance<=r.radius*r.radius
			g.fx("night_ring",point,g.RED,0.2,r.radius,Vector2.ZERO,0,r.inner)
			g.play_fx("thud")
			# A tower can reply, but it never makes the red band safe.
			chime.strike(g,e,r)
	if hit: g.hurt(r.name,point-g.hero)

func update(g,e,dt,target:Vector2,lured,speed):
	var r=by_id[e.species]
	if e.species=="reaver" and reaver.sidestep(g,e,dt,speed): return
	if e.species=="mouse":
		var previous=e.mouse_state
		var returning=e.mouse_returned
		mouse.update(g,e,r,dt,speed)
		if not returning and e.mouse_returned:
			g.fx("ring",e.p,g.FLAME,r.return_flash,g.glade.rules.radius)
			if not g.subtle: g.burst(e.p,g.GOLD,5)
			g.play_fx("dash")
			hint="封草折返 · 追击逐晶鼠"
			until=g.elapsed+r.notice
			return
		if e.mouse_state!=previous:
			if e.mouse_state=="stumble":
				e.weak=maxf(e.weak,r.stumble)
				g.fx("ring",e.p,g.GOLD,0.24,r.catch_radius)
				g.play_fx("parry")
				hint="拦住了 · 追击逐晶鼠"
				until=g.elapsed+r.stumble
			elif e.mouse_state=="escaped":
				runner=null
				g.burst(e.p,g.MINT,4)
				hint="逐晶鼠逃走了"
				until=g.elapsed+r.notice
		return
	if e.species=="bat":
		var ready=e.cd<=0 and e.windup<=0 and e.charge<=0 and e.p.distance_squared_to(target)<=r.reach*r.reach
		var rate=maxf(r.min_dive_speed,e.get("slow_factor",1.0)) if e.charge>0 and e.frost>0 else 1.0
		bat.update(g,e,r,dt*rate,target,lured,speed,ready and _can_warn(g,e,r))
		if e.get("bat_pair",false) and e.cd>0: end_pair_hint(g,e)
		return
	if e.charge>0:
		e.charge=maxf(0,e.charge-dt)
		e.p=e.launch.lerp(e.lock,1-e.charge/r.duration)
		if e.charge<=0:
			if g.night.snare.land(g,e,r): return
			g.fx("ring",e.p,g.RED,0.22,r.radius)
			g.play_fx("thud")
			if g.hero.distance_to(e.p)<=r.radius: g.hurt(r.name,e.p-g.hero)
		return
	if e.windup>0:
		if e.species=="oracle": chime.watch(g,e,r,dt)
		if e.has("patient"):
			if e.patient.hp<=0 or e.patient.p.distance_to(e.p)>r.reach:
				interrupt(g,e,g.MINT)
				return
			e.lock=e.patient.p
			if is_same(heal_cut.lamp,e):
				heal_cut.cross(g,g.hero)
				if e.windup<=0: return
		e.windup=maxf(0,e.windup-dt)
		if e.windup<=0: _resolve(g,e,r)
		return
	if e.species=="bomb":
		var site=_tower_target(g,e,r,lured)
		if site==null:
			e.erase("tower_target")
		else:
			e.tower_target=site
			target=site
	var dist=e.p.distance_to(target)
	var aim=e.p.direction_to(target) if dist>0 else e.dir
	if e.species=="beetle":
		if g.elapsed<e.get("brace_by",0):
			var pair=g.night.director.rules.bat_pair
			if dist<=pair.brace:
				e.erase("brace_by")
				e.brace_until=g.elapsed+pair.hold
			else: speed*=pair.approach
		# A planted shield holds its facing, but remains solid and vulnerable.
		if g.elapsed>=e.get("brace_until",0):
			e.dir=e.dir.rotated(clampf(e.dir.angle_to(aim),-r.turn*dt,r.turn*dt))
			e.p=g.bound(e.p+e.dir*speed*dt)
		if e.p.distance_to(g.hero)<e.r+g.PLAYER_RADIUS and g.elapsed>=e.get("contact_after",0):
			g.hurt(r.name,e.p-g.hero)
			e.p=g.bound(e.p+g.hero.direction_to(e.p)*14)
		return
	e.dir=aim
	if e.has("arrow_lamp") and e.cd>0: return
	if e.has("wing_order") and wings.waiting(g,e): return
	if e.cd<=0 and (dist<=r.reach or e.species=="lantern") and _can_warn(g,e,r):
		e.windup=r.windup
		if e.species=="bomb":
			fuse=e
			if e.has("tower_target"): e.tower_fuse=true
			end_pair_hint(g,e)
			if hint==r.name+" · "+r.tip: until=-INF
		e.push=Vector2.ZERO
		e.lured=lured
		e.launch=e.p
		e.lock=e.patient.p if e.has("patient") else g.bound(target)
		if e.species=="reaver": reaver.aim(g,e,r)
		if e.species=="oracle":
			chime.caster=e
			if hint==r.name+" · "+r.tip: until=-INF
		if e.species=="spider": g.night.snare.begin(g,e)
		if e.has("wing_order"): wings.aim(g,e,r)
		if e.has("patient"): heal_cut.begin(g,e,r)
		else: g.play_fx("raise")
		return
	var hold=r.get("hold",r.reach*0.62)
	if dist>hold:
		e.p=g.bound(e.p+aim*minf(speed*dt,dist-hold))
	elif e.species=="moth" and dist<hold*0.8:
		e.p=g.bound(e.p-aim*speed*dt)
