extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_draft.json"))
var _reserve=PackedInt32Array(rules.reserve)
var _rng=RandomNumberGenerator.new()

func _support_slot(g,mask:int) -> int:
	return posmod(hash([g.hunt_seed,mask,0x414944]),int(rules.support_window))

# Weight indices match card IDs. Shapes use a separate guaranteed slot.
# Rotating a seeded order keeps an E upgrade from repeating the same deal.
func _ordered(g,mask:int,ids:Array,spent:int,slots:int) -> Array:
	if slots==0: return []
	var cards=[]
	var weights=PackedFloat32Array()
	var shapes=[]
	for id in ids:
		if g.growth.is_shape(id):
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
	var slot=_support_slot(g,mask)
	if mask!=g.current() and spent==slot and order.size()>slot:
		for i in order.size():
			if order[i] in _reserve:
				var support=order.pop_at(i)
				order.insert(slot,support)
				break
	# This permutation is independent of the passive pool. All four forms
	# appear in four consecutive deals even if other upgrades are taken.
	var result=[]
	if not shapes.is_empty():
		_rng.seed=hash([g.hunt_seed,mask,0x464f524d])
		for i in range(shapes.size()-1,0,-1):
			var j=_rng.randi_range(0,i)
			var temp=shapes[i]
			shapes[i]=shapes[j]
			shapes[j]=temp
		for i in maxi(1,slots-order.size()):
			result.append([mask,shapes[(spent+i)%shapes.size()]])
	var count=slots-result.size()
	for i in count:
		result.append([mask,order[(spent*count+i)%order.size()]])
	return result

func choices(g) -> Array:
	var lead=g.current()
	var sub=g.pair[1-g.hand]
	var a=g.growth.options(lead)
	var b=g.growth.options(sub)
	# Reserve one space for the other mask whenever it has a legal pick.
	var front=mini(a.size(),int(rules.slots)-int(not b.is_empty()))
	# If only the reserve can still learn a passive, leave room beside
	# its guaranteed form so the three slots aren't all forms.
	var forms=g.growth.SHAPES.size()
	if g.growth.WIDE in a and a.size()==forms and g.growth.WIDE in b and b.size()>forms:
		front=1
	var spent=g.growth.owned[lead].size()+g.growth.owned[sub].size()
	for rank in g.free_build.ranks: spent+=rank
	# A first-star reserve passive can unlock a form just as support is due.
	# Keep one usable lead choice and give the reserve both guarantees.
	var support_due=spent==1 and _support_slot(g,sub)==spent
	if support_due and g.growth.WIDE in b and g.growth.owned[sub][0] not in _reserve:
		front=1
		a.erase(int(rules.reserve_only))
	var back=mini(b.size(),int(rules.slots)-front)
	var reserve=_ordered(g,sub,b,spent,back)
	# Do not spend two of the three early slots on choices requiring Q.
	if a.size()>front and not reserve.is_empty() and not reserve.any(func(o):return o[1] in _reserve):
		a.erase(int(rules.reserve_only))
	var result=_ordered(g,lead,a,spent,front)
	result.append_array(reserve)
	return result
