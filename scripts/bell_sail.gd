extends RefCounted

const Sail=preload("res://scripts/tide_sail.gd")
static var rules=_load_rules()

static func _load_rules():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_sail.json"))
	for key in ["width","distance","offset","cover","flash","notice","limit","masks"]:
		data[key]=Sail.rules[key]
	return data

var active=false
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var dir=Vector2.LEFT
var source=Vector2.ZERO
var lane_y=0.0
var first_gate=Vector2.ZERO
var second_gate=Vector2.ZERO
var gate=Vector2.ZERO
var pinned=false
var lured=false
var owner=-1
var counters=0
var shots=0
var hits=0
var flash=0.0
var notice=""
var notice_left=0.0
var _targets=[]

func _enter(state,seconds):
	phase=state
	active=state!="idle"
	duration=seconds
	left=seconds
	progress=0.0

func clear():
	_enter("idle",0.0)
	dir=Vector2.LEFT
	source=Vector2.ZERO
	lane_y=0.0
	first_gate=Vector2.ZERO
	second_gate=Vector2.ZERO
	gate=Vector2.ZERO
	pinned=false
	lured=false
	owner=-1
	counters=0
	shots=0
	hits=0
	flash=0.0
	notice=""
	notice_left=0.0
	_targets.clear()

func fade(dt):
	flash=maxf(0.0,flash-dt)
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0.0: notice=""

func _aim(g,target):
	var bait=g.live_decoy()
	lured=bait!=null
	var margin=rules.offset+rules.cover
	# Clamp the pair as one unit so that even a corner lure leaves both
	# shelters fully visible with a strip of open deck between them.
	lane_y=clampf(bait.p.y if lured else target.y,g.FIELD.position.y+margin,g.FIELD.end.y-margin)
	source.y=lane_y
	var x=source.x+dir.x*rules.distance
	first_gate=Vector2(x,lane_y+rules.offset)
	second_gate=Vector2(x,lane_y-rules.offset)
	gate=first_gate

func begin(g,target) -> float:
	clear()
	if g.boss==null or g.boss.hp<=0: return 0.0
	dir=Vector2.LEFT if g.hero.x<=g.CENTER.x else Vector2.RIGHT
	source.x=g.FIELD.end.x if dir.x<0 else g.FIELD.position.x
	_enter("track",rules.track)
	_aim(g,target)
	g.play_fx("raise")
	return rules.track+rules.lock+rules.interval*(rules.salvos-1)

func covered(p:Vector2) -> bool:
	return active and (p-gate).dot(dir)>=0 and absf(p.y-gate.y)<=rules.cover

func danger(p:Vector2) -> bool:
	return active and (p-source).dot(dir)>=0 and absf(p.y-lane_y)<=rules.width and not covered(p)

func brace(g,reserve:int) -> bool:
	if phase!="lock" and phase!="salvo": return false
	if owner>=0 or reserve<0 or reserve>=rules.masks.size(): return false
	if g.boss==null or g.boss.hp<=0 or not covered(g.hero): return false
	pinned=shots==0
	owner=reserve
	g.fx("ring",gate,g.HUES[owner],0.26,rules.cover)
	g.burst(gate,g.HUES[owner],8)
	g.play_fx("ready")
	return true

func _used(e) -> bool:
	for other in _targets:
		if is_same(other,e): return true
	return false

func _collect(g,r,dest):
	_targets.clear()
	_targets.append(g.boss)
	while _targets.size()<rules.limit:
		var best=INF
		var pick=null
		for e in g.enemies:
			if e.hp<=0 or _used(e): continue
			var distance=0.0
			if owner==g.STAG:
				distance=_targets.back().p.distance_squared_to(e.p)
				if distance>r.jump*r.jump: continue
			else:
				var foot=gate if gate==dest else Geometry2D.get_closest_point_to_segment(e.p,gate,dest)
				if e.p.distance_to(foot)>r.width+e.r: continue
				distance=e.p.distance_squared_to(gate)
			if distance>=best: continue
			pick=e
			best=distance
		if pick==null: break
		_targets.append(pick)

func _counter(g):
	# The virtual bow emits the hostile volley only. Every return path
	# starts at the actual shelter and ends at the keeper's current body.
	var dest=g.boss.p
	var r=rules.masks[owner]
	var hue=g.HUES[owner]
	counters+=1
	_collect(g,r,dest)
	if dest!=gate:
		g.fx("bolt",gate,hue,0.26,1,dest)
		if owner==g.CROW: g.fx("beam",gate,hue,0.22,r.width,dest)
		elif owner==g.FOX: g.fx("sever",gate,hue,0.22,r.width,dest)
		elif owner==g.WOLF: g.fx("fireline",gate,hue,0.26,r.width,dest)
	g.play_fx(r.cue)
	var previous=dest
	for victim in _targets:
		if victim.hp<=0: continue
		hits+=1
		match owner:
			g.CROW: g.chill(victim,int(r.layers),owner,false)
			g.FOX: g.fx("cut",victim.p,hue,0.2,24)
			g.WOLF: g.ignite(victim,0,owner,false)
			g.STAG:
				if previous!=victim.p: g.fx("bolt",previous,hue,0.22,1,victim.p)
				previous=victim.p
		g.burst(victim.p,hue,4)
		var scale=rules.multiplier if is_same(victim,g.boss) else 1.0
		g.damage(victim,r.damage*scale,false,owner)
	_targets.clear()
	if pinned and counters==rules.salvos and g.boss.hp>0:
		g.boss.weak=maxf(g.boss.weak,rules.weak)
		g.fx("ring",dest,g.GOLD,0.33,g.boss.r+28)
		g.play_fx("crack")

func _fire(g):
	shots+=1
	hits=0
	flash=rules.flash
	g.burst(source,g.GOLD,6)
	g.play_fx("pluck")
	# Resolve with the displayed gate before swapping the two safe lanes.
	if g.dash<=0 and g.invul<=0 and danger(g.hero): g.hurt(rules.source,-dir)
	if owner>=0: _counter(g)
	if shots>=rules.salvos or g.boss.hp<=0 or g.hp<=0:
		_enter("idle",0.0)
		if g.boss.hp>0 and g.hp>0:
			notice="潮帆回响结束"
			if counters==rules.salvos: notice="双响命中 · 守钟者易伤"
			elif counters>0: notice=g.MASKS[owner]+"反击 · 命中 "+str(hits)+" 敌"
			notice_left=rules.notice
		return
	if not pinned:
		gate=second_gate
		g.fx("ring",gate,g.MINT,0.25,rules.cover)
		g.play_fx("warning")
	_enter("salvo",rules.interval)

func tick(g,dt) -> bool:
	if not active: return true
	if g.boss==null or g.boss.hp<=0 or g.hp<=0:
		clear()
		return true
	if phase=="track": _aim(g,g.hero)
	while active and dt>0.0:
		var step=minf(left,dt)
		fade(step)
		dt-=step
		left-=step
		progress=1.0-left/duration
		if left>0.000001: break
		if phase=="track":
			_enter("lock",rules.lock)
			g.fx("ring",gate,g.MINT,0.28,rules.cover)
			g.play_fx("warning")
		else: _fire(g)
	return not active
