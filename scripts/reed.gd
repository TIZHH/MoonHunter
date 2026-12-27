extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/reed.json"))
var active=false
var a=Vector2(rules.a[0],rules.a[1])
var b=Vector2(rules.b[0],rules.b[1])
var foe=null
var phase="idle"
var source=Vector2.ZERO
var target=Vector2.ZERO
var pivot=Vector2.ZERO
var end=Vector2.ZERO
var guide=Vector2.ZERO
var p=Vector2.ZERO
var dir=Vector2.RIGHT
var width=0.0
var radius:float=rules.radius
var hint=""
var duration=0.0
var left=0.0
var progress=0.0
var reflected=false
var claimed=false
var lured=false
var hit=false
var owner=-1
var index=0
var captures=0
var counters=0

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	captures=0
	counters=0
	source=Vector2.ZERO
	target=Vector2.ZERO
	pivot=Vector2.ZERO
	end=Vector2.ZERO
	guide=Vector2.ZERO
	p=Vector2.ZERO
	dir=Vector2.RIGHT
	width=0.0

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	if foe!=null: foe.hp=0
	foe=null
	claimed=false
	reflected=false
	lured=false
	hit=false
	owner=-1
	_enter("idle",0.0,"")

func _spawn(g,event):
	source=Vector2(event[1],event[2])
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	g.encounter_rng.state=state
	foe.reed_archer=true
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.r=int(rules.archer_radius)
	foe.speed=0
	p=source
	width=radius+g.PLAYER_RADIUS
	_enter("track",rules.track,"")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.25,36)
	g.play_fx("warning")

func enemy(g,e,_dt):
	if not is_same(e,foe): return
	e.p=source
	e.push=Vector2.ZERO
	_interrupt(g)

func defeat(g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	# Once released, the arrow and its locked route survive the archer.
	if phase=="track" or phase=="lock":
		g.fx("note",source,g.MINT,0.65,0,Vector2.ZERO,0,0,"断弦")
		_retire()

func _interrupt(g) -> bool:
	if phase!="track" and phase!="lock": return false
	if foe.ice<=0 and foe.get("bound_until",0)<=g.elapsed: return false
	claimed=false
	owner=-1
	_enter("rest",rules.rest,"弓弦已断 · 趁机追击")
	g.fx("interrupt",source,g.HUES[g.CROW],0.3)
	return true

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	target=bait.p if lured else g.hero
	# Mirror the target across the line. Distances on the normal give the
	# interpolation weight along the tangent; clamp to the physical span.
	var axis=a.direction_to(b)
	var first=absf(axis.cross(source-a))
	var second=absf(axis.cross(target-a))
	var along=lerpf(axis.dot(source-a),axis.dot(target-a),first/maxf(0.00001,first+second))
	pivot=a+axis*clampf(along,0,a.distance_to(b))
	dir=source.direction_to(pivot)
	foe.dir=dir
	var outgoing=axis*(2.0*dir.dot(axis))-dir
	var reach=INF
	for i in 2:
		if absf(outgoing[i])<0.00001: continue
		var edge=g.FIELD.end[i] if outgoing[i]>0 else g.FIELD.position[i]
		reach=minf(reach,(edge-pivot[i])/outgoing[i])
	end=g.bound(pivot+outgoing*reach)
	hint="假身引箭 · 让开折线" if lured else "冲刺穿过水镜 · 抢下这一箭"

# A locked decoy earns one extension if this arrow can actually reach it.
# The hunter must still avoid the incoming leg. A dash can detonate it early.
func _lock(g):
	if claimed:
		_enter("lock",rules.lock,hint)
		return
	var message="折线锁定 · 侧移或冲刺穿镜"
	var bait=g.live_decoy() if lured else null
	if bait!=null and bait.caught<g.decoy.capacity:
		var incoming=Geometry2D.get_closest_point_to_segment(bait.p,source,pivot)
		var outgoing=Geometry2D.get_closest_point_to_segment(bait.p,pivot,end)
		if minf(incoming.distance_to(bait.p),outgoing.distance_to(bait.p))<=g.decoy.catch_radius:
			bait.t+=rules.bait_bonus
			message="假身引箭 · 避开两段红线"
	_enter("lock",rules.lock,message)

func claimable() -> bool:
	return active and not claimed and not reflected and (phase=="track" or phase=="lock" or phase=="fly")

func _crosses(old,next) -> bool:
	var axis=a.direction_to(b)
	var before=axis.cross(old-a)
	var after=axis.cross(next-a)
	if before*after>0 or is_equal_approx(before,after): return false
	var contact=old.lerp(next,before/(before-after))
	var offset=axis.dot(contact-a)
	return offset>0 and offset<a.distance_to(b)

func can_cross(g) -> bool:
	if not claimable() or g.dash_cd>0: return false
	var finish=g.dash_end(g.dash_heading())
	if not _crosses(g.hero,finish): return false
	if phase!="fly": return true
	var contact=Geometry2D.segment_intersects_segment(g.hero,finish,a,b)
	return contact!=null and g.hero.distance_to(contact)<=left*g.hunter.dash_speed

func dash(g,old,next) -> bool:
	if not claimable() or not _crosses(old,next): return false
	return _claim(g,g.dash_owner if g.dash_owner>=0 else g.current(),guide,g.hero,"夺镜")

func claim_blade(g,mask,contact) -> bool:
	# A dash or a parry can spend the opportunity while the blade travels.
	if not claimable(): return false
	return _claim(g,mask,contact,contact,"回刃夺镜")

func _claim(g,mask,contact,note_at,label) -> bool:
	claimed=true
	captures+=1
	owner=mask
	end=source
	hint=label+"成功 · 箭将折回弓手"
	g.fx("ring",contact,g.MINT,0.26,42)
	g.fx("note",note_at,g.MINT,0.65,0,Vector2.ZERO,0,0,label)
	g.play_fx("pluck")
	return true

func parry(g,origin,facing,move,beam_end=null) -> bool:
	if not active or phase!="fly" or claimed: return false
	if beam_end!=null:
		if not g.on_surge(origin,beam_end,p): return false
	elif not g.in_technique(move,origin,facing,p): return false
	owner=g.FOX
	g.parries+=1
	_return(g,"赤狐弹反")
	return true

func _return(g,message):
	counters+=1
	end=source
	dir=p.direction_to(source)
	var follow_up="镜影显形" if g.glint.active else g.MASKS[owner]+"「"+g.post_shot.rules[owner].name+"」"
	_enter("return",maxf(0.00001,p.distance_to(end)/rules.return_speed),message+" · "+follow_up)
	g.fx("ring",p,g.MINT,0.23,38)
	g.fx("note",p,g.GOLD,0.7,0,Vector2.ZERO,0,0,message)
	g.burst(p,g.MINT,6)
	g.play_fx("parry")
	g.impact_time=maxf(g.impact_time,0.04)
	# Older hunts fire immediately. New hunts spend that same shot on
	# a later weapon contact. Both retain the returning arrow impact.
	if g.glint.active: g.glint.arm(g)
	else: g.post_shot.fire(g,p,owner,foe)

func _move_arrow(g,dt):
	var old=p
	var goal=pivot if phase=="fly" and not reflected else end
	var speed=rules.return_speed if phase=="return" else rules.speed
	p=goal if left<=0.000001 else p.move_toward(goal,speed*dt)
	if phase=="return":
		if left>0.000001: return
		_enter("rest",rules.rest,"")
		g.fx("pulse",p,g.MINT,0.24,44)
		if foe!=null and foe.hp>0:
			g.play_fx("crack")
			g.damage(foe,rules.backlash,false,owner)
		return
	if not claimed:
		if g.intercept_decoy(g.live_decoy(),old,p):
			_enter("rest",rules.rest,"假身截箭 · 冲刺引爆或留给下张牌")
			return
		var foot=p if old==p else Geometry2D.get_closest_point_to_segment(g.hero,old,p)
		var shield=g.wind_evo
		if shield.kind==1 and foot.distance_squared_to(g.hero)<=shield.radius*shield.radius:
			owner=shield.owner
			shield.consume(g,1)
			_return(g,"风盾返箭")
			return
		if g.dash<=0 and g.invul<=0 and foot.distance_squared_to(g.hero)<=width*width:
			hit=true
			g.hurt(rules.source,-dir)
			_enter("rest",rules.rest,"")
			return
	if left>0.000001: return
	if reflected:
		_enter("rest",rules.rest,"")
		return
	reflected=true
	if claimed:
		_return(g,"水镜反击")
	else:
		dir=p.direction_to(end)
		_enter("fly",p.distance_to(end)/rules.speed,"折镜箭 · 侧移或弹反")
		g.fx("ring",pivot,g.GOLD,0.21,32)
		g.play_fx("pluck")

func tick(g,dt):
	if not active: return
	guide=Geometry2D.get_closest_point_to_segment(g.hero,a,b)
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=-1
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index][0]:
		due=index
		index+=1
	if due>=0 and (phase=="idle" or phase=="rest"):
		_retire()
		if g.enemies.size()<g.MOB_LIMIT: _spawn(g,rules.events[due])
		return
	if phase=="idle" or _interrupt(g): return
	if phase=="track" and not claimed: _aim(g)
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if phase=="fly" or phase=="return":
		_move_arrow(g,dt)
	elif left<=0.000001:
		match phase:
			"track":
				_lock(g)
				g.fx("ring",source,g.GOLD,0.2,34)
				g.play_fx("raise")
			"lock":
				_enter("fly",p.distance_to(pivot)/rules.speed,hint if claimed else "箭到镜前 · 冲刺穿镜反击")
				g.play_fx("arrow")
			"rest": _retire()
