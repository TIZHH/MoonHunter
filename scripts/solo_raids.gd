extends RefCounted

# The late encounters borrow slots from the regular clock. Each group owns
# only its marked targets, never the ordinary enemies that pass through it.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_raids.json"))
var acts=[preload("res://scripts/solo_line.gd").new(),
	preload("res://scripts/solo_gate.gd").new(),
	preload("res://scripts/solo_pursuit.gd").new()]
var rows=[]
var cursor=0
var act=null
var row={}
var age=0.0
var side=1
var units=[]
var state={}
var goal=1
var hint=""
var preview=false
var outcome=""
var until=0.0
var calm=0.0

func _init():
	for stage in acts.size():
		for event in acts[stage].rules.events:
			var entry=event.duplicate()
			entry.stage=stage
			rows.append(entry)

func reset(g):
	units.clear()
	act=null
	row={}
	state={}
	cursor=0
	while cursor<rows.size() and rows[cursor].at<g.elapsed-0.000001: cursor+=1
	preview=false
	outcome=""
	until=0.0
	calm=0.0

func busy():
	return act!=null or preview

func _next(g):
	if cursor>=rows.size(): return false
	return rows[cursor].at-g.elapsed<=rules.preview

func _position(g,p):
	var pos=g.bound(p)
	if pos.distance_squared_to(g.hero)<rules.safe_distance**2:
		var direction=signf(pos.x-g.hero.x)
		if direction==0: direction=side
		pos.x=g.hero.x+direction*rules.relocate
		if pos.x<g.FIELD.position.x or pos.x>g.FIELD.end.x: pos.x=g.hero.x-direction*rules.relocate
	return pos

func _create(g,role,p,mult):
	var d=g.night.director
	var saved=g.encounter_rng.state
	g.encounter_rng.seed=g.hunt_seed*1000003+int(row.at)*100+units.size()
	var e
	if role in d.ROLES: e=d.reinforce(g,role,p)
	else:
		e=g.spawn(0,p)
		g.night.creatures.assign(g,e,role,d.health_scale(g),d._speed(g))
		d._toughen(g,e)
	g.encounter_rng.state=saved
	e.hp*=mult
	e.maxhp=e.hp
	e.contact_after=g.elapsed+rules.contact_grace
	e.raid_index=units.size()
	units.append(e)
	return e

func spawn(g,role,p,mult=1.0):
	if units.size()>=rules.max_units or g.enemies.size()>=g.MOB_LIMIT-rules.reserve: return null
	return _create(g,role,_position(g,p),mult)

func _start(g,entry):
	row=entry
	act=acts[row.stage]
	age=maxf(0,g.elapsed-row.at)
	side=1 if g.hero.x<=g.FIELD.get_center().x else -1
	hint=row.tip
	goal=1
	state={}
	outcome=""
	preview=false
	act.begin(g,self)

func _release():
	for e in units:
		if e.get("raid_manual",false):
			e.windup=0.0
			e.charge=0.0
			e.push=Vector2.ZERO
			e.cd=maxf(e.cd,rules.contact_grace)
		for key in e.keys():
			if key.begins_with("raid_"): e.erase(key)
	units.clear()
	act=null
	state={}

func _finish(g,won):
	if won:
		g.night.loot.magnet()
		var refund=minf(rules.cooldown_refund,maxf(0,g.card_cd))
		g.card_cd=maxf(0,g.card_cd-refund)
		g.play_fx("ready")
		g.fx("ring",g.hero,g.MINT,0.4,78)
		outcome="达成   吸取蓝晶"
		if refund>0: outcome+="   E  -%.1fs"%refund
	else:
		outcome="时间到   继续战斗"
	until=g.elapsed+rules.result
	calm=g.elapsed+rules.breath if won else 0.0
	_release()

func tick(g,dt):
	var d=g.night.director
	if act==null:
		preview=false
		if not g.night.active or g.next_spawn!=d._due or not _next(g): return
		var entry=rows[cursor]
		if g.elapsed+0.000001<entry.at:
			preview=not g.night.king.active
			return
		cursor+=1
		if g.night.king.active or g.elapsed>=entry.at+entry.span or g.enemies.size()>=g.MOB_LIMIT-rules.reserve: return
		_start(g,entry)
		if units.is_empty():
			_release()
			return
	age=maxf(0,g.elapsed-row.at)
	act.tick(g,self,dt)
	var won=goal>0 and act.progress(g,self)>=goal
	if won or age>=row.span: _finish(g,won)

func _final_window(g):
	var d=g.night.director
	if g.elapsed<d._final(g): return false
	var t=fposmod(g.elapsed,d.rules.minute)
	for at in d.rules.final_offsets:
		if t>=at-rules.final.lead and t<at+rules.final.breath: return true
	return false

func reserves(g):
	return busy() or g.elapsed<calm or _final_window(g)

# Advance the real batch even on a pause so that a respite never ends
# with delayed spawns. Leave room for the native king and escort AI.
func replace_pack(g):
	var d=g.night.director
	if not reserves(g) or g.next_spawn!=d._due or g.elapsed+0.000001<d._due: return false
	if g.night.king.active or d.king_lead(g) or g.night.clash.active(): return false
	if act!=null and row.stage!=1:
		var band=rules.stages[row.stage]
		if d._batch%int(band.stride)==0 and g.enemies.size()<band.bound and not _final_window(g):
			d.pressure._add(g,int(band.fill),int(band.bound),false)
	d._advance(g)
	return true

# Reward a focussed kill by making its allies vulnerable. The king and
# the opening duels are singletons, so their scripted transitions stay intact.
func break_group(g,e):
	var group=e.get("star_group")
	if group==null or group.get("broken",false): return
	group.broken=true
	for peer in g.enemies:
		if peer.hp<=0 or not is_same(group,peer.get("star_group")): continue
		peer.weak=maxf(peer.weak,rules.final.expose)
		if peer.charge<=0 and peer.windup<=0 and not peer.has("clash_pair"):
			peer.bound_until=g.elapsed+rules.final.shock
		g.fx("ring",peer.p,g.MINT,0.42,peer.r+15)

const CLOCKS=["cd","shell_until","bow_rest","brace_until"]

# Store compact actor records. No shot, target, live AI or reference to
# another monster crosses a checkpoint. Rebuild generic attacks with a fresh tell.
func snapshot():
	if act==null: return {}
	var records=[]
	for e in units:
		var fields={}
		for key in e:
			if key.begins_with("raid_"): fields[str(key)]=e[key]
		var clocks={}
		for name in CLOCKS:
			if e.has(name): clocks[name]=e[name]
		records.append([e.get("species",e.k),e.p,maxf(0,e.hp),e.maxhp,e.speed,e.dir,
			maxf(0,e.weak),e.get("bound_until",0.0),e.contact_after,fields,clocks])
	return {"at":row.at,"side":side,"goal":goal,"units":records,"state":state}.duplicate(true)

func _plain(value,depth=0):
	if depth>5: return false
	if value is bool: return true
	if value is int or value is float: return is_finite(value) and absf(value)<=1000000
	if value is String: return value.length()<=80
	if value is Vector2: return value.is_finite() and value.length_squared()<1e8
	if value is Array:
		if value.size()>80: return false
		for v in value:
			if not _plain(v,depth+1): return false
		return true
	if value is Dictionary:
		if value.size()>80: return false
		for k in value:
			if not k is String or not _plain(value[k],depth+1): return false
		return true
	return false

func valid(g,elapsed,saved):
	if not saved is Dictionary: return false
	if saved.is_empty(): return true
	if not saved.has_all(["at","side","goal","units","state"]): return false
	if not saved.side is int or saved.side not in [-1,1]: return false
	if not saved.goal is int or saved.goal<1 or saved.goal>100: return false
	if not saved.state is Dictionary or not _plain(saved.state): return false
	if not saved.units is Array or saved.units.is_empty() or saved.units.size()>rules.max_units: return false
	var fields=[]
	for rec in saved.units:
		if not rec is Array or rec.size()!=11: return false
		if not rec[10] is Dictionary: return false
		for name in rec[10]:
			var time=rec[10][name]
			if name not in CLOCKS or not (time is int or time is float) or not is_finite(time) or absf(time)>1250: return false
		if rec[0] is int:
			if rec[0]<0 or rec[0]>=g.night.director.ROLES.size(): return false
		elif not rec[0] is String or not g.night.creatures.by_id.has(rec[0]) or rec[0]=="mouse": return false
		for i in [1,5]:
			if not rec[i] is Vector2 or not _plain(rec[i]): return false
		for i in [2,3,4,6,7,8]:
			if not (rec[i] is float or rec[i] is int) or not _plain(rec[i]) or rec[i]<0: return false
		if rec[2]>rec[3] or rec[3]<=0 or rec[3]>100000 or rec[4]>2000: return false
		if not rec[9] is Dictionary or not _plain(rec[9]) or rec[9].get("raid_index")!=fields.size(): return false
		for key in rec[9]:
			if not key.begins_with("raid_"): return false
		fields.append(rec[9])
	for entry in rows:
		if saved.at!=entry.at: continue
		if elapsed+0.000001<entry.at or elapsed>=entry.at+entry.span: return false
		if entry.stage==0 and saved.goal!=mini(int(entry.marks),saved.units.size()): return false
		if entry.stage==1 and saved.goal>entry.rows.size(): return false
		var formation=[]
		if entry.stage==0: formation=entry.units
		if entry.stage==2: formation=acts[2].rules.patterns[entry.kind]
		if not formation.is_empty() and saved.units.size()>formation.size(): return false
		var marked=0
		for i in saved.units.size():
			var role=saved.units[i][0]
			if role is int: role=g.night.director.ROLES[role]
			if role!=("runner" if entry.stage==1 else formation[i][0]): return false
			if role!="runner": marked+=1
		if entry.stage==2 and saved.goal!=marked: return false
		return acts[entry.stage].valid(entry,saved.state,fields)
	return false

func restore(g,saved):
	# Skip an already resolved wave, even if it ended on its first frame.
	while cursor<rows.size() and rows[cursor].at<=g.elapsed+0.000001: cursor+=1
	if saved.is_empty():
		preview=_next(g)
		return
	row=rows[cursor-1]
	act=acts[row.stage]
	age=maxf(0,g.elapsed-row.at)
	side=saved.side
	goal=saved.goal
	hint=row.tip
	state=saved.state.duplicate(true)
	for rec in saved.units:
		var role=g.night.director.ROLES[rec[0]] if rec[0] is int else rec[0]
		var e=_create(g,role,rec[1],1.0)
		e.hp=rec[2]
		e.maxhp=rec[3]
		e.speed=rec[4]
		e.dir=rec[5]
		e.weak=rec[6]
		e.bound_until=rec[7]
		e.contact_after=rec[8]
		e.merge(rec[9].duplicate(true),true)
		e.merge(rec[10],true)
		if e.hp<=0: g.enemies.pop_back()
