extends "res://scripts/night_director.gd"

static var roster=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_enemies.json"))
var opening=preload("res://scripts/solo_opening.gd").new(roster)
const ROLES=["runner","charger","archer","armor"]

func _role(e):
	if e.has("open_role"): return e.open_role
	if e.get("opening_guard",false): return "guard"
	if e.has("panther"): return "panther"
	if e.has("species"): return e.species
	var k=int(e.get("k",-1))
	return ROLES[k] if k>=0 and k<ROLES.size() else ""

func _toughen(e):
	var factor=roster.health.get(_role(e),1.0)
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

func tick(g,dt):
	if opening.active:
		opening.tick(g)
		if opening.active: return
		# Seek the original clock without resetting live creature states.
		_seek_pack(g)
		next_elite=_next_elite(g,g.elapsed-EPS)
		next_panther=_next_panther(g,g.elapsed-EPS)
	super.tick(g,dt)

func pincer_active(g) -> bool:
	return not opening.active and super.pincer_active(g)

func pack(g,reaver_from_left=false):
	if opening.active:
		opening.pack(g)
		return
	var first=g.enemies.size()
	super.pack(g,reaver_from_left)
	var spare=first>=roster.crowd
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
