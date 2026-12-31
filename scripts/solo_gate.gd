extends RefCounted

# Each rank is a set of real pursuers. The two vacant files never collide,
# and a dead soldier opens another lane even before the rank breaks.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_gate.json"))
const LAST=10
const EDGE=Color("0a1126")
const CYAN=Color("69e4ff")
const ORANGE=Color("ff9057")

func begin(g,r):
	r.goal=r.row.rows.size()
	r.state={"lines":[],"passed":0}
	_launch(g,r,0)

func _offset(order,slot):
	return (slot if order.slant>=0 else LAST-slot)*absf(order.slant)

func _launch(g,r,index):
	var order=r.row.rows[index]
	var room=g.FIELD.grow(-rules.inset)
	var side=r.side*int(order.side)
	var depth=rules.depth+LAST*absf(order.slant)
	var edge=g.hero.x+side*depth
	# A hunter at the wall gets a second wave from the open side instead
	# of a rank clamped on top of them. Lock the gap before marching.
	if edge<room.position.x or edge>room.end.x: side=-side
	var center=clampi(roundi((g.hero.y-room.position.y)/rules.spacing),0,LAST)
	# Mirror the whole sequence together on alternate seeds. Keep the
	# offsets predictable within each attempt, including after a reload.
	var offset=int(order.gap)*(1 if (g.hunt_seed+int(r.row.at))%2==0 else -1)
	var gap=center+offset
	if gap<1 or gap>LAST-2: gap=center-offset
	var x=g.hero.x+side*rules.depth
	var first=r.units.size()
	var line={"first":first,"end":first,"x":x,"side":side,"gap":gap,
		"plates":int(order.plates),"next":0.0,"touched":false,"passed":false}
	r.state.lines.append(line)
	# The armoured centre is first, so the global cap trims only the wings.
	for distance in LAST*2+1:
		var slot=center+ceili(distance*0.5)*(1 if distance%2 else -1)
		if slot<0 or slot>LAST or slot in [gap,gap+1]: continue
		var at=Vector2(x+side*_offset(order,slot),room.position.y+slot*rules.spacing)
		var e=r.spawn(g,"runner",at,r.row.health)
		if e==null: break
		e.raid_line=index
		e.raid_slot=slot
		e.raid_manual=true
		e.raid_lag=0.0
		e.dir=Vector2(-side,0)
		line.end+=1
	if first==line.end:
		r.goal=maxi(1,r.goal-1)
	else:
		g.play_fx("raise")

func _front(r,line,order):
	return line.x-line.side*maxf(0,r.age-order.after-r.row.warn)*r.row.speed

func move(g,r,e,dt):
	var line=r.state.lines[e.raid_line]
	var order=r.row.rows[e.raid_line]
	e.hurt=maxf(0,e.hurt-dt)
	e.weak=maxf(0,e.weak-dt)
	# Project pushes onto the march axis so shotguns can delay a file,
	# without sliding an adjacent body into the marked escape route.
	if e.push.length_squared()>0.1:
		var shift=e.push*minf(1,dt*24)
		e.raid_lag=clampf(e.raid_lag+line.side*shift.x,0,rules.lag)
		e.push-=shift
	var x=_front(r,line,order)+line.side*(_offset(order,e.raid_slot)+e.raid_lag)
	e.p=g.bound(Vector2(x,g.FIELD.position.y+rules.inset+rules.spacing*e.raid_slot))
	if r.age<order.after+r.row.warn or g.elapsed<e.get("contact_after",0): return
	if e.p.distance_squared_to(g.hero)<(e.r+g.PLAYER_RADIUS)**2:
		line.touched=true
		g.hurt(rules.contact,e.p-g.hero)

func absorb(g,r,e,amount,direct,_origin):
	if not e.get("raid_manual",false) or not e.has("raid_line"): return amount
	var line=r.state.lines[e.raid_line]
	if line.plates<=0 or e.raid_index!=line.first: return amount
	# Same trigger as the early ward. One simultaneous burst strips one
	# plate, a single heavy hit strips two. Splash can still kill the core.
	var ward=g.swarm.rules.ward
	if direct and amount>0 and r.age>=line.next:
		line.next=r.age+ward.merge
		line.plates=maxi(0,line.plates-(2 if amount>=ward.heavy else 1))
		if line.plates==0:
			e.weak=maxf(e.weak,rules.weak)
			return amount
		g.play_fx("click")
	return amount*ward.factor

func _break_rank(g,r,line):
	line.passed=true
	r.state.passed+=1
	for i in range(line.first,line.end):
		var e=r.units[i]
		e.raid_manual=false
		if e.hp<=0: continue
		e.bound_until=maxf(e.get("bound_until",0),g.elapsed+rules.stun)
		e.weak=maxf(e.weak,rules.weak)
		e.push=g.hero.direction_to(e.p)*rules.scatter
		g.fx("ring",e.p,g.MINT,0.25,e.r+10)
	g.play_fx("crack")

func tick(g,r,_dt):
	var lines=r.state.lines
	if lines.size()<r.row.rows.size() and r.age>=r.row.rows[lines.size()].after:
		_launch(g,r,lines.size())
	var hint=""
	for index in lines.size():
		var line=lines[index]
		if line.passed or line.first==line.end: continue
		var order=r.row.rows[index]
		var kills=0
		var furthest=0.0
		for i in range(line.first,line.end):
			var e=r.units[i]
			if e.hp<=0: kills+=1
			else: furthest=maxf(furthest,_offset(order,e.raid_slot)+e.raid_lag)
		var need=mini(int(r.row.kills),line.end-line.first)
		var broken=order.plates>0 and (line.plates==0 or r.units[line.first].hp<=0)
		var beyond=line.side*(g.hero.x-_front(r,line,order))
		if broken or kills>=need or (not line.touched and beyond>=rules.cross+furthest):
			_break_rank(g,r,line)
			continue
		if hint!="": continue
		if line.plates>0:
			hint="连击蓝甲 %d/%d"%[int(order.plates)-line.plates,int(order.plates)]
		else: hint="击杀 %d/%d"%[kills,need]
		if not line.touched: hint+=" 或穿过缺口"
	if hint!="": r.hint=hint
	elif lines.size()<r.row.rows.size(): r.hint="下一排  %.1fs"%(r.row.rows[lines.size()].after-r.age)

func progress(_g,r) -> int:
	return r.state.passed

func _arrow(g,p,side,tint):
	for i in 4:
		var x=p.x-side*i*3
		for j in [-1,1]:
			var y=p.y+j*i*3
			g.draw_rect(Rect2(x-3,y-3,7,7),EDGE)
			g.draw_rect(Rect2(x-2,y-2,5,5),tint)

func _armor(g,p,left,total):
	var step=TAU/total
	for i in int(total):
		var a=i*step-PI*0.5
		var hue=CYAN if i<left else Color("405376")
		g.draw_arc(p,21,a-step*0.43,a+step*0.43,8,EDGE,8)
		g.draw_arc(p,21,a-step*0.40,a+step*0.40,8,hue,4)
		if i<left:
			var joint=p+Vector2.from_angle(a)*21
			g.diamond(joint,5,EDGE)
			g.diamond(joint,3,g.WHITE)

func draw(g,r):
	for index in r.state.lines.size():
		var line=r.state.lines[index]
		if line.passed or line.first==line.end: continue
		var order=r.row.rows[index]
		for i in range(line.first,line.end):
			var e=r.units[i]
			if e.hp<=0: continue
			var at=e.p.round()
			if i==line.first and line.plates>0:
				_armor(g,at,line.plates,order.plates)
			elif r.age<order.after+r.row.warn:
				_arrow(g,at-Vector2(line.side*30,0),-line.side,ORANGE)
			else:
				var mark=at-Vector2(line.side*20,0)
				g.diamond(mark,6,EDGE)
				g.diamond(mark,4,ORANGE)
		if line.touched: continue
		var center=line.gap+0.5
		var x=_front(r,line,order)+line.side*_offset(order,center)
		var p=Vector2(x,g.FIELD.position.y+rules.inset+center*rules.spacing).round()
		if p.x<g.FIELD.position.x or p.x>g.FIELD.end.x: continue
		# These green brackets mark only the clear width. No line segment
		# between the soldiers is itself a collision or a damage source.
		for side in [-1,1]:
			var end=p+Vector2(0,side*36)
			g.draw_rect(Rect2(end-Vector2(26,3),Vector2(52,7)),EDGE)
			g.draw_rect(Rect2(end-Vector2(24,1),Vector2(48,3)),g.MINT)
			g.diamond(end,5,g.MINT)
		if p.distance_squared_to(g.hero)>44**2:
			var offset=0 if g.subtle else roundi(4*sin(r.age*7))
			for dx in [-4,10]: _arrow(g,p+Vector2(line.side*(dx+offset),0),line.side,g.MINT)

func valid(row,state,units) -> bool:
	if not state.get("lines") is Array or not state.get("passed") is int: return false
	var lines=state.lines
	if lines.is_empty() or lines.size()>row.rows.size(): return false
	var cursor=0
	var passed=0
	for index in lines.size():
		var line=lines[index]
		if not line is Dictionary: return false
		for key in ["first","end","gap","plates"]:
			if not line.get(key) is int: return false
		for key in ["x","next"]:
			if not (line.get(key) is float or line.get(key) is int): return false
		if not line.get("passed") is bool or not line.get("touched") is bool: return false
		if line.get("side") not in [-1,1] or line.gap<1 or line.gap>LAST-2: return false
		if line.first!=cursor or line.end<cursor or line.end>units.size() or line.end-cursor>LAST-1: return false
		if line.plates<0 or line.plates>row.rows[index].plates: return false
		var slots=[]
		for i in range(cursor,line.end):
			var unit=units[i]
			if not unit.get("raid_line") is int or unit.raid_line!=index: return false
			if not unit.get("raid_manual") is bool or unit.raid_manual==line.passed: return false
			if not unit.get("raid_slot") is int or unit.raid_slot<0 or unit.raid_slot>LAST: return false
			if unit.raid_slot in [line.gap,line.gap+1] or unit.raid_slot in slots: return false
			slots.append(unit.raid_slot)
			if not unit.get("raid_lag") is float or unit.raid_lag<0 or unit.raid_lag>rules.lag: return false
		cursor=line.end
		passed+=int(line.passed)
	return cursor==units.size() and passed==state.passed
