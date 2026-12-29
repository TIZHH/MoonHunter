extends RefCounted

# Night encounters allow only one lantern at a time. Follow its live target
# instead of keeping a second list of beams or rebuilding it every frame.
var lamp=null
var cut_at=-INF
var refunded_mask=-1
var notice=""
var relayed=false

func reset():
	lamp=null
	cut_at=-INF
	refunded_mask=-1
	notice=""
	relayed=false

func cancel(e):
	if is_same(e,lamp): lamp=null

func open(g,e) -> bool:
	if not g.night.active or e==null or not is_same(e,lamp): return false
	if e.hp<=0 or e.windup<=0 or not e.has("patient") or e.patient.hp<=0: return false
	var r=g.night.creatures.by_id.lantern
	var length=e.p.distance_to(e.patient.p)
	return length>2*r.margin and length<=r.reach

func defer_choices(g):
	return open(g,lamp) or g.elapsed-cut_at<g.night.creatures.by_id.lantern.breath

func begin(g,e,r):
	if not g.night.active: return
	lamp=e
	if e.has("lantern_intro") and not e.has("heal_duration"): e.windup=r.intro_windup
	e.heal_duration=e.windup
	cross(g,g.hero)

# Clip the movement to the bright middle of the beam, then test the closest
# approach on that interval. Rounded ends would reward brushing the patient.
func _point(a,b,start,finish,r):
	var length=a.distance_to(b)
	var axis=(b-a)/length
	var x=axis.dot(start-a)
	var dx=axis.dot(finish-start)
	var lo=0.0
	var hi=1.0
	if is_zero_approx(dx):
		if x<r.margin or x>length-r.margin: return null
	else:
		var t0=(r.margin-x)/dx
		var t1=(length-r.margin-x)/dx
		lo=maxf(0,minf(t0,t1))
		hi=minf(1,maxf(t0,t1))
		if lo>hi: return null
	var y=axis.cross(start-a)
	var dy=axis.cross(finish-start)
	var t=lo if is_zero_approx(dy) else clampf(-y/dy,lo,hi)
	if absf(y+t*dy)>r.width: return null
	return a+axis*(x+t*dx)

func on_link(g,point) -> bool:
	if not open(g,lamp): return false
	return _point(lamp.p,lamp.patient.p,point,point,g.night.creatures.by_id.lantern)!=null

func _tower(g):
	for z in g.zones:
		if z.k=="post" and z.get("night_tower",false) and z.t>0 and on_link(g,z.p):
			return z
	return null

func cross(g,start):
	if not open(g,lamp): return
	var r=g.night.creatures.by_id.lantern
	var e=lamp
	var patient=e.patient
	var target=patient.p
	var point=_point(e.p,target,start,g.hero,r)
	# A crossing hunter always takes priority, including a full dash past
	# the tower. Spend the link before either endpoint can die in a callback.
	var tower=_tower(g) if point==null else null
	if point==null and tower==null: return
	g.night.creatures.interrupt(g,e,g.MINT if tower==null else g.HUES[g.STAG])
	e.cd=r.cooldown
	cut_at=g.elapsed
	refunded_mask=-1
	relayed=tower!=null
	g.night.recap.record(g,"tower_cut" if tower!=null else "heal_cut")
	if tower!=null:
		notice="雷塔截流 · 两端放电"
		g.fx("tower_cut",tower.p,g.HUES[g.STAG],r.tower_flash,0,e.p,(target-e.p).angle(),e.p.distance_to(target))
		g.play_fx("zap")
		var amount=r.tower_damage*g.power
		g.damage(e,amount,false,g.STAG)
		if patient.hp>0: g.damage(patient,amount,false,g.STAG)
		return
	notice="已截断治疗"
	if g.card_cd>0:
		refunded_mask=g.current()
		g.card_cd=maxf(0,g.card_cd-r.refund)
		notice+=" · "+g.MASKS[refunded_mask]+(" E 就绪" if g.card_cd<=0 else " E 冷却 -%.1f 秒"%r.refund)
	g.fx("heal_cut",point,g.MINT,0.42,0,e.p,(target-e.p).angle(),e.p.distance_to(target))
	g.play_fx("split")
