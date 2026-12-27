extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/puppeteer.json"))
var active=false
var phase="idle"
var index=0
var foe=null
var guards=[]
var dir=Vector2.RIGHT
var left=0.0
var duration=0.0
var progress=0.0
var owner=-1
var counters=0
var hint=""
var notice_left=0.0

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message
	notice_left=0.0

func _release():
	# These remain the original k=0 chasers and k=2 shooter. Remove only
	# the formation tags, never their damage, cooldown or elemental state.
	for e in guards: e.erase("paper_guard")
	guards.clear()
	if foe!=null: foe.erase("puppeteer")
	foe=null

func begin(enabled:bool):
	_release()
	_enter("idle",0.0,"")
	active=enabled
	index=0
	dir=Vector2.RIGHT
	owner=-1
	counters=0

func _spawn(g):
	var count=rules.distances.size()
	if g.enemies.size()+count>g.MOB_LIMIT: return
	dir=Vector2.RIGHT if g.hero.x<=g.CENTER.x else Vector2.LEFT
	var margin=Vector2.ONE*maxf(g.Book.balance.enemies[0].radius,g.Book.balance.enemies[2].radius)
	var state=g.encounter_rng.state
	for i in count:
		var master=i==count-1
		var e=g.spawn(2 if master else 0,g.hero+dir*rules.distances[i])
		e.p=e.p.clamp(g.FIELD.position+margin,g.FIELD.end-margin)
		e.hp=rules.hp if master else rules.guard_hp
		e.maxhp=e.hp
		e.dir=-dir
		# Persist the skin when the formation releases its combat flags.
		e.paper_actor=true
		if master:
			e.puppeteer=true
			foe=e
		else:
			e.paper_guard=true
			guards.append(e)
	g.encounter_rng.state=state
	owner=-1
	_enter("bind",rules.bind,"冻杀纸兵 · 或穿过纸兵击中牵偶师")
	g.fx("ring",foe.p,g.GOLD,0.28,foe.r+18)
	g.play_fx("raise")

func _frozen(g,e) -> bool:
	# A fox shatter consumes ice just before damage; growth.death uses
	# the same frame stamp for its ice burst.
	return e.ice>0 or e.get("growth_ice_at",-1)==g.elapsed

func protected(g,e) -> bool:
	if phase!="bind" or foe.hp<=0 or e.hp<=0 or _frozen(g,e): return false
	for guard in guards:
		if is_same(e,guard): return true
	return false

func protect(g,e,amount) -> float:
	if not protected(g,e): return amount
	var allowed=maxf(0.0,e.hp-rules.min_hp)
	if amount<allowed: return amount
	if allowed>0:
		g.fx("ring",e.p,g.GOLD,0.21,e.r+8)
		g.play_fx("pluck")
	return allowed

func _expose(e):
	if e.hp<=0: return
	e.weak=maxf(e.weak,rules.stun)
	e.push=Vector2.ZERO

func _break(g,mask,reason) -> bool:
	if phase!="bind": return false
	# Commit before returning to combat.damage. A lethal frozen guard
	# can then burst through the others without another protection pass.
	_enter("stun",rules.stun,reason+"断阵 · 趁易伤追击")
	owner=mask if mask>=0 else g.current()
	counters+=1
	_expose(foe)
	for e in guards:
		_expose(e)
		g.fx("sever",foe.p,g.HUES[owner],0.21,6,e.p)
	g.fx("interrupt",foe.p,g.MINT,0.27)
	g.burst(foe.p,g.GOLD,7)
	g.impact_time=maxf(g.impact_time,0.04)
	g.play_fx("crack")
	return true

func defeat(g,e,mask):
	if phase!="bind" or e.hp>0: return
	if is_same(foe,e):
		_break(g,mask,"击杀")
	elif _frozen(g,e):
		for guard in guards:
			if is_same(guard,e):
				_break(g,mask,"冻杀")
				return

func freeze(g,e,mask) -> bool:
	if phase!="bind" or not is_same(foe,e) or e.hp<=0 or e.ice<=0: return false
	return _break(g,mask,"冰封")

func pierce(g,mask) -> bool:
	if phase!="bind" or foe.hp<=0: return false
	return _break(g,mask,"贯穿")

func gust(g,origin:Vector2,reach:float,mask=-1) -> bool:
	if phase!="bind" or foe.hp<=0 or origin.distance_to(foe.p)>=reach: return false
	return _break(g,mask,"聚风")

func _finish(g):
	var message=""
	if phase=="bind":
		message="金线散开 · 追兵出击"
		for e in guards:
			if e.hp<=0 or e.hp>rules.min_hp: continue
			e.hp=maxf(e.hp,e.maxhp*rules.revive)
			g.fx("ring",e.p,g.GOLD,0.28,e.r+14)
			g.fx("note",e.p+Vector2(0,33 if e.p.y<153 else -35),g.GOLD,0.58,0,Vector2.ZERO,0,0,"回半血")
			message="残血纸兵回到半血 · 小心追击"
		g.play_fx("warning")
	_release()
	_enter("idle",0.0,message)
	if not message.is_empty(): notice_left=rules.notice

func tick(g,dt):
	if not active: return
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: hint=""
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	if phase=="bind":
		if foe.hp<=0:
			defeat(g,foe,g.current())
			return
		if foe.ice>0:
			freeze(g,foe,g.CROW)
			return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left<=0: _finish(g)
