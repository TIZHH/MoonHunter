extends SceneTree
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func setup_pair(card,mask,strong=false):
	g.pair=[(mask+1)%4,mask]
	g.begin_hunt()
	g.collection=[card,card]
	g.awake=0 if strong else -1
	g.enemies.clear()
	g.next_spawn=99
	g.attack_cd=90
	return g.spawn(g.BOSS,g.hero+Vector2(175,0))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for i in 4:
		for j in 4:
			if i==j: continue
			g.pair=[i,j]
			for n in 3:
				g.variant_index=n
				var c=g.starter()
				g.pair.reverse()
				var back=g.starter()
				check(c[1]==back[2] and c[2]==back[1],"starter order")
				g.pair.reverse()
	var e=setup_pair(g.WIND,g.FOX,true)
	var mob=g.spawn(3,g.hero+Vector2(180,0))
	g.switch_mask()
	check(e.weak>0 and mob.hp<64 and g.zones[0].k=="wind","pull before slash")
	e=setup_pair(g.THROW,g.FOX)
	g.switch_mask()
	check(e.hp<e.maxhp and g.hero==g.CENTER,"remote strike")
	e=setup_pair(g.ECHO,g.STAG,true)
	g.switch_mask()
	for i in 65: g.step(1.0/60)
	check(g.zones.size()==3,"triple posts")
	e=setup_pair(g.SHADE,g.CROW,true)
	g.switch_mask()
	check(g.zones[0].mask==g.FOX and g.zones[0].follow,"departing mask")
	e=setup_pair(g.FIRE,g.CROW,true)
	g.switch_mask()
	check(e.burn>0 and e.gen==2,"fire propagation")
	e=setup_pair(g.ICE,g.FOX,true)
	e.p=g.hero+Vector2(87,0)
	g.switch_mask()
	check(e.frost==1,"ice on entry")
	e=setup_pair(g.BAIT,g.WOLF,true)
	g.switch_mask()
	check(g.zones[0].k=="bait" and g.delayed.size()==1,"delayed bait")
	e=setup_pair(g.FUSE,g.CROW)
	g.switch_mask()
	check(e.mark>0 and e.stored>0,"fuse entry")
	var before=e.hp
	var stored=e.stored
	g.explode(e)
	check(is_equal_approx(before-e.hp,stored*0.30) and e.mark==0,"fuse damage")
	g.collection=[0,1,2]
	g.deck=[0,1,2]
	g.slot=0
	var actions=[]
	for i in 6:
		g.swap_cd=0
		var card=g.collection[g.deck[g.slot]]
		g.switch_mask()
		actions.append([g.current(),card])
	check(actions==[[1,0],[0,1],[1,2],[0,0],[1,1],[0,2]],"three-card rotation")
	g.pair=[0,1]
	g.deck=[0,1]
	g.collection=[0,1]
	g.awake=0
	var proposed=g.preview_chain(0)
	check(proposed.size()==6 and proposed[2]==[1,0,-1] and proposed[5]==[0,0,-1],"candidate appears twice in three-card cycle")
	check(g.deck==[0,1] and g.collection==[0,1] and g.awake==0,"hover does not edit active or awake cards")
	g.collection=[0,1,0,3]
	g.deck=[0,1,2,3]
	for i in 4:
		g.preview_slot=i
		proposed=g.preview_chain(7)
		check(proposed.size()==4 and proposed[i]==[g.pair[(i+1)%2],7,-1],"swap preview")
		check(proposed[(i+1)%4][2]==(i+1)%4,"unchanged identity")
	g.mode="reward"
	g.wave=4
	g.choices=[0,7,4]
	g.activate("take",0)
	check(g.deck==[0,1,2,3] and g.collection==[0,1,0,3,0],"reward to reserve only")
	for size in range(2,5):
		for pos in (4 if size==4 else 1):
			g.mode="reward"
			g.collection=[0,1,0,3]
			g.deck=range(size)
			g.preview_slot=pos
			g.awake=0
			var simulated=g.preview_chain(0)
			var copy=g.collection.size()
			var summary=g.draft_summary(0)
			check(summary.contains("觉醒")== (size==4 and pos==0),"awakening notice only on replacement")
			g.activate("take",0,true)
			var applied=g.preview_chain()
			for step in simulated.size():
				var expected=simulated[step].duplicate()
				if expected[2]==-1: expected[2]=copy
				check(applied[step]==expected,"preview and equipped sequence match")
			check(g.awake==0 and g.deck.has(0)==(size<4 or pos!=0),"same-name copy never steals awakening")
			if size==4 and pos==1:
				var uses=g.draft_uses(applied,0)
				check(uses.contains("赤狐 2 次") and uses.contains("霜鸦 1 次"),"duplicate card counts by mask")
	print("card checks failed: ",errors)
	quit(1 if errors else 0)
