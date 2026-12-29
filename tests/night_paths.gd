extends "res://tests/night_weapons.gd"

func draft():
	arena(g.CROW,g.WOLF)
	var n=g.night
	var seen={}
	var last=[]
	var sequence=[]
	for level in range(2,20):
		var row=n.stat_draft.choices(level)
		sequence.append(row.duplicate())
		check(row.size()==3 and row[0]!=row[1] and row[0]!=row[2] and row[1]!=row[2],"unique stat options")
		check(0 in row or 1 in row or 4 in row,"each row contains offense")
		for id in row: seen[id]=true
		row.sort()
		check(row!=last,"no repeated triple")
		last=row
		if (level-1)%4==0:
			check(seen.size()==10,"all stats available every block")
			seen.clear()
	var untouched=n.loot.snapshot()
	n.stat_draft.begin(g.hunt_seed+1)
	check(n.stat_draft.choices(2)!=sequence[0] or n.stat_draft.choices(3)!=sequence[1],"new seed changes draft")
	n.stat_draft.begin(g.hunt_seed)
	n.add_xp(g,n.need(1)+n.need(2)+n.need(3))
	n.resolve(g)
	for i in 3:
		check(n.stat_offers==sequence[i] and n.pending==3-i,"queued stat order")
		key(KEY_LEFT)
		check(n.focus==2,"arrow wraps")
		var stat=n.stat_offers[2]
		var old=f.stats[stat]
		key(KEY_ENTER)
		check(f.stats[stat]==old+1,"select by slot")
	check(g.mode=="fight" and n.loot.snapshot()==untouched,"draft isolated from drops")
	var saved=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,saved),"checkpoint valid")
	g.new_hunt(true)
	n.restore(g,saved)
	for i in range(3,sequence.size()): check(n.stat_draft.choices(i+2)==sequence[i],"replay from level")
	print("stat draft ",sequence.slice(0,4))

func branches():
	arena(g.CROW,g.STAG)
	var n=g.night
	var tree=g.growth
	for mask in g.pair:
		check(tree.options(mask).size()==10,"ten independent choices")
		study(mask,[6])
	level_to(5)
	var before=g.RunSave.snapshot(g)
	var offer=n.draft.choices(g)
	g.new_hunt(true)
	n.restore(g,before)
	n.add_gold(g)
	n.resolve(g)
	check(f.offers==offer and offer.size()==3,"same gold after load")
	for mask in g.pair:
		for id in tree.SHAPES:
			check(id in tree.options(mask),"all shapes available at level 5 after one passive")
		check(offer.any(func(x):return x[0]==mask and tree.is_shape(x[1])),"shape guarantee for each mask")
	check(offer.any(func(x):return not tree.is_shape(x[1])),"still offers a passive")
	key(KEY_LEFT)
	check(f.focus==2,"wrap to third offer")
	await snap("n130_three")
	key(KEY_V)
	var trial=g.trial_room
	var picked=offer[2]
	check(picked[1] in trial.growth.owned[picked[0]] and picked[1] not in tree.owned[picked[0]],"isolated preview")
	key(KEY_E)
	trial.step(DT)
	await snap("n130_preview")
	key(KEY_ESCAPE)
	key(KEY_3)
	check(picked[1] in tree.owned[picked[0]],"third shortcut")
	var early=g.RunSave.snapshot(g)
	var path="res://.build/night132-forms.dat"
	check(g.RunSave.write(g,path,early),"write level 5 form after one passive")
	var loaded=g.RunSave.read(g,path)
	check(loaded==early,"read early form checkpoint")
	if loaded.is_empty(): return
	var next=n.draft.choices(g)
	g.new_hunt(true)
	n.restore(g,loaded)
	check(tree.owned==early.owned and n.draft.choices(g)==next,"replay next offer after early form")
	for id in [12,13]:
		early.owned[g.CROW]=[5,id]
		check(g.RunSave.valid(g,early),"one passive unlocks new form at level 5")
		for bad in [[id],[id,5]]:
			early.owned[g.CROW]=bad
			check(not g.RunSave.valid(g,early),"reject missing or late passive on this mask")
	level_to(12)
	for mask in g.pair:
		while not tree.options(mask).is_empty():
			if not tree.take(mask,tree.options(mask).front()): break
		check(tree.learned(mask)==5 and tree.owned[mask].size()==6,"five passives plus one shape")
	key(KEY_ESCAPE)
	await snap("n130_mixed")
	key(KEY_ESCAPE)
	var saved=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,saved),"valid mixed save")
	g.new_hunt(true)
	n.restore(g,saved)
	check(tree.owned==saved.owned and tree.options(g.CROW).is_empty(),"mixed build loaded")
	for id in [12,13]:
		saved.owned[g.CROW]=[1,5,id,6,7,8]
		check(g.RunSave.valid(g,saved),"new form alongside five passives")
		for other in tree.SHAPES:
			saved.owned[g.CROW]=[1,5,id,other]
			check(not g.RunSave.valid(g,saved),"reject multiple or duplicate forms")
	for bad in [[1,2,5,6,7,8],[1,5,0,4],[5,5],[1,2,14]]:
		saved.owned[g.CROW]=bad
		check(not g.RunSave.valid(g,saved),"invalid tree "+str(bad))

func study(mask,ids):
	for id in ids: check(g.growth.take(mask,id),"learn "+str([mask,id]))

func frost():
	arena(g.CROW,g.WOLF)
	study(g.CROW,[5,6,7])
	study(g.WOLF,[5])
	var paths=g.night.paths
	var target=dummy(330)
	var interval=g.weapon(g.CROW).interval
	var slow=g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	key(KEY_E)
	check(paths.rapid==3 and slow==interval,"manual cast primes three shots")
	for i in 35: g.update_shots(DT)
	check(target.burn<=0 and g.bond.count==1,"pre-cast arrow does not spend reserve")
	await snap("n130_rapid")
	var fast=g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	for i in 35: g.update_shots(DT)
	check(fast==interval*0.5 and paths.rapid==2,"fast bow")
	check(g.traits.progress(g)==1 and g.bond.count==2 and not g.bond.ready and target.burn>0,"extra aid fills bow without charging dash")
	shoot()
	check(paths.arrows.size()==1 and g.bond.count==3 and g.traits.progress(g)==0,"one follow-up")
	var hp=target.hp
	for i in 30: paths.tick(g,DT)
	check(hp-target.hp==15 and paths.arrows.is_empty() and g.bond.count==3,"follow-up does not loop")
	shoot()
	check(g.bond.ready and g.bond.count==0 and paths.rapid==0,"ordinary fourth aid still works")
	g.entry(g.CROW,g.hero,Vector2.RIGHT,g.hero,0.6,g.ECHO)
	check(paths.rapid==0,"echo cannot rearm")
	g.card_cd=0
	key(KEY_E)
	key(KEY_Q)
	check(paths.shells==0 and paths.rapid==3,"Q never casts or spends the other hand")

func fire():
	arena(g.WOLF,g.CROW)
	study(g.WOLF,[5,6,7])
	study(g.CROW,[5])
	var e=dummy(410)
	g.ignite(e)
	var paths=g.night.paths
	var base=g.weapon(g.WOLF)
	key(KEY_E)
	check(paths.shells==2 and is_equal_approx(g.next_weapon().reach,base.reach*1.5) and g.next_weapon().spread<base.spread,"tight shot, extended range")
	g.manual=true
	g.cursor=e.p
	g.attack(g.WOLF,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	for i in 16: g.update_shots(DT)
	await snap("n130_choke")
	for i in 32: g.update_shots(DT)
	check(e.hp==169 and e.frost>0 and paths.shells==2,"20 extra on first burning hit, ice aid reloads once")
	shoot()
	shoot()
	check(not g.next_weapon().get("tight",false) and paths.shells==0,"revert to spread")
	g.card_cd=0
	key(KEY_E)
	var hp=e.hp
	shoot()
	check(g.bond.count==0 and g.bond.ready and hp-e.hp==36,"E and normal aid coincide exactly once each")

func blade():
	arena(g.FOX,g.CROW)
	study(g.FOX,[5,6,7])
	study(g.CROW,[5])
	var a=dummy(45)
	var b=dummy(84)
	var c=dummy(133)
	g.dash_cd=1.5
	key(KEY_E)
	check(g.dash_cd==0,"refresh dash")
	g.dash_cd=1.5
	shoot()
	check(is_equal_approx(g.dash_cd,0.5),"aid reduces dash by one second")
	g.dash_cd=0
	g.attack_cd=INF
	g.look=Vector2.RIGHT
	for e in [a,b,c]:
		e.push=Vector2.ZERO
		e.bound_until=INF
	var hp=[a.hp,b.hp,c.hp]
	key(KEY_SPACE)
	frames(10)
	check(hp[0]-a.hp==30 and hp[1]-b.hp==30 and hp[2]==c.hp,"double cut on two targets only")
	check(not g.night.paths.double_cut,"single empowered dash")

func towers():
	arena(g.STAG,g.CROW)
	study(g.STAG,[5,6,7])
	study(g.CROW,[5])
	var origin=g.hero
	var target=dummy(145)
	var more=[dummy(160,10),dummy(175),dummy(190)]
	key(KEY_E)
	g.update_zones(DT)
	var tower=g.zones.front()
	check(is_equal_approx(tower.cd,0.73/1.5),"faster tower")
	var cd=tower.cd
	var hp=target.hp
	g.cursor=target.p
	shoot()
	check(hp-target.hp==30 and tower.cd==cd and target.frost>0,"E aid calls one immediate independent shot")
	g.hero+=Vector2(345,0)
	g.card_cd=0
	key(KEY_E)
	g.hero+=Vector2(-170,90)
	var th=g.night.thunder
	hp=target.hp
	th.tick_wire(g,DT)
	check(hp-target.hp==9 and more[2].hp==194,"wire hits at most three")
	key(KEY_Q)
	await snap("n130_wire")
	for i in 41: th.tick_wire(g,DT)
	check(hp-target.hp==9,"no double pulse")
	th.tick_wire(g,DT)
	check(hp-target.hp==18,"wire persists in reserve")
	tower.t=0
	g.update_zones(DT)
	hp=target.hp
	th.tick_wire(g,1.0)
	check(target.hp==hp and th._wire_a==null,"wire ends with tower")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	draft()
	await branches()
	await frost()
	await fire()
	blade()
	await towers()
	print("night paths failures: ",errors)
	quit(int(errors>0))
