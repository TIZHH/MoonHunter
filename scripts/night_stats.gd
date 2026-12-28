extends RefCounted

# Each four-level group contains all ten night_stats and two weighted extras.
# One extra guarantees a fourth offensive pick. The other can be any other stat.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_stats.json"))
var _rng=RandomNumberGenerator.new()
var _rows=[]

func begin(hunt_seed:int):
	_rng.seed=hunt_seed ^ 0x53544154
	_rows.clear()

func _swap(items:Array,a:int,b:int):
	var previous=items[a]
	items[a]=items[b]
	items[b]=previous

func _shuffle(items:Array):
	# Array.shuffle() shares the global generator with other systems.
	for i in range(items.size()-1,0,-1):
		_swap(items,i,_rng.randi_range(0,i))

func _append_group():
	var offense=[]
	var support=[]
	for id in rules.offense: offense.append(int(id))
	for i in rules.weights.size():
		if i not in offense: support.append(i)
	_shuffle(offense)
	_shuffle(support)
	var weights=PackedFloat32Array(rules.weights)
	var attack_weights=PackedFloat32Array()
	for id in offense: attack_weights.append(weights[id])
	var attack=offense[_rng.rand_weighted(attack_weights)]
	weights[attack]=0
	var bonus=_rng.rand_weighted(weights)
	# The extras share the fourth row. Move a matching support pick to
	# another row so no level ever presents two copies of the same stat.
	if support[6]==bonus: _swap(support,6,_rng.randi_range(0,5))
	var group=[
		[offense[0],support[0],support[1]],
		[offense[1],support[2],support[3]],
		[offense[2],support[4],support[5]],
		[attack,support[6],bonus]
	]
	_shuffle(group)
	# Two extras cannot repeat a whole row. Only the group boundary needs
	# checking, independently of the order displayed on the three cards.
	if not _rows.is_empty():
		var last=_rows.back()
		if group[0][0] in last and group[0][1] in last and group[0][2] in last:
			_swap(group,0,_rng.randi_range(1,group.size()-1))
	for row in group:
		_shuffle(row)
		_rows.append(row)

func choices(level:int) -> Array[int]:
	var offered:Array[int]=[]
	if level<2: return offered
	# Replaying from the seed on load also handles skipped and queued levels.
	var index=level-2
	while _rows.size()<=index: _append_group()
	offered.assign(_rows[index])
	return offered
