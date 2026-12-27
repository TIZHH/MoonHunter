extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/wall_echo.json"))
var points:Array[Vector2]=[]
var count:int:
	get: return points.size()
var returned=0
var owner=-1
var notice=""
var notice_left=0.0

func clear():
	points.clear()
	returned=0
	owner=-1
	notice=""
	notice_left=0

func finish(g):
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if b.mask==-1 and b.has("alley_event"): g.shots.remove_at(i)
	points.clear()
	g.rubble.clear()

func catch_shot(g,b):
	if b.get("alley_event",-1)!=g.alley.index or returned>0 or count>=rules.capacity: return
	points.append(b.p)
	g.fx("ring",b.p,g.MINT,0.19,29)
	if count==1: g.play_fx("ready")

func stored_at(g,i):
	var f=g.alley
	var side=signf(f.wall.x-f.source.x)
	var rack=f.gap+Vector2(side*(f.rules.half+14),12*(i-0.5*(count-1)))
	var t=1.0 if g.subtle else clampf(f.progress*8,0,1)
	return points[i].lerp(rack,t)

func release(g):
	var k=g.rubble
	if not k.pending or k.event!=g.alley.index or count==0 or returned>0: return
	if g.boss==null or g.boss.hp<=0 or not is_same(g.alley.foe,g.boss): return
	# Only the stored fan shots are returned. The reserve technique and
	# form impact still resolve separately, even if this hit is lethal.
	returned=count
	owner=k.owner
	var hue=g.HUES[owner]
	for i in returned:
		var p=stored_at(g,i)
		var q=g.boss.p+Vector2.UP*(i-(returned-1)*0.5)*9
		g.fx("wall_return",p,hue,0.32,(i-(returned-1)*0.5),q)
	points.clear()
	var power=g.power if owner==g.current() else g.other_power
	var hp=g.boss.hp
	g.damage(g.boss,rules.damage*returned*power,false,owner)
	notice="截弹反击 ×%d  −%d · %s追击"%[returned,roundi(hp-maxf(g.boss.hp,0)),g.MASKS[k.partner]]
	notice_left=rules.notice
	g.impact_time=maxf(g.impact_time,0.055)
	g.burst(g.boss.p,hue,9)
	g.play_fx("parry")
