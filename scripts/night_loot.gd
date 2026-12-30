extends RefCounted

const XP=0
const GOLD=1
const HEART=2
static var rules=_load_rules()
var active=[]
var pool=[]
var totals=[0,0,0]
var gold_wait=0
var heart_wait=0
var _counts=[0,0,0]
var _rng=RandomNumberGenerator.new()

static func _load_rules():
	var config=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_loot.json"))
	config.capacity=0
	for n in config.slots: config.capacity+=int(n)
	return config

func _empty():
	pool.append_array(active)
	active.clear()
	_counts.fill(0)

func begin(g):
	_empty()
	totals.fill(0)
	gold_wait=0
	heart_wait=0
	_rng.seed=g.hunt_seed ^ 0x4E49474854

func _add(kind:int,p:Vector2,value:int,pull:bool):
	var item={} if pool.is_empty() else pool.pop_back()
	item.p=p
	item.kind=kind
	item.value=value
	item.pull=pull
	active.append(item)
	_counts[kind]+=1

func _place(kind:int,p:Vector2):
	totals[kind]+=1
	# Per-kind reservations keep a crowded field of blue drops from swallowing
	# the first gold pickup. A full reservation stacks at the nearest equal kind.
	var full=_counts[kind]>=rules.slots[kind]
	if full or kind==XP:
		var nearest=null
		var best=INF if full else rules.merge_distance*rules.merge_distance
		for item in active:
			if item.kind!=kind: continue
			var d=item.p.distance_squared_to(p)
			if d<=best:
				best=d
				nearest=item
		if nearest!=null:
			nearest.value+=1
			return
	_add(kind,p,1,false)

func _roll(waited:int,table) -> bool:
	if waited<table.start: return false
	if waited>=table.pity: return true
	return _rng.randf()<table.weight+(waited-table.start)*table.step

func _gold_table(count:int):
	if count==0: return rules.first
	return rules.late if count>=rules.late_at else rules.gold

func drop(g,e):
	var room=g.FIELD.grow(-rules.inset)
	var p=e.p.clamp(room.position,room.end)
	_place(XP,p)
	if e.get("species","")=="mouse":
		var r=g.night.creatures.by_id.mouse
		# Use the existing pool, including merging at its reservation limit.
		# Neither pity counter nor the drop RNG advances for the bonus.
		for i in int(r.bonus):
			var offset=Vector2.from_angle(TAU*i/r.bonus)*r.scatter
			_place(XP,(p+offset).clamp(room.position,room.end))
		g.night.creatures.hint="逐晶鼠 · 额外蓝晶 +%d"%int(r.bonus)
		g.night.creatures.until=g.elapsed+r.notice
		g.play_fx("lantern")
	# Elites pay independently, without resetting a nearly guaranteed normal drop.
	if e.get("night_elite",false):
		_place(GOLD,p)
	else:
		gold_wait+=1
		if _roll(gold_wait,_gold_table(totals[GOLD])):
			gold_wait=0
			_place(GOLD,p)
	heart_wait+=1
	if _roll(heart_wait,rules.heart):
		heart_wait=0
		_place(HEART,p)

func magnet():
	for item in active:
		if item.kind==XP: item.pull=true

func health_limit(_g):
	return int(rules.health)

func heart_value(_g):
	return 1

func tick(g,dt):
	if g.hp<=0 or active.is_empty(): return
	for i in range(active.size()-1,-1,-1):
		var item=active[i]
		var kind=item.kind
		if kind==HEART and g.hp>=health_limit(g): continue
		if not item.pull:
			var reach=rules.attract[kind]*g.free_build.pickup()
			if item.p.distance_squared_to(g.hero)>reach*reach: continue
			item.pull=true
		item.p=item.p.move_toward(g.hero,rules.speed*dt)
		if item.p.distance_squared_to(g.hero)>rules.pickup*rules.pickup: continue
		match kind:
			XP:
				g.night.add_xp(g,item.value)
				item.value=0
			GOLD:
				# Never queue an unbounded stack of rewards in one frame.
				item.value-=1
				g.night.add_gold(g)
			HEART:
				var unit=heart_value(g)
				var heal=mini(item.value*unit,health_limit(g)-g.hp)
				g.hp+=heal
				item.value-=ceili(float(heal)/unit)
				g.fx("note",g.hero,g.MINT,0.9,0,Vector2.ZERO,0,0,"生命 +%d"%heal)
				g.play_fx("lantern")
		if item.value==0:
			active.remove_at(i)
			_counts[kind]-=1
			pool.append(item)
		elif kind==HEART:
			item.pull=false

func snapshot() -> Dictionary:
	return {"active":active.duplicate(true),"totals":totals.duplicate(),
		"gold_wait":gold_wait,"heart_wait":heart_wait,"rng":_rng.state}

func _count(n,limit) -> bool:
	return n is int and n>=0 and n<=limit

func valid(data) -> bool:
	if not data is Dictionary or data.size()!=5: return false
	if not data.has_all(["active","totals","gold_wait","heart_wait","rng"]): return false
	if not data.rng is int or not data.active is Array or data.active.size()>rules.capacity: return false
	if not data.totals is Array or data.totals.size()!=3: return false
	if not _count(data.totals[XP],2147483647): return false
	for n in data.totals:
		if not _count(n,data.totals[XP]): return false
	if not _count(data.gold_wait,_gold_table(data.totals[GOLD]).pity-1): return false
	if not _count(data.heart_wait,rules.heart.pity-1): return false
	if maxi(data.gold_wait,data.heart_wait)>data.totals[XP]: return false
	# A checkpoint may be inspected before begin(). Read the arena lazily
	# to avoid a circular preload through the combat script.
	var field=load("res://scripts/combat.gd").FIELD
	var counts=[0,0,0]
	var values=[0,0,0]
	for item in data.active:
		if not item is Dictionary or item.size()!=4 or not item.has_all(["p","kind","value","pull"]): return false
		if not item.p is Vector2 or not item.p.is_finite() or not item.pull is bool: return false
		if item.p!=item.p.clamp(field.position,field.end) or not _count(item.kind,HEART): return false
		var k=item.kind
		if not _count(item.value,data.totals[k]) or item.value==0: return false
		counts[k]+=1
		values[k]+=item.value
		if counts[k]>rules.slots[k] or values[k]>data.totals[k]: return false
	return true

func restore(data) -> bool:
	if not valid(data): return false
	_empty()
	for item in data.active: _add(item.kind,item.p,item.value,item.pull)
	totals=data.totals.duplicate()
	gold_wait=data.gold_wait
	heart_wait=data.heart_wait
	_rng.state=data.rng
	return true
