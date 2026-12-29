extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_web.json"))

# One ground patch, reused across leaps. No enemy retains a web debuff.
var p=Vector2.ZERO
var born_at=-INF
var until=-INF
var caught_at=-INF
var count=0

func reset():
	p=Vector2.ZERO
	born_at=-INF
	until=-INF
	caught_at=-INF
	count=0

func active(g) -> bool:
	return g.elapsed<until and g.elapsed>=born_at and g.night.active and g.glade.active

func contains(point:Vector2) -> bool:
	return point.distance_squared_to(p)<=rules.radius*rules.radius

func spin(g,point:Vector2):
	if not g.night.active or not g.glade.active or g.elapsed<rules.start: return
	p=point
	born_at=g.elapsed
	until=born_at+rules.duration
	caught_at=-INF
	count=0

func begin_step(g):
	count=0
	if until!=-INF and g.elapsed>=until: reset()

func catches(g,e) -> bool:
	return contains(e.p) and g.night.hammer.ordinary_runner(e)

# Apply the strongest slow to this step only. The original frost timer
# keeps running, so a runner leaving the patch can still be chilled.
func slow(g,e,speed):
	if not active(g) or not catches(g,e): return speed
	count+=1
	if caught_at==-INF:
		caught_at=g.elapsed
		g.night.recap.record(g,"web")
		g.play_fx("crack")
		g.fx("ring",e.p,g.MINT,0.22,e.r+8)
	return minf(speed,e.speed*rules.runner)

func defer_choices(g):
	return active(g) and g.elapsed-maxf(born_at,caught_at)<rules.grace
