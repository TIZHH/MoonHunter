extends RefCounted

const Files=preload("res://scripts/hunt_save.gd")
const Build=preload("res://scripts/solo_build.gd")
const PLAYER=["hp","kills","elapsed","hero","card_cd","attack_cd"]
const TIMERS=["reload_left","rapid_left"]
const LEVEL=["level","xp","pending","gold"]

static func _wolf_state(g,d,build) -> bool:
	var primed=d.get("breach_primed",false)
	if not primed is bool or (primed and build.rank("breach")==0): return false
	var shell=d.get("casing")
	if shell!=null:
		if build.rank("crossfire")==0 or not shell is Vector2: return false
		if not shell.is_finite() or g.bound(shell)!=shell: return false
	var level=d.get("focus_level",0)
	var left=d.get("focus_left",0.0)
	if not level is int or level<0 or level>2: return false
	if not (left is int or left is float) or not is_finite(left) or left<0: return false
	if level==0: return left==0
	var r=g.firearm.rules
	var limit=maxf(r.mods.focus.hold,r.mods.focus.window+r.weapons[1].reload)
	return build.rank("focus")>0 and left>0 and left<=limit

static func valid(g,d) -> bool:
	if not d is Dictionary or d.get("format")!="solo-1": return false
	if not d.has_all(PLAYER) or not d.has_all(LEVEL) or not d.has_all(TIMERS): return false
	if not d.get("id") is int or d.id not in [0,1] or not d.get("rng") is int: return false
	if not d.get("build") is Dictionary or not g.night.loot.valid(d.get("loot")): return false
	var build=Build.new()
	if not build.restore(d.id,d.build) or d.build.pending!=-1: return false
	if not d.hero is Vector2 or not d.hero.is_finite() or g.bound(d.hero)!=d.hero: return false
	for k in LEVEL+["hp","kills","ammo","count"]:
		if not d.get(k) is int or d[k]<0 or d[k]>1000000: return false
	if d.level<1 or d.xp>=g.night.need(d.level) or d.hp<1 or d.hp>g.run_rules.life+build.stat("max_hp"): return false
	for k in TIMERS+["elapsed","card_cd","attack_cd"]:
		if not (d[k] is float or d[k] is int) or not is_finite(d[k]) or d[k]<0 or d[k]>g.night.rules.duration: return false
	if d.elapsed>=g.night.rules.duration: return false
	if d.has("surge"):
		if d.has("raid") or not g.night.director.surge.valid(g,d.elapsed,d.surge): return false
		if not d.surge.get("returned",false) is bool: return false
		if d.surge.get("returned",false):
			var director=g.night.director
			var event=director.surge.rules.events[d.surge.event]
			if d.elapsed+director.surge.EPS<event.at+event.span+director.pressure.rules.return_after: return false
	if d.has("raid") and not g.night.director.raids.valid(g,d.elapsed,d.raid): return false
	if d.has("pressure") and not g.night.director.pressure.valid(d.pressure): return false
	if d.has("opening") and not g.night.director.opening.valid(g,d.elapsed,d.opening): return false
	var wait=d.get("pick_wait",0.0)
	if not (wait is int or wait is float) or not is_finite(wait) or wait<0 or wait>g.run_rules.pick_gap+0.001: return false
	if not _wolf_state(g,d,build): return false
	if d.id==0: return d.ammo==0 and d.reload_left==0
	var cap=g.firearm.magazine_size(build)
	return d.ammo<=cap and (d.ammo==0)==(d.reload_left>0) and d.rapid_left==0

static func read(g) -> Dictionary:
	var d=Files.read_payload(g.save_path)
	return d if valid(g,d) else {}

static func write(g) -> bool:
	var w=g.firearm
	var d={"format":"solo-1","id":g.solo_id,"rng":g.solo_rng.state,
		"build":g.build.snapshot(),"loot":g.night.loot.snapshot(),"ammo":w.ammo,"count":w._count}
	for k in PLAYER: d[k]=g.get(k)
	for k in LEVEL: d[k]=g.night.get(k)
	for k in TIMERS: d[k]=w.get(k)
	if w.breach_primed: d.breach_primed=true
	if w.casing!=null: d.casing=w.casing
	if w.focus_level>0:
		d.focus_level=w.focus_level
		d.focus_left=w.focus_left
	if g.night.director.opening.active: d.opening=g.night.director.opening.snapshot(g)
	d.card_cd=maxf(0,d.card_cd)
	d.attack_cd=maxf(0,d.attack_cd)
	d.pick_wait=maxf(0,g.next_pick-g.elapsed)
	d.pressure=g.night.director.pressure.snapshot()
	if g.night.director.surge.row!=null:
		d.surge=g.night.director.surge.snapshot(g)
		if g.night.director.early_returns: d.surge.returned=true
	if g.night.director.raids.act!=null: d.raid=g.night.director.raids.snapshot()
	if not valid(g,d) or not Files.write_payload(g.save_path,d): return false
	g.checkpoint=d
	return true

static func clear_file(g):
	g.save_failed=not Files.write_payload(g.save_path,{})
	if not g.save_failed: g.checkpoint={}

static func resume(g,d):
	if not valid(g,d): return
	g.begin_run(d.id,int(d.build.seed))
	g.build.restore(d.id,d.build)
	g._refresh_stats()
	g.firearm.refresh(g)
	for k in PLAYER: g.set(k,d[k])
	for k in LEVEL: g.night.set(k,d[k])
	for k in TIMERS: g.firearm.set(k,d[k])
	g.firearm.ammo=d.ammo
	g.firearm._count=d.count
	g.firearm.breach_primed=d.get("breach_primed",false)
	g.firearm.casing=d.get("casing")
	g.firearm.focus_level=d.get("focus_level",0)
	g.firearm.focus_left=d.get("focus_left",0.0)
	g.solo_rng.state=d.rng
	g.survived=g.elapsed
	g.next_pick=g.elapsed+d.get("pick_wait",0.0)
	g.growth.night_level=d.level
	if g.elapsed>0:
		g.enemies.clear()
		g.invul=g.night.rules.resume_grace
		g.night.director.restore_clock(g,d.get("opening",{}))
		g.night.director.raids.restore(g,d.get("raid",{}))
		if d.has("surge"):
			g.night.director.surge.restore(g,d.surge)
			g.night.director.early_returns=d.surge.get("returned",false)
	if d.has("pressure"): g.night.director.pressure.restore(d.pressure)
	g.night.loot.restore(d.loot)
	g.autosave_at=(floori(g.elapsed/g.night.rules.interval)+1)*g.night.rules.interval
	g.night.resolve(g)
