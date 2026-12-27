extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/tow_assist.json"))
var target=null
var origin=Vector2.ZERO
var partner=-1
var left=0.0
var counters=0
var notice=""
var notice_left=0.0

func clear():
	target=null
	origin=Vector2.ZERO
	partner=-1
	left=0.0
	counters=0
	notice=""
	notice_left=0.0

func _can_steer(g):
	var t=g.tow
	return t.active and not t.latched and t.goal!=null and g.stage.warning

func can_wind(g):
	return _can_steer(g) and g.next_card()==g.WIND and g.hero.distance_to(g.tow.p)<=g.WIND_REACH and g.tow.p.distance_to(g.tow.goal)<=rules.steer_reach

func can_throw(g,point):
	return _can_steer(g) and g.next_card()==g.THROW and g.stage._inside(g,point) and g.tow.p.distance_to(point)<=rules.steer_reach

func cast(g,card,point):
	var from=g.tow.p
	var dest
	if card==g.WIND and can_wind(g):
		dest=g.tow.goal
	elif card==g.THROW and can_throw(g,point):
		dest=point
	else: return
	if not g.tow.steer(g,dest-from): return
	g.fx("sever",from,g.MINT,0.24,8,g.tow.p)
	g.fx("ring",g.tow.p,g.MINT,0.32,38)
	g.play_fx("pluck")

# Called only for a new freeze in the real lane pass. Ordinary frost hits,
# old freezes and enemies beyond the six available slots cannot arm a shot.
func frozen(g,e,safe):
	if not g.tow.active or target!=null or not g.tow.contains(e): return
	partner=g.tow.partner
	g.tow.clear()
	g.reversal.notice_left=0
	g.reversal.notice=""
	notice_left=rules.notice
	if not safe:
		partner=-1
		notice="绳上敌人冰封 · 下次先避潮"
		return
	target=e
	origin=g.hero
	left=rules.delay
	notice="拖网冰封 · "+g.MASKS[partner]+"准备反击"
	g.fx("ring",e.p,g.HUES[partner],left,42)
	g.fx("ring",origin,g.HUES[partner],left,28)
	g.play_fx("raise")

func tick(g,dt):
	notice_left=maxf(0.0,notice_left-dt)
	if target==null: return
	left=maxf(0.0,left-dt)
	if left>0: return
	var victim=target
	target=null
	if victim.hp<=0: victim=g.nearest(origin)
	if victim==null:
		notice="拖网冰封 · 敌人已清空"
		return
	counters+=1
	g.post_shot.fire(g,origin,partner,victim)
	g.impact_time=maxf(g.impact_time,0.035)
	notice=g.MASKS[partner]+"反击 · "+g.post_shot.rules[partner].name
	notice_left=rules.notice
