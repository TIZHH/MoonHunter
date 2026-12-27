extends RefCounted

const Quarry=preload("res://scripts/quarry.gd")
static var rules=_load_rules()

static func _load_rules():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_quarry.json"))
	for key in ["radius","offset","throw_radius","return_speed","min_return_time","shatter_time","notice"]:
		data[key]=Quarry.rules[key]
	return data

var active=false
var phase="idle"
var owner=-1
var source=Vector2.ZERO
var p=Vector2.ZERO
var end=Vector2.ZERO
var dir=Vector2.LEFT
var radius:float=rules.radius
var launch=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var salvo_hit=false
var hit_player=false
var blocked=0
var counters=0
var charged=false
var notice=""
var notice_left=0.0
var impact_left=0.0
var flash=0.0
var rays:Array[Vector2]=[]
var safe_start=Vector2.ZERO
var safe_end=Vector2.ZERO
var _old=Vector2.ZERO
var _hero=Vector2.ZERO

func _enter(state,seconds):
	phase=state
	active=state!="idle"
	left=seconds
	duration=seconds
	progress=0.0

func clear():
	_enter("idle",0.0)
	owner=-1
	source=Vector2.ZERO
	p=Vector2.ZERO
	end=Vector2.ZERO
	dir=Vector2.LEFT
	launch=Vector2.ZERO
	lured=false
	salvo_hit=false
	hit_player=false
	blocked=0
	counters=0
	charged=false
	notice=""
	notice_left=0.0
	impact_left=0.0
	flash=0.0
	rays.clear()
	safe_start=Vector2.ZERO
	safe_end=Vector2.ZERO
	_old=Vector2.ZERO
	_hero=Vector2.ZERO

func _report(text):
	notice=text
	notice_left=rules.notice

func fade(dt):
	impact_left=maxf(0.0,impact_left-dt)
	flash=maxf(0.0,flash-dt)
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""

func _wall(field:Rect2,d:Vector2) -> float:
	var length=INF
	for axis in 2:
		if absf(d[axis])<0.000001: continue
		var edge=field.end[axis] if d[axis]>0 else field.position[axis]
		length=minf(length,(edge-source[axis])/d[axis])
	return maxf(0.0,length)

func _place(field:Rect2,target:Vector2,d:Vector2) -> bool:
	# Inset the whole path to fit both the stone and the full shelter width.
	var start=source+d*rules.offset
	if not field.has_point(start): return false
	var wall=_wall(field,d)
	var far=wall-rules.safe_gap-rules.safe_min
	if far<rules.min_distance: return false
	var along=(target-source).dot(d)
	var travel=clampf(along+rules.overshoot,rules.min_distance,far)
	# Never turn a wall-clipped shot into an automatic perfect guard.
	if along>=travel+rules.safe_gap and absf((target-source).cross(d))<=rules.safe_width: return false
	dir=d
	p=start
	end=source+d*travel
	safe_start=end+d*rules.safe_gap
	safe_end=source+d*minf(wall,travel+rules.safe_gap+rules.safe_max)
	return true

func _aim(g,target):
	var bait=g.live_decoy()
	lured=bait!=null
	if lured: target=bait.p
	var aim=source.direction_to(target)
	if aim==Vector2.ZERO: aim=source.direction_to(g.CENTER)
	if aim==Vector2.ZERO: aim=Vector2.RIGHT
	var inset=g.FIELD.grow(-maxf(radius,rules.safe_width))
	if not _place(inset,target,aim):
		# Against a wall choose the nearest heading with room behind the stop.
		for i in range(1,25):
			var angle=i*PI/24
			if _place(inset,target,aim.rotated(angle)) or _place(inset,target,aim.rotated(-angle)): break
	rays.clear()
	for angle in rules.angles:
		var ray=dir.rotated(angle)
		var distance=_wall(g.FIELD,ray)
		var along=(end-source).dot(ray)
		var offset=(end-source).cross(ray)
		if along>0 and absf(offset)<=radius:
			distance=minf(distance,along-sqrt(maxf(0.0,radius*radius-offset*offset)))
		rays.append(source+ray*distance)

func begin(g,target) -> float:
	clear()
	if g.boss==null or g.boss.hp<=0: return 0.0
	source=g.boss.p
	_hero=g.hero
	_enter("track",rules.track)
	_aim(g,target)
	_old=p
	g.play_fx("raise")
	return rules.track+rules.lock+p.distance_to(end)/rules.speed+rules.cover

func covered(point:Vector2) -> bool:
	if not active or phase=="return": return false
	var axis=safe_end-safe_start
	var along=(point-safe_start).dot(dir)
	return along>=-0.0001 and along<=axis.length()+0.0001 and absf((point-safe_start).cross(dir))<=rules.safe_width+0.0001

func danger(point:Vector2) -> bool:
	if not active or phase=="return" or covered(point): return false
	for tip in rays:
		var foot=source if tip==source else Geometry2D.get_closest_point_to_segment(point,source,tip)
		if foot.distance_squared_to(point)<=rules.width**2: return true
	return false

func can_cast(g,card,point:Vector2) -> bool:
	if not active or phase=="return": return false
	if card==g.WIND: return point.distance_squared_to(p)<=g.WIND_REACH**2
	if card==g.THROW: return point.distance_squared_to(p)<=rules.throw_radius**2
	return false

func cast(g,card,point:Vector2,mask:int) -> bool:
	if not can_cast(g,card,point): return false
	_reverse(g,mask,false)
	return true

func _reverse(g,mask,strong):
	owner=mask if mask>=0 else g.current()
	charged=strong
	counters+=1
	lured=false
	launch=p
	end=source
	dir=p.direction_to(end)
	_enter("return",maxf(rules.min_return_time,p.distance_to(end)/rules.return_speed))
	_report(g.MASKS[owner]+(" · 石后强反" if charged else " · 反推打断齐射"))
	g.fx("ring",p,g.HUES[owner],0.26,radius+18)
	g.burst(p,g.HUES[owner],8)
	g.play_fx("parry")

func _impact(g):
	_enter("idle",0.0)
	impact_left=rules.shatter_time
	if not g.subtle: g.shaken=maxf(g.shaken,0.09)
	g.burst(source,g.GOLD,12)
	g.fx("ring",source,g.HUES[owner],0.27,radius*2)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	g.damage(g.boss,rules.charged_damage if charged else rules.damage,false,owner)
	if not charged or g.boss.hp<=0:
		_report(g.MASKS[owner]+"反推 · 齐射中断")
		return
	# Resolve the reserve bolt before exposing the keeper. A killing blow
	# from either impact must not create another shot or a second reward.
	g.post_shot.fire(g,launch,owner,g.boss)
	var label=g.MASKS[owner]+g.post_shot.rules[owner].name
	if g.boss.hp<=0:
		_report(label+" · 击倒守钟者")
		return
	g.boss.weak=maxf(g.boss.weak,rules.weak)
	_report(label+" · 守钟者易伤")

func _fire(g):
	flash=rules.flash
	g.burst(source,g.GOLD,6)
	g.burst(p,g.MINT,5)
	g.play_fx("pluck")
	if covered(g.hero):
		_reverse(g,g.pair[1-g.hand],true)
		return
	salvo_hit=g.dash<=0 and g.invul<=0 and danger(g.hero)
	if salvo_hit: g.hurt(rules.salvo_source,-dir)
	_enter("idle",0.0)
	_report("被齐射击中 · 下次避开红线，进石后青带" if salvo_hit else "躲过齐射 · 下次站进青带可反击")

func _crosses(start:Vector2,finish:Vector2,width:float) -> bool:
	var a=start-_old
	var b=finish-p
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	return foot.length_squared()<=width*width

func block(g,shot,old:Vector2) -> bool:
	if not active or shot.mask!=-1 or shot.t<=0: return false
	if shot.size()!=Quarry.BASIC_SHOT.size() or not shot.has_all(Quarry.BASIC_SHOT): return false
	if not _crosses(old,shot.p,radius): return false
	blocked+=1
	g.fx("ring",p,g.MINT,0.16,radius+3)
	g.play_fx("pluck")
	return true

func tick(g,dt) -> bool:
	if not active: return true
	if g.boss==null or g.boss.hp<=0 or g.hp<=0:
		clear()
		return true
	var previous=_hero
	_hero=g.hero
	_old=p
	if phase=="track": _aim(g,g.hero)
	while active and dt>0.0:
		var step=minf(left,dt)
		fade(step)
		dt-=step
		left-=step
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		if phase=="roll" or phase=="return":
			p=launch.lerp(end,progress)
			if phase=="roll" and not hit_player and g.dash<=0 and g.invul<=0 and _crosses(previous,g.hero,radius+g.PLAYER_RADIUS):
				hit_player=true
				g.hurt(rules.source,-dir)
				if g.hp<=0:
					clear()
					return true
		if left>0: break
		match phase:
			"track":
				_enter("lock",rules.lock)
				g.play_fx("warning")
			"lock":
				launch=p
				_enter("roll",p.distance_to(end)/rules.speed)
				g.play_fx("boom")
			"roll":
				_enter("cover",rules.cover)
				g.fx("ring",p,g.MINT,0.22,radius)
				g.play_fx("ready")
			"cover": _fire(g)
			"return": _impact(g)
	return not active
