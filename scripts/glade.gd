extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/glade.json"))
var attack_rules=rules
var lane=preload("res://scripts/night_panther_lane.gd").new()
var patches:Array[Vector2]=[]
var active=false
var foe=null
var phase="idle"
var p=Vector2.ZERO
var dir=Vector2.LEFT
var origin=Vector2.ZERO
var start=Vector2.ZERO
var bend=Vector2.ZERO
var end=Vector2.ZERO
var target=Vector2.ZERO
var guide=Vector2.ZERO
var guide_index=-1
var patch_index=-1
var fire_target=-1
var frozen_trip=false
var wire_trip=false
var aligned=false
var lured=false
var width=0.0
var index=0
var traps=0
var owner=-1
var hit=false
var duration=0.0
var left=0.0
var progress=0.0
var hint=""
var fox_armed=false
var fox_at=-INF
var fox_point=Vector2.ZERO

func _init():
	for at in rules.patches: patches.append(Vector2(at[0],at[1]))

func begin(enabled:bool,profile=null):
	_clear()
	attack_rules=rules if profile==null else profile
	active=enabled
	index=0
	traps=0
	owner=-1
	p=Vector2.ZERO
	dir=Vector2.LEFT
	origin=Vector2.ZERO
	start=Vector2.ZERO
	bend=Vector2.ZERO
	end=Vector2.ZERO
	target=Vector2.ZERO
	guide=Vector2.ZERO
	width=0.0

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _reset_pounce():
	lane.reset()
	fox_armed=false
	fox_at=-INF
	fox_point=Vector2.ZERO

func _clear():
	_reset_pounce()
	if foe!=null: foe.hp=0
	foe=null
	patch_index=-1
	guide_index=-1
	fire_target=-1
	frozen_trip=false
	wire_trip=false
	lured=false
	aligned=false
	hit=false
	_enter("idle",0.0,"")

func release_pounce():
	# Leave the former attacker in combat. Only relinquish the shared aim.
	foe=null
	_clear()
	attack_rules=rules

func _spawn(g,side):
	_reset_pounce()
	# Approach from open space. Keep the launch point out of the grass and
	# inside the arena even when the hunter hugs an edge.
	var area=g.FIELD.grow(-rules.panther_radius)
	var x=g.hero.x+side*rules.approach
	if x<area.position.x or x>area.end.x: side=-side
	origin=(g.hero+Vector2(side*rules.approach,0)).clamp(area.position,area.end)
	for patch in patches:
		if origin.distance_to(patch)<rules.radius+rules.panther_radius+rules.guide_margin:
			origin.x=patch.x+side*rules.overshoot
	var vertical=-1 if origin.y>=g.CENTER.y else 1
	var offset=Vector2(side*rules.flank_offset[0],vertical*rules.flank_offset[1])
	start=(origin+offset).clamp(area.position,area.end)
	bend=Vector2(start.x,origin.y)
	p=start
	dir=start.direction_to(origin)
	var state=g.encounter_rng.state
	foe=g.spawn(0,p)
	g.encounter_rng.state=state
	foe.panther=true
	foe.r=int(rules.panther_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=rules.speed
	foe.dir=dir
	width=foe.r+g.PLAYER_RADIUS
	owner=-1
	hit=false
	_enter("flank",rules.flank,"影豹绕侧 · 引它扑进萤草")
	_aim(g)
	g.fx("ring",start,g.GOLD,0.25,32)

func start_pounce(g,attacker):
	_reset_pounce()
	# An existing attacker can use a single pounce, without the panther's
	# spawn schedule, flank or pursuit AI.
	foe=attacker
	p=foe.p
	origin=p
	width=foe.r+g.PLAYER_RADIUS
	hit=false
	frozen_trip=false
	_enter("track",attack_rules.track,"")
	_aim(g)

func anchored(e) -> bool:
	if foe==null or not is_same(e,foe): return false
	return phase=="flank" or phase=="track" or phase=="lock" or phase=="rush"

func absorb(e,amount) -> float:
	return amount*rules.veil if anchored(e) else amount

func defeat(_g,e):
	if is_same(e,foe) and e.hp<=0: _clear()

func patch_radius(g,i) -> float:
	if i==patch_index and (phase=="lock" or phase=="rush"):
		return rules.frost_radius if frozen_trip else rules.radius
	return rules.frost_radius if g.grass.frost[i]>0 else rules.radius

func _fire_lure(g) -> int:
	if not g.free_build.active: return -1
	var best=INF
	var choice=-1
	for i in patches.size():
		if g.grass.left[i]<=0: continue
		var dist=g.hero.distance_squared_to(patches[i])
		if dist>rules.fire_reach*rules.fire_reach or dist>=best: continue
		best=dist
		choice=i
	return choice

func _guide(g):
	guide_index=-1
	if aligned or lured: return
	# The nearest direction inside a patch's interception cone is often only
	# a few steps from the hunter. They need not walk all the way to the grass.
	var remaining=left+(rules.track if phase=="flank" else 0.0)
	var best=pow(remaining*g.hunter.walk_speed*g.free_build.speed(),2)
	for i in patches.size():
		var reach=patch_radius(g,i)+foe.r
		var offset=patches[i]-origin
		if offset.is_zero_approx(): continue
		var axis=offset.normalized()
		var limit=asin(clampf((reach-rules.guide_margin)/offset.length(),0,1))
		var ray=axis.rotated(clampf(axis.angle_to(g.hero-origin),-limit,limit))
		var spot=origin+ray*maxf(offset.length(),ray.dot(g.hero-origin))
		if g.bound(spot)!=spot: spot=patches[i]
		var distance=g.hero.distance_squared_to(spot)
		if distance<best:
			best=distance
			guide=spot
			guide_index=i

func _aim(g):
	if phase!="flank" and phase!="track": return
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	fire_target=-1 if lured else _fire_lure(g)
	target=bait.p if lured else g.hero
	if fire_target>=0: target=patches[fire_target]
	owner=bait.get("mask",g.current()) if lured else g.current()
	dir=origin.direction_to(target)
	if dir==Vector2.ZERO: dir=origin.direction_to(g.CENTER)
	if dir==Vector2.ZERO: dir=Vector2.LEFT
	if phase!="flank": foe.dir=dir
	var reach=origin.distance_to(target)+rules.overshoot
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-origin[axis])/dir[axis])
	patch_index=-1
	# Stop at the first near edge of a circle, even if the ray meets both.
	for i in patches.size():
		var touch=patch_radius(g,i)+foe.r
		var offset=patches[i]-origin
		# Frost may grow around the launch point after the flank began.
		# A ray starting inside the patch is intercepted at distance zero.
		if offset.length_squared()<=touch*touch:
			reach=0.0
			patch_index=i
			break
		var along=offset.dot(dir)
		var across=absf(offset.cross(dir))
		if along<=0 or across>touch: continue
		var entry=along-sqrt(maxf(0.0,touch*touch-across*across))
		if entry>=0 and entry<=reach:
			reach=entry
			patch_index=i
	# A real patch always wins, even if the wire crosses the ray first.
	wire_trip=false
	if patch_index<0:
		var contact=g.grass_wire.entry(g,origin,dir,reach,foe.r)
		if contact>=0:
			wire_trip=true
			reach=contact
	end=g.bound(origin+dir*reach)
	aligned=patch_index>=0 or wire_trip
	_guide(g)
	if wire_trip: hint="假身引向雷网 · 等红线锁定" if lured else "雷网能截住影豹 · 等红线锁定"
	elif lured: hint="假身已引它扑向萤草" if aligned else "假身诱扑 · 离开爪痕"
	elif fire_target>=0: hint="火草诱扑 · 等红线锁定再离开"
	elif patch_index>=0 and g.grass.frost[patch_index]>0: hint="冰草能截住影豹 · 等红线锁定"
	elif aligned: hint="对准萤草了 · 等红线锁定"
	elif guide_index<0: hint="留意影豹 · 等红线锁定后侧移"
	elif phase=="flank": hint="影豹绕侧 · 走向青色脚印"
	else: hint="影豹瞄准 · 让萤草挡在身前"

func _rest(message):
	fox_armed=false
	lured=false
	foe.lured=false
	fire_target=-1
	frozen_trip=false
	wire_trip=false
	aligned=false
	patch_index=-1
	_enter("rest",attack_rules.rest,message)

func _interrupt(g,e):
	if not anchored(e) or (e.ice<=0 and e.get("bound_until",0)<=g.elapsed): return false
	_rest("飞扑已打断 · 追击影豹")
	g.fx("interrupt",e.p,g.MINT,0.3)
	return true

# The threatened segment already ends at the first locked patch or wire.
# Check the hunter before the wider blade, so a near miss or a safe spot
# behind terrain never offers a parry. Only the live panther can be caught.
func _fox_contact(g,radius):
	if not active or not g.night.active or g.current()!=g.FOX: return null
	if fox_armed or hit or phase not in ["lock","rush"]: return null
	if foe==null or foe.hp<=0 or not foe.get("panther",false) or foe.has("king"): return null
	if foe.ice>0 or foe.get("bound_until",0)>g.elapsed: return null
	if (g.hero-p).dot(end-p)<=0: return null
	var touch=Contact.circle(p,end,g.hero,width)
	if touch<0 or (aligned and touch>=1): return null
	var at=Contact.circle(p,end,g.hero,minf(radius,rules.fox.reach))
	if at<0 or at>touch: return null
	return p.lerp(end,at)

func _fox_in_time(point):
	var delay=left if phase=="lock" else 0.0
	return delay+p.distance_to(point)/attack_rules.rush_speed<=rules.fox.window

func fox_preview(g,waiting=false):
	if not g.night.active or g.current()!=g.FOX or g.card_cd>0 or phase not in ["lock","rush"]: return null
	var card=g.next_card()
	if card==g.THROW or g.Book.style(card)!="环": return null
	var point=_fox_contact(g,g.Book.technique(g.FOX,card).radius)
	if point==null or _fox_in_time(point)==waiting: return null
	return point

func fox_ready(g) -> bool:
	return fox_preview(g)!=null

func fox_waiting(g) -> bool:
	return fox_preview(g,true)!=null

# Called only for a committed player cast, after its normal hit and cooldown.
# Shortening the locked path keeps the warning, swept push and actual leap
# on the same segment even when the hunter walks away or swaps masks.
func fox_cast(g,center,radius) -> bool:
	if center!=g.hero: return false
	var point=_fox_contact(g,radius)
	if point==null or not _fox_in_time(point): return false
	fox_armed=true
	fox_point=point
	end=point
	aligned=false
	wire_trip=false
	frozen_trip=false
	patch_index=-1
	fire_target=-1
	if p==end:
		_fox_stop(g)
	elif phase=="rush":
		duration=origin.distance_to(end)/attack_rules.rush_speed
		left=p.distance_to(end)/attack_rules.rush_speed
		progress=1.0-left/duration
	return true

func _fox_stop(g):
	fox_at=g.elapsed
	foe.push=Vector2.ZERO
	_rest("赤狐截扑 · 趁收势追击")
	g.night.recap.record(g,"fox_parry")
	g.play_fx("parry")
	if not g.subtle: g.impact_time=maxf(g.impact_time,rules.fox.stop)

func _trip(g):
	# The basic impact or the optional burning patch may kill the panther.
	# Commit first and retain local references across both death callbacks.
	var e=foe
	var patch=patch_index
	var icy=frozen_trip
	traps+=1
	fire_target=-1
	lured=false
	e.lured=false
	e.push=Vector2.ZERO
	if wire_trip:
		owner=g.STAG
		_enter("stun",attack_rules.stun,"雷网截停影豹 · 趁易伤追击")
		g.grass_wire.trip(g,e)
		return
	_enter("stun",attack_rules.stun,"萤草绊倒影豹 · 趁易伤追击")
	g.fx("pulse",patches[patch],g.MINT,0.3,rules.frost_radius if icy else rules.radius)
	if not icy and g.grass.left[patch]<=0:
		g.fx("note",p+Vector2.UP*32,g.GOLD,0.68,0,Vector2.ZERO,0,0,"失足显形")
	g.burst(p,g.MINT,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.05)
	g.damage(e,attack_rules.trip_damage,false,owner)
	if e.hp>0: e.weak=maxf(e.weak,attack_rules.stun)
	# A lethal base hit calls defeat() and clears the panther synchronously.
	# The grass still needs the locked element to resolve its splash.
	frozen_trip=icy
	g.trip_glade(e,patch)
	if foe==null: frozen_trip=false

func hold_pounce_choices(g):
	if not active or foe==null or not foe.get("panther",false): return false
	if phase in ["lock","rush"]: return true
	if phase=="rest" and g.elapsed-fox_at<rules.fox.trail: return true
	return phase in ["stun","rest"] and lane.count>0 and duration-left<rules.lane.trail

func _rush(g):
	var old=p
	p=origin.lerp(end,progress)
	foe.p=p
	var stopped=aligned and left<=0.000001
	if g.night.active and foe.get("panther",false): lane.cross(g,self,old,p)
	# Keep the existing safe final step when grass or a wire catches the cat.
	if not stopped and not hit:
		var foot=old if old==p else Geometry2D.get_closest_point_to_segment(g.hero,old,p)
		if foot.distance_squared_to(g.hero)<=width*width:
			hit=true
			# Stepping beyond the committed arc forfeits the counter.
			fox_armed=false
			if g.dash<=0 and g.invul<=0: g.hurt(attack_rules.source,-dir)
	if left>0.000001: return
	if fox_armed and not hit:
		_fox_stop(g)
		return
	# Wait for the entire dodge. A lethal grass hit can clear the glade.
	if lane.count>0 and not hit: g.night.recap.record(g,"panther_lane")
	if stopped: _trip(g)
	else: _rest("影豹收势 · 反击")

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _clear()
	# The continuous hunt owns its own clock and has no moon-hare break.
	if not g.night.active:
		var due=-1
		while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index][0]:
			due=index
			index+=1
		if g.elapsed>=g.hare.config.warning and g.elapsed<g.hare.config.end:
			if foe!=null: _clear()
			return
		if due>=0 and g.elapsed-rules.events[due][0]<rules.flank:
			_clear()
			if g.enemies.size()<g.MOB_LIMIT: _spawn(g,rules.events[due][1])
			return
	advance(g,dt)

func advance(g,dt):
	if foe==null: return
	p=foe.p
	if phase=="chase" or _interrupt(g,foe): return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	match phase:
		"flank":
			var old=p
			p=start.bezier_interpolate(bend,bend,origin,progress)
			foe.p=p
			if p!=old: foe.dir=old.direction_to(p)
			_aim(g)
			if left<=0.000001:
				_enter("track",attack_rules.track,hint)
				foe.dir=dir
				g.play_fx("warning")
		"track":
			_aim(g)
			if left<=0.000001:
				lane.reset()
				frozen_trip=patch_index>=0 and g.grass.frost[patch_index]>0
				var warning="影豹将撞草 · 避开红线" if aligned else "扑击锁定 · 侧移避开"
				_enter("lock",attack_rules.lock,"影豹将撞网 · 避开红线" if wire_trip else warning)
				g.fx("ring",origin,g.GOLD,0.21,34)
				g.play_fx("raise")
		"lock":
			if left<=0.000001:
				_enter("rush",maxf(0.00001,origin.distance_to(end)/attack_rules.rush_speed),hint)
				g.play_fx("dash")
		"rush": _rush(g)
		"stun","rest":
			if left<=0.000001:
				aligned=false
				patch_index=-1
				frozen_trip=false
				wire_trip=false
				_enter("chase",0.0,"")

func enemy(g,e,_dt) -> bool:
	if not is_same(e,foe): return false
	if phase=="chase":
		var bait=g.live_decoy()
		var goal=bait.p if bait!=null else g.hero
		if e.p!=goal: dir=e.p.direction_to(goal)
		e.dir=dir
		return false
	_interrupt(g,e)
	if anchored(e): e.push=Vector2.ZERO
	return true
