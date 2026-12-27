extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/lamp_moth.json"))
var active=false
var attempted=false
var foe=null
var phase="idle"
var p=Vector2.ZERO
var point=Vector2.ZERO
var guide=Vector2.ZERO
var dir=Vector2.RIGHT
var start=Vector2.ZERO
var aligned=false
var broken=false
var owner=-1
var lured=false
var left=0.0
var duration=0.0
var progress=0.0
var hint=""
var shots_fired=0
var launched=false
var stopped=false
var interruption=""

func begin(enabled:bool):
	if foe!=null: foe.hp=0
	foe=null
	active=enabled
	attempted=false
	p=Vector2.ZERO
	point=Vector2.ZERO
	guide=Vector2.ZERO
	dir=Vector2.RIGHT
	start=Vector2.ZERO
	aligned=false
	broken=false
	owner=-1
	lured=false
	shots_fired=0
	launched=false
	stopped=false
	interruption=""
	_enter("idle",0.0,"")

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _perch(g):
	var lamp=g.ferry.p
	var forward=lamp.direction_to(g.hero)
	var normal=Vector2(-forward.y,forward.x)
	if forward.y*normal.y>0: normal=-normal
	var behind=g.hero+forward*rules.behind
	var area=g.FIELD.grow(-rules.radius)
	for side in [1,-1]:
		var candidate=behind+normal*rules.side*side
		if area.has_point(candidate): return candidate
	# At an outer wall there is no room behind the hunter. Put the target
	# just before the hunter on an attainable ray aimed toward the interior.
	var step=rules.edge_shift if g.hero.y<g.CENTER.y else -rules.edge_shift
	return lamp.lerp(g.hero+Vector2(0,step),rules.edge_fraction)

func spawn(g):
	var ferry=g.ferry
	if not active or attempted or ferry.index!=rules.index: return
	attempted=true
	if g.enemies.size()>=g.MOB_LIMIT: return
	point=_perch(g)
	dir=point.direction_to(ferry.p)
	var area=g.FIELD.grow(-rules.radius)
	start=(point-dir*rules.approach_distance).clamp(area.position,area.end)
	p=start
	var state=g.encounter_rng.state
	foe=g.spawn(0,p)
	g.encounter_rng.state=state
	foe.lamp_moth=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=rules.speed
	foe.dir=dir
	_enter("approach",rules.approach,"")
	_read_line(g)
	g.fx("ring",point,g.GOLD,0.26,31)

func anchored(e) -> bool:
	return foe!=null and is_same(e,foe) and phase in ["approach","guard","aim"]

func absorb(e,amount) -> float:
	if is_same(e,foe) and phase in ["approach","guard"]: return amount*rules.shield
	return amount

func defeat(_g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	aligned=false
	lured=false
	_enter("idle",0.0,"")

func shatter(g,e,mask) -> bool:
	if not active or broken or not anchored(e) or e.hp<=0: return false
	broken=true
	aligned=false
	lured=false
	owner=mask if mask>=0 else g.current()
	e.push=Vector2.ZERO
	e.lured=false
	# Drop the shell before applying the one lamp hit. A lethal hit can
	# detach the moth synchronously, without cancelling the travelling lamp.
	_enter("stun",rules.stun,"灯破翅甲 · 趁易伤追击")
	g.fx("pulse",e.p,g.MINT,0.28,52)
	g.fx("note",e.p+Vector2.UP*31,g.MINT,0.68,0,Vector2.ZERO,0,0,"引灯破甲")
	g.burst(e.p,g.GOLD,10)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.05)
	g.damage(e,rules.shatter,false,owner)
	if e.hp>0: e.weak=maxf(e.weak,rules.stun)
	return true

func _read_line(g):
	var ferry=g.ferry
	aligned=false
	if ferry.index!=rules.index or ferry.phase=="idle":
		hint="吞灯蛾张翼 · 留意亮弹缺口"
		return
	var lamp=ferry.p
	var foot=lamp if lamp==ferry.end else Geometry2D.get_closest_point_to_segment(point,lamp,ferry.end)
	var width=foe.r+(ferry.burn_radius(foot) if ferry.branded else ferry.radius)
	aligned=ferry.seen.size()<ferry.rules.limit and foot.distance_squared_to(point)<=width*width
	if ferry.branded:
		# The wick has taken control. Walking can no longer steer this light.
		guide=g.hero
		hint="火灯已对准吞灯蛾 · 等待破甲" if aligned else "火灯已改向 · 留意亮弹缺口"
		return
	if ferry.wall_preview(g)!=null:
		guide=g.hero
		hint="退到墙后 · 漂灯撞墙会转向吞灯蛾"
		return
	var toward=point-lamp
	var distance=toward.length()
	guide=point
	if distance>rules.guide_min:
		var axis=toward/distance
		guide=lamp+axis*clampf((g.hero-lamp).dot(axis),rules.guide_min,distance)
	if ferry.can_brand(g):
		hint="按住左键射灯芯 · 点灯自动瞄准吞灯蛾"
		if ferry.phase=="track":
			if not ferry.lured and not aligned: hint+="，也可走向脚印"
		else: hint+="，或侧移避灯"
	elif ferry.phase=="track":
		if ferry.lured: hint="假身引灯 · 已对准蛾" if aligned else "假身引灯 · 灯路偏离吞灯蛾"
		elif ferry.pulled and aligned: hint="聚风已对准蛾 · 离开灯路"
		elif aligned: hint="灯路已对准蛾 · 变红后侧移"
		elif g.next_card()==g.WIND and g.card_cd<=0 and g.hero.distance_to(lamp)<g.WIND_REACH:
			hint="按 E 聚风移灯 · 自动瞄准吞灯蛾"
		else: hint="走向青色脚印 · 引灯击破蛾甲"
	elif aligned: hint="灯路已对准蛾 · 侧移避灯"
	else: hint="避开漂灯 · 留意亮弹缺口"

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	var target=bait.p if lured else g.hero
	if not p.is_equal_approx(target): dir=p.direction_to(target)
	foe.dir=dir
	aligned=false
	_enter("aim",rules.aim,"亮弹瞄准假身 · 避开两翼" if lured else "亮弹将至 · 站进正中缺口")
	g.fx("ring",p,g.GOLD,0.26,36)
	g.play_fx("warning")

func _fire(g):
	_enter("rest",rules.rest,"亮弹两翼散开 · 中间可穿行")
	foe.lured=false
	lured=false
	for angle in rules.angles:
		g.projectile(p,dir.rotated(angle)*rules.spark_speed)
		var shot=g.shots.back()
		shot.lamp_spark=true
		shot.lamp_origin=p
		shot.t=rules.spark_life
		shots_fired+=1
	g.fx("pulse",p,g.GOLD,0.20,36)
	g.play_fx("arrow")

func tick(g,dt):
	if not active or foe==null: return
	if foe.hp<=0:
		defeat(g,foe)
		return
	p=foe.p
	if phase=="chase": return
	var held=foe.ice>0 or foe.get("bound_until",0)>g.elapsed
	if phase=="approach" or phase=="guard":
		_read_line(g)
		if phase=="guard":
			if not launched:
				if g.ferry.index==rules.index and g.ferry.phase in ["track","lock"]: return
				launched=true
				return
	# Never queue a delayed fan over the fourth lantern. Once the light
	# has left, a freeze or snare cancels the single charge for this moth.
	if held and (phase=="aim" or (phase=="guard" and launched)):
		interruption="冰封打断亮弹" if foe.ice>0 else "牵丝打断亮弹"
	# Allow a correctly aimed lantern to finish its flight and break the
	# shell even if the hunter froze the target just after launch.
	if not interruption.is_empty() and (phase=="aim" or (phase=="guard" and left<=dt+0.000001)):
		stopped=true
		aligned=false
		lured=false
		foe.lured=false
		_enter("rest",rules.rest,interruption)
		g.fx("interrupt",p,g.MINT,0.34)
		g.play_fx("pluck")
		return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if phase=="approach":
		if held:
			# A snare pins the moth where it actually stopped. Update its marker.
			point=p
			_read_line(g)
			left=0.0
		else:
			p=start.lerp(point,progress)
			foe.p=p
	if left>0.000001: return
	match phase:
		"approach": _enter("guard",rules.delay,hint)
		"guard": _aim(g)
		"aim": _fire(g)
		"stun","rest": _enter("chase",0.0,"")

func enemy(g,e,_dt) -> bool:
	if not is_same(e,foe): return false
	if phase=="chase":
		var bait=g.live_decoy()
		var target=bait.p if bait!=null else g.hero
		if not e.p.is_equal_approx(target): dir=e.p.direction_to(target)
		e.dir=dir
		return false
	if anchored(e): e.push=Vector2.ZERO
	return true
