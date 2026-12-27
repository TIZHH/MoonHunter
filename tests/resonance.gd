extends SceneTree

const DT=1.0/60
var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if ok: return
	errors+=1
	printerr("FAIL ",msg," ",g.pair)

func press(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	g._input(event)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/resonance_"+id+".png")

func setup(m,n):
	g.pair=[m,n]
	g.variant_index=g.Book.BARE
	g.begin_hunt(true)
	g.enemies.clear()
	g.next_spawn=99
	g.elapsed=3.0
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*325
	g.guide=false
	g.subtle=false
	for offset in [Vector2(104,0),Vector2(164,-60),Vector2(267,44),Vector2(268,-71),Vector2(-170,52),Vector2(40,50)]:
		var e=g.spawn(3,g.hero+offset)
		e.speed=0
		e.cd=99
		e.hp=2000
		e.maxhp=e.hp
	return g.enemies[0]

func idle_pair(m,n):
	var target=setup(m,n)
	var names=g.bond.combo(g)
	var last=0
	for i in 175:
		g.step(DT)
		if g.bond.ready: break
		last=maxi(last,g.bond.count)
	check(last==3 and g.bond.ready and g.bond.count==0,"four real rounds charge "+names.name)
	check(g.deck.is_empty() and g.other_deck.is_empty() and g.swaps==0 and g.hand==0,"no cards, Q or E")
	check(g.borrowed.left==0 and g.dealt[n]>0,"passive assistance without a loan")
	g.attack_cd=90
	g.walking=Vector2.RIGHT
	if m==g.FOX and n==g.WOLF:
		await snap("ready")
		press(KEY_ESCAPE)
		await snap("pause")
		press(KEY_ESCAPE)
	g.dash_cd=0.1
	g.do_dash()
	check(g.bond.ready and g.resonant_start==null,"cooldown keeps charge")
	g.dash_cd=0
	g.do_dash()
	for i in 10: g.step(DT)
	check(g.resonance_uses==1 and not g.bond.ready,"one dash one combo")
	if m==g.FOX and n==g.STAG:
		g.projectile(g.hero+Vector2(92,8),Vector2.LEFT*240)
		g.step(DT)
		check(g.bond.field_hits==1,"counter field")
	if m<n:
		g.tick_effects(0.105)
		await snap(str(m)+str(n))
	g.dash_cd=0
	g.do_dash()
	for i in 10: g.step(DT)
	check(g.resonance_uses==1 and target.hp>0,"cannot spend twice")
	g.start_wave()
	check(g.resonance_uses==0 and g.bond.count==0 and not g.bond.ready and g.bond.field_left==0,"wave reset")

func sources():
	var target=setup(g.CROW,g.FOX)
	g.attack(g.CROW,g.hero,Vector2.RIGHT,0,0.5,-1,false,true)
	for i in 25: g.update_shots(DT)
	g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	g.switch_mask()
	for i in 25: g.update_shots(DT)
	check(g.bond.count==0 and g.current()==g.FOX,"shadow and old arrows excluded")
	g.attack(g.FOX,g.hero,Vector2.UP,0,1.0,-1,false,true)
	check(g.bond.count==1,"one slash across a crowd")
	g.cast_card()
	check(g.bond.count==1,"bare technique does not farm assists")
	g.mask_cd=0
	g.switch_mask()
	check(g.bond.count==1,"Q preserves progress")
	g.bond.ready=true
	g.walking=Vector2.RIGHT
	g.hero=g.FIELD.end
	g.do_dash()
	g.attack_cd=90
	for i in 10: g.step(DT)
	check(g.bond.ready and g.resonance_uses==0,"wall cannot eat charge")
	for card in [g.FIRE,g.ICE,g.FUSE]:
		target=setup(g.FOX,g.STAG)
		g.collection=[card]
		g.deck=[0]
		g.cursor=target.p
		g.cast_card()
		if card==g.FUSE: g.damage(target,10)
		g.bond.ready=true
		g.walking=Vector2.RIGHT
		g.attack_cd=90
		g.do_dash()
		for i in 10: g.step(DT)
		match card:
			g.FIRE: check(target.burn>0,"charge carries fire")
			g.ICE: check(target.frost>0,"charge carries frost")
			g.FUSE: check(target.mark==0 and target.hp<1990,"charge detonates a loaded fuse")
		check(g.swaps==1 and g.borrowed.left==3 and g.bond.count==0,"dash has no fabricated attacks")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.hunt_seed=839
	g.activate("pick")
	g.variant_index=g.Book.BARE
	g.pair=[g.CROW,g.FOX]
	await snap("pick")
	press(KEY_V)
	var p=g.practice
	p.set_process(false)
	press(KEY_DOWN)
	check(p.pair==[g.CROW,g.WOLF] and p.deck.is_empty() and p.waiting,"change only the partner")
	press(KEY_UP)
	press(KEY_TAB)
	press(KEY_UP)
	check(p.pair==[g.FOX,g.STAG],"cycle after reversing")
	await snap("drill")
	press(KEY_E)
	for i in 130:
		p.step(DT)
		if p.bond.ready: break
	check(p.bond.ready,"no-card practice earns a charge")
	p.walking=Vector2.RIGHT
	p.do_dash()
	for i in 46: p.step(DT)
	check(p.bond.field_hits>0,"counter drill supplies incoming shots")
	await snap("guard")
	press(KEY_ESCAPE)
	check(g.pair==[g.CROW,g.FOX] and g.mode=="pick","practice leaves selection intact")
	var labels=[]
	for m in 4:
		for n in 4:
			if m==n: continue
			await idle_pair(m,n)
			var name_text=g.bond.combo(g).name
			if name_text not in labels: labels.append(name_text)
	check(labels.size()==6,"six unordered pairs")
	sources()
	print("Twelve cardless loadouts, six resonances ",labels," failures: ",errors)
	quit(1 if errors else 0)
