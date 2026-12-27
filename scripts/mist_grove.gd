extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/mist_grove.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var caps=[]
var target=Vector2.ZERO
var lured=false
var hint=""
var _order=0
var _stag=-1

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func begin(enabled:bool):
	active=enabled
	index=0
	caps.clear()
	target=Vector2.ZERO
	lured=false
	_order=0
	_enter("idle",0.0,"")

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	for node in caps:
		if node.state=="wild" and node.p!=target: node.dir=node.p.direction_to(target)

func _spawn(g):
	caps.clear()
	_order=0
	_stag=g.STAG
	var side=1 if g.hero.x<=g.CENTER.x else -1
	var pattern=rules.formations[index-1]
	var room=g.FIELD.grow(-rules.radius)
	# A split wave that would leave the arena folds into two separate
	# banks. Preserve all within-cluster distances, including at corners.
	for offset in pattern:
		var x=g.hero.x+side*offset[0]
		if x<room.position.x or x>room.end.x:
			pattern=rules.side_split
			break
	var spread=0.0
	for offset in pattern: spread=maxf(spread,absf(offset[1]))
	var y=clampf(g.hero.y,room.position.y+spread,room.end.y-spread)
	for offset in pattern:
		var at=Vector2(g.hero.x+side*offset[0],y+offset[1])
		var bridge_cap=index==rules.bridge.event and float(caps.size()) in rules.bridge.caps
		caps.append({"p":at,"state":"wild","left":0.0,"duration":0.0,
			"owner":-1,"partner":-1,"dir":Vector2.LEFT*side,"from":at,"shot":false,
			"order":0,"bridge":bridge_cap})
		g.fx("ring",at,g.GOLD,0.26,rules.radius+7)
	var state=g.encounter_rng.state
	for offset in rules.escorts:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=caps.back().p+Vector2(side*offset[0],offset[1])
		at=at.clamp(room.position,room.end)
		g.spawn(0,at)
		g.fx("ring",at,g.GOLD,0.19,20)
	g.encounter_rng.state=state
	_enter("grow",rules.grow,"手瞄喷孢菇 · 相邻的菇会连爆")
	_aim(g)
	g.play_fx("raise")

func _light(node,owner,partner,source,delay):
	_order+=1
	node.order=_order
	node.state="lit"
	node.owner=owner
	node.partner=partner
	node.from=source
	node.duration=delay
	node.left=delay

func _next():
	var first=null
	for node in caps:
		if node.state!="lit": continue
		if first==null or node.left<first.left or (node.left==first.left and node.order<first.order):
			first=node
	return first

func _phase_after_lighting():
	var latest=0.0
	for node in caps:
		if node.state=="wild": return
		if node.state=="lit": latest=maxf(latest,node.left)
	if latest<=0 and _next()==null:
		_enter("flash",rules.flash,"")
	elif phase!="chain":
		_enter("chain",latest,"孢菇连爆")

func prime(g,node,owner:int,partner:int) -> bool:
	if phase not in ["grow","lock"] or node==null or node.state!="wild": return false
	if owner<0 or partner<0 or owner>=g.MASKS.size() or partner>=g.MASKS.size(): return false
	for cap in caps:
		if not is_same(node,cap): continue
		_light(node,owner,partner,g.hero,rules.fuse)
		g.fx("ring",node.p,g.HUES[partner],rules.fuse,rules.radius+8)
		g.play_fx("pluck")
		_phase_after_lighting()
		return true
	return false

func bridge(a,b,partner:int) -> bool:
	if partner!=_stag or not a.bridge or not b.bridge or is_same(a,b): return false
	return a.p.distance_squared_to(b.p)<=rules.bridge.range**2

func _linked(a,b):
	return a.p.distance_squared_to(b.p)<=rules.link*rules.link or bridge(a,b,a.partner)

func _spread(g,a,b):
	if b.state!="wild": return
	_light(b,a.owner,a.partner,a.p,a.left+rules.hop)
	if bridge(a,b,a.partner):
		g.fx("bolt",a.p,g.HUES[a.partner],0.26,1,b.p)
		g.play_fx("zap")

func _burst(g,node):
	node.state="spent"
	node.left=0.0
	for other in caps:
		if other.state=="wild" and _linked(node,other):
			_spread(g,node,other)
	g.bloom.burst(g,node)
	_phase_after_lighting()

func _deadline(g):
	# At the downbeat reserve every remaining reachable neighbour in
	# arrival order. A last-frame hit protects its whole chain, without
	# delaying the hostile shots on a disconnected bank.
	for i in caps.size():
		var first=null
		var child=null
		for src in caps:
			if src.state!="lit": continue
			for dst in caps:
				if dst.state!="wild" or not _linked(src,dst): continue
				if first==null or src.left<first.left or (src.left==first.left and src.order<first.order):
					first=src
					child=dst
		if first==null: break
		_spread(g,first,child)
	var fired=false
	for node in caps:
		if node.state!="wild": continue
		node.state="spent"
		node.shot=true
		g.projectile(node.p,node.dir*rules.speed)
		g.shots.back().mist_spore=true
		g.fx("ring",node.p,g.RED,0.2,rules.radius)
		fired=true
	if fired: g.play_fx("arrow")
	_phase_after_lighting()

func tick(g,dt):
	if not active: return
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_spawn(g)
		return
	if phase=="grow": _aim(g)
	# Advance to the next fuse or phase boundary. New fuses only spend
	# the leftover time, independent of the cap's order in the array.
	while phase!="idle":
		var first=_next()
		var step=minf(dt,left)
		if first!=null: step=minf(step,first.left)
		for node in caps:
			if node.state=="lit": node.left=maxf(0.0,node.left-step)
		left=maxf(0.0,left-step)
		progress=1.0-left/duration if duration>0 else 1.0
		dt-=step
		if first!=null and first.left<0.000001:
			_burst(g,first)
			continue
		if left>=0.000001: return
		match phase:
			"grow":
				_enter("lock",rules.lock,"红线锁定 · 挑菇或横移避开")
				g.play_fx("warning")
			"lock": _deadline(g)
			"chain": _enter("flash",rules.flash,"")
			"flash":
				caps.clear()
				lured=false
				_enter("idle",0.0,"")
