extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bolt_thief.json"))
var active=false
var attempted=false
var recovered=false
var escaped=false
var echo=false
var foe=null
var start=Vector2.ZERO
var end=Vector2.ZERO
var owner=-1
var hint=""
var duration=0.0
var left=0.0
var delay=0.0
var catch_radius:float=rules.catch_radius
var throw_radius:float=rules.throw_radius
var returned=0
var pending=0
var repeat_left=0.0
var notice_left=0.0
var post_site=Vector2.ZERO
var previous_hero=Vector2.ZERO

func begin(enabled:bool):
	active=enabled
	attempted=false
	recovered=false
	escaped=false
	echo=false
	foe=null
	start=Vector2.ZERO
	end=Vector2.ZERO
	owner=-1
	hint=""
	duration=0.0
	left=0.0
	delay=0.0
	returned=0
	pending=0
	repeat_left=0.0
	notice_left=0.0
	post_site=Vector2.ZERO
	previous_hero=Vector2.ZERO

func _plan(g,post):
	post_site=post.p
	owner=post.owner
	var right=post_site.x<g.CENTER.x
	var dx=rules.offset[0] if right else -rules.offset[0]
	var dy=rules.offset[1] if post_site.y<g.CENTER.y else -rules.offset[1]
	start=g.bound(post_site+Vector2(dx,dy))
	var gate=g.FIELD.grow(-rules.gate_inset)
	end=Vector2(gate.end.x if right else gate.position.x,start.y)

func steal(g,post) -> bool:
	if not active or attempted or post.phase!="held" or post.fired!=1: return false
	if post.owner<0 or post.captured!=1: return false
	attempted=true
	hint=""
	if g.enemies.size()>=g.MOB_LIMIT or g.elapsed>=rules.latest_catch: return false
	_plan(g,post)
	# The extra spawn must not change the ordinary encounter sequence.
	var state=g.encounter_rng.state
	foe=g.spawn(0,start)
	g.encounter_rng.state=state
	foe.thief=true
	foe.r=int(rules.radius)
	foe.maxhp=rules.hp
	foe.hp=foe.maxhp
	foe.speed=rules.speed
	foe.dir=start.direction_to(end)
	previous_hero=g.hero
	# A late third tower still has time to return both bolts before wave end.
	duration=minf(rules.duration,rules.latest_catch-g.elapsed)
	left=duration
	delay=rules.delay
	hint="第二箭被盗 · 碰到或击倒弩贼，别让它进门"
	g.fx("ember",post_site,g.GOLD,0.2,0,start)
	g.fx("ring",start,g.GOLD,0.3,catch_radius)
	g.play_fx("warning")
	return true

func throw_point(g):
	var mark=g.cursor
	if not g.manual:
		var nearest=g.auto_target(g.hero,g.current())
		mark=nearest.p if nearest!=null else g.hero+g.aim*140
	return g.cast_point(g.current(),g.THROW,mark)

func can_throw(g) -> bool:
	return foe!=null and g.card_cd<=0 and g.next_card()==g.THROW and throw_point(g).distance_to(foe.p)<=throw_radius

func cast(g,card,point):
	if foe==null: return
	if card==g.ECHO and not echo:
		echo=true
		hint="回响待发 · 追回后连射两箭"
		g.fx("ring",foe.p,g.HUES[owner],0.25,catch_radius)
	elif card==g.THROW and point.distance_to(foe.p)<=throw_radius:
		g.fx("ring",point,g.MINT,0.24,throw_radius)
		_recover(g,"远投截获")

func snare(g,e):
	if is_same(foe,e) and foe!=null: _recover(g,"牵丝截获")

func defeat(g,e):
	if is_same(foe,e) and foe!=null and e.hp<=0: _recover(g,"击倒弩贼")

func _recover(g,reason):
	var pos=foe.p
	# Body blocks and card catches remove the thief without a second damage
	# callback. A genuine weapon kill continues through normal reward handling.
	if foe.hp>0: foe.hp=0
	foe=null
	recovered=true
	pending=2 if echo else 1
	left=0.0
	delay=0.0
	notice_left=rules.notice_time
	hint=reason+" · "+g.MASKS[owner]+("补射两箭" if echo else "补射一箭")
	g.fx("bolt",pos,g.GOLD,0.23,1,post_site)
	g.fx("ring",pos,g.MINT,0.28,44)
	g.burst(pos,g.GOLD,8)
	g.impact_time=maxf(g.impact_time,0.035)
	g.play_fx("parry")

func _escape(g):
	g.burst(foe.p,g.GOLD,6)
	foe.hp=0
	foe=null
	escaped=true
	echo=false
	left=0.0
	delay=0.0
	notice_left=rules.notice_time
	hint="盗弩贼逃走 · 损失第二箭"

func _touches(point,a,b):
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(point,a,b)
	return point.distance_squared_to(foot)<=catch_radius*catch_radius

func tick(g,dt):
	if not active: return
	if not attempted:
		var post=g.outpost
		if post.phase=="held" and post.captured==1 and post.fired==1:
			_plan(g,post)
			hint="弩贼盯上第二箭 · 抢先堵住退路"
		else: hint=""
		return
	# Drain outside damage/shot callbacks. The outpost's normal fired count and
	# its reusable targeting buffer are independent from these recovered bolts.
	if pending>0:
		repeat_left-=dt
		while pending>0 and repeat_left<=0:
			pending-=1
			repeat_left+=rules.repeat_gap
			returned+=1
			g.post_shot.fire(g,post_site,owner)
	if foe==null:
		notice_left-=dt
		if notice_left<=0: hint=""
		return
	if _touches(foe.p,previous_hero,g.hero):
		_recover(g,"拦路截获")
		return
	previous_hero=g.hero
	left-=dt
	if left<=0 or g.elapsed>=rules.latest_catch: _escape(g)

# Show the earlier of arrival and the hard timeout, including chill and freeze.
func time_to_escape():
	if foe==null: return 0.0
	var travel=foe.p.distance_to(end)/_speed(foe)
	return minf(left,delay+maxf(0,foe.ice)+travel)

func _speed(e):
	return e.speed*(0.72 if e.frost>0 else 1.0)

func enemy(g,e,dt):
	if not is_same(e,foe) or e.hp<=0: return
	var old=e.p
	var travel=maxf(0,dt-delay)
	delay=maxf(0,delay-dt)
	if travel>0 and e.ice<=0 and e.get("bound_until",0)<=g.elapsed:
		e.dir=e.p.direction_to(end)
		e.p=e.p.move_toward(end,_speed(e)*travel)
	if _touches(g.hero,old,e.p):
		_recover(g,"拦路截获")
	elif e.p.is_equal_approx(end):
		_escape(g)
