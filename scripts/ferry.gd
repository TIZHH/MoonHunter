extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/ferry.json"))
var active=false
var phase="idle"
var p=Vector2.ZERO
var dir=Vector2.LEFT
var end=Vector2.ZERO
var target=Vector2.ZERO
var radius:float=rules.radius
var width=28.0
var lured=false
var pulled=false
var redirected=false
var friendly=false
var owner=-1
var captures=0
var dashing=false
var hint=""
var progress=0.0
var left=0.0
var duration=0.0
var index=0
var caster=null
var previous_hero=Vector2.ZERO
var hit_player=false
var seen=[]

func begin(enabled:bool):
	_clear_lamp()
	active=enabled
	index=0
	captures=0
	dashing=false
	previous_hero=Vector2.ZERO

func _release_caster():
	if caster==null: return
	caster.erase("lamplighter")
	caster.r=caster.base_radius
	caster.erase("base_radius")
	caster=null

func _clear_lamp():
	_release_caster()
	phase="idle"
	p=Vector2.ZERO
	dir=Vector2.LEFT
	end=Vector2.ZERO
	target=Vector2.ZERO
	lured=false
	pulled=false
	redirected=false
	friendly=false
	owner=-1
	hint=""
	progress=0.0
	left=0.0
	duration=0.0
	hit_player=false
	seen.clear()

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _spawn(g,which):
	var side=1 if g.hero.x<=g.CENTER.x else -1
	var rise=rules.vertical_offsets[which]
	if g.hero.y+rise<g.FIELD.position.y or g.hero.y+rise>g.FIELD.end.y: rise=-rise
	var site=g.bound(g.hero+Vector2(side*rules.caster_distance,rise))
	var rng=g.encounter_rng.state
	caster=g.spawn(0,site)
	g.encounter_rng.state=rng
	caster.lamplighter=true
	caster.base_radius=caster.r
	caster.r=int(rules.caster_radius)
	caster.maxhp=rules.caster_hp
	caster.hp=caster.maxhp
	# The light is already afloat. Killing or freezing its bearer cannot erase it.
	p=g.hero+g.hero.direction_to(site)*rules.lamp_distance
	width=radius+g.PLAYER_RADIUS
	_enter("track",rules.track)
	_aim(g)
	g.fx("ember",site,g.GOLD,0.2,0,p)
	g.fx("ring",p,g.GOLD,0.26,width)
	g.play_fx("warning")
	if g.lamp.active: g.lamp.spawn(g)

func enemy(_g,e,_dt):
	# Status effects and displacement are handled by combat before this call.
	if e.p!=p: e.dir=e.p.direction_to(p)

func _endpoint(g):
	var reach=INF
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-p[axis])/dir[axis])
	end=g.bound(p+dir*reach)

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	if pulled and not lured and index==g.lamp.rules.index and g.lamp.anchored(g.lamp.foe):
		target=g.lamp.point
	if not target.is_equal_approx(p): dir=p.direction_to(target)
	_endpoint(g)
	var card=g.next_card() if g.card_cd<=0 else -1
	if lured:
		hint="假身引灯 · 让怪群站进灯路"
	elif pulled:
		hint="聚风移灯 · 变红后可冲刺撞回"
	elif card==g.WIND:
		hint="漂灯追踪 · 按 E 用聚风移灯"
	elif card==g.BAIT:
		hint="漂灯追踪 · 按 E 用假身引灯"
	else:
		hint="漂灯追踪 · 把灯路引向怪群"

func pull(g,center,origin,reach) -> bool:
	if not active or phase!="track": return false
	_check_caster(g)
	if phase!="track" or p.distance_to(origin)>=reach: return false
	var old=p
	p=g.bound(center)
	pulled=true
	_aim(g)
	g.fx("bolt",old,g.MINT,0.19,1,p)
	g.fx("ring",p,g.MINT,0.22,width)
	return true

func _check_caster(g):
	if caster==null or (caster.hp>0 and caster.ice<=0): return
	# Keep the last visible sight line and the original launch deadline.
	_enter("lock",left+rules.lock)
	hint="击倒掌灯人 · 灯路提前锁定" if caster.hp<=0 else "冰封掌灯人 · 灯路提前锁定"
	g.fx("ring",p,g.MINT,0.2,width)
	g.play_fx("pluck")

func tick(g,dt):
	if not active: return
	var from=previous_hero
	previous_hero=g.hero
	# Skip old arrivals on a time jump. The hare's full warning and chase are
	# reserved even if the previous shot was moved to the far edge of the field.
	var due=-1
	while index<rules.times.size() and g.elapsed+0.000001>=rules.times[index]:
		due=index
		index+=1
	if g.elapsed>=g.hare.config.warning and g.elapsed<g.hare.config.end:
		if phase!="idle": _clear_lamp()
		return
	if due>=0 and g.elapsed-rules.times[due]<rules.track:
		_clear_lamp()
		if g.enemies.size()<g.MOB_LIMIT: _spawn(g,due)
		return
	if phase=="idle": return
	if phase=="track":
		_check_caster(g)
		if phase=="track": _aim(g)
	left=maxf(0,left-dt)
	progress=clampf(1.0-left/duration,0,1)
	if phase=="fly":
		_fly(g,dt,from)
	elif phase=="lock" and dashing and from!=g.hero and Geometry2D.get_closest_point_to_segment(p,from,g.hero).distance_squared_to(p)<=width*width:
		# A planted lantern can be aimed. Moving lanterns keep their original course.
		dir=g.dash_dir
		_endpoint(g)
		redirected=true
		_launch(g)
		_capture(g)
	elif left<=0.000001:
		if phase=="track":
			_enter("lock",rules.lock)
			hint="灯路锁定 · 侧移避让，或冲刺撞灯改向"
			g.play_fx("raise")
		else:
			_launch(g)

func _launch(g):
	_release_caster()
	_enter("fly",maxf(0.00001,p.distance_to(end)/rules.speed))
	owner=g.current()
	hint="冲刺穿灯 · 夺灯反击"
	g.play_fx("arrow")

func _fly(g,dt,from):
	var old=p
	p=p.move_toward(end,rules.speed*dt)
	if not friendly and not hit_player:
		# Relative motion catches a head-on dash even when both centers cross
		# between frames. Only the actual dash, not its immunity tail, captures.
		var a=old-from
		var b=p-g.hero
		var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
		if foot.length_squared()<=width*width:
			if dashing:
				_capture(g)
			elif g.invul<=0:
				hit_player=true
				hint="漂灯掠过 · 仍可穿透怪群"
				g.hurt(rules.source,-dir)
	_sweep(g,old)
	if left<=0.000001 or p==end:
		g.burst(p,g.MINT if friendly else g.GOLD,4)
		_clear_lamp()

func _capture(g):
	friendly=true
	captures+=1
	owner=g.current()
	hint=g.MASKS[owner]+("撞灯改向" if redirected else "夺灯")+" · "+g.post_shot.rules[owner].name
	g.fx("ring",p,g.HUES[owner],0.25,58)
	g.burst(p,g.MINT,9)
	g.impact_time=maxf(g.impact_time,0.045)
	g.play_fx("parry")
	# One mask shot at takeover. Further lamp contacts are indirect damage
	# only, with no borrowed strike, mark charge or recursive lamp trigger.
	g.post_shot.fire(g,p,owner)

func _sweep(g,old):
	if seen.size()>=rules.limit: return
	var color=g.HUES[owner] if friendly else g.GOLD
	for e in g.enemies:
		if e.hp<=0 or e.has("hare") or e in seen: continue
		var foot=p if old==p else Geometry2D.get_closest_point_to_segment(e.p,old,p)
		if e.p.distance_squared_to(foot)>(e.r+radius)*(e.r+radius): continue
		seen.append(e)
		g.fx("cut",e.p,color,0.18,19,Vector2.ZERO,dir.angle())
		g.burst(e.p,color,5)
		if not e.has("lamp_moth") or not g.lamp.shatter(g,e,owner):
			g.damage(e,rules.damage,false,owner)
		if seen.size()>=rules.limit: return
