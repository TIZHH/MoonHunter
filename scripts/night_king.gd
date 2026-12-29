extends RefCounted

# This encounter belongs to the practice room. Share the same terrain and
# pounce resolver as the hunt, without scheduling a hunt, a wave or a save.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_king.json"))
var active=false
var foe=null
var phase="idle"
var duration=0.0
var left=0.0
var slam=Vector2.ZERO
var _from=Vector2.ZERO
var _side=1

func reset():
	active=false
	foe=null
	phase="idle"
	duration=0.0
	left=0.0
	slam=Vector2.ZERO

func begin(g):
	reset()
	active=true
	g.hp=int(rules.hearts)
	g.glade.begin(true,rules)
	g.grass.clear()
	g.grass_wire.begin(g.STAG in g.pair)
	foe=g.spawn(3,g.CENTER+Vector2.RIGHT*rules.arrival)
	foe.king=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=rules.body
	foe.dir=Vector2.LEFT
	_approach(1)

func finished():
	return phase=="won" or phase=="lost"

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=duration

func _approach(side):
	_side=side
	_from=foe.p
	_enter("approach",rules.approach)

func absorb(g,amount):
	# The glade changes state *before* applying its one impact. Even on the
	# transition frame the trap is already through the king's armor.
	if g.glade.phase in ["stun","rest"]: return amount
	return amount*rules.armor

func _hammer(g):
	slam=g.hero
	foe.dir=foe.p.direction_to(slam)
	_enter("hammer",rules.hammer)
	g.play_fx("raise")

func _strike(g):
	g.fx("slam",slam,g.FLAME,rules.impact,rules.radius)
	g.play_fx("thud")
	if g.hero.distance_squared_to(slam)<=rules.radius**2: g.hurt("月角王 · 重锤",slam-g.hero)
	if g.hp<=0: return
	g.glade.start_pounce(g,foe)
	_sync(g.glade)

func _sync(field):
	phase=field.phase
	duration=field.duration
	left=field.left

func tick(g,dt):
	if finished() or foe.hp<=0 or g.hp<=0: return
	g.grass.tick(g,dt)
	if g.grass_wire.active: g.grass_wire.tick(g,dt)
	match phase:
		"approach":
			# Frost slows the reposition, never the committed warnings.
			left=maxf(0.0,left-dt*(foe.slow_factor if foe.frost>0 else 1.0))
			var perch=g.CENTER+Vector2.RIGHT*(_side*rules.perch)
			var t=1.0-left/duration
			foe.p=_from.lerp(perch,smoothstep(0.0,1.0,t))
			foe.dir=foe.p.direction_to(g.hero)
			if left<=0: _hammer(g)
		"hammer":
			left=maxf(0.0,left-dt)
			if left<=0: _strike(g)
		_:
			var field=g.glade
			field.advance(g,dt)
			if field.phase=="chase":
				field.foe=null
				_approach(-_side)
				return
			if phase!="stun" and field.phase=="stun" and foe.hp>0:
				# Only the mask on the field when the trap springs gets its E.
				g.card_cd=0.0
				g.fx("ring",g.hero,g.MINT,0.24,38)
				g.play_fx("ready")
			_sync(field)

func resolve(g):
	if finished() or (foe.hp>0 and g.hp>0): return
	g.glade.foe=null
	g.walking=Vector2.ZERO
	g.queued_card=false
	_enter("won" if g.hp>0 else "lost",0.0)
	g.play_fx("ready" if phase=="won" else "boom")
