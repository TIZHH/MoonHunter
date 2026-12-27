extends SceneTree

var g
var errors=0
func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		errors+=1
		if errors<=8: printerr("FAIL ",message)

func formations():
	var orders={}
	for bits in 16:
		g.hunt_seed=bits<<8
		var itinerary=[]
		for w in 4:
			g.wave=w
			g.start_wave()
			var order=g.raid_order()
			itinerary.append_array(order)
			var state=g.encounter_rng.state
			var report=g.scout_report()
			check(g.encounter_rng.state==state,"no RNG use in scouting")
			check(order.size()==g.RAID_TIMES[w].size(),"timetable")
			for i in order.size():
				g.elapsed=g.RAID_TIMES[w][i]
				g.direct_wave(0)
				check(g.raid.style==order[i] and report.split("  →  ")[i]==g.RAID_LABELS[g.raid.style],"scout matches dispatch")
				g.direct_wave(g.TELEGRAPH)
			g.start_wave()
			check(order==g.raid_order(),"replay formation order")
		orders[str(itinerary)]=true
	check(orders.size()==16,"distinct itineraries")
	var min_gap=INF
	var min_spawn=INF
	var min_count=10
	for style in [4,5]:
		for x in 13:
			for y in 7:
				g.hero=g.FIELD.position+g.FIELD.size*Vector2(x/12.0,y/6.0)
				g.enemies.clear()
				g.raid=g.plan_raid(style)
				check(g.FIELD.has_point(g.raid.opening),"gap inside field")
				check(g.hero.distance_to(g.raid.opening)<g.TELEGRAPH*230+0.145*(930-230),"gap within one dash plus walk")
				var kinds=[0,0,0,0]
				for mark in g.raid.entries:
					kinds[mark[1]]+=1
					check(g.FIELD.has_point(mark[0]),"new mark in field")
					min_gap=minf(min_gap,mark[0].distance_to(g.raid.opening))
				check(kinds==([8,2,0,0] if style==4 else [8,0,0,2]),"same enemy mix")
				g.direct_wave(g.TELEGRAPH)
				min_count=mini(min_count,g.enemies.size())
				for e in g.enemies: min_spawn=minf(min_spawn,e.p.distance_to(g.hero))
	check(min_gap>120 and min_spawn>=160 and min_count>=5,"safe gap and useful formation")
	print("16 itineraries / 182 positions, gap ",min_gap," spawn ",min_spawn," count ",min_count)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.begin_hunt()
	g.road_flags=0 # Forest raid formations only. The other roads have their own timeline.
	g.ferry_enabled=false
	formations()
	for wave in 4:
		g.wave=wave
		g.start_wave()
		for i in g.RAID_TIMES[wave].size():
			g.enemies.clear()
			g.hero=g.CENTER
			g.elapsed=g.RAID_TIMES[wave][i]
			g.direct_wave(0)
			check(not g.raid.is_empty() and g.enemies.is_empty(),"announce before spawn")
			var marks=g.raid.entries
			var gap=g.raid.opening
			var capture=g.raid.style==g.BANNER
			for m in marks:
				check(g.FIELD.has_point(m[0]),"in bounds")
				if gap!=Vector2.ZERO: check(m[0].distance_to(gap)>120,"formation gap")
			g.hero=marks[0][0]
			g.direct_wave(g.TELEGRAPH)
			check(g.raid.is_empty() and g.enemies.is_empty()==capture,"dispatch or capture")
			if capture: check(g.banner_won,"occupying the banner cancels the formation")
			for e in g.enemies: check(e.p.distance_to(g.hero)>=160,"avoid player")
	g.start_wave()
	g.raid=g.plan_raid(3)
	g.wave=4
	g.start_wave()
	check(g.raid.is_empty(),"reset")
	g.direct_wave(2)
	check(g.raid.is_empty(),"boss stage")
	seed(117)
	var expected=randf()
	seed(117)
	g.burst(g.hero,g.WHITE,30)
	check(randf()==expected,"visual rng isolation")
	g.wave=3
	g.start_wave()
	g.enemies.clear()
	for i in g.MOB_LIMIT-1: g.spawn(0,g.CENTER+Vector2.from_angle(i*0.8)*180)
	g.spawn_pack()
	g.raid=g.plan_raid(3)
	g.direct_wave(2)
	check(g.enemies.size()==g.MOB_LIMIT,"population cap")
	var samples=[]
	for i in 120:
		var before=Time.get_ticks_usec()
		g.invul=1
		g.attack_cd=1
		g.step(1.0/60)
		samples.append(Time.get_ticks_usec()-before)
	samples.sort()
	print("72 enemies simulation only, median/p95 us ",samples[60],"/",samples[114])
	print("wave checks failed: ",errors)
	quit(1 if errors else 0)
