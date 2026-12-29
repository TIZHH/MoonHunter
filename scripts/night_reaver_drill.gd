extends RefCounted

var rules
var phase="idle"
var round_no=0
var foe=null
var cuts=0
var parries=0
var blocks=0
var reply=""
var _prior_cuts=0
var _flight=null
var _next=INF

func reset():
	phase="idle"
	round_no=0
	foe=null
	cuts=0
	parries=0
	blocks=0
	reply=""
	_prior_cuts=0
	_flight=null
	_next=INF

func begin(g):
	rules=g.range_rules.reaver_drill
	g.hp=int(rules.hearts)
	g.glade.begin(true)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	_enter(g,false)

func _enter(g,second):
	phase="second" if second else "first"
	round_no=2 if second else 1
	_next=INF
	_prior_cuts=cuts
	reply=""
	foe=g.night.director.practice_reaver(g,second)

func finished():
	return phase in ["win","lose"]

func settling():
	return phase=="second" and _next!=INF

func _finish(g,result):
	phase=result
	g.queued_card=false
	g.walking=Vector2.ZERO
	g.play_fx("ready" if result=="win" else "boom")

func resolve(g):
	if phase=="break":
		if g.elapsed>=_next: _enter(g,true)
		return
	if settling():
		if g.elapsed>=_next: _finish(g,"win")
		return
	# Only the reaver shoots. Keep the launched blade until the end of
	# the exchange, even if a kill removes it from the scene mid-step.
	var reaver=g.night.creatures.reaver
	if _flight==null: _flight=reaver.blade
	if _flight!=null: cuts=_prior_cuts+_flight.cuts
	# The global counter also includes automatic reserve interceptions.
	# A true deflection sends damage all the way back to the thrower.
	if g.parries>parries+blocks:
		if _flight!=null and _flight.get("reflected",false):
			parries+=1
			reply="弹反命中"
		else:
			blocks+=1
			reply="护刃截弹"
	if g.hp<=0:
		_finish(g,"lose")
		return
	if foe!=null and foe.hp>0 and (not foe.practice_cast or reaver.active()): return
	if reply.is_empty():
		if cuts>_prior_cuts: reply="借刃开路 × "+str(cuts-_prior_cuts)
		elif foe!=null and foe.hp<=0: reply="击败回刃兽"
	# Retire this formation only. The hunter keeps position, towers,
	# terrain, both skill clocks and any friendly projectiles in flight.
	for e in g.enemies:
		g.fx("ring",e.p,g.MINT,g.night.creatures.by_id.reaver.flash,e.r)
	g.enemies.clear()
	reaver.reset()
	_flight=null
	foe=null
	if round_no==1:
		phase="break"
		_next=g.elapsed+rules.break_time
	else:
		_next=g.elapsed+rules.result_delay
