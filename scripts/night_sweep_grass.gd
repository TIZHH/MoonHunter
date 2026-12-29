extends RefCounted

var path=preload("res://scripts/night_sweep_path.gd").new()
var runner=null
var site=-1
var point=Vector2.ZERO
var caught_at=-INF
var _pending=null
var _remaining=Vector2.ZERO

func clear_preview():
	runner=null
	site=-1
	point=Vector2.ZERO

func reset():
	clear_preview()
	caught_at=-INF
	_pending=null
	_remaining=Vector2.ZERO

func hue(g,index):
	if index==path.WIRE: return g.HUES[g.STAG]
	if g.grass.frost[index]>0: return g.WHITE if g.grass.left[index]>0 else g.HUES[g.CROW]
	return g.FLAME if g.grass.left[index]>0 else g.MINT

# All pushes decay at the same rate. The smallest fraction is the first
# contact, with the original nearest-runner order breaking an exact tie.
func preview(g,e,runners):
	clear_preview()
	if not g.glade.active: return
	var best=INF
	var sweep=g.night.creatures.sweep
	var length=g.night.creatures.by_id.mantis.push
	for other in runners:
		var end=g.bound(other.p+sweep.side(g,e,other)*length)
		var contact=path.contact(g,other.p,end)
		if contact.x>=best: continue
		best=contact.x
		runner=other
		site=int(contact.y)
		point=other.p.lerp(end,best)

func arm():
	_pending=runner
	if runner!=null: _remaining=runner.push
	clear_preview()

func cancel(e):
	if is_same(e,_pending): _pending=null
	if is_same(e,runner) or (e.get("species","")=="mantis" and e.windup>0): clear_preview()

# Never spend a trap from a forecast. Follow only the chosen push and
# recheck the live terrain on each actual movement segment.
func moved(g,e,previous,impulse):
	if not is_same(e,_pending): return
	if e.hp<=0 or impulse!=_remaining:
		_pending=null
		return
	_remaining=e.push
	var contact=path.contact(g,previous,e.p)
	if not is_finite(contact.x):
		if _remaining.length_squared()<=0.1: _pending=null
		return
	_pending=null
	caught_at=g.elapsed
	var index=int(contact.y)
	var r=g.night.creatures.by_id.mantis
	e.p=previous.lerp(e.p,contact.x)
	e.push=Vector2.ZERO
	e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+r.grass_hold)
	g.night.recap.record(g,"sweep_grass")
	g.fx("sweep_grass",e.p,hue(g,index),r.grass_flash,32)
	if index==path.WIRE:
		g.grass_wire.trip(g,e,r.grass_hold)
	else:
		g.play_fx("crack")
		g.trip_glade(e,index)
