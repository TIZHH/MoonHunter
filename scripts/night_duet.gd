extends RefCounted

var rules
var phase="idle"
var foe=null
var swept=false
var answered=false
var _next=INF

func reset():
	phase="idle"
	foe=null
	swept=false
	answered=false
	_next=INF

func begin(g):
	rules=g.range_rules.duet
	g.hp=int(rules.hearts)
	g.glade.begin(true)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	g.hero.x+=rules.approach
	_enter(g,"mantis")

func finished():
	return phase in ["win","lose"]

func settling():
	return phase=="oracle" and _next!=INF

func _enter(g,id):
	phase=id
	_next=INF
	foe=null
	var first=g.enemies.size()
	g.night.director.practice_pack(g,id)
	for i in range(first,g.enemies.size()):
		if g.enemies[i].get("species","")==id:
			foe=g.enemies[i]
		elif id=="mantis" and g.night.hammer.ordinary_runner(g.enemies[i]):
			var runner=g.enemies[i]
			runner.maxhp*=rules.runner_health
			runner.hp=runner.maxhp
	# A crowded edge can deny the special queue. Keep the existing slot.
	if foe==null and first<g.enemies.size():
		foe=g.enemies[first]
		foe.k=0
		g.night.creatures.assign(g,foe,id,1.0,1.0)
	if foe!=null: foe.practice_cast=false

func _finish(g,result):
	phase=result
	g.queued_card=false
	g.walking=Vector2.ZERO
	g.play_fx("ready" if result=="win" else "boom")

func resolve(g):
	# The tower can answer on the same frame as a lethal hit in the band.
	if phase=="mantis": swept=g.night.creatures.sweep.opened_at>=0
	if phase=="oracle": answered=g.night.creatures.chime.answered_at>=0
	if g.hp<=0:
		_finish(g,"lose")
		return
	if phase=="break":
		if g.elapsed>=_next: _enter(g,"oracle")
		return
	if settling():
		if g.elapsed>=_next: _finish(g,"win")
		return
	if foe!=null and foe.hp>0 and not foe.practice_cast: return
	if phase=="mantis":
		# Survivors, active towers and skill cooldowns carry across the gap.
		if foe!=null and foe.hp>0: g.enemies.erase(foe)
		foe=null
		phase="break"
		_next=g.elapsed+rules.break_time
	else:
		# Let the last bell travel before the summary covers the field.
		_next=g.elapsed+rules.result_delay
