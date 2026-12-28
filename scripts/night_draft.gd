extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_draft.json"))
var _reserve=PackedInt32Array(rules.reserve)
var _rng=RandomNumberGenerator.new()

# Weight indices match card IDs. Shapes use a separate guaranteed slot.
# Rotating a seeded order keeps an E upgrade from repeating the same deal.
func _ordered(g,mask:int,ids:Array,spent:int,slots:int,prefer_shape:bool,turn:int) -> Array:
	if slots==0: return []
	var cards=[]
	var weights=PackedFloat32Array()
	var shapes=[]
	for id in ids:
		if id==g.growth.WIDE or id==g.growth.FOCUSED:
			shapes.append(id)
		else:
			cards.append(id)
			weights.append(rules.weights[id])
	_rng.seed=hash([g.hunt_seed,mask,0x474f4c44])
	var order=[]
	while not cards.is_empty():
		var i=_rng.rand_weighted(weights)
		order.append(cards.pop_at(i))
		weights.remove_at(i)
	# With the same reserve, show at least one passive usable without
	# swapping within the first two stars. The other slot stays random.
	var slot=posmod(hash([g.hunt_seed,mask,0x414944]),int(rules.support_window))
	if mask!=g.current() and spent==slot and order.size()>slot:
		for i in order.size():
			if order[i] in _reserve:
				var support=order.pop_at(i)
				order.insert(slot,support)
				break
	var selected=[]
	if not shapes.is_empty():
		if (turn+_rng.randi_range(0,1))%2==1: shapes.reverse()
		if prefer_shape: selected.append(shapes.pop_front())
	var count=mini(slots-selected.size(),order.size())
	for i in count:
		selected.append(order[(spent*count+i)%order.size()])
	while selected.size()<slots: selected.append(shapes.pop_front())
	var result=[]
	for id in selected: result.append([mask,id])
	return result

func choices(g) -> Array:
	var lead=g.current()
	var sub=g.pair[1-g.hand]
	var a=g.growth.options(lead)
	var b=g.growth.options(sub)
	# Reserve one space for the other mask whenever it has a legal pick.
	var front=mini(a.size(),int(rules.slots)-int(not b.is_empty()))
	var back=mini(b.size(),int(rules.slots)-front)
	var spent=g.growth.owned[lead].size()+g.growth.owned[sub].size()
	for rank in g.free_build.ranks: spent+=rank
	# Both forms unlock together. Alternate the guaranteed slot unless a
	# mask has only those two forms left. Keep a passive on the other side.
	var first=g.growth.WIDE in a
	var second=g.growth.WIDE in b
	var turn=spent
	if first and second:
		if a.size()==2: second=false
		elif b.size()==2: first=false
		else:
			first=spent%2==0
			second=not first
			turn=spent>>1
	var reserve=_ordered(g,sub,b,spent,back,second,turn)
	# Do not spend two of the three early slots on choices requiring Q.
	if a.size()>front and not reserve.is_empty() and not reserve.any(func(o):return o[1] in _reserve):
		a.erase(int(rules.reserve_only))
	var result=_ordered(g,lead,a,spent,front,first,turn)
	result.append_array(reserve)
	return result
