extends RefCounted

# The orange line follows the hunter. Once red, riders commit to the
# exact segment on screen, including any allies the hunter put in the way.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_pursuit.json"))

func begin(g,r):
	var room=g.FIELD.grow(-rules.inset)
	var vertical=1 if g.hero.y<=g.CENTER.y else -1
	var riders=0
	var archers=0
	r.goal=0
	for slot in rules.patterns[r.row.kind]:
		var offset=Vector2(slot[1]*r.side,slot[2]*vertical)
		# A flank against a wall folds to the open side. Keep the second
		# rider on a separate line instead of putting it on the first.
		if g.hero.x+offset.x<room.position.x or g.hero.x+offset.x>room.end.x:
			offset.x*=-1
			offset.y*=-1
		var p=(g.hero+offset).clamp(room.position,room.end)
		var e=r.spawn(g,slot[0],p,slot[3])
		if e==null: break
		e.raid_kind=slot[0]
		if e.raid_kind!="runner": r.goal+=1
		match e.raid_kind:
			"charger":
				e.raid_manual=true
				e.raid_order=riders
				e.raid_phase="wait"
				e.raid_head=e.p
				e.raid_end=e.p
				e.raid_caught=false
				e.raid_swept=0
				e.raid_hits=0
				riders+=1
			"armor": e.bound_until=g.elapsed+rules.armor_hold
			"runner":
				# In the first formation the troops hold their line until
				# the rider commits. Otherwise they follow a good dodge.
				e.bound_until=g.elapsed+(rules.sweep_hold if r.row.kind=="sweep" else rules.hold)
			"archer":
				# A surviving bow fires only after the first charge.
				e.bound_until=g.elapsed+rules.bow_wait+rules.bow_step*archers
				e.cd=0.0
				archers+=1

func progress(_g,r) -> int:
	var count=0
	for e in r.units:
		if e.raid_kind!="runner" and e.hp<=0: count+=1
	return count

func absorb(_g,_r,_e,amount,_direct,_origin):
	return amount

func tick(_g,r,_dt):
	var exposed=false
	var waiting=false
	for e in r.units:
		if e.hp<=0 or e.raid_kind=="runner": continue
		if e.weak>0: exposed=true
		if e.raid_kind!="charger": continue
		match e.raid_phase:
			"wait": waiting=true
			"track":
				r.hint=r.row.tip if e.raid_order==0 else "第二次冲锋  等红线"
				return
			"lock","rush":
				r.hint="横移躲开红线"
				return
	if waiting: r.hint=r.row.tip
	elif exposed: r.hint="破甲  趁机反击"
	else: r.hint="集火标记的敌人"

func _aim(g,e):
	var axis=e.raid_head.direction_to(g.hero)
	if axis==Vector2.ZERO: axis=e.raid_head.direction_to(g.CENTER)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	e.dir=axis
	e.raid_end=g.bound(e.raid_head+axis*g.charge_length(e.raid_head,axis,rules.reach))

func _touches(a,b,p,radius):
	var foot=Geometry2D.get_closest_point_to_segment(p,a,b) if a!=b else a
	return foot.distance_squared_to(p)<=radius*radius

func _expose(g,e,time):
	e.bound_until=g.elapsed+time
	e.contact_after=e.bound_until
	e.cd=time
	e.weak=maxf(e.weak,time)
	e.push=Vector2.ZERO
	g.fx("ring",e.p,g.MINT,rules.flash,e.r+18)

func _allies(g,e,from):
	for other in g.enemies:
		if other.hp<=0: continue
		var role=other.get("raid_kind","")
		if role=="armor" or role=="archer":
			# Record the slot before damage. A wide body can overlap the
			# same charge for several frames, including across a save.
			var bit=1<<int(other.raid_index)
			if (e.raid_hits & bit)!=0 or not _touches(from,e.p,other.p,e.r+other.r): continue
			e.raid_hits|=bit
			var factor=rules.armor_hit if role=="armor" else rules.bow_hit
			g.damage(other,other.maxhp*factor,false)
			if other.hp>0: _expose(g,other,rules.break_rest)
			g.fx("armor_crash",other.p,g.GOLD,rules.flash,0,Vector2.ZERO,e.dir.angle())
			g.play_fx("crack")
			if not g.subtle: g.impact_time=maxf(g.impact_time,rules.stop)
		elif e.raid_swept<rules.sweep_cap and g.night.hammer.ordinary_runner(other):
			if not _touches(from,e.p,other.p,e.r+other.r): continue
			e.raid_swept+=1
			g.damage(other,other.maxhp,false)

func _rush(g,e,dt):
	var from=e.raid_head
	e.p=from.move_toward(e.raid_end,rules.speed*dt)
	e.raid_head=e.p
	if not e.raid_caught and _touches(from,e.p,g.hero,e.r+g.PLAYER_RADIUS):
		e.raid_caught=true
		g.hurt("冲锋",-e.dir)
	_allies(g,e,from)
	if e.p!=e.raid_end: return
	e.raid_phase="done"
	e.raid_manual=false
	var rest=rules.sweep_rest if e.raid_swept>0 else rules.rest
	if e.raid_hits!=0:
		rest=rules.break_rest
		g.damage(e,e.maxhp*rules.recoil,false)
	if e.hp>0: _expose(g,e,rest)

func move(g,r,e,dt):
	e.hurt=maxf(0,e.hurt-dt)
	e.weak=maxf(0,e.weak-dt)
	e.push=Vector2.ZERO
	e.p=e.raid_head
	var age=r.age-e.raid_order*rules.spacing
	if age<0: return
	if e.raid_phase=="wait": e.raid_phase="track"
	if e.raid_phase=="track":
		_aim(g,e)
		if age>=rules.track:
			e.raid_phase="lock"
			g.play_fx("warning")
		return
	if e.raid_phase=="lock":
		if age<rules.track+rules.lock: return
		e.raid_phase="rush"
		g.play_fx("dash")
	_rush(g,e,dt)

func _lane(g,r,e):
	var a=e.raid_head
	var b=e.raid_end
	if a.is_equal_approx(b): return
	var axis=a.direction_to(b)
	var width=e.r+g.PLAYER_RADIUS
	if e.raid_phase=="track":
		g.draw_dashed_line(a,b,g.INK,6,12)
		g.draw_dashed_line(a,b,g.GOLD,3,12)
		g.night.forms.chevron(g,b,axis,9,g.GOLD)
	else:
		var edge=axis.orthogonal()*width
		g.draw_line(a,b,Color(g.RED,0.20),width*2)
		for signum in [-1,1]:
			var delta=edge*signum
			g.draw_line(a+delta,b+delta,g.INK,5)
			g.draw_line(a+delta,b+delta,g.RED,3)
			var angle=(axis*signum).angle()
			g.draw_arc(b if signum==1 else a,width,angle-PI/2,angle+PI/2,16,g.RED,3)
		var age=r.age-e.raid_order*rules.spacing-rules.track
		var marker=a.lerp(b,clampf(age/rules.lock,0.08,1))
		g.night.forms.chevron(g,marker,axis,10,g.WHITE)
	# The mint crosshair means a marked ally is on the current line.
	for other in r.units:
		if other.hp<=0 or other.raid_kind not in ["armor","archer"]: continue
		if not _touches(a,b,other.p,e.r+other.r): continue
		for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
			g.night.forms.chevron(g,other.p-direction*(other.r+4),direction,6,g.MINT)

func draw(g,r):
	for e in r.units:
		if e.hp<=0 or e.raid_kind=="runner": continue
		if e.raid_kind=="charger" and e.raid_phase in ["track","lock","rush"]: _lane(g,r,e)
		var tint=g.MINT if e.weak>0 else g.GOLD
		var p=e.p.round()-Vector2(0,e.r+24)
		g.diamond(p,9,g.INK)
		g.diamond(p,6,tint)
		g.diamond(p,3,g.INK)
		for side in [-1,1]:
			g.draw_rect(Rect2(p+Vector2(10*side-2,-2),Vector2(4,4)),tint)

func valid(row,state,units) -> bool:
	var pattern=rules.patterns[row.kind]
	if not state.is_empty() or units.size()>pattern.size(): return false
	var order=0
	for i in units.size():
		var e=units[i]
		if e.get("raid_kind")!=pattern[i][0] or e.get("raid_index")!=i: return false
		if e.raid_kind!="charger":
			if e.get("raid_manual",false): return false
			continue
		if e.get("raid_order")!=order or e.get("raid_phase") not in ["wait","track","lock","rush","done"]: return false
		if not e.get("raid_manual") is bool or e.raid_manual!=(e.raid_phase!="done"): return false
		if not e.get("raid_caught") is bool: return false
		if not e.get("raid_swept") is int or e.raid_swept<0 or e.raid_swept>rules.sweep_cap: return false
		if not e.get("raid_hits") is int or e.raid_hits<0 or e.raid_hits>=(1<<units.size()): return false
		if not e.get("raid_head") is Vector2 or not e.get("raid_end") is Vector2: return false
		if e.raid_head.distance_to(e.raid_end)>rules.reach+0.01: return false
		order+=1
	return true
