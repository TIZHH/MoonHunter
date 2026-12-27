extends RefCounted

var p=Vector2.ZERO
var radius=0.0
var progress=0.0
var locked=false
var left=0.0
var hint=""
var owner=-1
var aligned=false

func clear():
	locked=false
	progress=0.0
	left=0.0
	hint=""
	aligned=false
	owner=-1

func begin(g,target):
	clear()
	var rule=g.bell_lanes.rules.star
	radius=rule.radius
	left=rule.track
	p=target
	_track(g)
	return rule.track+rule.lock

func _track(g):
	var decoy=g.live_decoy()
	p=g.hero if decoy==null else decoy.p
	owner=g.current() if decoy==null else decoy.mask
	aligned=p.distance_to(g.boss.p)<=radius+g.boss.r
	hint="已罩住守钟者 · 变红就离开" if aligned else "引星罩住守钟者 · 变红后撤离"
	if decoy!=null: hint="假身引星 · "+hint

func tick(g,dt):
	var rules=g.bell_lanes.rules
	left=maxf(0,left-dt)
	if not locked: _track(g)
	progress=1.0-left/(rules.star.lock if locked else rules.star.track)
	if left>0.000001: return false
	if not locked:
		locked=true
		left=rules.star.lock
		progress=0.0
		hint="离开红圈反击守钟者" if aligned else "落星锁定 · 离开红圈"
		g.play_fx("warning")
		return false
	g.fx("pulse",p,g.GOLD,0.32,radius)
	g.burst(p,g.FLAME,12)
	g.play_fx("boom")
	g.impact_time=maxf(g.impact_time,0.045)
	if p.distance_to(g.hero)<=radius:
		if g.invul<=0 and g.dash<=0: g.hurt("落星回响",p-g.hero)
	elif aligned:
		g.fx("note",g.boss.p,g.MINT,0.75,0,Vector2.ZERO,0,0,"落星反击")
		g.damage(g.boss,rules.backlash,false,owner)
		g.boss.weak=maxf(g.boss.weak,rules.weak_seconds)
	return true
