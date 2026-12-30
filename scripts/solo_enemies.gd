extends "res://scripts/night_director.gd"

# Keep the original encounter clock, seeds and warning logic. Rework only
# existing spawn slots, so retries and resumed packs require no new counters.
static var roster=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_enemies.json"))
const ROLES=["runner","charger","archer","armor"]

func _role(e):
	if e.has("species"): return e.species
	var k=int(e.get("k",-1))
	return ROLES[k] if k>=0 and k<ROLES.size() else ""

func _toughen(e):
	var factor=roster.health.get(_role(e),1.0)
	e.hp*=factor
	e.maxhp*=factor

func _replace(g,e,role):
	if role=="beetle":
		g.night.creatures.assign(g,e,role,health_scale(g),_speed(g))
		return
	# Preserve the original position, approach variance and contact grace.
	var kind=ROLES.find(role)
	var base=g.Book.balance.enemies
	var stats=base[kind]
	e.speed*=stats.speed/base[e.k].speed
	e.hp=stats.hp*health_scale(g)
	e.maxhp=e.hp
	e.r=int(stats.radius)
	e.k=kind

func begin(g):
	super.begin(g)
	for entry in roster.opening:
		if entry.slot>=g.enemies.size(): continue
		var e=g.enemies[int(entry.slot)]
		_replace(g,e,entry.role)
		if entry.has("delay"): e.cd=entry.delay
		_toughen(e)

func _mix(g,first,minute,batch):
	for entry in roster.reinforcements:
		if entry.minute!=minute or entry.batch!=batch: continue
		# A surviving flanker already fills this role. Never stack the
		# introductory archers or add pressure to an elite hammer formation.
		for e in g.enemies:
			if e.hp>0 and _role(e)==entry.role: return
		for i in range(first,g.enemies.size()):
			var e=g.enemies[i]
			if e.k==0 and not e.has("species"):
				_replace(g,e,entry.role)
				return

func pack(g,reaver_from_left=false):
	var first=g.enemies.size()
	super.pack(g,reaver_from_left)
	if first==g.enemies.size(): return
	# The base director advances its cursor after spawning, including at a
	# minute boundary. Count from the scheduled pack, not elapsed frame time.
	var minute=_minute if _batch>0 else _minute-1
	var batch=_batch-1 if _batch>0 else int(_profile(minute).packs)-1
	if not roster.reinforcements.is_empty() and minute<=roster.reinforcements.back().minute:
		_mix(g,first,minute,batch)
	var spare=first>=roster.crowd
	if minute<roster.trim.size():
		var pattern=roster.trim[minute]
		spare=spare or pattern[batch%pattern.size()]>0
	# Thin only ordinary runners, at most one per pack. Preserve choreographed
	# ranks, healing targets, paired charges and every named creature.
	for i in range(g.enemies.size()-1,first-1,-1):
		var e=g.enemies[i]
		_toughen(e)
		if spare and g.enemies.size()>first+1 and e.k==0 and not e.has("species"):
			if e.has("rank_until") or e.has("lantern_patient") or e.has("arrow_patient") or e.has("web_intro"): continue
			if e.has("fox_lane") or e.has("shell_pair"): continue
			g.enemies.remove_at(i)
			spare=false
