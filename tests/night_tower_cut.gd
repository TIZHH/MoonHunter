extends "res://tests/night_heal_cut.gd"

func _reset():
	arena(g.STAG,g.CROW)
	g.invul=0
	g.hero=g.CENTER
	g.night.director.next_panther=INF

# Silence only routine tower shots so the two discharge hits can be counted.
func _post(offset):
	var z=g.night.thunder.cast(g,g.CENTER+offset,1.0)
	z.cd=INF
	return z

func _handoff():
	_line()
	var a=_post(Vector2(-50,r.width))
	var b=_post(Vector2(50,0))
	key(KEY_Q)
	frames(4)
	var hit=r.tower_damage*g.power
	check(g.current()==g.CROW and a.t>0 and b.t>0,"both towers stay after switching")
	check(lamp.windup==0 and not lamp.has("patient") and species.heal_cut.lamp==null,"stop the channel before damage")
	check(is_equal_approx(lamp.maxhp-lamp.hp,hit) and is_equal_approx(100-ally.hp,hit),"one discharge per endpoint")
	check(is_equal_approx(g.dealt[g.STAG],hit*2) and g.dealt[g.CROW]==0,"reserve stag owns both hits")
	check(is_equal_approx(g.card_cd,RESERVE_CD-g.elapsed) and is_equal_approx(g.other_card_cd,LEAD_CD-g.elapsed),"neither E refunded")
	check(g.night.recap.event=="tower_cut" and species.heal_cut.refunded_mask==-1,"distinct tower outcome")
	check(g.effects.filter(func(fx): return fx.k=="tower_cut").size()==1,"two towers still make only one pulse")
	check(g.night.defer_choices(g) and is_inf(a.cd) and is_inf(b.cd),"brief choice hold without forcing another shot")
	frames(ceili(r.breath/DT))
	check(not g.night.defer_choices(g) and is_equal_approx(g.dealt[g.STAG],2*hit),"hold ends without a second discharge")

func _tower_edges():
	for reason in ["expired","bait","side","end"]:
		_line()
		match reason:
			"expired": _post(Vector2.ZERO).t=0
			"bait":
				var bait=g.zone("bait",g.CENTER,2.0)
				bait.mask=g.STAG
				bait.caught=0
			"side": _post(Vector2(0,r.width+1))
			"end": _post(Vector2(115-r.margin+1,0))
		frames(ceili(r.windup/DT)+3)
		check(ally.hp==100+r.maximum and g.night.recap.event.is_empty(),"unblocked heal "+reason)
	_line(0)
	_post(Vector2.ZERO)
	frames(2)
	_expect_cut()
	check(g.dealt[g.STAG]==0,"hunter crossing wins over overlapping tower")

func _moving_link():
	_line()
	_post(Vector2(0,-55))
	frames(2)
	check(lamp.windup>0,"tower misses original line")
	ally.p.y-=110
	frames(1)
	check(g.night.recap.event=="tower_cut" and lamp.windup==0,"moving patient brings beam onto tower")
	_line()
	frames(2)
	g.damage(ally,ally.hp)
	_post(Vector2.ZERO)
	frames(2)
	check(g.night.recap.event.is_empty() and lamp.hp==lamp.maxhp,"no discharge along a dead link")

func _aim():
	for mode in ["cursor","away","merge","far","grass","chime","throw","wind"]:
		_line()
		g.card_cd=0
		frames(3)
		var center=g.CENTER
		if mode=="merge": _post(Vector2.UP*30)
		if mode=="far": g.hero=center+Vector2(330,150)
		if mode=="grass": g.hero=g.glade.patches[0]
		if mode=="chime": species.chime.caster=dummy(-156)
		if mode in ["throw","wind"]:
			f.mains[g.hand]=g.THROW if mode=="throw" else g.WIND
			f.equip(g)
		g.manual=mode in ["cursor","away","throw"]
		g.cursor=center+Vector2(31,0) if mode!="away" else center+Vector2(31,-40)
		var site=g.tower_cut_site()
		if mode=="merge":
			check(site!=null and site.distance_to(center)>45,"avoid refreshing an off-line tower")
		elif mode in ["cursor","throw"]:
			check(site==g.cursor,"respect manual placement "+mode)
		else: check(site==null,"no automatic placement "+mode)
		# E polls the physical mouse. Use the same request with our test cursor.
		if g.manual: g.request_card()
		else: key(KEY_E)
		if mode=="chime": species.chime.caster=null
		var placed=g.zones.filter(func(z): return z.has("night_tower"))
		if site!=null:
			check(not placed.is_empty() and placed.back().p.is_equal_approx(site),"preview matches real tower "+mode)
			check(g.night.recap.event=="tower_cut","tower intercept "+mode)
		else:
			check(not placed.is_empty() and placed.back().p.is_equal_approx(g.hero),"ordinary placement "+mode)
			check(g.night.recap.event!="tower_cut","no indirect reward "+mode)
		g.manual=false

func _photo_tower(id):
	await snap("n149_"+id)
	if g.mode=="pause":
		key(KEY_ESCAPE)
		await snap("n149_"+id)

func _debut(swap):
	arena(g.CROW if swap else g.STAG,g.STAG if swap else g.CROW)
	g.subtle=swap
	g.elapsed=190.55
	g.night.director.resume(g)
	g.attack_cd=0
	g.invul=0
	for i in 200:
		frames(1)
		if species.heal_cut.lamp!=null: break
	var e=species.heal_cut.lamp
	check(e!=null and e.has("lantern_intro"),"channel with previous pack and auto attacks")
	if e==null: return
	frames(22)
	if swap:
		check(g.tower_cut_site()==null,"no tower hint on crow")
		key(KEY_Q)
	var site=g.tower_cut_site()
	check(site!=null and g.current()==g.STAG and g.hero==g.CENTER,"basic E reaches green strip")
	if site==null: return
	var patient=e.patient
	var hp=e.hp
	var health=patient.hp
	var before=g.dealt[g.STAG]
	await _photo_tower("ready_"+str(int(swap)))
	key(KEY_E)
	var amount=r.tower_damage*g.power
	check(is_equal_approx(hp-e.hp,amount) and is_equal_approx(health-patient.hp,amount),"one hit each before regular tower fire")
	check(is_equal_approx(g.dealt[g.STAG]-before,amount*2),"only the stag receives credit")
	check(g.night.recap.event=="tower_cut" and is_equal_approx(g.card_cd,g.cooldown()),"tower pays normal cooldown")
	check(g.night.thunder._near_tower(g,site,1)!=null and g.tower_cut_site()==null,"tower at exact marked site and cue cleared")
	print("tower cut at ",g.elapsed," site ",site," health ",g.hp," cooldown ",g.card_cd," swapped ",swap)
	frames(5,Vector2.UP)
	await _photo_tower("pulse_"+str(int(swap)))
	if not swap: key(KEY_Q)
	frames(7,Vector2.UP)
	await _photo_tower("arc_"+str(int(swap)))
	frames(12,Vector2.UP)
	frames(38)
	check(g.dealt[g.STAG]>before+2*amount and g.hp==8,"tower keeps firing after the cut")
	g.subtle=false

func _ambush():
	arena(g.STAG,g.CROW)
	g.elapsed=191.55
	g.night.director.resume(g)
	g.attack_cd=0
	g.hero+=Vector2.RIGHT*51*DT*g.hunter.walk_speed
	key(KEY_E)
	var tower=g.zones.front()
	key(KEY_Q)
	frames(51,Vector2.LEFT)
	check(g.hero.distance_to(g.CENTER)<1 and g.current()==g.CROW,"move away from original post")
	for i in 96:
		if species.heal_cut.relayed: break
		frames(1)
	print("preplaced ",tower.p," time ",g.elapsed," interception ",species.heal_cut.relayed)
	check(species.heal_cut.relayed and g.other_card_cd>0 and g.night.recap.event=="tower_cut","live E left behind intercepts new link")
	await _photo_tower("ambush")
	var save=g.night.Save.snapshot(g)
	check(g.night.Save.valid(g,save),"tower recap accepted by V4")
	g.night.restore(g,save)
	check(not species.heal_cut.relayed and species.heal_cut.lamp==null and g.zones.is_empty(),"resume clears live beam and tower")
	check(g.night.recap.event=="tower_cut" and g.current()==g.CROW,"resume preserves highlight and active mask")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	species=g.night.creatures
	r=species.by_id.lantern
	_handoff()
	_tower_edges()
	_moving_link()
	_aim()
	await _debut(false)
	await _debut(true)
	await _ambush()
	print("night tower cut failures: ",errors)
	quit(int(errors>0))
