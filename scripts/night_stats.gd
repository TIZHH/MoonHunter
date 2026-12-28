extends RefCounted

# Indices match free_build.json's night_stats. In each group of three levels
# the eight stats appear once and a ninth slot is drawn by weight.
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
	var bonus=_rng.rand_weighted(PackedFloat32Array(rules.weights))
	# Only the last row has a free slot. Move a potential duplicate into
	# another row of its own pool, preserving the offensive guarantee.
	if offense[2]==bonus: _swap(offense,2,_rng.randi_range(0,1))
	if support[4]==bonus: _swap(support,4,_rng.randi_range(0,3))
	var group=[
		[offense[0],support[0],support[1]],
		[offense[1],support[2],support[3]],
		[offense[2],support[4],bonus]
	]
	_shuffle(group)
	# Within a group no two rows can share more than the bonus. Check
	# the group boundary by membership, independent of display order.
	if not _rows.is_empty():
		var last=_rows.back()
		if group[0][0] in last and group[0][1] in last and group[0][2] in last:
			_swap(group,0,_rng.randi_range(1,2))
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
