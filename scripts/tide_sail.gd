extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/tide_sail.json"))
var active=false
var phase="idle"
var foe=null
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var source=Vector2.ZERO
var gate=Vector2.ZERO
var dir=Vector2.LEFT
var lane_y=0.0
var shots=0
var owner=-1
var counters=0
var hits=0
var notice=""
var notice_left=0.0
var flash=0.0
var _targets=[]

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _retire():
	# Leaving after the last shot grants no XP or kill effects. Keep the
	# last layout and owner for the short flash after the archer is gone.
	if foe!=null:
		foe.erase("tide_archer")
		if foe.hp>0: foe.hp=0
	foe=null
	_enter("idle",0.0)

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	gate=Vector2.ZERO
	dir=Vector2.LEFT
	lane_y=0.0
	shots=0
	owner=-1
	counters=0
	hits=0
	notice=""
	notice_left=0.0
	flash=0.0
	_targets.clear()

func _report(text):
	notice=text
	notice_left=rules.notice

func _aim(g):
	lane_y=g.hero.y
	# Keep the displayed bow on the same row as its volley even if the
	# player dashes along the quay while the sights are still moving.
	source.y=clampf(lane_y,g.FIELD.position.y+foe.r,g.FIELD.end.y-foe.r)
	foe.p=source
	var offset=rules.offset if index%2==1 else -rules.offset
	if lane_y+offset<g.FIELD.position.y+rules.cover or lane_y+offset>g.FIELD.end.y-rules.cover:
		offset=-offset
	gate=Vector2(source.x+dir.x*rules.distance,lane_y+offset)

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	source=Vector2(g.FIELD.end.x-rules.inset if right else g.FIELD.position.x+rules.inset,g.hero.y)
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	foe.dir=dir
	foe.tide_archer=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	shots=0
	owner=-1
	hits=0
	flash=0.0
	notice=""
	notice_left=0.0
	_aim(g)
	_enter("track",rules.track)
	g.fx("ring",source,g.GOLD,0.24,foe.r+18)
	g.play_fx("raise")

func defeat(_g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	_retire()
	_report("弩手倒下 · 齐射中止")

func covered(p:Vector2) -> bool:
	return foe!=null and (p-gate).dot(dir)>=0 and absf(p.y-gate.y)<=rules.cover

func danger(p:Vector2) -> bool:
	return foe!=null and (p-source).dot(dir)>=0 and absf(p.y-lane_y)<=rules.width and not covered(p)

func brace(g,mask:int) -> bool:
	if phase!="lock" and phase!="salvo": return false
	if owner>=0 or mask<0 or mask>=rules.masks.size() or not covered(g.hero) or foe.hp<=0: return false
	owner=mask
	g.fx("ring",gate,g.HUES[owner],0.26,rules.cover)
	g.burst(gate,g.HUES[owner],8)
	g.play_fx("ready")
	return true

func _used(e) -> bool:
	for other in _targets:
		if is_same(other,e): return true
	return false

func _collect(g,r):
	_targets.clear()
	_targets.append(foe)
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
				var foot=Geometry2D.get_closest_point_to_segment(e.p,gate,source)
				if e.p.distance_to(foot)>r.width+e.r: continue
				distance=e.p.distance_squared_to(gate)
			if distance>=best: continue
			pick=e
			best=distance
		if pick==null: break
		_targets.append(pick)

func _counter(g):
	counters+=1
	var r=rules.masks[owner]
	var hue=g.HUES[owner]
	_collect(g,r)
	g.fx("bolt",gate,hue,0.26,1,source)
	if owner==g.FOX: g.fx("sever",gate,hue,0.22,r.width,source)
	elif owner==g.WOLF: g.fx("fireline",gate,hue,0.26,r.width,source)
	elif owner==g.CROW: g.fx("beam",gate,hue,0.22,r.width,source)
	g.play_fx(r.cue)
	# Commit the target list first. A lethal return can detach the archer
	# via defeat(), but cannot cancel its already released return shot.
	var previous=source
	for victim in _targets:
		if victim.hp<=0: continue
		hits+=1
		match owner:
			g.CROW: g.chill(victim,int(r.layers),owner,false)
			g.FOX: g.fx("cut",victim.p,hue,0.20,24)
			g.WOLF: g.ignite(victim,0,owner,false)
			g.STAG:
				if previous!=victim.p: g.fx("bolt",previous,hue,0.22,1,victim.p)
				previous=victim.p
		g.burst(victim.p,hue,4)
		g.damage(victim,r.damage,false,owner)
	_targets.clear()
	_report(g.MASKS[owner]+"反击 · 命中 "+str(hits)+" 敌")

func _fire(g):
	shots+=1
	hits=0
	flash=rules.flash
	g.play_fx("pluck")
	g.burst(source,g.GOLD,6)
	if g.dash<=0 and g.invul<=0 and danger(g.hero):
		g.hurt(rules.source,-dir)
	if owner>=0: _counter(g)
	if foe==null: return
	if shots>=rules.salvos:
		_retire()
		if owner<0: _report("齐射结束")
	else: _enter("salvo",rules.interval)

func _lock(g,extra):
	_enter("lock",rules.lock+extra)
	g.fx("ring",gate,g.MINT,0.28,rules.cover)
	g.play_fx("warning")

func tick(g,dt):
	if not active: return
	flash=maxf(0.0,flash-dt)
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if foe==null:
		if due: _spawn(g)
		return
	foe.p=source
	foe.push=Vector2.ZERO
	if phase=="track":
		# Freeze holds the last visible lane and opens the brace window
		# early, without moving the first salvo closer to the player.
		if foe.ice>0:
			_lock(g,left)
		else: _aim(g)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return
	if phase=="track": _lock(g,0.0)
	else: _fire(g)
