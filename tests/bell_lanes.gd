extends SceneTree

var g
var lanes
var errors=0

func check(ok,reason):
	if ok: return
	printerr("FAIL ",reason)
	errors+=1

func setup(id):
	g.begin_hunt(true)
	g.bell_enabled=true
	g.road_flags=id
	g.wave=4
	g.start_wave()
	lanes=g.bell_lanes
	g.boss.pattern=2
	g.boss.cd=0

func escape_routes(id):
	setup(id)
	var axis=1 if id==1 else 0
	var count=int(lanes.rules.routes[id].lanes)
	var width=g.FIELD.size[axis]/count
	g.boss.hp=g.boss.maxhp*0.5
	for index in count:
		var point=g.CENTER
		point[axis]=g.FIELD.position[axis]+width*(index+0.5)
		g.hero=point
		lanes.begin(g,id,point)
		check(lanes.rects.size()==2 and not lanes.escaped,"half health locks two strips")
		if lanes.rects.size()!=2: continue
		var a=lanes.rects[0]
		var b=lanes.rects[1]
		check(lanes.preview(g,id,point)==a and lanes.preview(g,id,b.get_center())==b,"preview matches both lanes")
		check(lanes.preview(g,id,a.position)==a,"fractional boundary matches preview")
		check(lanes.id==id and lanes.warning and lanes.rects[0]==a and lanes.rects[1]==b,"preview does not change lock")
		check(a.has_point(point) and absf(a.position[axis]-b.position[axis])>=1.99*width,"separate lanes")
		var escape=point
		escape[axis]+=width if index<count-1 else -width
		check(g.FIELD.has_point(escape) and not b.has_point(escape),"adjacent safe lane")
		check(g.hunter.walk_speed*(lanes.windup-lanes.rules.reaction_time)>width,"outer edge escapable without dash")
		g.hero=b.get_center()
		lanes.tick(g,0.01)
		check(not lanes.escaped,"second lane also dangerous")
	g.hero=g.FIELD.end
	lanes.begin(g,id,g.hero)
	check(not lanes.escaped,"bottom right boundary included")
	g.hero=g.FIELD.position
	lanes.begin(g,id,g.hero)
	g.boss.p=lanes.rects[0].end
	g.hero=g.boss.p
	lanes.tick(g,0.01)
	check(lanes.escaped and not lanes.resonant,"shared boundary belongs to one lane")
	lanes.clear()
	check(lanes.id==0 and lanes.rects.is_empty() and not lanes.warning and lanes.hint=="","clear transient state")

func punish(id):
	setup(id)
	# The keeper locks the bait on the opposite side, in its own lane.
	g.hero=g.FIELD.position+Vector2(80,50)
	g.boss.p=g.FIELD.end-Vector2(80,50)
	var target=g.boss.p-Vector2(45,26)
	g.update_enemy(g.boss,0.01,target)
	check(lanes.id==id and g.boss.lured and lanes.warning and lanes.resonant and lanes.escaped,"third move takes bait")
	var original=g.boss.hp
	var wait=lanes.windup
	g.update_enemy(g.boss,wait*0.5,null)
	check(lanes.progress>0 and lanes.progress<1 and g.boss.hp==original,"warning cannot hit")
	g.exchange_decks()
	g.update_enemy(g.boss,wait*0.5,null)
	check(g.hp==8 and g.boss.hp==original-lanes.rules.backlash and g.dealt[g.FOX]==lanes.rules.backlash,"counter credited at impact")
	check(g.boss.weak>0 and g.boss.push==Vector2.ZERO and g.boss.ice<=0 and g.boss.burn<=0,"keeper vulnerable and unmoved")
	check(not lanes.warning and lanes.id==id and g.boss.pattern==3 and g.shots.is_empty(),"single release without radial attack")
	g.hero=target
	g.tick_bell(g.boss,lanes.rules.duration+0.01)
	check(g.hp==8 and lanes.id==0 and g.bell_kind==0,"no hits in afterglow")

func stand(id):
	setup(id)
	g.boss.p=g.hero
	lanes.begin(g,id,g.hero)
	var point=g.hero
	lanes.tick(g,lanes.windup)
	check(g.hp==7 and g.boss.hp==g.boss.maxhp and g.boss.weak==0,"staying inside denies backlash")
	check((g.hero!=point)==(id==1),"only tide pushes")
	g.invul=0
	lanes.tick(g,0.1)
	check(g.hp==7,"no repeat damage")
	lanes.begin(g,id,g.hero)
	g.do_dash()
	lanes.tick(g,lanes.windup)
	check(g.hp==7 and g.boss.weak==0,"dash in lane avoids damage without counter")
	g.start_wave()
	check(lanes.id==0 and not lanes.resonant and not lanes.escaped,"wave reset")

func elements(id):
	setup(id)
	var center=g.FIELD.position+Vector2(65,60)
	g.boss.p=g.FIELD.end-Vector2(65,60)
	var limit=int(lanes.rules.foe_limit)
	var mobs=[]
	for i in limit+1: mobs.append(g.spawn(0,center+Vector2(i,0)))
	lanes.begin(g,id,center)
	lanes.tick(g,lanes.windup+lanes.rules.duration+0.1)
	var changed=0
	for e in mobs:
		var affected=(e.ice>0 and e.push!=Vector2.ZERO) if id==1 else (e.burn>0 and e.fire_owner==g.current())
		if affected: changed+=1
	check(changed==limit and lanes.id==0 and g.boss.weak==0,"bounded elemental pulse across a long frame")
	setup(id)
	var source=g.spawn(0,center)
	var other=g.spawn(0,center+Vector2(15,15))
	g.boss.p=g.FIELD.end-Vector2(65,60)
	if id==1: g.ignite(source)
	else: g.chill(source,3)
	lanes.begin(g,id,center)
	lanes.tick(g,lanes.windup)
	check(other.ice>0 if id==1 else other.hp<other.maxhp,"existing ice and fire reactions")

func _initialize():
	g=load("res://scripts/combat.gd").new()
	for id in [1,2]:
		escape_routes(id)
		punish(id)
		stand(id)
		elements(id)
	g.free()
	print("Bell lane failures: ",errors)
	quit(1 if errors else 0)
