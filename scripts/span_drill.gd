extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/span_drill.json"))
var duration:float=rules.duration
var total=0
var result=""
var targets=[]
var caster=null
var guard=null
var line_phase=""
var cut=""
var shot=null
var shot_result=""
var shocks=0

func setup(g,pair:Array,with_cards:bool,hard:bool):
	targets.clear()
	caster=null
	guard=null
	line_phase=""
	cut=""
	shot=null
	shot_result=""
	shocks=0
	result="等待架线"
	g.pair=pair.duplicate()
	g.variant_index=0 if with_cards else g.Book.BARE
	g.trial_day=0
	g.hunt_seed=int(rules.seed)
	g.queen=false
	g.bell_enabled=false
	g.cave_selected=false
	g.reed_selected=false
	g.star_selected=false
	g.wire_selected=true
	g.coil_enabled=true
	g.road_flags=0
	var sound=g.sound_hook
	g.sound_hook=Callable()
	g.begin_hunt(true)
	g.sound_hook=sound
	if with_cards:
		g.collection=[g.SILK,g.WIND]
		g.deck=[0,1]
		g.other_deck=[1,0]
	g.wave=3
	g.start_wave()
	if hard: g.hp=int(rules.hard_hp)
	g.hero=g.CENTER
	g.cursor=g.hero+Vector2.RIGHT
	g.elapsed=0.0
	g.next_spawn=INF
	g.enemies.clear()
	# The first six pursuers converge on the far end of the diagonal span.
	# The flank keeps pressing even if the guard clears its entire side.
	_place(g,rules.formation)
	if hard: _place(g,rules.reinforcements)
	total=targets.size()

func _place(g,formation):
	for row in formation:
		var e=g.spawn(int(row[0]),g.CENTER+Vector2(row[1],row[2]))
		e.span_target=true
		targets.append(e)

func remaining() -> int:
	# Retain the actual objective enemies, independent of bonus kills and of
	# the guard leaving the hostile list when it switches sides.
	var alive=0
	for e in targets:
		if e.hp>0: alive+=1
	return alive

func observe(g):
	var wire=g.wire
	var coil=g.coil
	if wire.foe!=null: caster=wire.foe
	if coil.foe!=null: guard=coil.foe
	# A normal retreat also sets the caster's HP to zero. Record a cut only
	# while the wire transitions out of its warning or live phase.
	if line_phase in ["warning","live"] and caster!=null:
		if wire.phase=="rest" and caster.ice>0: cut="冰封架线者 · 断电"
		elif wire.phase=="idle" and caster.hp<=0: cut="击破架线者 · 断电"
	line_phase=wire.phase
	if coil.owner>=0:
		# Only marked mobs can be picked by the ally in this single encounter.
		# Keep the count when its target list is recycled on the last frame.
		shocks=maxi(shocks,coil.seen.size())
		result="牵丝接地 · 甲卫倒戈" if wire.grounded else "穿索反击 · 甲卫倒戈"
		if shocks: result+=" · 电击 %d 只金标小怪"%shocks
	elif wire.countered:
		result="牵丝接地" if wire.grounded else "穿索反击"
	elif coil.shots_fired>0:
		_observe_round(g)
	elif not cut.is_empty():
		result=cut
	elif guard!=null and guard.hp<=0:
		result="甲卫已击倒"
	elif coil.phase=="aim":
		result="蓄雷完成 · 重弹瞄准"
	elif wire.phase=="warning":
		result="正在架线 · 等待通电"
	elif wire.phase=="live":
		result="电索通电 · 可以横穿"
	else:
		result="电索已断"

func _observe_round(g):
	if not shot_result.is_empty():
		result=shot_result
		return
	# Only report an explosion from the original projectile's detonation
	# flag. A vanished shot can also have been caught or blocked.
	if shot!=null and shot.get("detonated",false):
		shot_result="重弹反击 · "+shot.counter_kind
	elif g.last_hit==g.coil.rules.burst.source:
		shot_result="被重弹击中"
	elif shot!=null and shot.t>0 and not g.FIELD.has_point(shot.p):
		shot_result="已躲开重弹"
	elif shot!=null and shot.t<=0:
		shot_result="重弹已消散"
	result="重弹已发射" if shot_result.is_empty() else shot_result
