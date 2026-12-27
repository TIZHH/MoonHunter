extends SceneTree
var g
func _initialize():
	call_deferred("run")

func snap(id):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://.build/"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	seed(1729)
	await snap("title")
	g.activate("pick")
	g.activate("variant")
	await snap("pick")
	g.activate("mask",g.FOX)
	await snap("one_mask")
	g.activate("mask",g.FOX)
	g.activate("help")
	await snap("help")
	g.activate("library")
	await snap("library")
	g.activate("go")
	g.checkpoint=g.Checkpoint.snapshot(g)
	g.activate("title")
	await snap("resume")
	g.activate("pick")
	g.activate("variant")
	g.activate("go")
	await snap("confirm")
	g.checkpoint={}
	g.mode="fight"
	g.wave=2
	g.start_wave()
	for i in 653:
		g.walking=Vector2.from_angle(i*0.017+0.6)
		if i==366 or i==635: g.cast_card()
		g.step(1.0/60)
	await snap("fight")
	g.finish_wave()
	g.hover=Vector2(244,222)
	await snap("reward")
	g.activate("take",0)
	g.edit_card(2,true)
	g.mode="awaken"
	g.hover=Vector2(535,199)
	g.edit_card(1,false)
	await snap("deck")
	g.edit_card(0,false)
	g.activate("confirm_awake")
	g.hover=Vector2.ZERO
	await snap("arrange")
	g.hover=Vector2(272,220)
	await snap("link")
	g.pair=[2,3]
	g.begin_hunt()
	g.wave=4
	g.start_wave()
	for i in 208:
		if i==191: g.cast_card()
		g.step(1.0/60)
	await snap("boss")
	g.mode="pause"
	await snap("pause")
	g.mode="end"
	g.last_hit="敌方弹幕"
	await snap("result")
	g.pair=[3,2]
	g.wave=3
	g.start_wave()
	g.collection=[g.THROW,g.BAIT]
	g.awake=0
	g.deck=[0,1]
	g.manual=true
	g.cursor=Vector2(1190,212)
	g.hero=Vector2(905,212)
	g.choose_aim()
	for i in 27:
		g.spawn(0 if i%5 else 3,Vector2(randf_range(110,1170),randf_range(140,560)))
	var runner=g.spawn(1,Vector2(861,413))
	g.start_warning(runner,runner.p.direction_to(g.hero))
	var archer=g.spawn(2,Vector2(421,309))
	g.start_warning(archer,archer.p.direction_to(g.hero))
	await snap("aim")
	g.collection[0]=g.FUSE
	g.cursor=Vector2(441,267)
	g.choose_aim()
	await snap("fuse_lock")
	g.collection[0]=g.WIND
	g.pair=[g.STAG,g.FOX]
	await snap("wind_lock")
	g.pair=[g.STAG,g.WOLF]
	g.cursor=Vector2(1190,212)
	g.choose_aim()
	g.collection[0]=g.THROW
	g.cast_card()
	await snap("aim_result")
	g.wave=4
	g.start_wave()
	g.boss.p=g.CENTER
	g.hero=g.CENTER+Vector2(222,94)
	g.start_warning(g.boss,g.CENTER.direction_to(g.hero))
	g.boss.windup=0.16
	await snap("keeper")
	g.boss.pattern=2
	g.boss_enraged=true
	g.boss.hp=g.boss.maxhp*0.4
	g.hero=g.CENTER+Vector2(99,156)
	g.start_warning(g.boss,g.CENTER.direction_to(g.hero))
	await snap("ring")
	g.pair=[g.WOLF,g.FOX]
	g.begin_hunt()
	g.collection=[g.WIND,g.SHADE]
	g.manual=true
	g.cursor=g.hero+Vector2(378,-70)
	g.choose_aim()
	g.elapsed=7
	for i in 7:
		g.projectile(g.hero+Vector2(49+i*23,36+i*6),Vector2.LEFT*185)
	g.spawn(3,g.hero+Vector2(295,-65))
	await snap("parry_ready")
	g.cast_card()
	await snap("parry")
	g.wave=4
	g.mode="reward"
	g.collection=[0,1,0,4,7]
	g.deck=[0,1,2,3]
	g.awake=0
	g.choices=[0,7,2]
	g.hover=Vector2(620,210)
	g.preview_slot=0
	await snap("replace")
	g.preview_slot=3
	g.hover=Vector2(200,232)
	await snap("duplicate")
	g.activate("library")
	await snap("draft_book")
	g.activate("library")
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.wave=2
	g.start_wave()
	g.elapsed=7.9
	g.hero=Vector2(498,435)
	g.raid=g.plan_raid(2)
	g.raid.time=0.49
	await snap("formation")
	for style in [4,5]:
		g.wave=style-3
		g.raid=g.plan_raid(style)
		g.raid.time=0.62
		await snap("raid"+str(style))
	g.wave=3
	g.raid=g.plan_raid(3)
	g.raid.time=0.51
	await snap("encirclement")
	g.pair=[g.STAG,g.FOX]
	g.begin_hunt()
	g.wave=4
	g.start_wave()
	g.hero=Vector2(350,463)
	g.boss.p=Vector2(895,259)
	g.cursor=Vector2(701,363)
	g.manual=true
	g.choose_aim()
	g.zone("post",g.cursor,8)
	for i in range(-3,4):
		g.projectile(Vector2(532,411)+Vector2(i*18,i*52),Vector2.LEFT*190)
	g.attack(g.STAG,g.hero,g.aim,0,1.0,-1,false,true)
	for f in g.effects: f.t=maxf(f.t-0.08,0.001)
	g.boss.hurt=0
	await snap("relay")
	g.pair=[g.WOLF,g.FOX]
	g.begin_hunt()
	g.collection=[g.BAIT,g.WIND]
	g.wave=4
	g.start_wave()
	g.hero=Vector2(427,399)
	g.boss.p=Vector2(727,326)
	g.boss.cd=0.5
	g.cast_card()
	g.walking=Vector2.DOWN
	for i in 40: g.step(1.0/60)
	await snap("decoy")
	for c in [g.WIND,g.FUSE]:
		g.collection=[c,g.BAIT]
		g.start_wave()
		g.boss.p=Vector2(811,354)
		g.cast_card()
		for i in 7: g.step(1.0/60)
		await snap("status"+str(c))
	g.pair=[g.FOX,g.STAG]
	g.begin_hunt()
	g.collection=[g.WIND,g.ICE]
	g.enemies.clear()
	g.manual=true
	g.cursor=g.hero+Vector2(300,15)
	g.choose_aim()
	for offset in [Vector2(-187,30),Vector2(101,-144),Vector2(200,125),Vector2(-108,174)]:
		var enemy=g.spawn(1 if offset.x<0 else 2,g.hero+offset)
		g.start_warning(enemy,enemy.p.direction_to(g.hero))
		enemy.windup=0.17
	await snap("disrupt_before")
	g.cast_card()
	for i in 5: g.step(1.0/60)
	await snap("disrupt_after")
	g.wave=2
	g.start_wave()
	g.raid=g.plan_raid(5)
	g.direct_wave(g.TELEGRAPH)
	var guard=g.enemies.filter(func(e): return e.has("slam"))[0]
	guard.p=g.hero+Vector2(172,-45)
	guard.cd=0
	g.update_enemy(guard,0.01,null)
	guard.windup=0.41
	g.hero+=Vector2(-47,22)
	await snap("hammer")
	guard.windup=0.1
	await snap("hammer_throw")
	g.hero+=Vector2(-103,45)
	g.update_enemy(guard,0.42,null)
	await snap("hammer_hit")
	g.start_wave()
	g.enemies.clear()
	g.hero=Vector2(77,111)
	g.elapsed=12
	g.pair=[g.WOLF,g.FOX]
	g.collection=[g.WIND,g.ICE]
	g.manual=true
	g.cursor=Vector2(316,165)
	g.choose_aim()
	guard=g.spawn(3,Vector2(204,202))
	guard.slam=Vector2.ZERO
	guard.cd=0
	g.update_enemy(guard,0.01,null)
	guard.windup=0.22
	g.entry(g.WOLF,g.hero,Vector2.RIGHT,g.hero,1)
	runner=g.spawn(1,Vector2(348,141))
	archer=g.spawn(2,Vector2(285,408))
	for e in [runner,archer]: g.start_warning(e,e.p.direction_to(g.hero))
	g.projectile(Vector2(155,159),Vector2.LEFT*100)
	g.attack(g.WOLF,g.hero,g.aim,0,1,-1,false,true)
	g.update_shots(0.1)
	await snap("corner")
	g.raid=g.plan_raid(2)
	g.raid.time=0.86
	await snap("corner_raid")
	g.hero+=Vector2(197,128)
	g.choose_aim()
	await snap("corner_out")
	for m in 4:
		g.pair=[m,(m+1)%4]
		g.begin_hunt()
		g.hunt_seed=7385
		g.start_wave()
		for i in [17,33,18,3][m]: g.step(1.0/60)
		await snap("opener"+str(m))
	g.pair=[g.FOX,g.CROW]
	g.begin_hunt()
	g.enemies.clear()
	g.elapsed=9
	g.spawn(3,g.hero+Vector2(135,0))
	g.spawn(3,g.hero+Vector2(-105,0))
	g.combo=2
	g.step(1.0/60)
	await snap("spin")
	g.pair=[g.CROW,g.FOX]
	g.collection=[g.THROW,g.WIND]
	g.start_wave()
	g.elapsed=9
	g.manual=true
	g.cursor=g.hero+Vector2(283,0)
	g.cast_card()
	await snap("throw_slash")
	quit()
