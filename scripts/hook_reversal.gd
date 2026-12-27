extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/hook_reversal.json"))
const SPECIAL=["breed","crab","standard","salvo","slam","hare","moth","knot","warded",
	"panther","wisp","lamplighter","lamp_moth","chime","crystal","reed_archer","thief",
	"oracle","burrow","lancer","valve","wirer","coil","pendulum"]

var active=false
var foe=null
var p=Vector2.ZERO
var notice=""
var notice_left=0.0
var counters=0
var owner=-1
var pulled=0
var _picked=[]

func begin(enabled:bool):
	active=enabled
	foe=null
	p=Vector2.ZERO
	notice=""
	notice_left=0.0
	counters=0
	owner=-1
	pulled=0
	_picked.clear()

func valid() -> bool:
	return active and foe!=null and foe.hp>0 and foe.windup>0 and not foe.lured and foe.ice<=0

func arm(g,e,target:Vector2):
	if not active or e.get("breed","")!="hook": return
	foe=null
	if e.hp<=0 or e.windup<=0 or e.lured or e.ice>0: return
	if e.launch.distance_squared_to(target)<rules.min_distance*rules.min_distance: return
	foe=e
	p=e.launch.lerp(target,rules.ratio)
	g.fx("ring",p,g.GOLD,0.22,rules.radius)

func tick(_g,dt):
	if not valid(): foe=null
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""

func in_tide(g) -> bool:
	return active and g.stage.id==g.stage.BRIDGE and g.stage._inside(g,p)

func crosses(a:Vector2,b:Vector2,width:float) -> bool:
	if not valid(): return false
	var closest=a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
	var reach=rules.radius+maxf(0.0,width)
	return closest.distance_squared_to(p)<=reach*reach

func cut(g,a:Vector2,b:Vector2,width:float,mask:int,reason:String) -> bool:
	if not crosses(a,b,width): return false
	return _reverse(g,mask,reason)

func slash(g,origin,dir,reach,arc,mask) -> bool:
	if not valid() or mask!=g.FOX: return false
	var offset=p-origin
	if offset.length()>reach+rules.radius: return false
	# A knot grazing the side of a narrow thrust is a hit only if the
	# actual finite edge segment touches its disk, including at the tip.
	if arc<TAU and offset.length()>rules.radius:
		if dir==Vector2.ZERO: return false
		var angle=dir.angle_to(offset)
		if absf(angle)>arc*0.5:
			var edge=dir.normalized().rotated(signf(angle)*arc*0.5)
			if not crosses(origin,origin+edge*reach,0.0): return false
	return _reverse(g,mask,"狐刃")

func _ordinary(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS: return false
	for key in SPECIAL:
		if e.has(key): return false
	return true

func _collect(g,start):
	_picked.clear()
	# Keep only the closest bodies to the knot, breaking ties in spawn order.
	for e in g.enemies:
		if not _ordinary(g,e) or e.ice>0 or g.fixed_caster(e): continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,start,p)
		var width=rules.width+e.r
		if e.p.distance_squared_to(foot)>width*width: continue
		var distance=e.p.distance_squared_to(p)
		var slot=_picked.size()
		while slot>0 and distance<_picked[slot-1].p.distance_squared_to(p): slot-=1
		if slot>=rules.limit: continue
		if _picked.size()>=rules.limit: _picked.pop_back()
		_picked.insert(slot,e)

func _tow(g,e,dest,until):
	var old=e.p
	e.p=g.bound(dest)
	e.push=Vector2.ZERO
	e.bound_until=maxf(e.get("bound_until",0.0),until)
	e.towed_until=e.bound_until
	e.weak=maxf(e.weak,rules.weak)
	g.fx("sever",old,g.GOLD,0.23,9,e.p)
	g.burst(e.p,g.MINT,5)

func _reverse(g,mask,reason) -> bool:
	if mask<0 or mask>=g.HUES.size(): return false
	# Consume before touching other enemies: a sweep through both ends of a
	# tether, or a second blade in this frame, cannot pay out twice.
	var hook=foe
	foe=null
	var start=hook.launch
	g.foes.interrupt(g,hook,g.GOLD)
	owner=mask
	counters+=1
	_collect(g,start)
	pulled=_picked.size()
	var until=g.elapsed+rules.hold
	if g.stage.id==g.stage.BRIDGE and g.stage.warning:
		var remaining=(1.0-g.stage.progress)*g.stage.rules[g.stage.BRIDGE].warning
		until=maxf(until,g.elapsed+remaining+rules.tide_buffer)
	_tow(g,hook,p,until)
	# Keep all bodies on the same y coordinate. Only the actual tide applies
	# ice, subject to its ordinary lane boundaries, immunity and freeze cap.
	for i in _picked.size():
		var e=_picked[i]
		if e.charge>0 or e.windup>0: g.interrupt_attack(e,g.MINT)
		var side=-1 if i%2==0 else 1
		_tow(g,e,p+Vector2.RIGHT*side*rules.spacing,until)
	var partner=g.pair[1] if g.pair[0]==owner else g.pair[0]
	g.tow.start(g,hook,_picked,p,until,partner)
	_picked.clear()
	notice=reason+"反拉 × "+str(pulled+1)+(" · 拖入潮道" if in_tide(g) else " · 定身易伤")
	notice_left=rules.notice_duration
	g.fx("ring",p,g.HUES[owner],0.25,rules.radius*2)
	g.fx("cut",p,g.GOLD,0.19,rules.radius,Vector2.ZERO,(p-start).angle())
	g.impact_time=maxf(g.impact_time,0.04)
	g.play_fx("parry")
	return true
