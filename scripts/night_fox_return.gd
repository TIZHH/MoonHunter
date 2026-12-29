extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_fox_return.json"))
var active=[]
var pool=[]
var hits=0
var runner_hits=0
var fired_at=-INF
var hit_at=-INF

func _recycle(arrow):
	arrow.hits.clear()
	pool.append(arrow)

func reset():
	for arrow in active: _recycle(arrow)
	active.clear()
	hits=0
	runner_hits=0
	fired_at=-INF
	hit_at=-INF

# A reflected arrow only inherits the contact and reversed heading.
# Enemy shot flags, the original shooter and later mask changes play no part.
func launch(g,b,reflected) -> bool:
	if active.size()>=rules.cap or b.v==Vector2.ZERO: return false
	var arrow={"hits":[]} if pool.is_empty() else pool.pop_back()
	arrow.origin=b.p
	arrow.p=b.p
	arrow.dir=-b.v.normalized()
	arrow.left=rules.range
	arrow.damage=reflected*rules.multiplier
	active.append(arrow)
	fired_at=g.elapsed
	return true

func _seen(arrow,enemy):
	for other in arrow.hits:
		if is_same(other,enemy): return true
	return false

# Pick each contact in travel order, keeping spawn order on ties. Recheck
# survivors after each hit in case a death effect removed the next target.
func _travel(g,arrow,finish):
	while arrow.hits.size()<rules.limit:
		var first=INF
		var target=null
		for e in g.enemies:
			if e.hp<=0 or _seen(arrow,e): continue
			var at=Contact.circle(arrow.p,finish,e.p,rules.radius+e.r)
			if at>=0 and at<first:
				target=e
				first=at
		if target==null: break
		if arrow.hits.is_empty(): g.night.recap.record(g,"fox_return")
		arrow.hits.append(target)
		hits+=1
		if g.night.hammer.ordinary_runner(target): runner_hits+=1
		if hit_at!=g.elapsed: g.play_fx("crack")
		hit_at=g.elapsed
		var point=arrow.p.lerp(finish,first)
		g.fx("fox_return_hit",target.p,g.GOLD,rules.flash,target.r,point,arrow.dir.angle())
		g.damage(target,arrow.damage,true,g.FOX,arrow.origin)

func tick(g,dt):
	if active.is_empty() or dt<=0: return
	var kept=0
	for arrow in active:
		var travel=minf(arrow.left,rules.speed*dt)
		var finish=arrow.p+arrow.dir*travel
		_travel(g,arrow,finish)
		arrow.p=finish
		arrow.left-=travel
		if arrow.left<=0 or arrow.hits.size()>=rules.limit:
			_recycle(arrow)
		else:
			active[kept]=arrow
			kept+=1
	active.resize(kept)
