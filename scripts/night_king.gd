extends RefCounted

# Practice repeats the attack. The night borrows the pounce for one pass.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_king.json"))
var active=false
var foe=null
var phase="idle"
var duration=0.0
var left=0.0
var slam=Vector2.ZERO
var _from=Vector2.ZERO
var _side=1
var _deadline=INF
var rewarded=false
var notice=""
var notice_until=-INF

func reset():
	active=false
	foe=null
	phase="idle"
	duration=0.0
	left=0.0
	slam=Vector2.ZERO
	_deadline=INF
	rewarded=false
	notice=""
	notice_until=-INF

func begin(g):
	reset()
	g.hp=int(rules.hearts)
	g.glade.begin(true,rules)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	_spawn(g,1,rules.hp)

func _spawn(g,side,health):
	active=true
	var state=g.encounter_rng.state
	foe=g.spawn(3,g.CENTER+Vector2.RIGHT*(side*rules.arrival))
	g.encounter_rng.state=state
	foe.king=true
	foe.hp=health
	foe.maxhp=health
	foe.r=rules.body
	foe.dir=Vector2.LEFT*side
	_approach(side)

func enter_hunt(g):
	var field=g.glade
	if active or not g.night.active or not field.active or g.enemies.size()>=g.MOB_LIMIT: return false
	if field.foe!=null and field.foe.hp>0:
		if field.anchored(field.foe): return false
		var old=field.foe
		old.retired_panther=true
		old.erase("panther")
		if field.phase in ["stun","rest"]:
			old.bound_until=maxf(old.get("bound_until",0),g.elapsed+field.left)
	field.release_pounce()
	field.attack_rules=rules
	reset()
	_deadline=g.elapsed+rules.hunt.limit
	_spawn(g,1 if g.hero.x<=g.CENTER.x else -1,rules.hunt.hp)
	foe.night_elite=true
	return true

func defer_choices():
	return active

func hold_warnings():
	return active and (phase in ["approach","hammer","track","lock","rush"] or
		(phase=="stun" and duration-left<rules.hunt.opening))

func prefer(g,p,mask,nearest):
	if foe.hp<=0 or nearest==null or p.distance_to(nearest.p)<=nearest.r+g.night.clash.rules.protect:
		return nearest
	var reach=g.night.paths.profile(g,mask,g.weapon(mask)).get("reach",g.ARC_REACH)
	if mask!=g.STAG: reach+=foe.r-2
	return foe if p.distance_to(foe.p)<reach else nearest

func _leave(g,killed):
	g.glade.release_pounce()
	active=false
	foe.hp=0
	_enter("won" if killed else "gone",0.0)
	notice="击败月角王 · 拾取金星" if killed else "月角王退去 · 继续坚持"
	notice_until=g.elapsed+rules.hunt.notice

func resolve_hunt(g):
	if foe.hp<=0: _leave(g,true)

func finished():
	return phase=="won" or phase=="lost"

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=duration

func _approach(side):
	_side=side
	_from=foe.p
	_enter("approach",rules.approach)

func absorb(g,amount):
	# The glade changes state *before* applying its one impact. Even on the
	# transition frame the trap is already through the king's armor.
	if g.glade.phase in ["stun","rest"] or phase=="retreat": return amount
	return amount*rules.armor

func _hammer(g):
	slam=g.hero
	foe.dir=foe.p.direction_to(slam)
	_enter("hammer",rules.hammer)
	g.play_fx("raise")

func _strike(g):
	g.fx("king_slam",slam,g.FLAME,rules.impact,rules.radius)
	g.play_fx("thud")
	if g.hero.distance_squared_to(slam)<=rules.radius**2: g.hurt("月角王 · 重锤",slam-g.hero)
	if g.hp<=0: return
	g.glade.start_pounce(g,foe)
	_sync(g.glade)

func _sync(field):
	phase=field.phase
	duration=field.duration
	left=field.left

func tick(g,dt):
	if finished() or foe.hp<=0 or g.hp<=0: return
	g.grass.tick(g,dt)
	if g.grass_wire.active: g.grass_wire.tick(g,dt)
	if g.elapsed>=_deadline:
		_leave(g,false)
		return
	match phase:
		"retreat":
			left=maxf(0.0,left-dt)
			var edge=g.FIELD.end.x if _side>0 else g.FIELD.position.x
			foe.p.x=lerpf(_from.x,edge,1.0-left/duration)
			if left<=0: _leave(g,false)
		"approach":
			# Frost slows the reposition, never the committed warnings.
			left=maxf(0.0,left-dt*(maxf(0.5,foe.slow_factor) if foe.frost>0 else 1.0))
			var perch=g.CENTER+Vector2.RIGHT*(_side*rules.perch)
			var t=1.0-left/duration
			foe.p=_from.lerp(perch,smoothstep(0.0,1.0,t))
			foe.dir=foe.p.direction_to(g.hero)
			if left<=0: _hammer(g)
		"hammer":
			left=maxf(0.0,left-dt)
			if left<=0: _strike(g)
		_:
			var field=g.glade
			field.advance(g,dt)
			if field.phase=="chase":
				if g.night.active:
					field.release_pounce()
					_from=foe.p
					_side=1 if _from.x>=g.CENTER.x else -1
					foe.dir=Vector2.RIGHT*_side
					_enter("retreat",rules.hunt.retreat)
				else:
					field.foe=null
					_approach(-_side)
				return
			if phase!="stun" and field.phase=="stun":
				# Objective credit also applies on a lethal impact. Only the
				# ordinary elite drop participates in the kill pity counters.
				if g.night.active and not rewarded:
					rewarded=true
					g.night.add_gold(g)
					g.night.recap.record(g,"wire" if field.wire_trip else "grass")
					g.fx("king_star",foe.p,g.GOLD,0.55,0,g.hero)
				# Only the mask on the field when the trap springs gets its E.
				g.card_cd=0.0
				g.fx("ring",g.hero,g.MINT,0.24,38)
				g.play_fx("ready")
			_sync(field)

func resolve(g):
	if finished() or (foe.hp>0 and g.hp>0): return
	g.glade.foe=null
	g.walking=Vector2.ZERO
	g.queued_card=false
	_enter("won" if g.hp>0 else "lost",0.0)
	g.play_fx("ready" if phase=="won" else "boom")
