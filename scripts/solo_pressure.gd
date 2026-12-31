extends RefCounted

# Only ordinary pursuers are added. The authored clock, specialist caps,
# encounter RNG and slots reserved for elites belong to the night director.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_pressure.json"))
const LESSONS=["web_intro","hammer_shell","moth_pair","bomb_intro","shell_pair","reaver_intro","mantis_intro","oracle_intro"]
var _rng=RandomNumberGenerator.new()
var _wait=0.0
var _filled=0.0
var _follow_at=0.0

func reset(_g):
	_wait=0.0
	_filled=0.0
	_follow_at=0.0

func snapshot():
	return {"wait":_wait,"filled":_filled,"follow_at":_follow_at}

func valid(data) -> bool:
	if not data is Dictionary: return false
	for key in ["wait","filled"]:
		var value=data.get(key)
		if not (value is float or value is int) or not is_finite(value) or value<0: return false
	var follow=data.get("follow_at",0.0)
	if not (follow is float or follow is int) or not is_finite(follow): return false
	return data.wait<=rules.bands[0].delay and data.filled<=1000000 and follow>=0 and follow<=data.filled

func restore(data):
	if not valid(data): return
	_wait=data.wait
	_filled=data.filled
	_follow_at=data.get("follow_at",0.0)

func _band(elapsed):
	for i in range(rules.bands.size()-1,-1,-1):
		if elapsed>=rules.bands[i].at: return rules.bands[i]
	return rules.bands[0]

func _scheduled(g):
	var d=g.night.director
	if not g.night.active or not is_finite(g.next_spawn) or g.elapsed>=g.night.rules.duration: return false
	# An overridden spawn clock also freezes reinforcement, including in
	# weapon previews and isolated encounters.
	if not d.opening.active: return g.next_spawn==d._due
	var o=d.opening
	if o.index>=o.rules.events.size(): return g.next_spawn==o.END
	return g.next_spawn==o.rules.events[o.index].at

func _lesson(d,minute,batch):
	for key in LESSONS:
		var row=d.rules[key]
		if minute==row.minute and absi(batch-int(row.batch))<=row.clear_batches: return true
	return false

func _warning(g):
	var d=g.night.director
	if g.night.king.active or g.night.clash.hold_warnings() or d.king_lead(g): return true
	if minf(d.next_panther,d.next_elite)-g.elapsed<=rules.warning_lead: return true
	if g.glade.phase in ["flank","track","lock","rush"]: return true
	if d.opening.active:
		if d.opening.trials.mode!="" or d.opening.busy(g): return true
		if d.opening.index>=d.opening.rules.events.size(): return false
		var row=d.opening.rules.events[d.opening.index]
		if row.has("check") or row.has("tip") or row.units.has("captain"):
			return g.next_spawn-g.elapsed<=rules.warning_lead
	else:
		if _lesson(d,d._minute,d._batch): return true
		for e in g.enemies:
			if e.hp<=0: continue
			if (e.k==2 and e.has("volley_guard")) or e.get("escort_due",false): return true
			if (e.get("night_elite",false) or e.has("species")) and (e.windup>0 or e.charge>0): return true
	return false

func can_return(g) -> bool:
	return g.enemies.is_empty() and _scheduled(g) and not g.night.director.raids.reserves(g) and not _warning(g)

# A fast clear earns one small, non-paying pursuit. Check once, so even
# a single survivor or an imminent special gives the full respite instead.
func return_after_surge(g,s,dt):
	var rest=s.age-s.row.span+0.000001
	if rest<rules.return_after or rest>=rules.return_after+dt: return false
	if not can_return(g): return false
	var band=_band(g.elapsed)
	_add(g,mini(int(band.fill),int(rules.return_limit)),int(band.cap),true,false,true)
	return not g.enemies.is_empty()

func _add(g,count,cap,fill,follow=false,no_loot=false):
	var d=g.night.director
	var limit=mini(cap,g.MOB_LIMIT-int(d.rules.reserved)-int(rules.reserve))
	count=mini(count,limit-g.enemies.size())
	if count<=0: return
	var state=g.encounter_rng.state
	_rng.seed=g.hunt_seed*1000003+roundi(g.next_spawn*1000)*2+int(fill)
	# Split large groups across the two flanks. At a wall the outer rank
	# folds behind the first, leaving the vertical lane open.
	var room=g.FIELD.grow(-rules.inset)
	var depth=_rng.randf_range(rules.distance[0],rules.distance[1])
	var side=1 if _rng.randi_range(0,1) else -1
	if follow: side=-side
	var lane=_rng.randf_range(-rules.lane,rules.lane)
	g.encounter_rng.state=_rng.state
	var wings=2 if count>=rules.split_at else 1
	# Keep the normal reward budget of a small refill, even when it fans
	# out across two sides. Authored raid troops keep all their drops.
	var drops=rules.follow_drops if follow else rules.drops
	var budget={"left":int(drops)} if count>drops and not d.raids.busy() else null
	if no_loot: budget={"left":0}
	for wing in wings:
		var dir=side if wing==0 else -side
		var x=g.hero.x+dir*depth
		if x<room.position.x or x>=room.end.x:
			x=g.hero.x-dir*(depth+rules.spacing)
		var center=clampf(g.hero.y+lane,room.position.y+2*rules.spacing,room.end.y-2*rules.spacing-1)
		var left=ceili(float(count)/(wings-wing))
		for offset in [0,-1,1,-2,2]:
			var p=Vector2(x,center+offset*rules.spacing)
			if not room.has_point(p) or not d._layout._free(g,p,0): continue
			var foe=d.reinforce(g,"runner",p)
			foe.reinforcement=true
			if budget!=null: foe.rank_drops=budget
			foe.contact_after=g.elapsed+rules.contact_grace
			count-=1
			left-=1
			if left==0: break
		lane=-lane
	g.encounter_rng.state=state

# Use actual population rather than weapon damage or the chosen hunter.
# Long opening gaps can fit a second, staggered approach. It expires at
# the next scheduled pack, even when a warning prevented the follow-up.
func tick(g,dt):
	var band=_band(g.elapsed)
	var follow=_filled==g.next_spawn
	var remaining=rules.follow_remaining if follow else band.remaining
	if g.enemies.size()>remaining or g.next_spawn-g.elapsed<=rules.pack_lead or not _scheduled(g):
		_wait=0.0
		return
	if follow:
		if _follow_at>0 and g.elapsed>=_follow_at and not _warning(g):
			_follow_at=0.0
			_add(g,int(band.follow),int(band.cap),true,true)
		return
	_wait=minf(_wait+dt,band.delay)
	if _wait<band.delay or _warning(g): return
	_filled=g.next_spawn
	_wait=0.0
	_follow_at=0.0
	if band.follow>0 and g.elapsed+rules.follow_delay+rules.pack_lead<g.next_spawn:
		_follow_at=g.elapsed+rules.follow_delay
	_add(g,int(band.fill),int(band.cap),true)

func after_pack(g,first):
	if first>=g.enemies.size() or not _scheduled(g): return
	var d=g.night.director
	if d.opening.active or _warning(g): return
	# The director has advanced to its next batch, possibly across a minute.
	var minute=d._minute if d._batch>0 else d._minute-1
	var batch=d._batch-1 if d._batch>0 else int(d._profile(minute).packs)-1
	if _lesson(d,minute,batch): return
	var band=_band(g.elapsed)
	_add(g,int(band.extra[batch%band.extra.size()]),int(band.cap),false)
