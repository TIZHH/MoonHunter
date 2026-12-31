extends "res://scripts/night_director.gd"

static var roster=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_enemies.json"))
var opening=preload("res://scripts/solo_opening.gd").new(roster)
var raids=preload("res://scripts/solo_raids.gd").new()
var surge=preload("res://scripts/solo_surge.gd").new()
var pressure=preload("res://scripts/solo_pressure.gd").new()
var early_returns=false
const ROLES=["runner","charger","archer","armor"]

func _role(e):
	if e.has("open_role"): return e.open_role
	if e.get("opening_guard",false): return "guard"
	if e.has("panther"): return "panther"
	if e.has("species"): return e.species
	var k=int(e.get("k",-1))
	return ROLES[k] if k>=0 and k<ROLES.size() else ""

func _toughen(g,e):
	var role=_role(e)
	var factor=roster.health.get(role,1.0)
	if role in ROLES:
		# Blend into the denser schedule instead of slowing the whole
		# formation abruptly at 5:00. Scripted attack speeds are unchanged.
		var t=clampf((g.elapsed-opening.END)/rules.minute,0.0,1.0)
		var speed=g.run_rules.late_runner_speed if role=="runner" else 1.0
		e.speed*=lerpf(1.0+roster.speed_gain,speed,t)
	e.hp*=factor
	e.maxhp*=factor

func begin(g):
	super.begin(g)
	for e in g.enemies:
		e.hp=roster.opening_hp.runner[0]
		e.maxhp=e.hp

func resume(g):
	super.resume(g)
	opening.reset(g)
	pressure.reset(g)
	early_returns=false
	raids.reset(g)
	surge.reset(g)

func restore_clock(g,saved):
	resume(g)
	if opening.active:
		opening.restore(g,saved)
		return
	# A save follows both tick() and pack(). A spawn exactly on the
	# boundary has already been paid for, including its reinforcements.
	if _due<=g.elapsed: _advance(g)
	if next_elite<=g.elapsed+EPS: next_elite=_next_elite(g,next_elite+EPS)
	if next_panther<=g.elapsed+EPS: next_panther=_next_panther(g,next_panther+1.0)

func reinforce(g,role,p):
	if opening.active: return opening._make(g,role,p,{"at":g.elapsed,"units":{}})
	var e=g.spawn(ROLES.find(role),p)
	e.hp*=health_scale(g)
	e.maxhp=e.hp
	e.speed*=_speed(g)
	_toughen(g,e)
	return e

func _panther(g):
	# Don't begin a second aiming line across a marked formation.
	if not raids.busy() and surge.row==null: super._panther(g)

func _elite(g):
	var first=g.enemies.size()
	super._elite(g)
	var group={"paid":false}
	for i in range(first,g.enemies.size()):
		var e=g.enemies[i]
		if not e.get("night_elite",false): continue
		e.hp=g.run_rules.king_hp if e.has("king") else e.hp*g.run_rules.late_elite_hp
		e.maxhp=e.hp
		if g.enemies.size()>first+1: e.star_group=group

func tick(g,dt):
	surge.tick(g,dt)
	if surge.row==null:
		early_returns=false
	elif not surge.busy() and not early_returns:
		early_returns=pressure.return_after_surge(g,surge,dt)
	if opening.active:
		opening.tick(g)
		if opening.active:
			if surge.row==null: pressure.tick(g,dt)
			return
		# Seek the original clock without resetting live creature states.
		_seek_pack(g)
		next_elite=_next_elite(g,g.elapsed-EPS)
		next_panther=_next_panther(g,g.elapsed-EPS)
	super.tick(g,dt)
	raids.tick(g,dt)
	if surge.row==null and not raids.reserves(g): pressure.tick(g,dt)

func pincer_active(g) -> bool:
	return not opening.active and super.pincer_active(g)

func pack(g,reaver_from_left=false):
	# Consume each replaced slot once. No catch-up spawns during the respite.
	if surge.row!=null and pressure._scheduled(g):
		if g.elapsed+EPS<g.next_spawn: return
		if opening.active:
			opening.index+=1
			opening._schedule(g)
		else: _advance(g)
		return
	if opening.active:
		opening.pack(g)
		return
	if raids.replace_pack(g): return
	var first=g.enemies.size()
	super.pack(g,reaver_from_left)
	# When a slow clear would crowd out the next formation, skip fresh
	# runners only. Never remove an existing enemy or a marked target.
	var thin=first>=roster.crowd.thin
	var stop=first>=roster.crowd.stop
	for i in range(g.enemies.size()-1,first-1,-1):
		var e=g.enemies[i]
		_toughen(g,e)
		if (stop or (thin and g.enemies.size()>first+1)) and e.k==0 and not e.has("species"):
			if e.has("rank_until") or e.has("lantern_patient") or e.has("arrow_patient") or e.has("web_intro"): continue
			if e.has("fox_lane") or e.has("shell_pair"): continue
			g.enemies.remove_at(i)
			thin=false
	if not raids.reserves(g): pressure.after_pack(g,first)
