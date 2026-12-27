extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if ok: return
	errors+=1
	printerr("FAIL ",reason)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/wind_counter_"+id+".png")

func setup(card,mask=0):
	g.pair=[mask,(mask+1)%4]
	g.variant_index=0
	g.begin_hunt(true)
	g.collection=[card,(card+1)%10]
	g.enemies.clear()
	g.manual=true
	g.trained=true
	g.elapsed=3
	g.aim=Vector2.RIGHT
	g.hero=Vector2(485,354)
	g.cursor=g.hero+Vector2(180,0)
	g.next_spawn=99
	var target=g.spawn(3,g.cursor)
	target.hp=4000
	target.maxhp=4000
	return target

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for c in g.CARDS.size():
		var e=setup(c)
		var start=g.hero
		if c==g.WIND:
			for x in [225,190,110,85,145]: g.projectile(start+Vector2(x,0),Vector2.LEFT)
			var pick=g.wind_counter.preview(g)
			check(pick.size()==3 and pick[0]==g.shots[3] and pick[2]==g.shots[4],"nearest three")
			await snap("ready")
		g.cast_card()
		g.tick_effects(0.16)
		if c>=g.SHADE: check(e.hp==e.maxhp and (e.ice<=0 or c==g.SHADE),"no automatic frost entry "+g.CARDS[c])
		match c:
			g.WIND:
				check(g.shots.size()==2 and g.shots[0].p.x==start.x+225,"strict boundary and cap")
			g.FIRE:
				check(g.fire_crossing(start,g.cursor)==null,"standing still cannot split")
				g.hero+=Vector2(240,32)
				g.elements_tool.tick(g,0.15)
				check(e.burn>0 and g.fire_crossing(g.hero,start)!=null,"moving trail ignites and feeds return shots")
				check(g.sample_relay(g.hero,start).element==g.FIRE,"trail powers relay")
			g.ICE:
				for y in [-44,0,44,60]: g.projectile(g.hero+Vector2(110,y),Vector2.LEFT*1400)
				await snap("shield")
				g.elements_tool.tick(g,0.15)
				check(g.shots.size()==1 and e.ice>0 and g.elements_tool.ice_left==0,"three intercepts and freeze")
			g.SILK:
				g.hero+=Vector2.RIGHT*270
				g.update_enemy(e,0.01,null)
				check(e.get("bound_until",0)>g.elapsed,"snare on contact")
				g.elapsed+=1
				g.update_enemy(e,0.01,null)
				check(e.bound_until<g.elapsed,"no repeated snare")
			g.FUSE:
				check(e.mark>0 and e.stored==0,"unprimed fuse")
				g.hit(e,10,g.CROW)
				check(e.fuse_hits==0 and e.stored>0,"off-hand damage cannot trigger")
		await snap(str(c))
		g.start_wave()
		check(g.elements_tool.trail_count==0 and g.elements_tool.ice_left==0,"clean wave")
	for m in 4:
		var foe=setup(g.FUSE,m)
		foe.p=g.hero+Vector2.RIGHT*46
		g.cast_card()
		for i in 3:
			g.attack(m,g.hero,Vector2.RIGHT,i,1.0,-1,false,true)
			for frame in 10: g.update_shots(1.0/60)
			check(foe.fuse_hits==i+1 and (foe.mark>0)==(i<2),"one priming hit per volley "+str(m))
			if i==1 and m==g.WOLF:
				g.tick_effects(0.45)
				await snap("lit")
	setup(g.ICE)
	g.collection[1]=g.ICE
	g.cast_card()
	check(is_equal_approx(g.elements_tool.ice_time,3.6),"duplicate ice duration")
	g.elements_tool.tick(g,3.61)
	check(g.elements_tool.ice_left==0,"expired ice")
	setup(g.WIND,g.STAG)
	g.projectile(g.hero+Vector2.RIGHT*105,Vector2.LEFT)
	g.shots[0].gold_tail=true
	g.subtle=true
	g.cast_card()
	check(not g.free_card and g.card_cd==0 and g.banner_won,"golden shot refund")
	await snap("low")
	g.finish_wave()
	g.choices=[g.ICE,g.WIND,g.SILK]
	g.preview_choice=0
	await snap("draft")
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_V
	g._input(key)
	g.practice.set_process(false)
	key.keycode=KEY_T
	g._input(key)
	await snap("solo")
	key.keycode=KEY_ESCAPE
	g._input(key)
	key.keycode=KEY_C
	g._input(key)
	g.activate("sample",g.ICE)
	await snap("library")
	key.keycode=KEY_V
	g._input(key)
	g.practice.set_process(false)
	await snap("catalog")
	key.keycode=KEY_E
	g._input(key)
	for i in 27: g.practice.step(1.0/60)
	await snap("crystals")
	for i in 41: g.practice.step(1.0/60)
	check(g.practice.elements_tool.ice_left<3 and g.practice.borrowed.left==0,"catalog shield demonstration")
	await snap("parry")
	key.keycode=KEY_ESCAPE
	g._input(key)
	print("Card actions failures: ",errors)
	quit(1 if errors else 0)
