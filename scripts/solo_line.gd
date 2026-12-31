extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_line.json"))

# Each row starts with the marked targets. Try shifting the WHOLE formation
# before accepting a crowded site. A lone offset can make a link impossible.
func _anchor(g,r,flip):
	var room=g.FIELD.grow(-rules.inset)
	var lo=room.position.y
	var hi=room.end.y
	for slot in r.row.units:
		lo=maxf(lo,room.position.y-slot[2]*flip)
		hi=minf(hi,room.end.y-slot[2]*flip)
	var best=INF
	var result=g.hero
	for shift in rules.shifts:
		var base=Vector2(g.hero.x,clampf(g.hero.y+shift,lo,hi))
		var blocked=0
		for slot in r.row.units:
			var p=base+Vector2(slot[1]*r.side,slot[2]*flip)
			if not g.night.director._layout._free(g,p,0): blocked+=1
		if blocked<best:
			best=blocked
			result=base
		if best==0: break
	return result

func begin(g,r):
	var flip=1 if g.hero.y<g.CENTER.y else -1
	var base=_anchor(g,r,flip)
	r.state={"opened":0,"linked":false}
	for slot in r.row.units:
		var e=r.spawn(g,slot[0],base+Vector2(slot[1]*r.side,slot[2]*flip),slot[3])
		if e==null: break
		match slot[0]:
			"archer":
				e.cd=rules.archer_delay+e.raid_index*rules.volley_gap
				if r.row.kind=="link": e.cd=rules.archer_delay
				e.bow_rest=g.elapsed+rules.cover.brace
			"beetle":
				e.brace_until=g.elapsed+(rules.fuse.brace if r.row.kind=="fuse" else rules.cover.brace)
			"armor": e.hp=e.maxhp*rules.link.remaining
	r.goal=mini(int(r.row.marks),r.units.size())
	if r.row.kind=="link": _link(g,r)

func valid(row,state,units) -> bool:
	if state.size()!=2 or not state.get("opened") is int or not state.get("linked") is bool: return false
	if units.size()>row.units.size() or units.is_empty(): return false
	if state.opened<0 or state.opened>=(1<<mini(int(row.marks),units.size())): return false
	if state.linked and (row.kind!="link" or units.size()<2): return false
	for i in units.size():
		if units[i].size()!=1 or units[i].get("raid_index")!=i: return false
	return true

# The beam uses the normal lantern cast. Both a player crossing and an
# intercepted enemy arrow actually cancel the heal, using its normal reward.
func _link(g,r):
	var guard=r.units[0] if not r.units.is_empty() else null
	if guard==null or guard.hp<=0: return
	if r.units.size()<2:
		r.hint="击杀重甲"
		return
	var lamp=r.units[1]
	var c=g.night.creatures
	var cut=c.heal_cut
	var left=rules.link.channel-r.age
	if r.state.opened!=0:
		r.hint="护盾已破  集火重甲"
		return
	if lamp.hp<=0 or (r.state.linked and cut.cut_at>=r.row.at and not lamp.has("patient")):
		r.state.opened=1
		guard.weak=maxf(guard.weak,rules.link.opening)
		guard.bound_until=g.elapsed+rules.cover.stagger
		g.fx("ring",guard.p,g.MINT,0.3,guard.r+16)
		g.play_fx("crack")
		return
	if left<=0:
		r.hint="追击重甲  留意治疗"
		return
	if lamp.has("patient") or (r.state.linked and lamp.has("heal_duration")): return
	# A restored formation gets the unspent part of its cast. Don't take
	# over a beam already being shown by a surviving ambient lantern.
	if cut.lamp!=null or lamp.p.distance_to(guard.p)>c.by_id.lantern.reach:
		lamp.cd=maxf(lamp.cd,left)
		return
	for other in g.enemies:
		if other.get("species","")=="lantern" and not is_same(lamp,other):
			other.cd=maxf(other.cd,left)
	r.state.linked=true
	guard.bound_until=g.elapsed+left
	lamp.arrow_lamp=true
	lamp.patient=guard
	lamp.lock=guard.p
	lamp.windup=left
	lamp.heal_duration=left
	cut.begin(g,lamp,c.by_id.lantern)

func _shield(g,r,target):
	var closest=null
	var best=rules.cover.reach**2
	for guard in r.units:
		if guard.hp<=0 or guard.get("species","")!="beetle" or guard.get("shell_until",0)>g.elapsed: continue
		var gap=guard.p.distance_squared_to(target.p)
		if gap<best:
			best=gap
			closest=guard
	return closest

# Ignite only when a shield is in the actual blast radius. The existing
# telegraph, four-target limit, ownership and hostile timeout still apply.
func _arm(g,r,e):
	if r.age<rules.fuse.arm_after or e.hp<=0 or e.windup>0 or e.cd>0: return
	var c=g.night.creatures
	if c.fuse!=null or not c._can_warn(g,e,c.by_id.bomb): return
	var shield=_shield(g,r,e)
	if shield==null or e.p.distance_to(shield.p)>rules.fuse.approach: return
	c.fuse=e
	e.windup=c.by_id.bomb.windup
	e.push=Vector2.ZERO
	e.lock=g.hero
	g.play_fx("raise")

func tick(g,r,_dt):
	# A checkpoint restores positions, but not a planted beetle's pose.
	# Never plant a shield again after the blast has already counted.
	for e in r.units:
		if e.get("species","")=="beetle" and not e.has("brace_until") and not e.has("shell_until"):
			if r.row.kind!="fuse" or not (r.state.opened&(1<<e.raid_index)):
				e.brace_until=r.row.at+(rules.fuse.brace if r.row.kind=="fuse" else rules.cover.brace)
	if r.row.kind=="link":
		_link(g,r)
		return
	for e in r.units:
		if e.get("species","")=="bomb": _arm(g,r,e)
	for i in r.goal:
		var e=r.units[i]
		if e.hp<=0 or r.state.opened&(1<<i): continue
		if r.row.kind=="fuse":
			if e.get("shell_until",0)>g.elapsed: r.state.opened|=1<<i
		elif _shield(g,r,e)==null:
			r.state.opened|=1<<i
			g.interrupt_attack(e,g.MINT)
			e.bound_until=g.elapsed+rules.cover.stagger
			e.weak=maxf(e.weak,rules.link.opening)
			g.fx("ring",e.p,g.MINT,0.28,e.r+16)
	if r.row.kind=="fuse":
		if not r.units.any(func(e):return e.get("species","")=="bomb" and e.hp>0):
			r.hint="绕到背后 击杀盾甲虫"
	elif progress(g,r)>=r.goal:
		# Taking out the protected archers instead opens the front line.
		for guard in r.units:
			if g.night.creatures._armored(g,guard): g.night.creatures._break_shell(g,guard)
	elif r.state.opened!=0: r.hint="追击标记目标"

func progress(_g,r) -> int:
	var count=0
	for i in r.goal:
		if r.units[i].hp<=0 or (r.row.kind=="fuse" and r.state.opened&(1<<i)): count+=1
	return count

func _protected(g,r,e):
	if r.state.opened&(1<<e.raid_index): return null
	if r.row.kind=="cover": return _shield(g,r,e)
	if r.row.kind=="link" and r.units.size()>1 and r.age<rules.link.channel:
		var lamp=r.units[1]
		if lamp.hp>0 and is_same(lamp.get("patient"),e): return lamp
	return null

func _front(e,guard,from):
	return e.p.direction_to(from).dot(e.p.direction_to(guard.p))>=rules.cover.front

func absorb(g,r,e,amount,direct,origin):
	if e.get("raid_index",r.goal)>=r.goal: return amount
	var guard=_protected(g,r,e)
	if guard==null: return amount
	if r.row.kind=="link": return amount*rules.link.factor
	if direct and _front(e,guard,g.hero if origin==null else origin):
		if e.hurt<=0: g.fx("ring",e.p,g.GOLD,0.15,e.r+6)
		return amount*rules.cover.factor
	return amount

func draw(g,r):
	for i in r.goal:
		var e=r.units[i]
		if e.hp<=0 or (r.row.kind=="fuse" and r.state.opened&(1<<i)): continue
		var guard=_protected(g,r,e)
		var tint=g.GOLD if guard!=null else (g.MINT if e.weak>0 else Color("8feaff"))
		if guard!=null and r.row.kind=="cover":
			if not _front(e,guard,g.hero): tint=g.MINT
			var axis=guard.p.direction_to(e.p)
			var a=guard.p+axis*(guard.r+8)
			var b=e.p-axis*(e.r+8)
			if axis.dot(b-a)>8:
				g.draw_line(a,b,g.INK,4)
				g.draw_dashed_line(a,b,tint,2,5)
		var p=e.p.round()+Vector2(0,e.r+21 if e.p.y<135 else -e.r-24)
		if not g.subtle: p.y+=roundf(2*sin(6*r.age))
		for side in [-1,1]:
			var edge=p+Vector2(side*10,0)
			g.draw_rect(Rect2(edge-Vector2(3,5),Vector2(6,10)),g.INK)
			g.draw_rect(Rect2(edge-Vector2(1,3),Vector2(2,6)),tint)
		g.diamond(p,9,g.INK)
		g.diamond(p,6,tint)
		g.diamond(p,3,g.INK)
