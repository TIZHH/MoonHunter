extends "res://tests/tide_sail_play.gd"

var h

func bind_priest():
	h=g.hunt
	f=h.lantern
	check(g.mode=="fight" and h.route==1 and h.active() and h.links.size()==3 and not g.star.active and not g.hunt.briar.opened,"priest only")
	check(f.count==0 and h.ward==180 and f.steals==0 and h.relights==0,"no lights on entry")

func camp_priest():
	g.new_hunt()
	g.hunt_seed=8905
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty(),"empty opening")
	for act in 2:
		for t in g.free_build.rules.rewards[act]:
			g.elapsed=t-0.001
			frames(1)
			check(g.mode=="growth","early growth")
			key(KEY_2 if act==0 and t<10 else KEY_1)
		finish_act()
		if act==0: key(KEY_ENTER)
	for i in 3: key(KEY_G)
	check(g.hunt.route==1 and g.free_road_name()=="提灯祭司","choose priest")
	await snap("wl_camp")
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and g.hunt.route==1 and g.growth.FOCUSED in g.growth.owned[g.CROW],"restore priest and focused shot")
	key(KEY_ENTER)
	bind_priest()

func replay():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	bind_priest()

func double_shot(swap=false):
	g.manual=true
	g.cursor=h.foe.p
	frames(9)
	if swap: key(KEY_Q)
	else: await snap("wl_gold")
	for i in 70:
		if f.count: break
		frames(1)
	print("pierce ",g.elapsed," swap ",swap," lights ",f.count," owner ",f.owner," sub ",f.partner)
	check(f.count==2 and f.owner==g.CROW and f.partner==g.FOX and h.ward==0,"one piercing arrow borrows both lamps")
	g.manual=false

func active():
	await camp_priest()
	await double_shot()
	frames(19)
	await snap("wl_held")
	var hp=h.foe.hp
	key(KEY_E)
	print("E ",g.elapsed," priest damage ",hp-h.foe.hp," guards ",f.hits," charges ",f.count)
	check(f.fired==1 and f.count==0 and h.foe.hp<hp and g.free_build.casts==1,"firing uses regular main skill")
	check(f.hits>0,"real route hits an escort")
	frames(4)
	await snap("wl_return")
	key(KEY_Q)
	check(g.current()==g.FOX and g.card_cd==0 and g.other_card_cd>0,"separate cooldowns")
	frames(35)
	check(f.fired==1 and g.free_build.casts==1,"echo no second lamp cast")
	await snap("wl_after")

func shield():
	replay()
	g.subtle=true
	await double_shot()
	g.attack_cd=INF
	# Retain the caster's real five-shot volley and isolate the line of fire.
	g.enemies=[h.foe]
	g.next_spawn=INF
	g.shots.clear()
	for i in 260:
		if f.blocks>0: break
		frames(1)
	print("shield at ",g.elapsed," blocks ",f.blocks," hp ",g.hp," left ",f.count)
	check(f.blocks>0 and g.hp==8 and g.free_build.casts==0,"intercepts priest volley")
	await snap("wl_block")
	if f.count==1:
		var hp=h.foe.hp
		var dealt=g.dealt[g.FOX]
		key(KEY_E)
		print("single lamp: total ",hp-h.foe.hp," fox ",g.dealt[g.FOX]-dealt," silence ",h.silence," distance ",g.hero.distance_to(h.foe.p))
		check(f.fired==1 and g.dealt[g.FOX]-dealt==f.rules.masks[g.FOX].priest,"spend remaining light")
		g.attack_cd=INF
		frames(67,h.foe.p.direction_to(g.hero))
	for i in 360:
		if h.relights>0: break
		frames(1,h.foe.p.direction_to(g.hero) if g.hero.distance_to(h.foe.p)<270 else Vector2.ZERO)
	print("next shield ",g.elapsed," guards ",h.links.size()," ward ",h.ward)
	check(h.relights==1 and h.links.size()>=2 and h.ward==g.Hunt.SHIELD,"second telegraph relights lanterns")
	await snap("wl_relight")
	g.elapsed=13.999
	frames(1)
	check(g.mode=="growth","priest draft")
	key(KEY_1)
	finish_act()
	key(KEY_ENTER)
	check(g.wave==3 and not g.hunt.active() and not g.hunt.lantern.count and g.hunt.lantern.steals==0,"return to ordinary wave")

func shapes(mask,id):
	g.new_hunt()
	g.hunt_seed=8905
	g.pair=[mask,(mask+1)%4]
	for i in 2: g.free_build.advance()
	g.wave=2
	g.free_build.roads[2]=3
	g.growth.take(mask,id)
	g.launch_wave()
	bind_priest()
	# Use the opening formation with no unrelated targets to absorb a pellet.
	g.enemies=h.links.duplicate()
	g.enemies.append(h.foe)
	g.next_spawn=INF
	g.manual=true
	g.cursor=h.foe.p
	if mask==g.FOX: g.hero=h.links[1].p
	elif mask==g.WOLF and id==0: g.cursor=h.links[1].p.lerp(h.links[2].p,0.5)
	elif mask==g.STAG: g.cursor=h.links[1].p
	frames(1)
	g.attack_cd=INF
	frames(41)
	print("formation ",g.growth.card(mask,id).name," lamps ",f.count)
	check(f.steals==1 and f.count==2 and f.owner==mask,"shape "+g.growth.card(mask,id).name)
	g.manual=false
	var reserve=f.partner
	var prior=g.dealt[reserve]
	key(KEY_E)
	check(f.fired==1 and g.dealt[reserve]>prior and g.free_build.casts==1,"counter and main "+g.MASKS[mask])

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/lantern-"+DisplayServer.get_name()+".dat"
	await active()
	replay()
	await double_shot(true)
	check(g.current()==g.FOX and g.free_build.casts==0,"switch while arrow flies")
	# With the priest as the only automatic target, a lethal lantern must
	# preserve the original throw point, including the 300-pixel range cap.
	g.enemies=[h.foe]
	g.manual=false
	var at=g.cast_point(g.FOX,g.THROW,h.foe.p)
	h.foe.hp=1
	g.request_card()
	check(not h.active() and g.throw_site.distance_to(at)<2 and f.fired==1,"lethal lamps preserve throw aim")
	g.manual=false
	await shield()
	g.save_path=""
	for mask in 4:
		for form in [0,4]: shapes(mask,form)
	print("ward lantern play failures: ",errors)
	quit(int(errors>0))
