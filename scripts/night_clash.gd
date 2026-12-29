extends RefCounted

# The last formation borrows the two existing elites. No duplicated attack,
# extra enemy, or temporary entity is needed for the collision.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_clash.json"))
var charger=null
var guard=null
var phase="idle"
var left=0.0
var aligned=false
var caught=false
var miss_reason=""
var end=Vector2.ZERO
var _finish=Vector2.ZERO

func reset():
	charger=null
	guard=null
	phase="idle"
	left=0.0
	aligned=false
	caught=false
	miss_reason=""

func active():
	return phase=="track" or phase=="lock" or phase=="rush"

func hold_warnings():
	return active() or (phase=="break" and left>rules.stun-rules.opening)

func prefer(g,p,mask,nearest):
	# A successful lure should turn auto fire back toward the exposed pair.
	# Do not look past an immediate threat or aim a short blade out of reach.
	if not hold_warnings() or nearest==null or p.distance_to(nearest.p)<=nearest.r+rules.protect:
		return nearest
	var w=g.night.paths.profile(g,mask,g.weapon(mask))
	var reach=w.get("reach",g.ARC_REACH)
	var best=nearest
	var distance=INF
	for e in [charger,guard]:
		if e.hp<=0: continue
		var gap=p.distance_to(e.p)
		var limit=reach if mask==g.STAG else reach+e.r-2
		if gap<limit and gap<distance:
			best=e
			distance=gap
	return best

func sites(g,layout,room,side):
	# Keep a clear sidestep on at least one side. Near a wall, rotate the
	# whole line before falling back to the normal edge formation.
	var axis=Vector2.LEFT if side%2==0 else Vector2.RIGHT
	var depth=maxf(rules.depth,layout.rules.safe)
	for angle in rules.angles:
		var offset=axis.rotated(deg_to_rad(angle))*depth
		var a=g.hero+offset
		var b=g.hero-offset
		if not room.has_point(a) or not room.has_point(b): continue
		if not layout._free(g,a,1) or not layout._free(g,b,3): continue
		return [a,b]
	return []

func practice(g):
	var a=g.spawn(1,g.CENTER+Vector2.LEFT*rules.depth)
	var b=g.spawn(3,g.CENTER+Vector2.RIGHT*rules.depth)
	for e in [a,b]:
		e.night_elite=true
		e.r=roundi(e.r*g.night.director.rules.elite_size)
		e.hp=rules.practice_hp
		e.maxhp=e.hp
	b.slam=Vector2.ZERO
	b.practice_hammer=true
	begin(g,a,b)

func begin(g,a,b):
	reset()
	charger=a
	guard=b
	phase="track"
	left=rules.track
	a.clash_pair=true
	b.clash_pair=true
	b.erase("escort_due")
	b.erase("hammer_hint")
	_aim(g,g.hero)

func finish():
	return _finish

func _touches(g,a,b):
	var foot=Geometry2D.get_closest_point_to_segment(g.hero,a,b) if a!=b else b
	return foot.distance_squared_to(g.hero)<=(charger.r+g.PLAYER_RADIUS)**2

func in_path(g):
	return active() and _touches(g,charger.p,_finish)

func _aim(g,target):
	var p=charger.p
	var axis=p.direction_to(target)
	if axis==Vector2.ZERO: axis=p.direction_to(guard.p)
	charger.dir=axis
	end=p+axis*g.charge_length(p,axis,rules.distance)
	var hit=Geometry2D.segment_intersects_circle(p,end,guard.p,charger.r+guard.r)
	aligned=hit>=0
	_finish=p.lerp(end,hit) if aligned else end

func _release():
	charger.erase("clash_pair")
	guard.erase("clash_pair")
	charger.windup=0.0
	charger.charge=0.0
	charger.lured=false
	charger.pattern+=1
	charger.cd=rules.stun
	guard.cd=rules.recover

func cancel(reason="interrupt"):
	if not active(): return
	miss_reason="kill" if charger.hp<=0 or guard.hp<=0 else reason
	_release()
	phase="miss"
	aligned=false
	left=rules.miss

func _crash(g):
	_release()
	g.night.recap.record(g,"clash")
	guard.pattern=1
	phase="break"
	left=rules.stun
	for e in [charger,guard]:
		e.weak=maxf(e.weak,left)
		e.bound_until=maxf(e.get("bound_until",0),g.elapsed+left)
		e.cd=maxf(e.cd,left)
	var point=charger.p.move_toward(guard.p,charger.r)
	g.fx("armor_crash",point,g.GOLD,rules.life,0,Vector2.ZERO,charger.dir.angle())
	g.play_fx("crack")
	if not g.subtle: g.impact_time=maxf(g.impact_time,rules.stop)

func tick(g,dt,lure):
	left=maxf(0,left-dt)
	if not active(): return
	if charger.hp<=0 or guard.hp<=0 or charger.ice>0 or charger.get("bound_until",0)>g.elapsed:
		cancel()
		return
	if phase=="track":
		charger.lured=lure!=null
		_aim(g,lure if charger.lured else g.hero)
		if left<=0:
			phase="lock"
			left=rules.lock
			charger.windup=left
			g.play_fx("raise")
		return
	if phase=="lock":
		charger.windup=left
		if left<=0:
			phase="rush"
			charger.charge=charger.p.distance_to(_finish)
			left=charger.charge/g.CHARGE_SPEED
		return
	var previous=charger.p
	charger.p=previous.move_toward(_finish,g.CHARGE_SPEED*dt)
	charger.charge=charger.p.distance_to(_finish)
	if not caught and g.invul<=0 and _touches(g,previous,charger.p):
		caught=true
		g.hurt("冲锋",charger.p-g.hero)
	if charger.charge>0: return
	if aligned: _crash(g)
	else: cancel("aim")
