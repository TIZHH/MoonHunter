extends RefCounted

# Count only members of this specific pack. Defeated bodies can leave the
# field immediately. Their references are held at most until the deadline.
const ROLES={"group":"pup","rate":"ward","focus":"guard"}
var mode=""
var event=-1
var targets=[]
var goal=0
var deadline=0.0
var tip=""
var until=0.0

func clear():
	mode=""
	event=-1
	targets.clear()
	tip=""
	until=0.0

func notice(g,text,span):
	tip=text
	until=g.elapsed+span

func begin(row,i,foes):
	mode=row.check
	event=i
	targets=foes
	deadline=row.at+row.seconds
	match mode:
		"group": goal=int(row.need)
		"rate": goal=targets.size()*targets[0].plates
		"focus": goal=row.hp

func progress(g):
	var value=0
	for e in targets:
		match mode:
			"group": value+=int(e.hp<=0)
			"rate": value+=int(g.swarm.rules.ward.plates)-(e.plates if e.hp>0 else 0)
			"focus": value+=e.maxhp-maxf(e.hp,0)
	return value

func tick(g):
	if mode=="": return
	var value=progress(g)
	var passed=value>=goal
	if not passed and g.elapsed<deadline: return
	var name={"group":"清群","rate":"连击","focus":"集火"}[mode]
	if not passed:
		match mode:
			"group": notice(g,"清群  %d / %d    试试穿透或弹射"%[value,goal],g.night.director.roster.tip_time)
			"rate": notice(g,"连击  %d / %d    连射和重击都能拆甲"%[value,goal],g.night.director.roster.tip_time)
			"focus": notice(g,"集火  %d%%    留 E 打金冠重甲"%floori(value*100.0/goal),g.night.director.roster.tip_time)
	else:
		g.night.loot.magnet()
		g.fx("ring",g.hero,g.MINT,0.38,78)
		g.play_fx("ready")
		notice(g,name+"达成   吸取场上蓝晶",g.night.director.roster.result_time)
	mode=""
	event=-1
	targets.clear()

func _panel(g,text,color,fraction):
	g.draw_rect(Rect2(382,643,516,54),Color("070e21ed"))
	g.mid(text,640,669,17,color,true)
	g.draw_rect(Rect2(407,680,466,6),Color("354361"))
	g.draw_rect(Rect2(407,680,466*clampf(fraction,0,1),6),color)
	return true

func draw(g):
	if mode=="":
		if tip=="" or until<=g.elapsed: return false
		g.draw_rect(Rect2(403,652,474,40),Color("070e21ed"))
		g.mid(tip,640,679,18,g.MINT,true)
		return true
	var value=progress(g)
	var label=""
	var color=g.MINT
	match mode:
		"group": label="清群    击杀影兽    %d / %d"%[mini(value,goal),goal]
		"rate":
			label="连击    拆掉甲片    %d / %d"%[value,goal]
			color=g.GOLD
		"focus":
			label="集火    击杀金冠重甲    %d%%"%floori(value*100.0/goal)
			color=Color("ffc494")
	return _panel(g,"%s       %ds"%[label,ceili(deadline-g.elapsed)],color,float(value)/goal)

func draw_boss(g,e):
	var action="绕背攻击"
	var color=g.GOLD
	match e.cap_state:
		"warn","leap":
			action="躲开红圈"
			color=Color("ff889a")
		"open":
			action="反击  %.1fs"%e.cap_left
			color=g.MINT
	var text="铁甲首领    %d%%      %s      %ds 后撤退"%[ceili(e.hp*100.0/e.maxhp),action,ceili(g.captain.rules.leave_at-g.elapsed)]
	return _panel(g,text,color,e.hp/e.maxhp)

# Save the test targets, never arbitrary combat dictionaries. When resumed
# a charging enemy must show a fresh warning before it can hurt the player.
func snapshot(g):
	if mode=="": return {}
	var rows=[]
	for e in targets:
		rows.append([g.bound(e.p),maxf(e.hp,0),e.get("plates",0),e.pattern,
			e.get("rest",0.0),maxf(e.weak,0.0)])
	return {"event":event,"rows":rows}

func valid(g,elapsed,d,rules):
	if not d is Dictionary: return false
	if d.is_empty(): return true
	if not d.get("event") is int or d.event<0 or d.event>=rules.events.size(): return false
	var row=rules.events[d.event]
	if not row.has("check") or elapsed<row.at or elapsed>row.at+row.seconds: return false
	var role=ROLES[row.check]
	var count=row.units[role]
	if d.event+1<rules.events.size():
		var follow=rules.events[d.event+1]
		if follow.get("follow")==row.check and elapsed>=follow.at: count+=follow.units[role]
	if not d.get("rows") is Array or d.rows.is_empty() or d.rows.size()>count: return false
	for i in d.rows.size():
		var entry=d.rows[i]
		var at=row.at if i<row.units[role] else rules.events[d.event+1].at
		var limit=row.get("hp",0)
		if role!="guard":
			var hp=g.swarm.rules[role].health
			limit=lerpf(hp[0],hp[1],at/g.swarm.rules.growth)
		if not entry is Array or entry.size()!=6: return false
		if not entry[0] is Vector2 or not entry[0].is_finite() or entry[0]!=g.bound(entry[0]): return false
		if not (entry[1] is float or entry[1] is int) or not is_finite(entry[1]) or entry[1]<0 or entry[1]>limit: return false
		if not entry[2] is int or entry[2]<0 or entry[2]>(g.swarm.rules.ward.plates if role=="ward" else 0): return false
		if not entry[3] is int or entry[3] not in [0,1]: return false
		for k in [4,5]:
			if not entry[k] is float or not is_finite(entry[k]) or entry[k]<0 or entry[k]>rules.ram_weak: return false
	return true

func restore(g,d,opening):
	if d.is_empty(): return
	var row=opening.rules.events[d.event]
	var role=ROLES[row.check]
	var state=g.encounter_rng.state
	var foes=[]
	for entry in d.rows:
		var source=row if foes.size()<row.units[role] else opening.rules.events[d.event+1]
		var e=opening._make(g,role,entry[0],source)
		e.pattern=entry[3]
		e.rest=entry[4]
		e.weak=entry[5]
		e.hp=entry[1]
		if role=="ward": e.plates=entry[2]
		if e.hp<=0: g.enemies.pop_back()
		foes.append(e)
	g.encounter_rng.state=state
	begin(row,d.event,foes)
	if role=="ward": goal=foes.size()*int(g.swarm.rules.ward.plates)
	if role=="pup" and opening.rules.events[opening.index].get("follow")!="group":
		goal=mini(goal,foes.size())
