extends SceneTree
var g
var errors=0
func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		errors+=1
		printerr("FAIL ",msg)

func sample(mask,stage,walking):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt()
	g.wave=stage
	if stage==1: g.power=1.2
	g.hunt_seed=7385
	g.start_wave()
	var first=0
	var idle=0
	var longest=0
	var contacts=0
	var peak=0
	var kills=0
	for f in 60*30:
		if g.mode!="fight": break
		if walking:
			var dest=g.CENTER+Vector2(342,164)*Vector2.from_angle(f*0.014)
			g.walking=g.hero.direction_to(dest)
		if g.elapsed>2.5 and g.swap_cd<=0: g.switch_mask()
		g.step(1.0/60)
		if g.dealt[mask]>0 and not first: first=f+1
		if g.enemies.is_empty(): idle+=1
		else: idle=0
		longest=maxi(longest,idle)
		peak=maxi(peak,g.enemies.size())
		if f==119:
			contacts=8-g.hp
			kills=g.kills
	return [first,kills,contacts,longest,peak]

func first_volley(mask,stage):
	g.pair=[mask,(mask+1)%4]
	g.begin_hunt()
	g.wave=stage
	g.hunt_seed=7385
	g.power=1.2 if stage else 1.0
	g.start_wave()
	check(g.enemies.size()==6+stage,"original population")
	for e in g.enemies:
		check(g.FIELD.has_point(e.p) and e.p.distance_to(g.hero)>=179,"safe spawn")
	for i in 90:
		g.step(1.0/60)
		if g.combo>=1: g.attack_cd=10
		if g.combo>=1 and g.shots.is_empty(): break
	return [g.kills,g.combo_hits[mask]]

func contact_sweep(stage):
	var hits=[0,0,0,0]
	for mask in 4:
		for i in 16:
			g.pair=[mask,(mask+1)%4]
			g.begin_hunt()
			g.hunt_seed=7385
			g.wave=stage
			g.power=1.2 if stage else 1.0
			g.start_wave()
			g.walking=Vector2.from_angle(i*TAU/16)
			for frame in 90:
				g.step(1.0/60)
				if g.hp<8:
					check(frame>=75,"contact within 1.25 seconds")
					break
			if g.hp<8: hits[mask]+=1
	print("first 1.5 seconds contacts on 16 straight routes ",hits)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	print("stage, mask: still vs moving [first hit frame, 2s kills, 2s injuries, longest empty frames, peak mobs]")
	for stage in 2:
		for m in 4:
			var still=sample(m,stage,false)
			var moving=sample(m,stage,true)
			var volley=first_volley(m,stage)
			print(stage+1," ",g.MASKS[m]," ",still," ",moving," volley ",volley)
			check(still[0]>0 and still[0]<=36 and moving[0]>0 and moving[0]<=36,"early hit")
			check(still[2]==0 and moving[2]==0,"safe on both sample routes")
			check(still[3]<60 and moving[3]<60,"no long empty field")
			if m==g.STAG: check(volley[1]==2,"lightning chains twice")
			else: check(volley[0]>=2,"first attack catches pack")
			if m==g.WOLF: check(volley[1]==1,"first blast triggers shockwave")
		contact_sweep(stage)
	print("opening checks failed: ",errors)
	quit(1 if errors else 0)
